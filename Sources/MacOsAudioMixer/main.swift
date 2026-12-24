import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var panel: MixerPanel?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let panel = MixerPanel(model: MixerModel(engine: AudioEngine()))
        self.panel = panel
        // Langsung dibuka biar ketahuan app-nya jalan (nggak ada ikon di Dock).
        DispatchQueue.main.async { panel.show() }
    }
}

MainActor.assumeIsolated {
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)
    if let index = CommandLine.arguments.firstIndex(of: "--potret"), index + 1 < CommandLine.arguments.count {
        Potret.save(to: URL(fileURLWithPath: CommandLine.arguments[index + 1]))
    } else {
        let delegate = AppDelegate()
        app.delegate = delegate
        withExtendedLifetime(delegate) { app.run() }
    }
}
