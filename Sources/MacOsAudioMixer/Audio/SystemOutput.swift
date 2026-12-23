import AudioToolbox
import CoreAudio
import Foundation
import MixerCore

/// Kondisi fader Master = volume output utama macOS (sama dengan tombol volume keyboard).
struct MasterState: Equatable {
    var deviceID: String
    var deviceName: String
    /// Perangkat yang boleh jadi output utama macOS.
    var choices: [OutputDevice]
    /// nil = output ini nggak punya kontrol volume (mis. beberapa monitor HDMI).
    var volume: Double?
    var muted: Bool
    var canMute: Bool
}

enum SystemOutput {
    /// Awalan UID aggregate device bikinan kita, biar nggak ikut nongol di daftar output.
    static let ownPrefix = "site.cryptpiks.macos-audio-mixer."

    static let volumeAddress = AudioObjectID.address(
        kAudioHardwareServiceDeviceProperty_VirtualMainVolume, kAudioObjectPropertyScopeOutput)
    static let muteAddress = AudioObjectID.address(kAudioDevicePropertyMute, kAudioObjectPropertyScopeOutput)

    static func devices() -> [(objectID: AudioObjectID, info: OutputDevice)] {
        AudioObjectID.system.array(AudioObjectID.address(kAudioHardwarePropertyDevices), of: AudioObjectID.unknown)
            .compactMap { id in
                guard id.outputChannels > 0,
                      id.value(AudioObjectID.address(kAudioDevicePropertyIsHidden), initial: UInt32(0)) != 1,
                      let uid = id.string(AudioObjectID.address(kAudioDevicePropertyDeviceUID)),
                      !uid.hasPrefix(ownPrefix)
                else { return nil }
                let name = id.string(AudioObjectID.address(kAudioObjectPropertyName)) ?? uid
                let rate = id.value(AudioObjectID.address(kAudioDevicePropertyNominalSampleRate), initial: Float64(0))
                return (id, OutputDevice(id: uid, name: name, sampleRate: rate ?? 48_000))
            }
    }

    static func defaultDevice() -> AudioObjectID? {
        let id = AudioObjectID.system.value(
            AudioObjectID.address(kAudioHardwarePropertyDefaultOutputDevice), initial: AudioObjectID.unknown)
        return id == .unknown ? nil : id
    }

    static func master(devices: [(objectID: AudioObjectID, info: OutputDevice)]) -> MasterState? {
        guard let device = defaultDevice() else { return nil }
        let volume = device.isSettable(volumeAddress) ? device.value(volumeAddress, initial: Float32(0)) : nil
        let canMute = device.isSettable(muteAddress)
        let canBeDefault = AudioObjectID.address(
            kAudioDevicePropertyDeviceCanBeDefaultDevice, kAudioObjectPropertyScopeOutput)
        return MasterState(
            deviceID: device.string(AudioObjectID.address(kAudioDevicePropertyDeviceUID)) ?? "",
            deviceName: device.string(AudioObjectID.address(kAudioObjectPropertyName)) ?? "Output",
            choices: devices.filter { $0.objectID.value(canBeDefault, initial: UInt32(0)) == 1 }.map(\.info),
            volume: volume.map(Double.init),
            muted: canMute && device.value(muteAddress, initial: UInt32(0)) == 1,
            canMute: canMute)
    }

    /// Sama dengan milih output di Pengaturan Suara macOS.
    static func setDefault(uid: String) {
        guard let device = devices().first(where: { $0.info.id == uid }) else { return }
        AudioObjectID.system.set(
            AudioObjectID.address(kAudioHardwarePropertyDefaultOutputDevice), to: device.objectID)
    }

    static func setMaster(volume: Double) {
        defaultDevice()?.set(volumeAddress, to: Float32(Volume.clamp(volume)))
    }

    static func setMaster(muted: Bool) {
        defaultDevice()?.set(muteAddress, to: UInt32(muted ? 1 : 0))
    }
}
