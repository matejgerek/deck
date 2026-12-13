import DeckCore
import Foundation

@MainActor
struct MeetingFinder {
    let context: ToolContext

    func detail(_ text: String) async throws(IDProblem) -> MeetingDetail {
        let id = try await meetingID(text)
        if let known = context.stores.meetings.detail(for: id) { return known }
        let pipeline = context.stores.pipeline
        do throws(AgentError) {
            return try await context.stores.read { try await pipeline.meeting(id) }
        } catch {
            throw IDProblem("Couldn't read that meeting. \(error.sentence)")
        }
    }

    func meetingID(_ text: String) async throws(IDProblem) -> MeetingID {
        if IDText(text) != nil || text.contains(":") { return try await context.resolve.meeting(text) }
        let pipeline = context.stores.pipeline
        let meetings = (try? await context.stores.read { try await pipeline.meetings() }) ?? []
        let wanted = text.trimmed
        let found = meetings
            .filter { $0.title.range(of: wanted, options: [.caseInsensitive, .diacriticInsensitive]) != nil }
            .max { $0.start < $1.start }
        guard let found else {
            throw IDProblem("No meeting called \(wanted.quoted()). Use a meeting id from the screen text or find_meetings.")
        }
        _ = context.ids.meeting(found.id)
        return found.id
    }
}
