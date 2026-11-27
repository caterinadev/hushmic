import Foundation

setvbuf(stdout, nil, _IOLBF, 0)

let version = "0.1.0"

/// Pausa la música cuando una app "trigger" usa el micro y la reanuda al soltarlo.
final class Hush {
    private let config: Config
    private var hushed = false
    private var releasedAt: Date?
    private var pausedByUs: [MediaSource] = []
    private let sources: [MediaSource]

    init(config: Config) {
        self.config = config
        var sources: [MediaSource] = [MusicPlayer.spotify, MusicPlayer.appleMusic]
        if config.chrome { sources.append(ChromeTabs()) }
        self.sources = sources
    }

    func start() {
        Log.info("hushmic \(version) escuchando. Triggers: \(config.triggers.joined(separator: ", "))")
        // Referencia fuerte a propósito: el proceso vive mientras vive el vigilante.
        let timer = Timer(timeInterval: config.pollInterval, repeats: true) { _ in
            self.tick()
        }
        RunLoop.main.add(timer, forMode: .common)
        RunLoop.main.run()
    }

    private func tick() {
        let triggering = MicMonitor.currentUsers().filter { $0.matches(config.triggers) != nil }

        if !triggering.isEmpty {
            releasedAt = nil
            guard !hushed else { return }
            hushed = true
            pausedByUs = sources.filter { $0.pauseIfPlaying() }
            let who = triggering.map { $0.bundleID ?? $0.name }.joined(separator: ", ")
            let what = pausedByUs.isEmpty ? "nada sonando" : "pausado: " + pausedByUs.map { $0.name }.joined(separator: ", ")
            Log.info("Micro activo (\(who)) → \(what)")
            return
        }

        guard hushed else { return }
        let now = Date()
        guard let released = releasedAt else {
            releasedAt = now
            return
        }
        guard now.timeIntervalSince(released) >= config.resumeDelay else { return }

        pausedByUs.forEach { $0.resume() }
        let what = pausedByUs.isEmpty ? "nada que reanudar" : "reanudado: " + pausedByUs.map { $0.name }.joined(separator: ", ")
        Log.info("Micro libre → \(what)")
        pausedByUs = []
        hushed = false
        releasedAt = nil
    }
}

/// Muestra en bucle qué procesos usan el micro, para saber qué poner en "triggers".
func who(config: Config) {
    print("Mostrando procesos que usan el micro (Ctrl+C para salir)…\n")
    var last = ""
    while true {
        let users = MicMonitor.currentUsers()
        var lines: [String] = []
        if users.isEmpty {
            lines.append("(nadie está usando el micro)")
        }
        for u in users {
            let match = u.matches(config.triggers).map { "✅ coincide con \"\($0)\"" } ?? "— no coincide con ningún trigger"
            lines.append("● pid \(u.pid)  \(u.name)  \(u.bundleID ?? "(sin bundle id)")  \(match)")
            lines.append("    ruta: \(u.path)")
            for a in u.ancestors {
                lines.append("    ↳ padre pid \(a.pid)  \(a.name)  \(a.path)")
            }
        }
        let text = lines.joined(separator: "\n")
        if text != last {
            Log.info("\n" + text + "\n")
            last = text
        }
        Thread.sleep(forTimeInterval: 0.5)
    }
}

let args = CommandLine.arguments.dropFirst()
let config = Config.load()

switch args.first {
case nil:
    Hush(config: config).start()
case "--who", "who":
    who(config: config)
case "--version", "-v":
    print(version)
case "--config-path":
    print(Config.url.path)
default:
    print("""
    hushmic \(version) — pausa la música mientras hablas

    Uso:
      hushmic              Ejecuta el vigilante (normalmente lo lanza el LaunchAgent)
      hushmic --who        Muestra qué procesos usan el micro y si coinciden con los triggers
      hushmic --config-path
      hushmic --version
    """)
}
