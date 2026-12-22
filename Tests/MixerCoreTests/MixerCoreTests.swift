import XCTest

@testable import MixerCore

final class MixerCoreTests: XCTestCase {
    func testGain() {
        XCTAssertEqual(Volume.gain(position: 1), 1)
        XCTAssertEqual(Volume.gain(position: 0.5), 0.25)
        XCTAssertEqual(Volume.gain(position: 0), 0)
        XCTAssertEqual(Volume.gain(position: 1, muted: true), 0)
        XCTAssertEqual(Volume.gain(position: 7), 1)
        XCTAssertEqual(Volume.gain(position: .nan), 0)
        XCTAssertEqual(Volume.percent(0.426), 43)
    }

    func testAppPalingLuar() {
        XCTAssertEqual(
            AppOwner.outermostApp(in: "/Applications/Google Chrome.app/Contents/Frameworks/X.framework/Helpers/Google Chrome Helper.app/Contents/MacOS/Google Chrome Helper"),
            "/Applications/Google Chrome.app")
        XCTAssertNil(AppOwner.outermostApp(in: "/usr/bin/afplay"))
        XCTAssertNil(AppOwner.outermostApp(in: "/opt/.app/x"))
    }

    func testGabunginProses() {
        let chrome = "/Applications/Google Chrome.app"
        let apps = AppOwner.group([
            AudioProcess(objectID: 9, pid: 1, path: "/System/Library/Frameworks/WebKit.framework/XPCServices/com.apple.WebKit.GPU.xpc/Contents/MacOS/com.apple.WebKit.GPU",
                         responsiblePath: "/Applications/Safari.app/Contents/MacOS/Safari", isPlaying: true),
            AudioProcess(objectID: 7, pid: 2, path: "\(chrome)/Contents/Helper.app/Contents/MacOS/Helper", isPlaying: true),
            AudioProcess(objectID: 3, pid: 3, path: "\(chrome)/Contents/MacOS/Google Chrome", isPlaying: false),
            AudioProcess(objectID: 4, pid: 4, path: "/usr/sbin/systemsoundserverd", isPlaying: false),
            AudioProcess(objectID: 5, pid: 5, path: "", isPlaying: true),
        ])
        XCTAssertEqual(apps.map(\.name), ["Google Chrome", "Safari", "Suara sistem"])
        XCTAssertEqual(apps[0].objectIDs, [3, 7])
        XCTAssertTrue(apps[0].isPlaying)
        XCTAssertFalse(apps[2].isPlaying)
    }

    func testFaderMunculDanHilang() {
        var active = ActiveApps(grace: 10)
        let on = AudioApp(id: "a", name: "A", objectIDs: [1], isPlaying: true)
        var off = on
        off.isPlaying = false
        XCTAssertEqual(active.update([off], now: 0), [])
        XCTAssertEqual(active.update([on], now: 1), [on])
        XCTAssertEqual(active.update([off], now: 10), [off])
        XCTAssertEqual(active.update([off], now: 11), [])
        _ = active.update([on], now: 12)
        XCTAssertEqual(active.update([], now: 13), [])
        XCTAssertEqual(active.update([off], now: 14), [], "app yang ditutup terus dibuka lagi mulai dari nol")
    }

    private let speaker = OutputDevice(id: "spk", name: "Speaker", sampleRate: 48000)
    private let headset = OutputDevice(id: "hs", name: "Headset", sampleRate: 44100)
    private let app = AudioApp(id: "a", name: "A", objectIDs: [1, 2], isPlaying: true)

    private func plan(_ setting: AppSetting?, running: Set<String> = [], devices: [OutputDevice]? = nil) -> RouteSpec? {
        Routing.plan(apps: [app], settings: setting.map { ["a": $0] } ?? [:], running: running,
                     devices: devices ?? [speaker, headset], defaultID: "spk")["a"]
    }

    func testAppYangNggakDiubahNggakDisentuh() {
        XCTAssertNil(plan(nil))
        XCTAssertNil(plan(AppSetting()))
        XCTAssertEqual(plan(AppSetting(), running: ["a"])?.outputID, "spk")
    }

    func testRouting() {
        XCTAssertEqual(plan(AppSetting(volume: 0.5)), RouteSpec(objectIDs: [1, 2], outputID: "spk", sampleRate: 48000))
        XCTAssertEqual(plan(AppSetting(outputID: "hs")), RouteSpec(objectIDs: [1, 2], outputID: "hs", sampleRate: 44100))
        XCTAssertEqual(plan(AppSetting(outputID: "hs"), devices: [speaker])?.outputID, "spk", "headset dicabut")
        XCTAssertNil(plan(AppSetting(muted: true), devices: []))
        XCTAssertEqual(plan(AppSetting(volume: 0.5)), plan(AppSetting(volume: 0.2)), "ganti volume jangan bikin ulang jalur")
    }
}
