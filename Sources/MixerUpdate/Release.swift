import Foundation
import MixerCore

/// Rilis terbaru di GitHub, dibikin otomatis oleh CI tiap versi baru masuk main.
public struct Release: Equatable, Sendable {
    public static let assetName = "MacOs-Audio-Mixer.zip"

    public let version: AppVersion
    public let notes: String
    /// Alamat API asetnya.
    public let asset: URL
    /// Hex huruf kecil, dihitung GitHub waktu file-nya diunggah.
    public let sha256: String

    public init(version: AppVersion, notes: String, asset: URL, sha256: String) {
        self.version = version
        self.notes = notes
        self.asset = asset
        self.sha256 = sha256
    }

    /// Urai jawaban `GET /repos/{owner}/{repo}/releases/latest`.
    public init(json: Data) throws {
        struct Response: Decodable {
            struct Asset: Decodable {
                let name: String
                let url: URL
                let digest: String?
            }
            let tag_name: String
            let body: String?
            let assets: [Asset]
        }
        guard let response = try? JSONDecoder().decode(Response.self, from: json),
              let version = AppVersion(response.tag_name),
              let asset = response.assets.first(where: { $0.name == Self.assetName }),
              asset.url.scheme == "https", asset.url.host == "api.github.com",
              let digest = asset.digest?.lowercased(), digest.hasPrefix("sha256:")
        else { throw UpdateError.badRelease }
        self.init(
            version: version,
            notes: (response.body ?? "").replacingOccurrences(of: "\r", with: "")
                .trimmingCharacters(in: .whitespacesAndNewlines),
            asset: asset.url,
            sha256: String(digest.dropFirst("sha256:".count)))
    }
}

public enum UpdateError: LocalizedError, Equatable {
    case offline, noRelease, rateLimited, server(Int), badRelease, corrupted, wrongApp, notReplaceable, installFailed

    public var errorDescription: String? {
        switch self {
        case .offline: "Nggak bisa nyambung ke GitHub. Cek internetnya."
        case .noRelease: "Rilisnya belum ada atau belum bisa dibuka di GitHub."
        case .rateLimited: "Kebanyakan ngecek. Coba lagi sejam lagi."
        case .server(let code): "GitHub lagi bermasalah (kode \(code)). Coba lagi nanti."
        case .badRelease: "Isi rilis di GitHub nggak lengkap."
        case .corrupted: "File update-nya rusak atau beda dari yang di GitHub, jadi nggak dipasang."
        case .wrongApp: "Isi update-nya bukan versi app yang bener, jadi nggak dipasang."
        case .notReplaceable: "Pindahin app-nya ke folder Applications dulu, buka dari sana, baru update."
        case .installFailed: "Gagal ngeganti app-nya. Versi lama masih aman dipakai."
        }
    }
}
