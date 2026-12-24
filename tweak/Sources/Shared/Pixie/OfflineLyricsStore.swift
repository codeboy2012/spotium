// Adapted for Spotium from Vitrine's Shared/Pixie/OfflineLyricsStore.swift (GPL-3.0; see
// vendor/vitrine-pixie/SPOTIUM-INTEGRATION.md).
// Writes a track's lyrics into Spotify's own offline lyrics table, lyrics_offline.sqlite3 in Application Support
// (adapted from GPL-licensed upstream work; see vendor/vitrine-pixie/SPOTIUM-INTEGRATION.md). Pixie's build patches Spotify's lyrics repository to read that table
// afresh when offline, so the row shows on Spotify's lyrics page without a connection.
//
// A row is Spotify's own Codable entity, LyricsOfflineDatabaseEntity, encoded by Spotify's own types: the lines are
// decoded with them and stored as they re-encode, so nothing Spotify cannot read goes in. If those types, a round trip
// or the table's columns differ from what this writes, nothing is written. The row a write replaced is kept in
// spotium_lyrics_projection_v1 and put back when the download is removed, while the row is still ours. The SQLite
// side is OfflineLyricsDatabase.swift.
import Foundation
import UIKit

@objc(SGOfflineLyricsStore)
public final class SGOfflineLyricsStore: NSObject {
    private static let queue = DispatchQueue(label: "Spotium.OfflineLyrics")
    // Both made on `queue`, on the first write, never at launch: opening the database can wait for Spotify's lock.
    private static var codec: Codec?
    private static var database: SGOfflineLyricsDatabase?

    /// Saves the lines (page lines, starts in milliseconds) as the track's row. `done` gets nil when written, else
    /// why not, on the store's queue.
    @objc public static func save(_ trackID: String, texts: [String], starts: [NSNumber], synced: Bool,
                                  provider: String, done: @escaping (String?) -> Void) {
        queue.async {
            do {
                // Kept only once built: Spotify's types may not be loadable yet on the first try.
                let built = try codec ?? Codec()
                codec = built
                let entity = try built.encode(uri: "spotify:track:" + trackID, texts: texts,
                                                    starts: starts.map(\.int64Value), synced: synced, provider: provider)
                try openDatabase().save("spotify:track:" + trackID, entity)
                done(nil)
            } catch { done(String(describing: error)) }
        }
    }

    /// Puts back what our rows replaced for these tracks, nil for every row of ours. `done` as above.
    @objc public static func remove(_ trackIDs: [String]?, done: @escaping (String?) -> Void) {
        queue.async {
            do {
                try openDatabase().remove(trackIDs?.map { "spotify:track:" + $0 })
                done(nil)
            } catch { done(String(describing: error)) }
        }
    }

    /// What the store holds for Pixie's Lyrics page: the track ids with rows of ours and those rows' bytes. `done`
    /// gets them on the store's queue, empty when the table cannot be read yet.
    @objc public static func statistics(_ done: @escaping ([String], Int64) -> Void) {
        queue.async {
            guard let stats = try? openDatabase().statistics() else { done([], 0); return }
            done(stats.uris.map { $0.hasPrefix("spotify:track:") ? String($0.dropFirst(14)) : $0 }, stats.bytes)
        }
    }

    /// The lines saved for the track by us (page lines, starts in milliseconds, whether they are line-timed, and the
    /// source named), read back from our own row, for the player when the sources cannot be asked. `done` gets nil
    /// texts when there is no row of ours, on the store's queue.
    @objc public static func lines(_ trackID: String,
                                   done: @escaping ([String]?, [NSNumber], Bool, String?) -> Void) {
        queue.async {
            guard let entity = try? openDatabase().injected("spotify:track:" + trackID),
                  let root = try? JSONSerialization.jsonObject(with: entity) as? [String: Any],
                  let stored = root["lyricsLines"] as? [[String: Any]], !stored.isEmpty else {
                done(nil, [], false, nil)
                return
            }
            let texts = stored.map { $0["text"] as? String ?? "" }
            let starts = stored.map { ($0["startTime"] as? NSNumber) ?? 0 }
            let provider = (root["provider"] as? [String: Any])?["providerDisplayName"] as? String
            done(texts, starts, root["syncType"] as? String == Codec.lineSynced, provider)
        }
    }

    private static func openDatabase() throws -> SGOfflineLyricsDatabase {
        if let database { return database }
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let opened = try SGOfflineLyricsDatabase(url: support.appendingPathComponent("lyrics_offline.sqlite3"))
        database = opened
        return opened
    }

    // MARK: Spotify's entity

    private struct Codec {
        private let type: Decodable.Type
        private let colorType: Decodable.Type
        private let colors: [String: Any]
        static let unsynced = "unsynced", lineSynced = "lineSynced"

