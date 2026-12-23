import MixerCore
import XCTest

@testable import MixerUpdate

final class MixerUpdateTests: XCTestCase {
    private let bundleID = "site.cryptpiks.macos-audio-mixer"
    private var folder: URL!

    override func setUpWithError() throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try FileManager.default.removeItem(at: folder)
    }

    // MARK: Jawaban GitHub

    private func json(tag: String = "v0.2.0", asset: String = "MacOs-Audio-Mixer.zip",
                      url: String = "https://api.github.com/repos/x/y/releases/assets/1",
                      digest: String = "\"sha256:ABCD\"") -> Data {
        Data("""
        {"tag_name": "\(tag)", "body": "- Baru\\r\\n- Lagi\\n", "assets": [
          {"name": "lain.txt", "url": "https://api.github.com/x", "digest": null},
          {"name": "\(asset)", "url": "\(url)", "digest": \(digest)}]}
        """.utf8)
    }

    func testUraiRilis() throws {
        let release = try Release(json: json())
        XCTAssertEqual(release.version, AppVersion("0.2.0"))
        XCTAssertEqual(release.notes, "- Baru\n- Lagi")
        XCTAssertEqual(release.sha256, "abcd")
    }

    func testRilisNggakLengkapDitolak() {
        for bad in [json(tag: "terbaru"), json(asset: "beda.zip"), json(url: "http://api.github.com/a"),
                    json(url: "https://contoh.com/a"), json(digest: "null"), Data("{}".utf8)] {
            XCTAssertThrowsError(try Release(json: bad)) { XCTAssertEqual($0 as? UpdateError, .badRelease) }
        }
    }

    // MARK: Masang (pakai app bohongan yang ditandatangani beneran)

    private func shell(_ tool: String, _ arguments: String...) throws {
        let process = try Process.run(URL(fileURLWithPath: tool), arguments: arguments)
        process.waitUntilExit()
        XCTAssertEqual(process.terminationStatus, 0, tool)
    }

    private func makeApp(in parent: String, version: String, id: String? = nil) throws -> URL {
        let app = folder.appendingPathComponent("\(parent)/MacOs Audio Mixer.app")
        let binaries = app.appendingPathComponent("Contents/MacOS")
        try FileManager.default.createDirectory(at: binaries, withIntermediateDirectories: true)
        try FileManager.default.copyItem(atPath: "/usr/bin/true", toPath: binaries.appendingPathComponent("App").path)
        let info: NSDictionary = [
            "CFBundleIdentifier": id ?? bundleID, "CFBundleShortVersionString": version, "CFBundleExecutable": "App",
            "CFBundlePackageType": "APPL",
        ]
        try info.write(to: app.appendingPathComponent("Contents/Info.plist"))
        try shell("/usr/bin/codesign", "--force", "--sign", "-", app.path)
        return app
    }

    private func zip(_ app: URL) throws -> URL {
        let file = folder.appendingPathComponent("\(UUID().uuidString).zip")
        try shell("/usr/bin/ditto", "-c", "-k", "--keepParent", app.path, file.path)
        return file
    }

    private func release(_ version: String, for zip: URL) throws -> Release {
        Release(version: AppVersion(version)!, notes: "", asset: URL(string: "https://api.github.com/a")!,
                sha256: try UpdateInstaller.sha256(of: zip))
    }

    private func version(of app: URL) -> String? {
        NSDictionary(contentsOf: app.appendingPathComponent("Contents/Info.plist"))?["CFBundleShortVersionString"] as? String
    }

    func testGantiApp() throws {
        let old = try makeApp(in: "lama", version: "0.1.0")
        try shell("/usr/bin/xattr", "-w", "com.apple.quarantine", "0081;00000000;Safari;", old.path)
        let file = try zip(makeApp(in: "baru", version: "0.2.0"))
        XCTAssertTrue(UpdateInstaller.canReplace(old))
        try UpdateInstaller.install(zip: file, release: release("0.2.0", for: file), over: old, bundleID: bundleID)

        XCTAssertEqual(version(of: old), "0.2.0")
        try shell("/usr/bin/codesign", "--verify", "--strict", old.path)
        XCTAssertEqual(getxattr(old.path, "com.apple.quarantine", nil, 0, 0, 0), -1, "tanda unduhan browser nggak kebawa")
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: old.deletingLastPathComponent().path).count, 1)
    }

    private func assertRejected(_ expected: UpdateError, zip file: URL, release: Release, line: UInt = #line) throws {
        let old = try makeApp(in: "lama-\(UUID().uuidString)", version: "0.1.0")
        XCTAssertThrowsError(
            try UpdateInstaller.install(zip: file, release: release, over: old, bundleID: bundleID), line: line
        ) { XCTAssertEqual($0 as? UpdateError, expected, line: line) }
        XCTAssertEqual(version(of: old), "0.1.0", "versi lama harus tetap utuh", line: line)
    }

    func testUpdateMencurigakanDitolak() throws {
        let good = try zip(makeApp(in: "a", version: "0.2.0"))
        let wrongHash = Release(version: AppVersion("0.2.0")!, notes: "", asset: URL(string: "https://api.github.com/a")!, sha256: "00")
        try assertRejected(.corrupted, zip: good, release: wrongHash)
        try assertRejected(.wrongApp, zip: good, release: release("0.3.0", for: good))

        let other = try zip(makeApp(in: "b", version: "0.2.0", id: "com.orang.lain"))
        try assertRejected(.wrongApp, zip: other, release: release("0.2.0", for: other))

        let tampered = try makeApp(in: "c", version: "0.2.0")
        try Data("diubah".utf8).write(to: tampered.appendingPathComponent("Contents/MacOS/App"))
        let file = try zip(tampered)
        try assertRejected(.corrupted, zip: file, release: release("0.2.0", for: file))
    }

    func testTempatYangNggakBisaDiganti() {
        XCTAssertFalse(UpdateInstaller.canReplace(URL(fileURLWithPath: "/private/var/folders/x/AppTranslocation/1/d/A.app")))
        XCTAssertFalse(UpdateInstaller.canReplace(URL(fileURLWithPath: "/System/Applications/Music.app")))
        XCTAssertFalse(UpdateInstaller.canReplace(folder.appendingPathComponent(".build/release")))
    }

}
