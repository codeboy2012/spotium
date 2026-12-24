// Host test for the SQLite side of Pixie's offline lyrics store (tweak/Sources/Shared/Pixie/
// OfflineLyricsDatabase.swift). Compiled with that production file on the Mac; exercises the
// ownership/restore rules and the statistics query against a real SQLite file in a temp folder.
import Foundation
import SQLite3

var checks = 0
var failures = 0

func check(_ condition: Bool, _ label: String) {
    checks += 1
    print((condition ? "ok    " : "FAIL  ") + label)
    if !condition { failures += 1 }
}

func hex(_ data: Data) -> String {
    // SQLite's hex() prints upper-case digits.
    data.map { String(format: "%02X", $0) }.joined()
}

let root = FileManager.default.temporaryDirectory.appendingPathComponent("spotium-offline-store-\(UUID().uuidString)")
try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
defer { try? FileManager.default.removeItem(at: root) }
let url = root.appendingPathComponent("lyrics_offline.sqlite3")

func rawOpen() -> OpaquePointer {
    var connection: OpaquePointer?
    let status = sqlite3_open_v2(url.path, &connection, SQLITE_OPEN_READWRITE | SQLITE_OPEN_FULLMUTEX, nil)
    precondition(status == SQLITE_OK && connection != nil, "cannot open test database")
    return connection!
}

func rawExec(_ sql: String) {
    let db = rawOpen()
    defer { sqlite3_close(db) }
    let status = sqlite3_exec(db, sql, nil, nil, nil)
    precondition(status == SQLITE_OK, "raw SQL failed: \(sql)")
}

func rawText(_ sql: String) -> String {
    let db = rawOpen()
    defer { sqlite3_close(db) }
    var statement: OpaquePointer?
    precondition(sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK, "cannot prepare: \(sql)")
    defer { sqlite3_finalize(statement) }
    precondition(sqlite3_step(statement) == SQLITE_ROW, "no row: \(sql)")
    return sqlite3_column_text(statement, 0).map { String(cString: $0) } ?? ""
}

func rawInsert(_ uri: String, _ data: Data) {
    rawExec("INSERT OR REPLACE INTO lyrics_entities (track_uri, entity_data) VALUES ('\(uri)', X'\(hex(data))')")
}

func rawReplace(_ uri: String, _ data: Data) {
    rawExec("UPDATE lyrics_entities SET entity_data = X'\(hex(data))' WHERE track_uri = '\(uri)'")
}

let first = Data("spotify-first".utf8)
let ours = Data("spotium-ours".utf8)
let newer = Data("spotium-newer".utf8)
let foreign = Data("spotify-foreign".utf8)
let unrelated = Data("spotify-unrelated".utf8)
let track1 = "spotify:track:0123456789abcdefghijkl"
let track2 = "spotify:track:abcdefghij0123456789AB"
let track3 = "spotify:track:ABCDEFGHIJ0123456789ab"

// 1. Save with no Spotify row: the row is ours, one entry counted, then remove deletes it.
do {
    let db = try SGOfflineLyricsDatabase(url: url)
    try db.save(track1, ours)
    check(try db.injected(track1) == ours, "save writes our row when Spotify had none")
    check(rawText("SELECT hex(entity_data) FROM lyrics_entities WHERE track_uri = '\(track1)'") == hex(ours), "raw table holds our bytes")
    let stats = try db.statistics()
    check(stats.uris == [track1] && stats.bytes == Int64(ours.count), "statistics count the active row and its bytes")
    try db.save(track1, newer)
    check(try db.injected(track1) == newer, "second save replaces our row")
    check(try db.statistics().bytes == Int64(newer.count), "statistics bytes follow the newest row")
    try db.remove([track1])
    check(try db.injected(track1) == nil, "remove clears our row")
    check(try db.statistics().uris.isEmpty, "statistics empty after remove")
    check(rawText("SELECT count(*) FROM lyrics_entities WHERE track_uri = '\(track1)'") == "0", "remove deletes the row we added")
}

