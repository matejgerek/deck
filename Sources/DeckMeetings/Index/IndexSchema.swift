import GRDB

enum IndexSchema {
    static func migrator() -> DatabaseMigrator {
        var migrator = DatabaseMigrator()
        migrator.registerMigration("v1") { db in
            try db.execute(sql: """
                CREATE TABLE meeting (
                    id TEXT PRIMARY KEY NOT NULL,
                    title TEXT NOT NULL,
                    start REAL NOT NULL,
                    duration REAL,
                    event TEXT,
                    people TEXT NOT NULL,
                    languages TEXT NOT NULL,
                    audioFolder TEXT NOT NULL,
                    recording INTEGER NOT NULL
                );
                CREATE TABLE job (
                    meeting TEXT NOT NULL REFERENCES meeting(id) ON DELETE CASCADE,
                    step TEXT NOT NULL,
                    status TEXT NOT NULL,
                    attempts INTEGER NOT NULL DEFAULT 0,
                    lastError TEXT,
                    nextRetry REAL,
                    updated REAL NOT NULL,
                    PRIMARY KEY (meeting, step)
                );
                CREATE TABLE suggestion (
                    meeting TEXT NOT NULL REFERENCES meeting(id) ON DELETE CASCADE,
                    id TEXT NOT NULL,
                    position INTEGER NOT NULL,
                    state TEXT NOT NULL,
                    todo TEXT,
                    PRIMARY KEY (meeting, id)
                );
                CREATE VIRTUAL TABLE search USING fts5(
                    sentence, meeting UNINDEXED, kind UNINDEXED, position UNINDEXED,
                    tokenize = 'unicode61 remove_diacritics 2'
                );
                """)
        }
        migrator.registerMigration("v2") { db in
            try db.execute(sql: """
                CREATE INDEX IF NOT EXISTS idx_meeting_start ON meeting(start DESC);
                CREATE INDEX IF NOT EXISTS idx_job_status_retry ON job(status, nextRetry);
                CREATE INDEX IF NOT EXISTS idx_suggestion_meeting_state ON suggestion(meeting, state);
                """)
        }
        return migrator
    }
}
