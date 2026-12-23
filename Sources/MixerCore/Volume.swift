/// Posisi fader (0...1) ↔ gain yang dikirim ke mesin audio.
public enum Volume {
    public static func clamp(_ position: Double) -> Double {
        position.isNaN ? 0 : min(max(position, 0), 1)
    }

    /// Kuping dengerin kerasnya suara secara logaritmik. Kuadrat bikin 50% kerasa kira-kira setengah
    /// (−12 dB), sementara 100% tetap sama persis dengan suara aslinya.
    public static func gain(position: Double, muted: Bool = false) -> Float {
        guard !muted else { return 0 }
        let position = clamp(position)
        return Float(position * position)
    }

    /// Titik di jalur fader → posisi. `at` dihitung dari ujung 0%, `knob` = panjang knob-nya.
    public static func position(at: Double, length: Double, knob: Double) -> Double {
        guard length > knob else { return 0 }
        return clamp((at - knob / 2) / (length - knob))
    }

    public static func percent(_ position: Double) -> Int {
        Int((clamp(position) * 100).rounded())
    }
}
