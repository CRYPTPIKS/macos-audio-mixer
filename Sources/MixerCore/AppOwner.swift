/// Proses yang lagi kebuka di Core Audio.
public struct AudioProcess: Equatable, Sendable {
    public var objectID: UInt32
    public var pid: Int32
    public var path: String
    /// Proses yang "bertanggung jawab" menurut macOS, mis. Safari buat com.apple.WebKit.GPU.
    public var responsiblePath: String?
    public var isPlaying: Bool

    public init(objectID: UInt32, pid: Int32, path: String, responsiblePath: String? = nil, isPlaying: Bool) {
        self.objectID = objectID
        self.pid = pid
        self.path = path
        self.responsiblePath = responsiblePath
        self.isPlaying = isPlaying
    }
}

/// Satu aplikasi di mixer; bisa terdiri dari beberapa proses (Chrome + helper-nya).
public struct AudioApp: Equatable, Identifiable, Sendable {
    /// Path .app-nya (atau path executable buat proses tanpa .app).
    public var id: String
    public var name: String
    public var objectIDs: [UInt32]
    public var isPlaying: Bool

    public init(id: String, name: String, objectIDs: [UInt32], isPlaying: Bool) {
        self.id = id
        self.name = name
        self.objectIDs = objectIDs
        self.isPlaying = isPlaying
    }
}

public enum AppOwner {
    /// ".app" paling luar: ".../Google Chrome.app/.../Google Chrome Helper.app/..." → Google Chrome.app
    public static func outermostApp(in path: String) -> String? {
        var parts: [Substring] = []
        for part in path.split(separator: "/", omittingEmptySubsequences: false) {
            parts.append(part)
            if part.count > 4, part.lowercased().hasSuffix(".app") { return parts.joined(separator: "/") }
        }
        return nil
    }

    static func id(of process: AudioProcess) -> String {
        outermostApp(in: process.path)
            ?? process.responsiblePath.flatMap(outermostApp)
            ?? process.path
    }

    static func name(id: String) -> String {
        let last = id.split(separator: "/").last.map(String.init) ?? id
        if last == "systemsoundserverd" { return "Suara sistem" }
        return last.lowercased().hasSuffix(".app") ? String(last.dropLast(4)) : last
    }

    /// Gabungin proses jadi aplikasi, urut nama. Urutannya stabil biar fader nggak loncat-loncat.
    public static func group(_ processes: [AudioProcess]) -> [AudioApp] {
        var apps: [String: AudioApp] = [:]
        for process in processes where !process.path.isEmpty {
            let id = id(of: process)
            var app = apps[id] ?? AudioApp(id: id, name: name(id: id), objectIDs: [], isPlaying: false)
            app.objectIDs.append(process.objectID)
            app.isPlaying = app.isPlaying || process.isPlaying
            apps[id] = app
        }
        return apps.values
            .map { app in
                var app = app
                app.objectIDs.sort()
                return app
            }
            .sorted { ($0.name.lowercased(), $0.id) < ($1.name.lowercased(), $1.id) }
    }
}
