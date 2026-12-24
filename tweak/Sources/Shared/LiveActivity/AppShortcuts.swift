// App Shortcuts for Siri, the Shortcuts app and the Action button. The intents run in Spotify's
// process, where the tweak is loaded, and post a single notification that Shortcuts.m acts on.
// Only the app target receives their metadata (scripts/build-extension.sh); the widget extension
// stays without an App Shortcuts provider.
import AppIntents
import Foundation

let SpotiumShortcutCommandNotification = Notification.Name("SpotiumShortcutCommand")

@available(iOS 17.0, *)
private func postShortcutCommand(_ command: String) {
    NotificationCenter.default.post(name: SpotiumShortcutCommandNotification, object: command as NSString)
}

@available(iOS 17.0, *)
struct SpotiumLikeTrackIntent: AppIntent {
    static let title: LocalizedStringResource = "Like Playing Track"
    static let description = IntentDescription("Adds the track that is playing to Liked Songs.")

    init() {}

    func perform() async throws -> some IntentResult {
        postShortcutCommand("like")
        return .result()
    }
}

@available(iOS 17.0, *)
struct SpotiumPlayPauseIntent: AppIntent {
    static let title: LocalizedStringResource = "Play or Pause"
    static let description = IntentDescription("Plays or pauses the current track.")

    init() {}

    func perform() async throws -> some IntentResult {
        postShortcutCommand("toggle")
        return .result()
    }
}

@available(iOS 17.0, *)
struct SpotiumNextTrackIntent: AppIntent {
    static let title: LocalizedStringResource = "Skip Track"
    static let description = IntentDescription("Skips to the next track.")

    init() {}

    func perform() async throws -> some IntentResult {
        postShortcutCommand("next")
        return .result()
    }
}

@available(iOS 17.0, *)
struct SpotiumPreviousTrackIntent: AppIntent {
    static let title: LocalizedStringResource = "Go Back a Track"
    static let description = IntentDescription("Skips to the previous track.")

    init() {}

    func perform() async throws -> some IntentResult {
        postShortcutCommand("previous")
        return .result()
    }
}

@available(iOS 17.0, *)
enum SpotiumSleepDuration: String, AppEnum {
    case fifteen = "15", thirty = "30", sixty = "60"

    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "Sleep Timer Duration")
    static let caseDisplayRepresentations: [SpotiumSleepDuration: DisplayRepresentation] = [
        .fifteen: "15 minutes",
        .thirty: "30 minutes",
        .sixty: "1 hour",
    ]

    var minutes: Int {
        switch self {
        case .fifteen: return 15
        case .thirty: return 30
        case .sixty: return 60
        }
    }
}

@available(iOS 17.0, *)
struct SpotiumSleepTimerIntent: AppIntent {
    static let title: LocalizedStringResource = "Start Sleep Timer"
    static let description = IntentDescription("Pauses Spotify after the chosen time.")

    @Parameter(title: "Duration")
    var duration: SpotiumSleepDuration

    init() {
        duration = .thirty
    }

    func perform() async throws -> some IntentResult {
        postShortcutCommand("sleep:\(duration.minutes)")
        return .result()
    }
}

@available(iOS 17.0, *)
struct SpotiumAppShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: SpotiumLikeTrackIntent(), phrases: [
            "Like this song in \(.applicationName)",
            "Save this song in \(.applicationName)",
        ], shortTitle: "Like Track", systemImageName: "heart")
        AppShortcut(intent: SpotiumPlayPauseIntent(), phrases: [
            "Play or pause in \(.applicationName)",
        ], shortTitle: "Play or Pause", systemImageName: "playpause")
        AppShortcut(intent: SpotiumNextTrackIntent(), phrases: [
            "Skip this track in \(.applicationName)",
            "Play the next track in \(.applicationName)",
        ], shortTitle: "Skip Track", systemImageName: "forward")
        AppShortcut(intent: SpotiumPreviousTrackIntent(), phrases: [
            "Go back a track in \(.applicationName)",
            "Play the previous track in \(.applicationName)",
        ], shortTitle: "Previous Track", systemImageName: "backward")
        AppShortcut(intent: SpotiumSleepTimerIntent(), phrases: [
            "Start a sleep timer in \(.applicationName)",
            "Sleep timer for \(\.$duration) in \(.applicationName)",
        ], shortTitle: "Sleep Timer", systemImageName: "moon.zzz")
    }
}
