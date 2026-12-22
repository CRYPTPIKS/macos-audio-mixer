public struct OutputDevice: Equatable, Identifiable, Sendable {
    public var id: String  // UID Core Audio, tetap sama walau dicabut-colok
    public var name: String
    public var sampleRate: Double

    public init(id: String, name: String, sampleRate: Double) {
        self.id = id
        self.name = name
        self.sampleRate = sampleRate
    }
}

/// Pilihan Rafa buat satu aplikasi.
public struct AppSetting: Equatable, Sendable {
    public var volume: Double
    public var muted: Bool
    /// nil = ikut output sistem.
    public var outputID: String?

    public init(volume: Double = 1, muted: Bool = false, outputID: String? = nil) {
        self.volume = volume
        self.muted = muted
        self.outputID = outputID
    }

    /// Nggak ada yang diubah → audionya nggak usah kita sentuh sama sekali.
    public var isUntouched: Bool { self == AppSetting() }
    public var gain: Float { Volume.gain(position: volume, muted: muted) }
}

/// Jalur audio yang harus ada buat satu aplikasi. Kalau isinya berubah, jalurnya dibikin ulang;
/// ganti volume doang nggak masuk sini karena bisa langsung.
public struct RouteSpec: Equatable, Sendable {
    public var objectIDs: [UInt32]
    public var outputID: String
    public var sampleRate: Double

    public init(objectIDs: [UInt32], outputID: String, sampleRate: Double) {
        self.objectIDs = objectIDs
        self.outputID = outputID
        self.sampleRate = sampleRate
    }
}

public enum Routing {
    /// Perangkat yang dipilih lagi dicabut → sementara ikut output sistem.
    public static func resolve(outputID: String?, devices: [OutputDevice], defaultID: String?) -> OutputDevice? {
        devices.first { $0.id == outputID } ?? devices.first { $0.id == defaultID }
    }

    /// `running` = aplikasi yang jalurnya udah hidup. Tetap dipertahankan walau balik ke 100%,
    /// biar suaranya nggak putus tiap fader lewat 100%.
    public static func plan(
        apps: [AudioApp],
        settings: [String: AppSetting],
        running: Set<String>,
        devices: [OutputDevice],
        defaultID: String?
    ) -> [String: RouteSpec] {
        var routes: [String: RouteSpec] = [:]
        for app in apps where !app.objectIDs.isEmpty {
            let setting = settings[app.id] ?? AppSetting()
            guard !setting.isUntouched || running.contains(app.id) else { continue }
            guard let device = resolve(outputID: setting.outputID, devices: devices, defaultID: defaultID) else { continue }
            routes[app.id] = RouteSpec(objectIDs: app.objectIDs, outputID: device.id, sampleRate: device.sampleRate)
        }
        return routes
    }
}
