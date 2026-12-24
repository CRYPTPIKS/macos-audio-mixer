/// Nentuin aplikasi mana yang tampil: yang lagi bunyi, plus yang baru aja berhenti (biar fader nggak
/// kedip-kedip waktu ganti lagu).
public struct ActiveApps {
    public let grace: Double
    private var lastPlayed: [String: Double] = [:]

    public init(grace: Double = 10) {
        self.grace = grace
    }

    /// `now` = detik dari jam yang nggak pernah mundur.
    public mutating func update(_ apps: [AudioApp], now: Double) -> [AudioApp] {
        for app in apps where app.isPlaying { lastPlayed[app.id] = now }
        let alive = Set(apps.map(\.id))
        lastPlayed = lastPlayed.filter { alive.contains($0.key) && now - $0.value < grace }
        return apps.filter { lastPlayed[$0.id] != nil }
    }
}
