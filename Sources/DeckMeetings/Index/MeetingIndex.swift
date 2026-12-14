import DeckCore
import Foundation
import GRDB

final class MeetingIndex: Sendable {
    private let queue: DatabaseQueue

    init(url: URL) throws(MeetingsError) {
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            var configuration = Configuration()
            configuration.foreignKeysEnabled = true
            queue = try DatabaseQueue(path: url.path(percentEncoded: false), configuration: configuration)
            try IndexSchema.migrator().migrate(queue)
        } catch {
            throw .storage("Opening the meeting index: \(error)")
        }
    }

    func isEmpty() throws(MeetingsError) -> Bool {
        try read { db in try Int.fetchOne(db, sql: "SELECT COUNT(*) FROM meeting") == 0 }
    }

    func reset() throws(MeetingsError) {
        try write { db in
            try db.execute(sql: "DELETE FROM search; DELETE FROM suggestion; DELETE FROM job; DELETE FROM meeting;")
        }
    }

    func remove(_ meeting: MeetingID) throws(MeetingsError) {
        try write { db in
            for table in ["search", "suggestion", "job", "meeting"] {
                let column = table == "meeting" ? "id" : "meeting"
                try db.execute(sql: "DELETE FROM \(table) WHERE \(column) = ?", arguments: [meeting.rawValue])
            }
        }
    }

    func upsert(_ meeting: MeetingFile, audioFolder: URL) throws(MeetingsError) {
        let people = Self.json(meeting.people)
        let languages = Self.json(meeting.languages)
        try write { db in
            try db.execute(
                sql: """
                    INSERT INTO meeting (id, title, start, duration, event, people, languages, audioFolder, recording)
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
                    ON CONFLICT(id) DO UPDATE SET title = excluded.title, start = excluded.start,
                        duration = excluded.duration, event = excluded.event, people = excluded.people,
                        languages = excluded.languages, audioFolder = excluded.audioFolder, recording = excluded.recording
                    """,
                arguments: [
                    meeting.id.rawValue, meeting.title, meeting.start.timeIntervalSince1970, meeting.durationSeconds,
                    meeting.event?.rawValue, people, languages, audioFolder.path, meeting.recording,
                ]
            )
        }
    }

    func setJob(_ job: JobRow) throws(MeetingsError) {
        try write { db in
            try db.execute(
                sql: """
                    INSERT INTO job (meeting, step, status, attempts, lastError, nextRetry, updated) VALUES (?, ?, ?, ?, ?, ?, ?)
                    ON CONFLICT(meeting, step) DO UPDATE SET status = excluded.status, attempts = excluded.attempts,
                        lastError = excluded.lastError, nextRetry = excluded.nextRetry, updated = excluded.updated
                    """,
                arguments: [
                    job.meeting.rawValue, job.step.rawValue, job.status.rawValue, job.attempts, job.lastError,
                    job.nextRetry?.timeIntervalSince1970, Date().timeIntervalSince1970,
                ]
            )
        }
    }

    func jobs(_ meeting: MeetingID) throws(MeetingsError) -> [JobRow] {
        try read { db in
            try Row.fetchAll(db, sql: "SELECT * FROM job WHERE meeting = ?", arguments: [meeting.rawValue]).compactMap(Self.job)
        }
    }

    func runningJobs() throws(MeetingsError) -> [JobRow] {
        try read { db in
            try Row.fetchAll(db, sql: "SELECT * FROM job WHERE status = 'running'").compactMap(Self.job)
        }
    }

    func nextRetry() throws(MeetingsError) -> Date? {
        try read { db in
            try Double.fetchOne(db, sql: "SELECT MIN(nextRetry) FROM job WHERE status = 'failed' AND nextRetry IS NOT NULL")
        }.map(Date.init(timeIntervalSince1970:))
    }

    func dueJobs(at date: Date) throws(MeetingsError) -> [JobRow] {
        try read { db in
            try Row.fetchAll(
                db,
                sql: "SELECT * FROM job WHERE status = 'pending' OR (status = 'failed' AND nextRetry IS NOT NULL AND nextRetry <= ?)",
                arguments: [date.timeIntervalSince1970]
            ).compactMap(Self.job)
        }
    }

    func replaceSuggestions(_ meeting: MeetingID, with suggestions: [SummaryFileSuggestion]) throws(MeetingsError) {
        try write { db in
            try db.execute(sql: "DELETE FROM suggestion WHERE meeting = ?", arguments: [meeting.rawValue])
            for (position, suggestion) in suggestions.enumerated() {
                let (state, todo) = Self.encode(suggestion.state)
                try db.execute(
                    sql: "INSERT INTO suggestion (meeting, id, position, state, todo) VALUES (?, ?, ?, ?, ?)",
                    arguments: [meeting.rawValue, suggestion.id.rawValue, position, state, todo]
                )
            }
        }
    }

    func replaceSearch(_ meeting: MeetingID, kind: String, sentences: [String]) throws(MeetingsError) {
        try write { db in
            try db.execute(sql: "DELETE FROM search WHERE meeting = ? AND kind = ?", arguments: [meeting.rawValue, kind])
            for (position, sentence) in sentences.enumerated() {
                try db.execute(
                    sql: "INSERT INTO search (sentence, meeting, kind, position) VALUES (?, ?, ?, ?)",
                    arguments: [sentence, meeting.rawValue, kind, position]
                )
            }
        }
    }

    func search(_ match: String, limit: Int) throws(MeetingsError) -> [(MeetingID, String)] {
        try read { db in
            try Row.fetchAll(
                db,
                sql: """
                    SELECT meeting, sentence FROM search WHERE search MATCH ?
                    ORDER BY CASE kind WHEN 'summary' THEN 0 ELSE 1 END, rank LIMIT ?
                    """,
                arguments: [match, limit]
            ).map { row in (MeetingID(row["meeting"] as String), row["sentence"] as String) }
        }
    }

    func meetings() throws(MeetingsError) -> [Meeting] {
        try read { db in
            try Row.fetchAll(db, sql: "SELECT * FROM meeting ORDER BY start DESC").map { try Self.meeting($0, db: db) }
        }
    }

    func meeting(_ id: MeetingID) throws(MeetingsError) -> Meeting? {
        try read { db in
            try Row.fetchOne(db, sql: "SELECT * FROM meeting WHERE id = ?", arguments: [id.rawValue]).map { try Self.meeting($0, db: db) }
        }
    }

    private static func meeting(_ row: Row, db: Database) throws -> Meeting {
        let id = MeetingID(row["id"] as String)
        let jobs = try Row.fetchAll(db, sql: "SELECT * FROM job WHERE meeting = ?", arguments: [id.rawValue]).compactMap(job)
        let pending = try Int.fetchOne(
            db,
            sql: "SELECT COUNT(*) FROM suggestion WHERE meeting = ? AND state = 'pending'",
            arguments: [id.rawValue]
        ) ?? 0
        let duration: Double? = row["duration"]
        let event: String? = row["event"]
        return Meeting(
            id: id,
            title: row["title"],
            start: Date(timeIntervalSince1970: row["start"]),
            duration: duration.map { .seconds($0) },
            event: event.map { EventID($0) },
            people: decode(row["people"]),
            languages: decode(row["languages"]),
            state: state(recording: row["recording"], jobs: jobs),
            pendingSuggestions: pending,
            audioFolder: URL(fileURLWithPath: row["audioFolder"], isDirectory: true)
        )
    }

    static func state(recording: Bool, jobs: [JobRow]) -> MeetingState {
        if recording { return .recording }
        if jobs.isEmpty { return .queued(.transcript) }
        let ordered = PipelineStep.allCases.compactMap { step in jobs.first { $0.step == step } }
        if let running = ordered.first(where: { $0.status == .running }) { return .processing(running.step) }
        if let failed = ordered.first(where: { $0.status == .failed }) {
            if failed.nextRetry != nil { return .queued(failed.step) }
            return .failed(failed.step, reason: failed.lastError ?? "Failed")
        }
        if let pending = ordered.first(where: { $0.status == .pending }) { return .queued(pending.step) }
        return .ready
    }

    private static func job(_ row: Row) -> JobRow? {
        guard let step = PipelineStep(rawValue: row["step"]), let status = JobStatus(rawValue: row["status"]) else { return nil }
        let retry: Double? = row["nextRetry"]
        return JobRow(
            meeting: MeetingID(row["meeting"] as String),
            step: step,
            status: status,
            attempts: row["attempts"],
            lastError: row["lastError"],
            nextRetry: retry.map(Date.init(timeIntervalSince1970:))
        )
    }

    static func encode(_ state: SuggestionState) -> (String, String?) {
        switch state {
        case .pending: ("pending", nil)
        case .added(let todo): ("added", todo.rawValue)
        case .skipped: ("skipped", nil)
        }
    }

    private static func json(_ values: [String]) -> String {
        (try? JSONEncoder().encode(values)).flatMap { String(bytes: $0, encoding: .utf8) } ?? "[]"
    }

    private static func decode(_ text: String) -> [String] {
        (try? JSONDecoder().decode([String].self, from: Data(text.utf8))) ?? []
    }

    private func read<Value>(_ body: (Database) throws -> Value) throws(MeetingsError) -> Value {
        do {
            return try queue.read(body)
        } catch {
            throw .storage("Reading the meeting index: \(error)")
        }
    }

    private func write<Value>(_ body: (Database) throws -> Value) throws(MeetingsError) -> Value {
        do {
            return try queue.write(body)
        } catch {
            throw .storage("Writing the meeting index: \(error)")
        }
    }
}
