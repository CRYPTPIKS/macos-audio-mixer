import AppKit
import MixerCore
import MixerUpdate

/// Keadaan fitur update buat ditampilin di Pengaturan.
@MainActor
final class UpdateModel: ObservableObject {
    enum State: Equatable {
        case idle, checking, upToDate
        case available(Release)
        case installing(AppVersion)
        case failed(String)
    }

    @Published private(set) var state: State

    private let client: UpdateClient?
    private var checkedAt = Date.distantPast

    init() {
        client = UpdateClient()
        state = .idle
    }

    /// Data contoh buat potret tampilan.
    init(demo state: State) {
        client = nil
        self.state = state
    }

    var hasUpdate: Bool {
        if case .available = state { true } else { false }
    }

    /// Cek diam-diam (waktu app dibuka & Pengaturan dibuka), paling sering sejam sekali. Gagal = nggak usah ribut.
    func checkQuietly() {
        guard Date().timeIntervalSince(checkedAt) > 3600, !hasUpdate else { return }
        check(quiet: true)
    }

    func check(quiet: Bool = false) {
        guard let client else { return }
        switch state {
        case .checking, .installing: return
        case .idle, .upToDate, .available, .failed: break
        }
        checkedAt = Date()
        state = .checking
        Task {
            do {
                let release = try await client.latestRelease()
                let current = AppVersion(AppInfo.version)
                state = current.map { release.version > $0 } == true ? .available(release) : .upToDate
            } catch {
                state = quiet ? .idle : .failed(error.localizedDescription)
            }
        }
    }

    /// Kalau berhasil, app ini nutup sendiri lalu versi barunya kebuka.
    func install() {
        guard let client, case .available(let release) = state else { return }
        state = .installing(release.version)
        let app = Bundle.main.bundleURL
        Task {
            do {
                try await client.install(release, over: app, bundleID: Bundle.main.bundleIdentifier ?? "")
                try UpdateInstaller.relaunch(app, after: ProcessInfo.processInfo.processIdentifier)
                NSApp.terminate(nil)
            } catch {
                state = .failed(error.localizedDescription)
            }
        }
    }
}
