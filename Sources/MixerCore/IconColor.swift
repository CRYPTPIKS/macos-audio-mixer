public struct RGB: Equatable, Sendable {
    public var red: Double
    public var green: Double
    public var blue: Double

    public init(red: Double, green: Double, blue: Double) {
        self.red = red
        self.green = green
        self.blue = blue
    }

    var luminance: Double { 0.2126 * red + 0.7152 * green + 0.0722 * blue }
}

/// Nyari warna khas dari ikon aplikasi.
public enum IconColor {
    private static let bins = 12

    /// `rgba` = piksel 8-bit, alpha premultiplied. nil kalau ikonnya hitam/putih/abu-abu.
    public static func dominant(rgba: [UInt8]) -> RGB? {
        var sums = [(red: Double, green: Double, blue: Double, weight: Double)](
            repeating: (0, 0, 0, 0), count: bins)
        for i in stride(from: 0, to: rgba.count - 3, by: 4) where rgba[i + 3] > 0 {
            let alpha = Double(rgba[i + 3])
            let red = min(Double(rgba[i]) / alpha, 1)
            let green = min(Double(rgba[i + 1]) / alpha, 1)
            let blue = min(Double(rgba[i + 2]) / alpha, 1)
            let high = max(red, green, blue)
            let spread = high - min(red, green, blue)
            guard high > 0, spread / high > 0.2 else { continue }

            // Makin ngejreng, makin dihitung (spread = saturasi × terang).
            let weight = spread * alpha / 255
            let bin = Int(hue(red, green, blue, high: high, spread: spread) * Double(bins)) % bins
            sums[bin].red += red * weight
            sums[bin].green += green * weight
            sums[bin].blue += blue * weight
            sums[bin].weight += weight
        }
        guard let best = sums.max(by: { $0.weight < $1.weight }),
              best.weight > Double(rgba.count / 4) * 0.01
        else { return nil }
        return RGB(red: best.red / best.weight, green: best.green / best.weight, blue: best.blue / best.weight)
    }

    /// Warna gelap (mis. biru tua) dinaikin biar tetap kebaca di latar hitam.
    public static func readableOnDark(_ color: RGB) -> RGB {
        let high = max(color.red, color.green, color.blue)
        guard high > 0 else { return RGB(red: 0.85, green: 0.85, blue: 0.85) }
        let scale = max(1, 0.9 / high)
        var result = RGB(red: color.red * scale, green: color.green * scale, blue: color.blue * scale)
        let target = 0.3
        if result.luminance < target {
            let white = (target - result.luminance) / (1 - result.luminance)
            result = RGB(
                red: result.red + (1 - result.red) * white,
                green: result.green + (1 - result.green) * white,
                blue: result.blue + (1 - result.blue) * white)
        }
        return result
    }

    /// 0..<1
    private static func hue(_ red: Double, _ green: Double, _ blue: Double, high: Double, spread: Double) -> Double {
        let sixth: Double
        if high == red {
            sixth = (green - blue) / spread
        } else if high == green {
            sixth = 2 + (blue - red) / spread
        } else {
            sixth = 4 + (red - green) / spread
        }
        return (sixth < 0 ? sixth + 6 : sixth) / 6
    }
}
