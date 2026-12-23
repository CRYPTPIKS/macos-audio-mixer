import AppKit
import MixerCore
import SwiftUI

/// Semua yang perlu diketahui satu kolom mixer. Tiap tema cuma ngegambar ini, tanpa logika sendiri.
struct Channel: Identifiable {
    let id: String
    let name: String
    /// nil = Master.
    let icon: AppIcon?
    /// nil = nggak bisa diatur dari Mac (mis. beberapa monitor HDMI).
    let volume: Double?
    let muted: Bool
    var canMute = true
    var isPlaying = true
    var error: String?
    let output: String
    /// nil = output-nya nggak bisa dipilih (contoh di kartu tema).
    var outputs: OutputChoice?
    var setVolume: (Double) -> Void = { _ in }
    var toggleMute: () -> Void = {}

    var isMaster: Bool { icon == nil }
    /// Buat digambar: Master tanpa kontrol volume dianggap 100%.
    var level: Double { volume ?? 1 }
    /// Jarak dari titik 0% di jalur sepanjang `travel`.
    func offset(in travel: CGFloat) -> CGFloat { travel * CGFloat(level) }
    var percent: String { volume.map { String(Volume.percent($0)) } ?? "–" }
}

struct OutputChoice {
    let devices: [OutputDevice]
    let selected: String?
    /// Ada pilihan "Ikut sistem"? (Master nggak, karena dia sendiri output sistemnya.)
    let followsSystem: Bool
    let select: (String?) -> Void
}

/// Ikon aplikasi + warna khasnya.
struct AppIcon {
    let image: NSImage
    let tint: Color

    init(path: String) {
        image = NSWorkspace.shared.icon(forFile: path)
        tint = Self.tint(of: image)
    }

    private static func tint(of image: NSImage) -> Color {
        let side = 32
        var pixels = [UInt8](repeating: 0, count: side * side * 4)
        pixels.withUnsafeMutableBytes { buffer in
            guard let space = CGColorSpace(name: CGColorSpace.sRGB),
                  let context = CGContext(
                    data: buffer.baseAddress, width: side, height: side, bitsPerComponent: 8,
                    bytesPerRow: side * 4, space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
            else { return }
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
            image.draw(in: NSRect(x: 0, y: 0, width: side, height: side))
            NSGraphicsContext.restoreGraphicsState()
        }
        guard let color = IconColor.dominant(rgba: pixels).map(IconColor.readableOnDark) else {
            return Color(white: 0.85)
        }
        return Color(.sRGB, red: color.red, green: color.green, blue: color.blue)
    }
}