// 2. A Spotify row exists: save replaces it, remove restores its bytes; empty blob stays a blob.
do {
    let db = try SGOfflineLyricsDatabase(url: url)
    rawInsert(track2, first)
    try db.save(track2, ours)
    check(rawText("SELECT hex(entity_data) FROM lyrics_entities WHERE track_uri = '\(track2)'") == hex(ours), "save replaces Spotify's row")
    check(try db.injected(track2) == ours, "injected returns our row while current")
    try db.remove([track2])
    check(rawText("SELECT hex(entity_data) FROM lyrics_entities WHERE track_uri = '\(track2)'") == hex(first), "remove restores Spotify's original row")
    check(try db.statistics().uris.isEmpty, "statistics empty after restoring")

    rawInsert(track3, Data())
    try db.save(track3, ours)
    try db.remove([track3])
    check(rawText("SELECT typeof(entity_data) FROM lyrics_entities WHERE track_uri = '\(track3)'") == "blob"
          && rawText("SELECT length(entity_data) FROM lyrics_entities WHERE track_uri = '\(track3)'") == "0",
          "a zero-length Spotify row is restored as an empty BLOB, not NULL")
}

// 3. Spotify replaced our row since: it is no longer saved, statistics excludes it, and remove leaves
//    Spotify's newer row alone.
do {
    let db = try SGOfflineLyricsDatabase(url: url)
    rawInsert(track2, first)
    try db.save(track2, ours)
    check(try db.statistics().uris == [track2], "statistics count our row before Spotify changes it")
    rawReplace(track2, foreign)
    check(try db.injected(track2) == nil, "injected ignores a row Spotify replaced")
    let stats = try db.statistics()
    check(stats.uris.isEmpty && stats.bytes == 0, "statistics exclude a row Spotify replaced")
    try db.remove([track2])
    check(rawText("SELECT hex(entity_data) FROM lyrics_entities WHERE track_uri = '\(track2)'") == hex(foreign), "remove keeps Spotify's newer row")
    check(rawText("SELECT count(*) FROM spotium_lyrics_projection_v1 WHERE track_uri = '\(track2)'") == "0", "remove clears the stale ownership row")
    // A later save after Spotify's change keeps Spotify's newer row as the new original.
    try db.save(track2, newer)
    try db.remove([track2])
    check(rawText("SELECT hex(entity_data) FROM lyrics_entities WHERE track_uri = '\(track2)'") == hex(foreign), "a later save restores the newer Spotify row")
}

// 4. remove(nil) covers every row of ours and leaves rows that are not ours alone; state persists
//    through a fresh connection.
do {
    rawInsert(track3, first)
    let db = try SGOfflineLyricsDatabase(url: url)
    try db.save(track2, ours)
    try db.save(track3, ours)
    rawInsert(track1, unrelated)
    check(try db.statistics().uris.count == 2, "statistics count both active rows")
    let reopened = try SGOfflineLyricsDatabase(url: url)
    check(try reopened.injected(track2) == ours, "a fresh connection reads the saved row")
    try reopened.remove(nil)
    check(try reopened.statistics().uris.isEmpty, "remove(nil) clears every owned row from statistics")
    check(rawText("SELECT hex(entity_data) FROM lyrics_entities WHERE track_uri = '\(track2)'") == hex(foreign), "remove(nil) restores track 2 to the row it replaced")
    check(rawText("SELECT hex(entity_data) FROM lyrics_entities WHERE track_uri = '\(track3)'") == hex(first), "remove(nil) restores track 3")
    check(rawText("SELECT hex(entity_data) FROM lyrics_entities WHERE track_uri = '\(track1)'") == hex(unrelated), "remove(nil) leaves a Spotify-only row alone")
}

print("Offline lyrics database tests: \(checks) checks, \(failures) failures")
exit(failures == 0 ? 0 : 1)
