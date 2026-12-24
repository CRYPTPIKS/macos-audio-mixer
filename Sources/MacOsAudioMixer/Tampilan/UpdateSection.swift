import MixerCore
import MixerUpdate
import SwiftUI

/// Bagian "Update" di Pengaturan.
struct UpdateSection: View {
    @ObservedObject var updates: UpdateModel

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                symbol.frame(width: 22, height: 22)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.system(size: 12, weight: .medium))
                    Text(detail)
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 8)
                button
            }
            if case .available(let release) = updates.state, !release.notes.isEmpty {
                Text(release.notes)
                    .font(.system(size: 11))
                    .lineLimit(8)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.leading, 32)
            }
        }
        .padding(12)
        .background(.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 10))
    }

    @ViewBuilder private var symbol: some View {
        switch updates.state {
        case .checking, .installing:
            ProgressView().controlSize(.small)
        case .available:
            Image(systemName: "arrow.down.circle.fill").font(.system(size: 18)).foregroundStyle(Color.accentColor)
        case .failed:
            Image(systemName: "exclamationmark.triangle.fill").font(.system(size: 15)).foregroundStyle(.orange)
        case .idle, .upToDate:
            Image(systemName: "checkmark.circle").font(.system(size: 18)).foregroundStyle(.secondary)
        }
    }

    private var title: String {
        switch updates.state {
        case .idle, .upToDate: "Versi \(AppInfo.version)"
        case .checking: "Lagi ngecek…"
        case .available(let release): "Versi \(release.version) udah ada"
        case .installing(let version): "Lagi masang versi \(version)…"
        case .failed: "Update belum berhasil"
        }
    }

    private var detail: String {
        switch updates.state {
        case .idle: "Cek kalau ada versi baru."
        case .upToDate: "Udah paling baru."
        case .checking: "Sebentar."
        case .available: "Lo pakai \(AppInfo.version). Volume tiap aplikasi balik ke awal habis update."
        case .installing: "Mixer nutup lalu kebuka lagi sendiri."
        case .failed(let message): message
        }
    }

    @ViewBuilder private var button: some View {
        switch updates.state {
        case .available:
            Button("Update", action: updates.install).buttonStyle(.borderedProminent)
        case .checking, .installing:
            EmptyView()
        case .failed:
            Button("Coba lagi") { updates.check() }
        case .idle, .upToDate:
            Button("Cek update") { updates.check() }
        }
    }
}

/// Tombol gerigi; ada titiknya kalau ada versi baru.
struct SettingsButton: View {
    @ObservedObject var updates: UpdateModel
    let color: Color
    let action: () -> Void

    var body: some View {
        HeaderButton(
            symbol: "gearshape", help: updates.hasUpdate ? "Pengaturan (ada versi baru)" : "Pengaturan",
            color: color, action: action)
            .overlay(alignment: .topTrailing) {
                if updates.hasUpdate {
                    Circle().fill(.red).frame(width: 7, height: 7).offset(x: -1, y: 1).allowsHitTesting(false)
                }
            }
    }
}
