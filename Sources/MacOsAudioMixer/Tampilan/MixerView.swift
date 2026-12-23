import MixerCore
import SwiftUI

/// Isi jendela: mixer, atau halaman Pengaturan.
struct MixerView: View {
    @ObservedObject var model: MixerModel

    var body: some View {
        if model.showsSettings {
            SettingsView(model: model)
        } else {
            MixerPage(model: model)
        }
    }
}

private struct MixerPage: View {
    @ObservedObject var model: MixerModel
    @Environment(\.colorScheme) private var systemScheme

    private var theme: Theme { model.theme }

    private var needsPermission: Bool {
        model.snapshot.permission == .denied || model.snapshot.permission == .notAsked
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            if theme != .kaca { theme.divider.frame(height: 1) }
            if needsPermission { permissionBanner }
            ThemeBody(
                theme: theme, master: model.masterChannel, apps: model.appChannels, appsEnabled: !needsPermission)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(minWidth: 340)
        .foregroundStyle(theme.text)
        .background(ThemeBackground(theme: theme))
        .environment(\.colorScheme, theme.colorScheme ?? systemScheme)
    }

    private var header: some View {
        HStack(spacing: 12) {
            Text(AppInfo.name).font(.system(size: 13, weight: .semibold))
            Spacer()
            HeaderButton(
                symbol: model.pinned ? "pin.fill" : "pin",
                help: model.pinned ? "Lepas sematan" : "Sematkan di atas jendela lain",
                color: model.pinned ? theme.text : theme.secondaryText
            ) { model.pinned.toggle() }
            HeaderButton(symbol: "gearshape", help: "Pengaturan", color: theme.secondaryText) {
                model.showsSettings = true
            }
            HeaderButton(symbol: "power", help: "Keluar (suara semua aplikasi balik normal)", color: theme.secondaryText) {
                NSApp.terminate(nil)
            }
        }
        .padding(.leading, 16)
        .padding(.trailing, 12)
        .padding(.vertical, 9)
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
        .background(Color.orange.opacity(0.14), in: RoundedRectangle(cornerRadius: 10))
        .padding(10)
        .frame(maxWidth: 440)
    }
}

struct HeaderButton: View {
    let symbol: String
    let help: String
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 13))
                .foregroundStyle(color)
                .frame(width: 22, height: 22)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(help)
        .accessibilityLabel(help)
    }
}
