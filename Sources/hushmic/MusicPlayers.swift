import AppKit
import Foundation

/// Reproductor controlable por AppleScript.
struct MusicPlayer: Hashable {
    let name: String
    let bundleID: String

    static let spotify = MusicPlayer(name: "Spotify", bundleID: "com.spotify.client")
    static let appleMusic = MusicPlayer(name: "Music", bundleID: "com.apple.Music")
    static let all: [MusicPlayer] = [.spotify, .appleMusic]

    /// Solo hablamos con la app si ya está abierta (AppleScript la abriría si no).
    var isRunning: Bool {
        !NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).isEmpty
    }

    var isPlaying: Bool {
        guard isRunning else { return false }
        return run("player state as string") == "playing"
    }

    func pause() { if isRunning { _ = run("pause") } }
    func play() { if isRunning { _ = run("play") } }

    private func run(_ command: String) -> String? {
        let source = "tell application id \"\(bundleID)\" to \(command)"
        var error: NSDictionary?
        let result = NSAppleScript(source: source)?.executeAndReturnError(&error)
        if let error {
            Log.info("AppleScript (\(name)) error: \(error[NSAppleScript.errorMessage] ?? error)")
            return nil
        }
        return result?.stringValue
    }
}
