import CoreAudio
import Darwin
import MixerCore

/// Baca daftar proses yang nyambung ke Core Audio.
enum ProcessScanner {
    static func objectIDs() -> [AudioObjectID] {
        AudioObjectID.system.array(
            AudioObjectID.address(kAudioHardwarePropertyProcessObjectList), of: AudioObjectID.unknown)
    }

    static func scan() -> [AudioProcess] {
        let own = getpid()
        return objectIDs().compactMap { id in
            guard let pid = id.value(AudioObjectID.address(kAudioProcessPropertyPID), initial: pid_t(0)),
                  pid > 0, pid != own, let path = path(of: pid)
            else { return nil }
            let playing = id.value(AudioObjectID.address(kAudioProcessPropertyIsRunningOutput), initial: UInt32(0))
            let responsible = responsiblePID(of: pid)
            return AudioProcess(
                objectID: id, pid: pid, path: path,
                responsiblePath: responsible == pid ? nil : Self.path(of: responsible),
                isPlaying: playing == 1)
        }
    }

    private static func path(of pid: pid_t) -> String? {
        guard pid > 0 else { return nil }
        var buffer = [CChar](repeating: 0, count: 4 * Int(MAXPATHLEN))
        guard proc_pidpath(pid, &buffer, UInt32(buffer.count)) > 0 else { return nil }
        return String(cString: buffer)
    }

    // Fungsi sistem yang nggak ada di header publik. Dipakai biar suara Safari (yang keluar dari proses
    // WebKit) nongol sebagai "Safari". Kalau suatu saat hilang, app-nya tetap jalan, cuma namanya kurang pas.
    private static let responsibility: (@convention(c) (pid_t) -> pid_t)? = {
        guard let symbol = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "responsibility_get_pid_responsible_for_pid")
        else { return nil }
        return unsafeBitCast(symbol, to: (@convention(c) (pid_t) -> pid_t).self)
    }()

    private static func responsiblePID(of pid: pid_t) -> pid_t {
        responsibility?(pid) ?? pid
    }
}
