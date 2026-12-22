import AppKit
import MixerCore

/// Jembatan mesin audio ↔ tampilan. Pengaturan Rafa disimpan di sini selama app jalan.
@MainActor
final class MixerModel: ObservableObject {
    @Published private(set) var snapshot = MixerSnapshot()
    @Published private(set) var settings: [String: AppSetting] = [:]
    @Published var pinned = false

    private let engine: AudioEngine?
    private var icons: [String: NSImage] = [:]
    /// Habis fader Master digeser, abaikan sebentar kabar lama dari macOS biar fadernya nggak loncat balik.
    private var masterTouchedAt = Date.distantPast

    init(engine: AudioEngine) {
        self.engine = engine
        engine.onUpdate = { [weak self] in self?.receive($0) }
        engine.start()
    }

    /// Data contoh buat potret tampilan.
    init(demo snapshot: MixerSnapshot, settings: [String: AppSetting]) {
        engine = nil
        self.snapshot = snapshot
        self.settings = settings
    }

    private func receive(_ new: MixerSnapshot) {
        var new = new
        if Date().timeIntervalSince(masterTouchedAt) < 0.5, new.master?.deviceName == snapshot.master?.deviceName {
            new.master = snapshot.master
        }
        snapshot = new
    }

    func setting(for app: AudioApp) -> AppSetting { settings[app.id] ?? AppSetting() }

    func update(_ app: AudioApp, _ change: (inout AppSetting) -> Void) {
        var setting = setting(for: app)
        change(&setting)
        settings[app.id] = setting
        engine?.apply(setting, to: app.id)
    }

    func setMaster(volume: Double) {
        masterTouchedAt = Date()
        snapshot.master?.volume = volume
        engine?.setMaster(volume: volume)
    }

    func toggleMasterMute() {
        guard let master = snapshot.master else { return }
        masterTouchedAt = Date()
        snapshot.master?.muted = !master.muted
        engine?.setMaster(muted: !master.muted)
    }

    /// Belum pernah ditanya → munculin dialog izin; udah ditolak → cuma bisa lewat Pengaturan Sistem.
    func fixPermission() {
        if snapshot.permission == .denied {
            AudioPermission.openSettings()
        } else {
            engine?.requestPermission()
        }
    }

    /// Nama output yang beneran dipakai + tanda kalau pilihan aslinya lagi nggak kecolok.
    func outputLabel(for app: AudioApp) -> String {
        guard let id = setting(for: app).outputID else { return "Ikut sistem" }
        return snapshot.devices.first { $0.id == id }?.name ?? "Output dicabut"
    }

    func icon(for app: AudioApp) -> NSImage {
        if let icon = icons[app.id] { return icon }
        let icon = NSWorkspace.shared.icon(forFile: app.id)
        icons[app.id] = icon
        return icon
    }
}
