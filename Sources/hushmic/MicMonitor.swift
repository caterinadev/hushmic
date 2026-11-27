import CoreAudio
import Darwin
import Foundation

/// Un proceso que está grabando del micrófono en este momento.
struct MicUser {
    let pid: pid_t
    let bundleID: String?
    let name: String
    let path: String
    /// Cadena de procesos padre (nombre y ruta), del más cercano al más lejano.
    let ancestors: [(pid: pid_t, name: String, path: String)]

    /// Todos los textos contra los que se comparan los triggers.
    var haystack: [String] {
        var items = [name, path]
        if let bundleID { items.append(bundleID) }
        for a in ancestors { items.append(a.name); items.append(a.path) }
        return items.map { $0.lowercased() }
    }

    func matches(_ triggers: [String]) -> String? {
        let hay = haystack
        for t in triggers {
            let needle = t.lowercased()
            if hay.contains(where: { $0.contains(needle) }) { return t }
        }
        return nil
    }
}

/// Lee de CoreAudio (macOS 14+) qué procesos están usando la entrada de audio.
enum MicMonitor {
    static func currentUsers() -> [MicUser] {
        processObjectIDs().compactMap { objectID -> MicUser? in
            guard isRunningInput(objectID), let pid = pid(of: objectID) else { return nil }
            return MicUser(
                pid: pid,
                bundleID: bundleID(of: objectID),
                name: ProcessInfoReader.name(pid),
                path: ProcessInfoReader.path(pid),
                ancestors: ProcessInfoReader.ancestors(of: pid)
            )
        }
    }

    // MARK: - CoreAudio

    private static func address(_ selector: AudioObjectPropertySelector) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(
            mSelector: selector,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
    }

    private static func processObjectIDs() -> [AudioObjectID] {
        var addr = address(kAudioHardwarePropertyProcessObjectList)
        let system = AudioObjectID(kAudioObjectSystemObject)
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(system, &addr, 0, nil, &size) == noErr, size > 0 else {
            return []
        }
        let count = Int(size) / MemoryLayout<AudioObjectID>.size
        var ids = [AudioObjectID](repeating: 0, count: count)
        guard AudioObjectGetPropertyData(system, &addr, 0, nil, &size, &ids) == noErr else {
            return []
        }
        return Array(ids.prefix(Int(size) / MemoryLayout<AudioObjectID>.size))
    }

    private static func isRunningInput(_ id: AudioObjectID) -> Bool {
        var addr = address(kAudioProcessPropertyIsRunningInput)
        var value: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        guard AudioObjectGetPropertyData(id, &addr, 0, nil, &size, &value) == noErr else { return false }
        return value != 0
    }

    private static func pid(of id: AudioObjectID) -> pid_t? {
        var addr = address(kAudioProcessPropertyPID)
        var value: pid_t = 0
        var size = UInt32(MemoryLayout<pid_t>.size)
        guard AudioObjectGetPropertyData(id, &addr, 0, nil, &size, &value) == noErr else { return nil }
        return value
    }

    private static func bundleID(of id: AudioObjectID) -> String? {
        var addr = address(kAudioProcessPropertyBundleID)
        var value: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        let status = withUnsafeMutablePointer(to: &value) { ptr in
            AudioObjectGetPropertyData(id, &addr, 0, nil, &size, ptr)
        }
        guard status == noErr, let cf = value?.takeRetainedValue() else { return nil }
        let s = cf as String
        return s.isEmpty ? nil : s
    }
}

/// Información de procesos vía libproc.
enum ProcessInfoReader {
    static func name(_ pid: pid_t) -> String {
        var buf = [CChar](repeating: 0, count: 1024)
        let n = proc_name(pid, &buf, UInt32(buf.count))
        return n > 0 ? String(cString: buf) : "?"
    }

    static func path(_ pid: pid_t) -> String {
        var buf = [CChar](repeating: 0, count: 4096)
        let n = proc_pidpath(pid, &buf, UInt32(buf.count))
        return n > 0 ? String(cString: buf) : ""
    }

    static func parent(of pid: pid_t) -> pid_t? {
        var info = proc_bsdinfo()
        let size = Int32(MemoryLayout<proc_bsdinfo>.size)
        let r = proc_pidinfo(pid, PROC_PIDTBSDINFO, 0, &info, size)
        guard r == size else { return nil }
        let ppid = pid_t(info.pbi_ppid)
        return ppid > 1 ? ppid : nil
    }

    static func ancestors(of pid: pid_t, maxDepth: Int = 6) -> [(pid: pid_t, name: String, path: String)] {
        var result: [(pid: pid_t, name: String, path: String)] = []
        var current = pid
        for _ in 0..<maxDepth {
            guard let p = parent(of: current) else { break }
            result.append((p, name(p), path(p)))
            current = p
        }
        return result
    }
}
