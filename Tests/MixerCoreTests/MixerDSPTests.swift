import MixerDSP
import XCTest

final class MixerDSPTests: XCTestCase {
    private let frames = 48_000  // 1 detik, jauh lebih lama dari penghalusan gain

    /// Render input konstan (kiri 1, kanan 0,5) ke output dengan susunan kanal `layout`.
    private func render(gain: Float, left: UInt32, right: UInt32, layout: [Int], input: Bool = true) -> [[Float]] {
        let jalur = mixer_jalur_create(48_000, left, right)!
        defer { mixer_jalur_destroy(jalur) }
        mixer_jalur_set_gain(jalur, gain)
        let source = [[Float]](repeating: [1, 0.5], count: frames).flatMap { $0 }
        let pointers = layout.map { UnsafeMutablePointer<Float>.allocate(capacity: $0 * frames) }
        defer { pointers.forEach { $0.deallocate() } }
        zip(pointers, layout).forEach { $0.initialize(repeating: 9, count: $1 * frames) }
        let buffers = zip(pointers, layout).map { MixerBuffer(data: $0, channels: UInt32($1), frames: UInt32(frames)) }
        source.withUnsafeBufferPointer {
            mixer_jalur_render(jalur, input ? $0.baseAddress : nil, 2, UInt32(frames), buffers, UInt32(buffers.count))
        }
        return zip(pointers, layout).map { Array(UnsafeBufferPointer(start: $0, count: $1 * frames)) }
    }

    func testStereoDanFadeIn() {
        let out = render(gain: 0.5, left: 0, right: 1, layout: [2])[0]
        XCTAssertLessThan(out[0], 0.01, "mulai pelan, nggak kresek")
        XCTAssertEqual(out[out.count - 2], 0.5, accuracy: 0.001)
        XCTAssertEqual(out[out.count - 1], 0.25, accuracy: 0.001)
        for i in stride(from: 2, to: out.count, by: 2) { XCTAssertLessThan(abs(out[i] - out[i - 2]), 0.01) }
    }

    func testKanalLainNol() {
        let out = render(gain: 1, left: 2, right: 3, layout: [2, 4])
        XCTAssertTrue(out[0].allSatisfy { $0 == 0 })
        XCTAssertEqual(out[1].suffix(4)[out[1].endIndex - 4], 1, accuracy: 0.001)
        XCTAssertEqual(out[1].suffix(2), [0, 0])
    }

    func testMono() {
        XCTAssertEqual(render(gain: 1, left: 0, right: 1, layout: [1])[0].last!, 0.75, accuracy: 0.001)
    }

    func testTanpaInputHening() {
        XCTAssertTrue(render(gain: 1, left: 0, right: 1, layout: [2], input: false)[0].allSatisfy { $0 == 0 })
    }

    func testGainDibatasi() {
        XCTAssertEqual(render(gain: 5, left: 0, right: 1, layout: [2])[0].suffix(2).first!, 1, accuracy: 0.001)
        XCTAssertEqual(render(gain: .nan, left: 0, right: 1, layout: [2])[0].last!, 0)
    }
}
