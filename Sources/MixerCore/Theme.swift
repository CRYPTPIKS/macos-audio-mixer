/// Pilihan tampilan mixer. rawValue-nya disimpan di pengaturan, jadi jangan diganti.
public enum Theme: String, CaseIterable, Identifiable, Sendable {
    case warna, kaca, konsol, hifi, led, ringkas

    public static let standard = Theme.warna

    public var id: String { rawValue }

    public var name: String {
        switch self {
        case .warna: "Warna aplikasi"
        case .kaca: "Kaca"
        case .konsol: "Konsol studio"
        case .hifi: "Hi-fi retro"
        case .led: "Lampu LED"
        case .ringkas: "Ringkas"
        }
    }

    /// Belum pernah milih, atau isinya nggak dikenal → balik ke bawaan.
    public init(saved: String?) {
        self = saved.flatMap(Theme.init(rawValue:)) ?? .standard
    }
}
