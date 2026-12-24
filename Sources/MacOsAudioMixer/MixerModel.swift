import AppKit
import MixerCore
import SwiftUI

/// Jembatan mesin audio ↔ tampilan. Pengaturan Rafa disimpan di sini selama app jalan.
@MainActor
final class MixerModel: ObservableObject {
    @Published private(set) var snapshot = MixerSnapshot()
    @Published private(set) var settings: [String: AppSetting] = [:]
    @Published var pinned = false
    @Published var showsSettings = false
    @Published var theme: Theme {
        didSet { if engine != nil { UserDefaults.standard.set(theme.rawValue, forKey: Self.themeKey) } }
    }

    let updates: UpdateModel

    private static let themeKey = "tampilan"

    private let engine: AudioEngine?
    private var icons: [String: AppIcon] = [:]
    /// Habis fader Master digeser, abaikan sebentar kabar lama dari macOS biar fadernya nggak loncat balik.
    private var masterTouchedAt = Date.distantPast

    init(engine: AudioEngine) {
        self.engine = engine
        updates = UpdateModel()
        theme = Theme(saved: UserDefaults.standard.string(forKey: Self.themeKey))
        engine.onUpdate = { [weak self] in self?.receive($0) }
        engine.start()
        updates.checkQuietly()
    }

    /// Data contoh buat potret tampilan.
    init(demo snapshot: MixerSnapshot, settings: [String: AppSetting], theme: Theme = .standard, update: UpdateModel.State = .upToDate) {
        engine = nil
        updates = UpdateModel(demo: update)
        self.theme = theme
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

    private func update(_ app: AudioApp, _ change: (inout AppSetting) -> Void) {
        var setting = settings[app.id] ?? AppSetting()
        change(&setting)
        settings[app.id] = setting
        engine?.apply(setting, to: app.id)
    }

    private func setMaster(volume: Double) {
        masterTouchedAt = Date()
        snapshot.master?.volume = volume
        engine?.setMaster(volume: volume)
    }

    private func toggleMasterMute() {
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

    // MARK: Data siap pakai buat tampilan

    var masterChannel: Channel? {
        guard let master = snapshot.master else { return nil }
        return Channel(
            id: "master", name: "Master", icon: nil,
            volume: master.volume, muted: master.muted, canMute: master.canMute,
            output: master.deviceName,
            outputs: OutputChoice(
                devices: master.choices, selected: master.deviceID, followsSystem: false,
                select: { [weak self] id in
                    if let id { self?.engine?.setMaster(outputID: id) }
                }),
            setVolume: { [weak self] in self?.setMaster(volume: $0) },
            toggleMute: { [weak self] in self?.toggleMasterMute() })
    }

    var appChannels: [Channel] {
        snapshot.apps.map { app in
            let setting = settings[app.id] ?? AppSetting()
            return Channel(
                id: app.id, name: app.name, icon: icon(for: app.id),
                volume: setting.volume, muted: setting.muted, isPlaying: app.isPlaying,
                error: snapshot.errors[app.id],
                output: outputName(setting.outputID),
                outputs: OutputChoice(
                    devices: snapshot.devices, selected: setting.outputID, followsSystem: true,
                    select: { [weak self] id in self?.update(app) { $0.outputID = id } }),
                setVolume: { [weak self] volume in self?.update(app) { $0.volume = volume } },
                toggleMute: { [weak self] in self?.update(app) { $0.muted.toggle() } })
        }
    }

    private func outputName(_ id: String?) -> String {
        guard let id else { return "Ikut sistem" }
        return snapshot.devices.first { $0.id == id }?.name ?? "Output dicabut"
    }

    func icon(for path: String) -> AppIcon {
        if let icon = icons[path] { return icon }
        let icon = AppIcon(path: path)
        icons[path] = icon
        return icon
    }
}
