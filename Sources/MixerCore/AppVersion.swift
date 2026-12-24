/// Nomor versi "0.1.10" yang dibandingin per angka (0.1.10 lebih baru dari 0.1.9).
public struct AppVersion: Comparable, CustomStringConvertible, Sendable {
    private let parts: [Int]

    /// Nerima "0.1.2" atau "v0.1.2".
    public init?(_ text: String) {
        let numbers = text.drop { $0 == "v" }.split(separator: ".", omittingEmptySubsequences: false)
        let parts = numbers.compactMap { part in part.allSatisfy(\.isNumber) ? Int(part) : nil }
        guard !parts.isEmpty, parts.count == numbers.count else { return nil }
        self.parts = parts
    }

    public var description: String { parts.map(String.init).joined(separator: ".") }

    private func part(_ index: Int) -> Int { index < parts.count ? parts[index] : 0 }

    public static func == (a: AppVersion, b: AppVersion) -> Bool { !(a < b) && !(b < a) }

    public static func < (a: AppVersion, b: AppVersion) -> Bool {
        for index in 0..<max(a.parts.count, b.parts.count) where a.part(index) != b.part(index) {
            return a.part(index) < b.part(index)
        }
        return false
    }
}
