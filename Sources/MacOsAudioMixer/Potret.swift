import AppKit
import MixerCore
import SwiftUI

/// `MacOsAudioMixer --potret <folder>`: simpan gambar tampilan pakai data contoh (dipakai CI).
@MainActor
enum Potret {
    static func save(to folder: URL) {
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        for (name, model) in [("mixer", mixer()), ("butuh-izin", permission()), ("kosong", empty())] {
            for (suffix, appearance) in [("terang", NSAppearance.Name.aqua), ("gelap", .darkAqua)] {
                render(model, appearance: appearance, to: folder.appendingPathComponent("\(name)-\(suffix).png"))
            }
        }
    }

    private static func render(_ model: MixerModel, appearance: NSAppearance.Name, to file: URL) {
        let view = NSHostingView(rootView: MixerView(model: model).background(Color(nsColor: .windowBackgroundColor)))
        let window = NSWindow(contentRect: .zero, styleMask: .borderless, backing: .buffered, defer: false)
        window.appearance = NSAppearance(named: appearance)
        window.contentView = view
        window.setContentSize(view.fittingSize)
        window.orderFrontRegardless()
        RunLoop.main.run(until: Date().addingTimeInterval(0.5))
        guard let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return }
        view.cacheDisplay(in: view.bounds, to: bitmap)
        try? bitmap.representation(using: .png, properties: [:])?.write(to: file)
        window.orderOut(nil)
    }

    private static func app(_ path: String, _ name: String, playing: Bool = true) -> AudioApp {
        AudioApp(id: path, name: name, objectIDs: [1], isPlaying: playing)
    }

    private static let devices = [
        OutputDevice(id: "speaker", name: "Speaker MacBook", sampleRate: 48_000),
        OutputDevice(id: "headset", name: "Headset", sampleRate: 48_000),
    ]
    private static let master = MasterState(deviceName: "Speaker MacBook", volume: 0.7, muted: false, canMute: true)

    private static func mixer() -> MixerModel {
        let apps = [
            app("/System/Applications/Music.app", "Music"),
            app("/System/Volumes/Preboot/Cryptexes/App/System/Applications/Safari.app", "Safari"),
            app("/System/Applications/TV.app", "TV", playing: false),
        ]
        return MixerModel(
            demo: MixerSnapshot(apps: apps, devices: devices, master: master, permission: .granted),
            settings: [
                apps[0].id: AppSetting(volume: 0.45, outputID: "headset"),
                apps[2].id: AppSetting(volume: 0.8, muted: true),
            ])
    }

    private static func permission() -> MixerModel {
        MixerModel(
            demo: MixerSnapshot(
                apps: [app("/System/Applications/Music.app", "Music")], devices: devices, master: master,
                permission: .notAsked),
            settings: [:])
    }

    private static func empty() -> MixerModel {
        MixerModel(demo: MixerSnapshot(devices: devices, master: master, permission: .granted), settings: [:])
    }
}
