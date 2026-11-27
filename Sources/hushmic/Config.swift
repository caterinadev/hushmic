import Foundation

/// Configuración opcional en ~/.config/hushmic/config.json
struct Config: Codable {
    /// Textos que se buscan (sin distinguir mayúsculas) en el nombre, ruta o
    /// bundle ID del proceso que usa el micro y de sus procesos padre.
    var triggers: [String] = ["openwhispr", "claude"]
    /// Segundos sin micro antes de reanudar la música.
    var resumeDelay: Double = 2.5
    /// Cada cuántos segundos se comprueba el micro.
    var pollInterval: Double = 0.25
    /// Pausar también vídeos/audios en pestañas de Google Chrome.
    var chrome: Bool = true

    static let url = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent(".config/hushmic/config.json")

    static func load() -> Config {
        guard let data = try? Data(contentsOf: url) else { return Config() }
        do {
            return try JSONDecoder().decode(Config.self, from: data)
        } catch {
            Log.info("No se pudo leer \(url.path): \(error). Uso valores por defecto.")
            return Config()
        }
    }

    // Permite que el JSON omita campos.
    init() {}
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = Config()
        triggers = try c.decodeIfPresent([String].self, forKey: .triggers) ?? d.triggers
        resumeDelay = try c.decodeIfPresent(Double.self, forKey: .resumeDelay) ?? d.resumeDelay
        pollInterval = try c.decodeIfPresent(Double.self, forKey: .pollInterval) ?? d.pollInterval
        chrome = try c.decodeIfPresent(Bool.self, forKey: .chrome) ?? d.chrome
    }
}

enum Log {
    private static let formatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return f
    }()

    static func info(_ message: String) {
        print("[\(formatter.string(from: Date()))] \(message)")
    }
}
