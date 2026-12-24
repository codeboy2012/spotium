// The SQLite side of Pixie's offline lyrics store: Spotify's own lyrics_entities table and Spotium's
// ownership table in Application Support/lyrics_offline.sqlite3. Kept separate from the Spotify
// Codable codec (OfflineLyricsStore.swift) so these database rules build and run on the Mac without
// UIKit or Spotify's types. Adapted from Vitrine's Shared/Pixie/OfflineLyricsStore.swift (GPL-3.0;
// see vendor/vitrine-pixie/SPOTIUM-INTEGRATION.md).
import Foundation
import SQLite3

struct SGOfflineLyricsFailure: Error, CustomStringConvertible {
    let description: String
}

/// Spotify's lyrics_offline.sqlite3. A row we wrote is recorded in spotium_lyrics_projection_v1 with
/// the row it replaced, so disabling the feature or removing the download puts Spotify's row back
/// while the current row is still ours.
final class SGOfflineLyricsDatabase {
    private let db: OpaquePointer
    private let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
    private var open = true

    init(url: URL) throws {
        var connection: OpaquePointer?
        let status = sqlite3_open_v2(url.path, &connection, SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE | SQLITE_OPEN_FULLMUTEX, nil)
        guard status == SQLITE_OK, let connection else {
            if let connection { sqlite3_close(connection) }
            throw SGOfflineLyricsFailure(description: "cannot open lyrics_offline.sqlite3 (\(status))")
        }
        db = connection
        do {
            // Our writes wait for Spotify's instead of failing at once. In WAL mode Spotify's reads never wait for
            // our commits; in the default mode a track read during a commit showed as having no lyrics.
            guard sqlite3_busy_timeout(db, 2000) == SQLITE_OK else { throw error() }
            try execute("PRAGMA journal_mode=WAL")
            try execute("CREATE TABLE IF NOT EXISTS lyrics_entities (track_uri TEXT NOT NULL PRIMARY KEY, entity_data BLOB NOT NULL)")
            // Preparing this checks Spotify's column names before any row changes: another layout is refused.
            let probe = try prepare("SELECT track_uri, entity_data FROM lyrics_entities LIMIT 0")
            let finish = sqlite3_finalize(probe)
            guard finish == SQLITE_OK else { throw error() }
            try execute("CREATE TABLE IF NOT EXISTS spotium_lyrics_projection_v1 (track_uri TEXT NOT NULL PRIMARY KEY, original BLOB, injected BLOB NOT NULL)")
        } catch {
            // A failed setup after sqlite3_open_v2 must not leave the connection open.
            if open {
                sqlite3_close(db)
                open = false
            }
            throw error
        }
    }

    deinit {
        if open { sqlite3_close(db) }
    }

    func save(_ uri: String, _ entity: Data) throws {
        try transaction {
            let current = try row(uri)
            // The row to put back: the one we replaced while ours is still there, else whatever is there now.
            var original = current
            if let own = try ownership(uri), current == own.injected { original = own.original }
            try run("INSERT OR REPLACE INTO lyrics_entities (track_uri, entity_data) VALUES (?, ?)", uri, entity)
            try run("INSERT OR REPLACE INTO spotium_lyrics_projection_v1 (track_uri, original, injected) VALUES (?, ?, ?)",
                    uri, original, entity)
        }
    }

    func remove(_ uris: [String]?) throws {
        try transaction {
            for uri in try uris ?? owned() {
                guard let own = try ownership(uri) else { continue }
                // A row Spotify changed or removed since is Spotify's now.
                if try row(uri) == own.injected {
                    if let original = own.original {
                        try run("INSERT OR REPLACE INTO lyrics_entities (track_uri, entity_data) VALUES (?, ?)", uri, original)
                    } else {
                        try run("DELETE FROM lyrics_entities WHERE track_uri = ?", uri)
                    }
                }
                try run("DELETE FROM spotium_lyrics_projection_v1 WHERE track_uri = ?", uri)
            }
        }
    }

    /// Our row for the track, while it is still the one Spotify reads (not replaced by Spotify since).
    func injected(_ uri: String) throws -> Data? {
        guard let own = try ownership(uri), try row(uri) == own.injected else { return nil }
        return own.injected
    }

