import AppKit
import Darwin

/// Izin "Rekaman Audio Sistem". Apple belum nyediain API publik buat ngecek/minta izin ini, jadi pakai
/// fungsi TCC sistem. Ini penting: tanpa izin, tap cuma ngasih hening, jadi app yang diatur bakal bisu.
enum AudioPermission {
    enum Status: Equatable {
        case granted, denied, notAsked
        /// Fungsi ceknya nggak ada di macOS ini; dicoba aja langsung.
        case unknown
    }

    private typealias Preflight = @convention(c) (CFString, CFDictionary?) -> Int
    private typealias Request = @convention(c) (CFString, CFDictionary?, @escaping @convention(block) (Bool) -> Void) -> Void

    private static let service = "kTCCServiceAudioCapture" as CFString
    private static let handle = dlopen("/System/Library/PrivateFrameworks/TCC.framework/Versions/A/TCC", RTLD_NOW)

    static func status() -> Status {
        guard let handle, let symbol = dlsym(handle, "TCCAccessPreflight") else { return .unknown }
        switch unsafeBitCast(symbol, to: Preflight.self)(service, nil) {
        case 0: return .granted
        case 1: return .denied
        default: return .notAsked
        }
    }

    static func request(_ done: @escaping () -> Void) {
        guard let handle, let symbol = dlsym(handle, "TCCAccessRequest") else { return done() }
        unsafeBitCast(symbol, to: Request.self)(service, nil) { _ in done() }
    }

    static func openSettings() {
        let link = "x-apple.systempreferences:com.apple.preference.security?Privacy_AudioCapture"
        if let url = URL(string: link) { NSWorkspace.shared.open(url) }
    }
}
