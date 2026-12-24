import MixerCore
import SwiftUI

struct SettingsView: View {
    @ObservedObject var model: MixerModel

    private let columns = Array(repeating: GridItem(.fixed(ThemeCard.size.width), spacing: 14), count: 3)

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                HeaderButton(symbol: "chevron.left", help: "Balik ke mixer", color: .secondary) {
                    model.showsSettings = false
                }
                Text("Pengaturan").font(.system(size: 13, weight: .semibold))
                Spacer()
            }
            .padding(.leading, 10)
            .padding(.trailing, 16)
            .padding(.vertical, 9)
            Divider()
            Text("Tampilan")
                .font(.system(size: 12, weight: .semibold))
                .padding(.horizontal, 16)
                .padding(.top, 14)
                .padding(.bottom, 10)
            LazyVGrid(columns: columns, spacing: 14) {
                ForEach(Theme.allCases) { theme in
                    ThemeCard(theme: theme, selected: theme == model.theme, samples: samples) { model.theme = theme }
                }
            }
            .padding(.horizontal, 16)
            Text("Update")
                .font(.system(size: 12, weight: .semibold))
                .padding(.horizontal, 16)
                .padding(.top, 18)
                .padding(.bottom, 8)
            UpdateSection(updates: model.updates)
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
        }
        .frame(width: 3 * ThemeCard.size.width + 2 * 14 + 2 * 16)
        .fixedSize()
        .onAppear { model.updates.checkQuietly() }
        .background(BehindWindowBlur())
    }

    /// Isi contoh di kartu, pakai ikon aplikasi bawaan macOS.
    private var samples: [Channel] {
        [
            Channel(id: "master", name: "Master", icon: nil, volume: 0.7, muted: false, output: "Speaker"),
            Channel(
                id: "musik", name: "Musik", icon: model.icon(for: "/System/Applications/Music.app"),
                volume: 0.45, muted: false, output: "Headset"),
            Channel(
                id: "podcast", name: "Podcast", icon: model.icon(for: "/System/Applications/Podcasts.app"),
                volume: 0.85, muted: false, output: "Ikut sistem"),
        ]
    }
}

/// Tema yang beneran digambar, cuma dikecilin.
private struct ThemeCard: View {
    let theme: Theme
    let selected: Bool
    let samples: [Channel]
    let action: () -> Void

    @Environment(\.colorScheme) private var systemScheme

    static let size = CGSize(width: 136, height: 132)

    private var scale: CGFloat { theme == .ringkas ? 0.3 : 0.36 }

    var body: some View {
        Button(action: action) {
            VStack(spacing: 7) {
                preview
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .strokeBorder(selected ? Color.accentColor : Color.primary.opacity(0.15), lineWidth: selected ? 3 : 1))
                HStack(spacing: 4) {
                    if selected {
                        Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.accentColor)
                    }
                    Text(theme.name)
                }
                .font(.system(size: 11, weight: selected ? .semibold : .regular))
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Tampilan \(theme.name)")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var preview: some View {
        ThemeBody(theme: theme, master: samples.first, apps: Array(samples.dropFirst()))
            .foregroundStyle(theme.text)
            .fixedSize()
            .scaleEffect(scale)
            .frame(width: Self.size.width, height: Self.size.height)
            .background(background)
            .environment(\.colorScheme, theme.colorScheme ?? systemScheme)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    /// Blur jendela nggak bisa dipotong jadi kartu, jadi dua tema ini pakai latar tiruan.
    @ViewBuilder private var background: some View {
        switch theme {
        case .kaca:
            LinearGradient(
                colors: [Color(hex: 0xF0B48C), Color(hex: 0x8C95DE), Color(hex: 0x4A5CA0)],
                startPoint: .topLeading, endPoint: .bottomTrailing)
        case .ringkas:
            Color(nsColor: .windowBackgroundColor)
        default:
            ThemeBackground(theme: theme)
        }
    }
}
