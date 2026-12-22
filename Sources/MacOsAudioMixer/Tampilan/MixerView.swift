import MixerCore
import SwiftUI

struct MixerView: View {
    @ObservedObject var model: MixerModel

    private var needsPermission: Bool {
        model.snapshot.permission == .denied || model.snapshot.permission == .notAsked
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            if needsPermission {
                permissionBanner
                Divider()
            }
            HStack(alignment: .top, spacing: 0) {
                if let master = model.snapshot.master {
                    MasterStrip(model: model, master: master)
                    Divider()
                }
                if model.snapshot.apps.isEmpty {
                    empty
                } else {
                    apps
                }
            }
            .padding(.horizontal, 6)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(minWidth: 340)
        .background(.regularMaterial)
    }

    private var header: some View {
        HStack(spacing: 10) {
            Text(AppInfo.name).font(.headline)
            Spacer()
            Button { model.pinned.toggle() } label: {
                Image(systemName: model.pinned ? "pin.fill" : "pin")
                    .foregroundStyle(model.pinned ? Color.accentColor : Color.secondary)
            }
            .help(model.pinned ? "Lepas sematan" : "Sematkan di atas jendela lain")
            .accessibilityLabel(model.pinned ? "Lepas sematan" : "Sematkan")
            Button { NSApp.terminate(nil) } label: {
                Image(systemName: "power").foregroundStyle(.secondary)
            }
            .help("Keluar (suara semua aplikasi balik normal)")
            .accessibilityLabel("Keluar")
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }

    private var permissionBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: "lock.fill").foregroundStyle(.orange)
            Text("Butuh izin Rekaman Audio Sistem biar bisa ngatur suara tiap aplikasi. Suaranya nggak direkam ke mana-mana.")
                .font(.caption)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Button(model.snapshot.permission == .denied ? "Buka Pengaturan" : "Kasih izin", action: model.fixPermission)
                .controlSize(.small)
        }
        .padding(10)
        .frame(maxWidth: 440)
    }

    private var empty: some View {
        VStack(spacing: 6) {
            Image(systemName: "speaker.zzz").font(.title)
            Text("Belum ada aplikasi yang bunyi").font(.callout)
        }
        .foregroundStyle(.secondary)
        .frame(maxWidth: .infinity, minHeight: 200, maxHeight: .infinity)
    }

    /// Sampai 6 fader jendelanya melebar; lebih dari itu digeser ke samping.
    @ViewBuilder private var apps: some View {
        let strips = HStack(alignment: .top, spacing: 0) {
            ForEach(model.snapshot.apps) { AppStrip(model: model, app: $0) }
        }
        .disabled(needsPermission)
        if model.snapshot.apps.count > 6 {
            ScrollView(.horizontal) { strips }.frame(width: 6 * 92)
        } else {
            strips
        }
    }
}
