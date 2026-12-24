import AppKit
import MixerCore
import MixerUpdate
import SwiftUI

/// `MacOsAudioMixer --potret <folder>`: simpan gambar tampilan pakai data contoh (dipakai CI).
@MainActor
enum Potret {
    static func save(to folder: URL) {
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let settings = mixer(.standard)
        settings.showsSettings = true
        let update = mixer(.standard, update: .available(newRelease))
        update.showsSettings = true
        var shots = [("pengaturan", settings), ("update", update), ("ada-update", mixer(.standard, update: .available(newRelease))), ("butuh-izin", permission()), ("kosong", empty())]
        shots += Theme.allCases.map { ("tema-\($0.rawValue)", mixer($0)) }
        for (name, model) in shots {
            // Tema yang warnanya tetap cukup dipotret sekali.
            let fixed = !model.showsSettings && model.theme.colorScheme != nil
            for (suffix, appearance) in fixed ? [("", NSAppearance.Name.aqua)] : [("-terang", .aqua), ("-gelap", .darkAqua)] {
                render(model, appearance: appearance, to: folder.appendingPathComponent("\(name)\(suffix).png"))
            }
        }
        checkWindow(saveTo: folder.appendingPathComponent("jendela.png"))
    }

    /// Ganti-ganti tampilan di jendela aslinya. Kalau ukuran jendela nggak pas sama isinya (ada ruang kosong
    /// atau kepotong), keluar dengan error biar CI-nya merah.
    private static func checkWindow(saveTo file: URL) {
        let model = mixer(.standard)
        let mixerPanel = MixerPanel(model: model)
        let panel = mixerPanel.panel
        panel.layoutIfNeeded()
        panel.orderFrontRegardless()
        var failed = false

        func check(_ name: String) {
            let content = NSHostingView(rootView: MixerView(model: model)).fittingSize
            var window = NSSize.zero
            var fits = false
            // Mesin CI kadang lambat ngubah ukuran jendela, jadi ditunggu maksimal 3 detik.
            let deadline = Date().addingTimeInterval(3)
            repeat {
                RunLoop.main.run(until: Date().addingTimeInterval(0.4))
                window = panel.frame.size
                fits = abs(window.width - content.width) <= 1 && abs(window.height - content.height) <= 1
            } while !fits && Date() < deadline
            print("\(fits ? "pas" : "NGGAK PAS") \(name): jendela \(window), isi \(content)")
            failed = failed || !fits
        }

        check("mixer")
        if let frame = panel.contentView?.superview { save(frame, to: file) }
        for theme in Theme.allCases {
            model.theme = theme
            check("tema \(theme.rawValue)")
        }
        model.showsSettings = true
        check("pengaturan")
        panel.orderOut(nil)
        if failed { exit(1) }
    }

    /// Dua kali resolusi biar tajam di layar Retina.
    private static func save(_ view: NSView, to file: URL) {
        let size = view.bounds.size
        guard let bitmap = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: Int(size.width * 2), pixelsHigh: Int(size.height * 2),
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)
        else { return }
        bitmap.size = size
        view.cacheDisplay(in: view.bounds, to: bitmap)
        try? bitmap.representation(using: .png, properties: [:])?.write(to: file)
    }

    private static func render(_ model: MixerModel, appearance: NSAppearance.Name, to file: URL) {
        let view = NSHostingView(rootView: MixerView(model: model).background(Color(nsColor: .windowBackgroundColor)))
        let window = NSWindow(contentRect: .zero, styleMask: .borderless, backing: .buffered, defer: false)
        window.appearance = NSAppearance(named: appearance)
        window.contentView = view
        window.setContentSize(view.fittingSize)
        window.orderFrontRegardless()
        RunLoop.main.run(until: Date().addingTimeInterval(0.5))
        save(view, to: file)
        window.orderOut(nil)
    }

    private static func app(_ path: String, _ name: String, playing: Bool = true) -> AudioApp {
        AudioApp(id: path, name: name, objectIDs: [1], isPlaying: playing)
    }

    private static let devices = [
        OutputDevice(id: "speaker", name: "Speaker MacBook", sampleRate: 48_000),
        OutputDevice(id: "headset", name: "Headset", sampleRate: 48_000),
    ]
    private static let master = MasterState(
        deviceID: "speaker", deviceName: "Speaker MacBook", choices: devices, volume: 0.7, muted: false, canMute: true)

    private static let newRelease = Release(
        version: AppVersion("9.9.9")!, notes: "- Contoh catatan rilis baris pertama\n- Baris kedua",
        asset: URL(string: "https://api.github.com")!, sha256: "")

    private static func mixer(_ theme: Theme, update: UpdateModel.State = .upToDate) -> MixerModel {
        let apps = [
            app("/System/Applications/Music.app", "Music"),
            app("/System/Volumes/Preboot/Cryptexes/App/System/Applications/Safari.app", "Safari"),
            app("/System/Applications/Podcasts.app", "Podcasts"),
            app("/System/Applications/TV.app", "TV", playing: false),
        ]
        return MixerModel(
            demo: MixerSnapshot(apps: apps, devices: devices, master: master, permission: .granted),
            settings: [
                apps[0].id: AppSetting(volume: 0.45, outputID: "headset"),
                apps[2].id: AppSetting(volume: 0.72),
                apps[3].id: AppSetting(volume: 0.8, muted: true, outputID: "headset"),
            ],
            theme: theme, update: update)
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
