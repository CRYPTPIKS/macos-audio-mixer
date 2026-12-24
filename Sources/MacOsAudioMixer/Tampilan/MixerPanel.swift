import AppKit
import SwiftUI

/// Ikon menu bar + jendela mixer yang nongol di bawahnya.
@MainActor
final class MixerPanel: NSObject, NSWindowDelegate {
    private let model: MixerModel
    let panel: NSPanel
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private var clickMonitor: Any?

    init(model: MixerModel) {
        self.model = model
        panel = NSPanel(
            contentRect: .zero, styleMask: [.titled, .fullSizeContentView, .nonactivatingPanel],
            backing: .buffered, defer: true)
        super.init()

        panel.titleVisibility = .hidden
        panel.titlebarAppearsTransparent = true
        panel.isReleasedWhenClosed = false
        panel.hidesOnDeactivate = false
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        let content = NSHostingController(rootView: MixerView(model: model))
        // Isi sampai ke atas; tanpa ini jendelanya kelebihan setinggi title bar.
        content.safeAreaRegions = []
        content.sizingOptions = .preferredContentSize
        panel.contentViewController = content
        panel.delegate = self

        let button = statusItem.button
        button?.image = NSImage(systemSymbolName: "slider.vertical.3", accessibilityDescription: "MacOs Audio Mixer")
        button?.target = self
        button?.action = #selector(toggle)

        // Klik di luar jendela = tutup, kecuali lagi disematkan.
        clickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            MainActor.assumeIsolated { self?.closeUnlessPinned() }
        }
    }

    @objc private func toggle() {
        if panel.isVisible { panel.orderOut(nil) } else { show() }
    }

    func show() {
        panel.layoutIfNeeded()
        placeUnderIcon()
        panel.makeKeyAndOrderFront(nil)
    }

    /// Jendela melebar waktu ada fader baru; geser lagi biar nggak kelewat tepi layar.
    func windowDidResize(_ notification: Notification) {
        guard panel.isVisible else { return }
        if !model.pinned {
            placeUnderIcon()
        } else if let screen = panel.screen?.visibleFrame, panel.frame.maxX > screen.maxX {
            panel.setFrameOrigin(NSPoint(x: screen.maxX - panel.frame.width - 8, y: panel.frame.minY))
        }
    }

    private func placeUnderIcon() {
        if let button = statusItem.button, let window = button.window {
            let icon = window.convertToScreen(button.convert(button.bounds, to: nil))
            var x = icon.midX - panel.frame.width / 2
            if let screen = window.screen?.visibleFrame {
                x = min(max(x, screen.minX + 8), screen.maxX - panel.frame.width - 8)
            }
            panel.setFrameTopLeftPoint(NSPoint(x: x, y: icon.minY - 6))
        }
    }

    private func closeUnlessPinned() {
        if !model.pinned { panel.orderOut(nil) }
    }
}