    /// The tracks whose lyrics Spotify still reads as ours, and those rows' bytes. Ownership rows
    /// Spotify has since replaced or removed are not counted: the lyrics are gone, so the page and
    /// the library batch must not treat the track as saved.
    func statistics() throws -> (uris: [String], bytes: Int64) {
        var uris: [String] = []
        var bytes: Int64 = 0
        try query("""
            SELECT p.track_uri, length(p.injected) FROM spotium_lyrics_projection_v1 p
            JOIN lyrics_entities e ON e.track_uri = p.track_uri AND e.entity_data = p.injected
            """, []) {
            if let text = sqlite3_column_text($0, 0) { uris.append(String(cString: text)) }
            bytes += sqlite3_column_int64($0, 1)
        }
        return (uris, bytes)
    }

    private func error() -> SGOfflineLyricsFailure { SGOfflineLyricsFailure(description: String(cString: sqlite3_errmsg(db))) }

    private func execute(_ sql: String) throws {
        guard sqlite3_exec(db, sql, nil, nil, nil) == SQLITE_OK else { throw error() }
    }

    private func prepare(_ sql: String) throws -> OpaquePointer {
        var statement: OpaquePointer?
        let status = sqlite3_prepare_v2(db, sql, -1, &statement, nil)
        guard status == SQLITE_OK, let statement else {
            let failure = error()
            if let statement { sqlite3_finalize(statement) }
            throw failure
        }
        return statement
    }

    private func transaction(_ work: () throws -> Void) throws {
        try execute("BEGIN IMMEDIATE")
        do { try work(); try execute("COMMIT") }
        catch { try? execute("ROLLBACK"); throw error }
    }

    /// Runs `sql` with `values` (String, Data or nil) bound in order, handing each result row to `row`.
    private func query(_ sql: String, _ values: [Any?], row: (OpaquePointer) -> Void = { _ in }) throws {
        let statement = try prepare(sql)
        var finalized = false
        defer { if !finalized { sqlite3_finalize(statement) } }
        for (index, value) in values.enumerated() {
            let position = Int32(index + 1)
            let status: Int32
            switch value {
            case let text as String:
                status = text.withCString { sqlite3_bind_text(statement, position, $0, -1, transient) }
            case let data as Data:
                if data.isEmpty {
                    // An empty Data is an empty BLOB, never SQL NULL.
                    status = sqlite3_bind_zeroblob(statement, position, 0)
                } else {
                    status = data.withUnsafeBytes {
                        sqlite3_bind_blob(statement, position, $0.baseAddress, Int32($0.count), transient)
                    }
                }
            default:
                status = sqlite3_bind_null(statement, position)
            }
            guard status == SQLITE_OK else { throw error() }
        }
        while true {
            switch sqlite3_step(statement) {
            case SQLITE_ROW: row(statement)
            case SQLITE_DONE:
                let finish = sqlite3_finalize(statement)
                finalized = true
                if finish != SQLITE_OK { throw error() }
                return
            default: throw error()
            }
        }
    }

    private func run(_ sql: String, _ values: Any?...) throws { try query(sql, values) }

    private func blob(_ statement: OpaquePointer, _ column: Int32) -> Data? {
        guard sqlite3_column_type(statement, column) != SQLITE_NULL else { return nil }
        let count = Int(sqlite3_column_bytes(statement, column))
        guard count > 0, let bytes = sqlite3_column_blob(statement, column) else { return Data() }
        return Data(bytes: bytes, count: count)
    }

    private func row(_ uri: String) throws -> Data? {
        var found: Data?
        try query("SELECT entity_data FROM lyrics_entities WHERE track_uri = ?", [uri]) { found = blob($0, 0) }
        return found
    }

    private func ownership(_ uri: String) throws -> (original: Data?, injected: Data)? {
        var found: (Data?, Data)?
        try query("SELECT original, injected FROM spotium_lyrics_projection_v1 WHERE track_uri = ?", [uri]) {
            found = (blob($0, 0), blob($0, 1) ?? Data())
        }
        return found
    }

    private func owned() throws -> [String] {
        var uris: [String] = []
        try query("SELECT track_uri FROM spotium_lyrics_projection_v1", []) {
            if let text = sqlite3_column_text($0, 0) { uris.append(String(cString: text)) }
        }
        return uris
    }
}
