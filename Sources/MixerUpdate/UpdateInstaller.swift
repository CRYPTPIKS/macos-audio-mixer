import CryptoKit
import Foundation
import MixerCore

public enum UpdateInstaller {
    /// false kalau app-nya dijalanin langsung dari Downloads (macOS muter salinan baca-saja) atau foldernya
    /// nggak bisa ditulis.
    public static func canReplace(_ app: URL) -> Bool {
        app.pathExtension == "app"
            && !app.path.contains("/AppTranslocation/")
            && FileManager.default.isWritableFile(atPath: app.deletingLastPathComponent().path)
    }

    /// Periksa isi zip, lalu tuker app lama dengan yang baru sekaligus (nggak pernah setengah jadi).
    public static func install(zip: URL, release: Release, over app: URL, bundleID: String) throws {
        guard try sha256(of: zip) == release.sha256 else { throw UpdateError.corrupted }

        let files = FileManager.default
        // Di disk yang sama dengan app-nya, biar nukernya tinggal ganti nama.
        let folder = try files.url(for: .itemReplacementDirectory, in: .userDomainMask, appropriateFor: app, create: true)
        defer { try? files.removeItem(at: folder) }

        guard run("/usr/bin/ditto", ["-x", "-k", zip.path, folder.path]) else { throw UpdateError.corrupted }
        let apps = try files.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "app" }
        guard let new = apps.first, apps.count == 1,
              let info = NSDictionary(contentsOf: new.appendingPathComponent("Contents/Info.plist")),
              info["CFBundleIdentifier"] as? String == bundleID,
              let version = info["CFBundleShortVersionString"] as? String, AppVersion(version) == release.version
        else { throw UpdateError.wrongApp }
        guard run("/usr/bin/codesign", ["--verify", "--strict", new.path]) else { throw UpdateError.corrupted }

        do {
            // Metadata lama jangan ikut: tanda "hasil unduhan browser" bikin Gatekeeper nahan versi barunya.
            _ = try files.replaceItemAt(app, withItemAt: new, options: .usingNewMetadataOnly)
        } catch {
            throw UpdateError.installFailed
        }
    }

    /// Buka lagi app-nya setelah proses `pid` (kita sendiri) bener-bener keluar.
    public static func relaunch(_ app: URL, after pid: Int32) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/sh")
        process.arguments = [
            "-c", #"while /bin/kill -0 "$1" 2>/dev/null; do /bin/sleep 0.2; done; exec /usr/bin/open "$2""#,
            "sh", String(pid), app.path,
        ]
        try process.run()
    }

    static func sha256(of file: URL) throws -> String {
        let handle = try FileHandle(forReadingFrom: file)
        defer { try? handle.close() }
        var hash = SHA256()
        while let chunk = try handle.read(upToCount: 1 << 20), !chunk.isEmpty { hash.update(data: chunk) }
        return hash.finalize().map { String(format: "%02x", $0) }.joined()
    }

    private static func run(_ tool: String, _ arguments: [String]) -> Bool {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: tool)
        process.arguments = arguments
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        do { try process.run() } catch { return false }
        process.waitUntilExit()
        return process.terminationStatus == 0
    }
}
