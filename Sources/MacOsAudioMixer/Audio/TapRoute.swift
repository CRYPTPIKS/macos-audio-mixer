import CoreAudio
import Foundation
import MixerCore
import MixerDSP

/// Satu jalur audio: suara asli aplikasi dibisukan, diambil lewat process tap, dikali gain, terus
/// dikeluarin ke perangkat tujuan. Kalau jalur ini berhenti (atau app kita crash), macOS otomatis
/// balikin suara asli aplikasinya.
final class TapRoute {
    let spec: RouteSpec

    private var tap = AudioObjectID.unknown
    private var aggregate = AudioObjectID.unknown
    private var procID: AudioDeviceIOProcID?
    private var jalur: OpaquePointer?

    /// Bisa makan ratusan milidetik; jangan dipanggil dari main thread.
    init(spec: RouteSpec, output: AudioObjectID, gain: Float) throws {
        self.spec = spec
        do {
            try start(output: output, gain: gain)
        } catch {
            stop()
            throw error
        }
    }

    deinit { stop() }

    func setGain(_ gain: Float) {
        if let jalur { mixer_jalur_set_gain(jalur, gain) }
    }

    private func start(output: AudioObjectID, gain: Float) throws {
        let description = CATapDescription(stereoMixdownOfProcesses: spec.objectIDs)
        description.name = AppInfo.name
        description.uuid = UUID()
        description.isPrivate = true
        description.muteBehavior = .mutedWhenTapped
        try AudioError.check(AudioHardwareCreateProcessTap(description, &tap), "Gagal ngambil suara aplikasi")

        let settings: [String: Any] = [
            kAudioAggregateDeviceNameKey: AppInfo.name,
            kAudioAggregateDeviceUIDKey: SystemOutput.ownPrefix + description.uuid.uuidString,
            kAudioAggregateDeviceMainSubDeviceKey: spec.outputID,
            kAudioAggregateDeviceIsPrivateKey: true,
            kAudioAggregateDeviceIsStackedKey: false,
            kAudioAggregateDeviceTapAutoStartKey: false,
            // Kanal input dimatiin biar mic perangkatnya nggak ikut nyala.
            kAudioAggregateDeviceSubDeviceListKey: [
                [kAudioSubDeviceUIDKey: spec.outputID, kAudioSubDeviceInputChannelsKey: 0] as [String: Any]
            ],
            kAudioAggregateDeviceTapListKey: [
                [
                    kAudioSubTapUIDKey: description.uuid.uuidString,
                    kAudioSubTapDriftCompensationKey: true,
                ] as [String: Any]
            ],
        ]
        try AudioError.check(
            AudioHardwareCreateAggregateDevice(settings as CFDictionary, &aggregate), "Gagal nyiapin output")
        try waitUntilReady()

        let stereo = output.value(
            AudioObjectID.address(kAudioDevicePropertyPreferredChannelsForStereo, kAudioObjectPropertyScopeOutput),
            initial: (UInt32(1), UInt32(2))) ?? (1, 2)
        let rate = aggregate.value(
            AudioObjectID.address(kAudioDevicePropertyNominalSampleRate), initial: Float64(0)) ?? spec.sampleRate
        guard let jalur = mixer_jalur_create(rate, max(stereo.0, 1) - 1, max(stereo.1, 1) - 1) else {
            throw AudioError(action: "Memori habis", status: kAudioHardwareUnspecifiedError)
        }
        self.jalur = jalur
        mixer_jalur_set_gain(jalur, gain)

        try AudioError.check(
            AudioDeviceCreateIOProcID(aggregate, mixer_jalur_ioproc, UnsafeMutableRawPointer(jalur), &procID),
            "Gagal nyambungin suara")
        try AudioError.check(AudioDeviceStart(aggregate, procID), "Gagal mulai muter suara")
    }

    /// Aggregate device baru kadang belum punya stream; kalau langsung distart, hasilnya hening.
    private func waitUntilReady() throws {
        for _ in 0..<100 {
            let alive = aggregate.value(AudioObjectID.address(kAudioDevicePropertyDeviceIsAlive), initial: UInt32(0))
            let inputs = aggregate.array(
                AudioObjectID.address(kAudioDevicePropertyStreams, kAudioObjectPropertyScopeInput),
                of: AudioObjectID.unknown)
            if alive == 1, aggregate.outputChannels > 0, !inputs.isEmpty { return }
            usleep(10_000)
        }
        throw AudioError(action: "Output nggak kunjung siap", status: kAudioHardwareNotReadyError)
    }

    private func stop() {
        if aggregate != .unknown {
            if let procID {
                AudioDeviceStop(aggregate, procID)
                AudioDeviceDestroyIOProcID(aggregate, procID)
            }
            AudioHardwareDestroyAggregateDevice(aggregate)
        }
        if tap != .unknown { AudioHardwareDestroyProcessTap(tap) }
        if let jalur { mixer_jalur_destroy(jalur) }
        procID = nil
        aggregate = .unknown
        tap = .unknown
        jalur = nil
    }
}