        init() throws {
            guard let type = _typeByName("18Lyrics_OfflineImpl27LyricsOfflineDatabaseEntityV") as? Decodable.Type,
                  let sync = _typeByName("18Lyrics_OfflineImpl27LyricsOfflineDatabaseEntityV8SyncTypeO") as? Decodable.Type,
                  let color = _typeByName("14Lyrics_DataKit12CodableColorV") as? Decodable.Type else {
                throw SGOfflineLyricsFailure(description: "Spotify's offline lyrics types are not in this build")
            }
            self.type = type
            colorType = color
            // The sync type's raw values are what the rows store; check both before writing either.
            for raw in [Self.unsynced, Self.lineSynced] {
                let decoded: any Decodable = try JSONDecoder().decode(sync, from: JSONEncoder().encode(raw))
                guard let encodable = decoded as? Encodable,
                      try JSONDecoder().decode(String.self, from: JSONEncoder().encode(AnyEncodable(encodable))) == raw else {
                    throw SGOfflineLyricsFailure(description: "Spotify's sync type does not read \(raw)")
                }
            }
            // Spotify maps a response's colors this way: the active line's to base and bright accent, the line's to
            // subdued. Unsynced lines show in the base color. These are the online defaults over a gray background.
            let background = try Self.nativeColor(0xFF8E_8E93, type: color)
            let white = try Self.nativeColor(0xFFFF_FFFF, type: color)
            colors = ["backgroundBaseColor": background, "backgroundTintedColor": background,
                      "textBaseColor": white, "textSubduedColor": try Self.nativeColor(0xFF00_0000, type: color),
                      "textBrightAccentColor": white, "isDynamicColor": false]
        }

        /// Spotify's CodableColor holds a secure UIColor archive. Check its decoder gives that color back.
        private static func nativeColor(_ argb: UInt32, type: Decodable.Type) throws -> Any {
            let channel = { (shift: UInt32) in CGFloat((argb >> shift) & 0xFF) / 255 }
            let value = UIColor(red: channel(16), green: channel(8), blue: channel(0), alpha: channel(24))
            let archive = try NSKeyedArchiver.archivedData(withRootObject: value, requiringSecureCoding: true)
            let decoded: any Decodable = try JSONDecoder().decode(type, from: JSONEncoder().encode(archive))
            guard let wrapped = Mirror(reflecting: decoded).children.first(where: { $0.label == "wrappedValue" })?.value as? UIColor,
                  wrapped.isEqual(value), let encodable = decoded as? Encodable else {
                throw SGOfflineLyricsFailure(description: "Spotify's color type does not round trip")
            }
            return try JSONSerialization.jsonObject(with: JSONEncoder().encode(AnyEncodable(encodable)), options: [.fragmentsAllowed])
        }

        func encode(uri: String, texts: [String], starts: [Int64], synced: Bool, provider: String) throws -> Data {
            guard !texts.isEmpty, texts.count == starts.count else { throw SGOfflineLyricsFailure(description: "no lines") }
            // Line timing only when the starts can be: never negative, never going back, and not all 0.
            let timed = synced && starts.allSatisfy { $0 >= 0 } && zip(starts, starts.dropFirst()).allSatisfy { $0 <= $1 }
                && (texts.count <= 1 || starts.contains { $0 > 0 })
            let times = timed ? starts : Array(repeating: 0, count: texts.count)
            let sync = timed ? Self.lineSynced : Self.unsynced
            // Spotify's Line decodes startTime, text and syllables, all required.
            var lines: [[String: Any]] = []
            for (text, time) in zip(texts, times) {
                let line: [String: Any] = ["startTime": NSNumber(value: time), "text": text, "syllables": [Any]()]
                lines.append(line)
            }
            let object: [String: Any] = [
                "trackURI": uri, "lyricsLines": lines, "syncType": sync, "translations": [Any](), "language": "und",
                "isRtlLanguage": false, "colors": colors, "isVocalRemovalAvailable": false,
                "provider": ["provider": "Vitrine", "providerDisplayName": provider, "providerLyricsID": ""],
            ]
            let nativeType = self.type  // a local, so Swift opens the existential
            let decoded: any Decodable = try JSONDecoder().decode(nativeType, from: JSONSerialization.data(withJSONObject: object))
            guard Mirror(reflecting: decoded).children.first(where: { $0.label == "trackURI" })?.value as? String == uri,
                  let encodable = decoded as? Encodable else {
                throw SGOfflineLyricsFailure(description: "Spotify's entity does not round trip")
            }
            // Store Spotify's own encoding, and check it kept every line and start.
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.sortedKeys]
            let canonical = try encoder.encode(AnyEncodable(encodable))
            guard let root = try JSONSerialization.jsonObject(with: canonical) as? [String: Any],
                  root["syncType"] as? String == sync,
                  let stored = root["lyricsLines"] as? [[String: Any]],
                  stored.compactMap({ $0["text"] as? String }) == texts,
                  stored.compactMap({ ($0["startTime"] as? NSNumber)?.int64Value }) == times else {
                throw SGOfflineLyricsFailure(description: "Spotify's entity lost lines")
            }
            return canonical
        }
    }

    /// Encodes a value known only as Encodable at its own type.
    private struct AnyEncodable: Encodable {
        let value: Encodable
        init(_ value: Encodable) { self.value = value }
        func encode(to encoder: Encoder) throws { try value.encode(to: encoder) }
    }
}
