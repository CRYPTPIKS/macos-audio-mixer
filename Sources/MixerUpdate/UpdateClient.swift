import Foundation

/// Ngobrol sama GitHub: cek rilis terbaru & unduh file-nya.
public struct UpdateClient: Sendable {
    private static let latest = URL(string: "https://api.github.com/repos/CRYPTPIKS/macos-audio-mixer/releases/latest")!

    private let session: URLSession

    public init(session: URLSession = URLSession(configuration: .ephemeral)) {
        self.session = session
    }

    public func latestRelease() async throws -> Release {
        let (data, response) = try await reachable { try await session.data(for: request(Self.latest, accept: "application/vnd.github+json")) }
        try check(response)
        return try Release(json: data)
    }

    /// Unduh, periksa, lalu ganti app di `app`. Yang lama nggak disentuh sebelum yang baru lolos semua cek.
    public func install(_ release: Release, over app: URL, bundleID: String) async throws {
        guard UpdateInstaller.canReplace(app) else { throw UpdateError.notReplaceable }
        let (file, response) = try await reachable {
            try await session.download(for: request(release.asset, accept: "application/octet-stream"))
        }
        defer { try? FileManager.default.removeItem(at: file) }
        try check(response)
        try UpdateInstaller.install(zip: file, release: release, over: app, bundleID: bundleID)
    }

    private func request(_ url: URL, accept: String) -> URLRequest {
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 30)
        request.setValue(accept, forHTTPHeaderField: "Accept")
        return request
    }

    private func reachable<T>(_ work: () async throws -> T) async throws -> T {
        do {
            return try await work()
        } catch is URLError {
            throw UpdateError.offline
        }
    }

    private func check(_ response: URLResponse) throws {
        switch (response as? HTTPURLResponse)?.statusCode ?? 0 {
        case 200: return
        case 404: throw UpdateError.noRelease
        case 403, 429: throw UpdateError.rateLimited
        case let code: throw UpdateError.server(code)
        }
    }
}
