import AppKit
import Foundation

/// Algo que suena y que hushmic sabe pausar y reanudar.
protocol MediaSource: AnyObject {
    var name: String { get }
    /// Pausa si está sonando. Devuelve true si ha pausado algo.
    func pauseIfPlaying() -> Bool
    /// Reanuda lo que pausó `pauseIfPlaying()`.
    func resume()
}

enum AppleScriptRunner {
    static func isRunning(_ bundleID: String) -> Bool {
        !NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).isEmpty
    }

    /// Ejecuta AppleScript. Devuelve el resultado como texto o nil si falla.
    static func run(_ source: String, label: String) -> String? {
        var error: NSDictionary?
        let result = NSAppleScript(source: source)?.executeAndReturnError(&error)
        if let error {
            Log.info("AppleScript (\(label)) error: \(error[NSAppleScript.errorMessage] ?? error)")
            return nil
        }
        return result?.stringValue
    }
}

/// Spotify / Apple Music, controlados por AppleScript.
final class MusicPlayer: MediaSource {
    let name: String
    let bundleID: String

    init(name: String, bundleID: String) {
        self.name = name
        self.bundleID = bundleID
    }

    static let spotify = MusicPlayer(name: "Spotify", bundleID: "com.spotify.client")
    static let appleMusic = MusicPlayer(name: "Music", bundleID: "com.apple.Music")

    func pauseIfPlaying() -> Bool {
        // Solo hablamos con la app si ya está abierta (AppleScript la abriría si no).
        guard AppleScriptRunner.isRunning(bundleID),
              tell("player state as string") == "playing" else { return false }
        _ = tell("pause")
        return true
    }

    func resume() {
        guard AppleScriptRunner.isRunning(bundleID) else { return }
        _ = tell("play")
    }

    private func tell(_ command: String) -> String? {
        AppleScriptRunner.run("tell application id \"\(bundleID)\" to \(command)", label: name)
    }
}

/// Vídeos y audios en las pestañas de Google Chrome (YouTube, YouTube Music, SoundCloud…).
///
/// Requiere activar en Chrome: Ver → Opciones para desarrolladores →
/// Permitir JavaScript desde eventos de Apple.
final class ChromeTabs: MediaSource {
    let name = "Chrome"
    let bundleID = "com.google.Chrome"
    private var warnedJSDisabled = false

    /// Pausa los <video>/<audio> que suenan y los marca con data-hushmic.
    private static let pauseJS = """
    (function(){var n=0;document.querySelectorAll('video,audio').forEach(function(m){if(!m.paused&&!m.ended&&m.currentTime>0){m.pause();m.dataset.hushmic='1';n++;}});return String(n);})()
    """

    /// Reanuda solo los elementos que marcó hushmic.
    private static let resumeJS = """
    (function(){var n=0;document.querySelectorAll('[data-hushmic]').forEach(function(m){delete m.dataset.hushmic;var p=m.play();if(p&&p.catch){p.catch(function(){});}n++;});return String(n);})()
    """

    func pauseIfPlaying() -> Bool {
        guard AppleScriptRunner.isRunning(bundleID) else { return false }
        return runInAllTabs(Self.pauseJS) > 0
    }

    func resume() {
        guard AppleScriptRunner.isRunning(bundleID) else { return }
        _ = runInAllTabs(Self.resumeJS)
    }

    /// Ejecuta el JS en todas las pestañas y suma los elementos afectados.
    private func runInAllTabs(_ js: String) -> Int {
        let script = """
        tell application id "\(bundleID)"
            set total to 0
            set lastErr to ""
            repeat with w in windows
                repeat with t in tabs of w
                    try
                        set r to execute t javascript "\(js)"
                        if r is not missing value then set total to total + (r as integer)
                    on error errMsg
                        set lastErr to errMsg
                    end try
                end repeat
            end repeat
            return (total as string) & "|" & lastErr
        end tell
        """
        guard let output = AppleScriptRunner.run(script, label: name) else { return 0 }
        let parts = output.split(separator: "|", maxSplits: 1, omittingEmptySubsequences: false)
        let total = Int(parts.first ?? "") ?? 0
        let err = parts.count > 1 ? String(parts[1]) : ""
        if total == 0, err.localizedCaseInsensitiveContains("javascript"), !warnedJSDisabled {
            warnedJSDisabled = true
            Log.info("""
            Chrome no deja ejecutar JavaScript desde AppleScript. Actívalo en Chrome: \
            Ver → Opciones para desarrolladores → Permitir JavaScript desde eventos de Apple. \
            (Detalle: \(err))
            """)
        }
        return total
    }
}
