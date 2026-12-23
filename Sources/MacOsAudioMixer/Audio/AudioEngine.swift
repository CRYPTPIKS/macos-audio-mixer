import CoreAudio
import Foundation
import MixerCore

struct MixerSnapshot {
    var apps: [AudioApp] = []
    var devices: [OutputDevice] = []
    var master: MasterState?
    var permission: AudioPermission.Status = .unknown
    /// Pesan error per aplikasi.
    var errors: [String: String] = [:]
}

/// Mantau Core Audio dan ngurus jalur audio tiap aplikasi. Semua isinya cuma disentuh di `queue`.
final class AudioEngine: @unchecked Sendable {
    /// Dipanggil di main thread.
    var onUpdate: (@MainActor (MixerSnapshot) -> Void)?

    private let queue = DispatchQueue(label: "mixer.audio", qos: .userInitiated)
    private var timer: DispatchSourceTimer?
    private var refreshPending = false

    private var active = ActiveApps()
    private var settings: [String: AppSetting] = [:]
    private var routes: [String: TapRoute] = [:]
    private var failures: [String: (spec: RouteSpec, message: String, retryAt: Double)] = [:]

    private var watchedProcesses: Set<AudioObjectID> = []
    private var watchedOutput = AudioObjectID.unknown

    private var now: Double { ProcessInfo.processInfo.systemUptime }

    func start() {
        queue.async { [self] in
            guard timer == nil else { return }
            for selector in [
                kAudioHardwarePropertyProcessObjectList, kAudioHardwarePropertyDevices,
                kAudioHardwarePropertyDefaultOutputDevice,
            ] {
                watch(.system, AudioObjectID.address(selector))
            }
            // Notifikasi "lagi bunyi" dari macOS nggak selalu nyampe, jadi tetap dicek tiap detik.
            let timer = DispatchSource.makeTimerSource(queue: queue)
            timer.schedule(deadline: .now(), repeating: 1, leeway: .milliseconds(200))
            timer.setEventHandler { [weak self] in self?.refresh() }
            timer.resume()
            self.timer = timer
        }
    }

    func apply(_ setting: AppSetting, to app: String) {
        queue.async { [self] in
            let old = settings[app] ?? AppSetting()
            settings[app] = setting
            routes[app]?.setGain(setting.gain)
            if old.outputID != setting.outputID { failures[app] = nil }
            // Cuma geser volume di jalur yang udah hidup → nggak perlu cek ulang semuanya.
            if routes[app] == nil || old.outputID != setting.outputID { refreshSoon() }
        }
    }

    func setMaster(volume: Double) {
        queue.async { SystemOutput.setMaster(volume: volume) }
    }

    func setMaster(muted: Bool) {
        queue.async { SystemOutput.setMaster(muted: muted) }
    }

    func setMaster(outputID: String) {
        queue.async { [self] in
            SystemOutput.setDefault(uid: outputID)
            refreshSoon()
        }
    }

    func requestPermission() {
        AudioPermission.request { [weak self] in self?.queue.async { self?.refresh() } }
    }

    // Pakai versi fungsi C, bukan block: Swift bikin block baru tiap kali dioper, jadi block nggak bisa
    // dicabut lagi. Mesin ini hidup selama app jalan, makanya aman dioper tanpa retain.
    private let changed: AudioObjectPropertyListenerProc = { _, _, _, client in
        guard let client else { return noErr }
        let engine = Unmanaged<AudioEngine>.fromOpaque(client).takeUnretainedValue()
        engine.queue.async { engine.refreshSoon() }
        return noErr
    }
    private var client: UnsafeMutableRawPointer { Unmanaged.passUnretained(self).toOpaque() }

    private func watch(_ object: AudioObjectID, _ address: AudioObjectPropertyAddress) {
        var address = address
        AudioObjectAddPropertyListener(object, &address, changed, client)
    }

    private func unwatch(_ object: AudioObjectID, _ address: AudioObjectPropertyAddress) {
        var address = address
        AudioObjectRemovePropertyListener(object, &address, changed, client)
    }

    /// Core Audio suka ngirim banyak notifikasi sekaligus; cukup sekali ngecek.
    private func refreshSoon() {
        guard !refreshPending else { return }
        refreshPending = true
        queue.asyncAfter(deadline: .now() + 0.05) { [weak self] in
            guard let self, self.refreshPending else { return }
            self.refresh()
        }
    }

    private func refresh() {
        refreshPending = false
        updateListeners()

        let apps = active.update(AppOwner.group(ProcessScanner.scan()), now: now)
        let devices = SystemOutput.devices()
        let permission = AudioPermission.status()
        updateRoutes(apps: apps, devices: devices, allowed: permission == .granted || permission == .unknown)

        let snapshot = MixerSnapshot(
            apps: apps,
            devices: devices.map(\.info),
            master: SystemOutput.master(devices: devices),
            permission: permission,
            errors: failures.mapValues(\.message))
        DispatchQueue.main.async { [weak self] in
            MainActor.assumeIsolated { self?.onUpdate?(snapshot) }
        }
    }

    private func updateListeners() {
        let running = AudioObjectID.address(kAudioProcessPropertyIsRunning)
        let processes = Set(ProcessScanner.objectIDs())
        for id in processes.subtracting(watchedProcesses) { watch(id, running) }
        for id in watchedProcesses.subtracting(processes) { unwatch(id, running) }
        watchedProcesses = processes

        let output = SystemOutput.defaultDevice() ?? .unknown
        guard output != watchedOutput else { return }
        for address in [SystemOutput.volumeAddress, SystemOutput.muteAddress] {
            if watchedOutput != .unknown { unwatch(watchedOutput, address) }
            if output != .unknown { watch(output, address) }
        }
        watchedOutput = output
    }

    private func updateRoutes(
        apps: [AudioApp], devices: [(objectID: AudioObjectID, info: OutputDevice)], allowed: Bool
    ) {
        let defaultID = SystemOutput.defaultDevice()?.string(AudioObjectID.address(kAudioDevicePropertyDeviceUID))
        let plan = allowed
            ? Routing.plan(
                apps: apps, settings: settings, running: Set(routes.keys),
                devices: devices.map(\.info), defaultID: defaultID)
            : [:]

        routes = routes.filter { plan[$0.key] == $0.value.spec }
        failures = failures.filter { plan[$0.key] == $0.value.spec }

        for (app, spec) in plan where routes[app] == nil {
            if let failure = failures[app], failure.retryAt > now { continue }
            guard let output = devices.first(where: { $0.info.id == spec.outputID }) else { continue }
            do {
                let gain = (settings[app] ?? AppSetting()).gain
                routes[app] = try TapRoute(spec: spec, output: output.objectID, gain: gain)
                failures[app] = nil
            } catch {
                failures[app] = (spec, error.localizedDescription, now + 10)
            }
        }
    }
}
