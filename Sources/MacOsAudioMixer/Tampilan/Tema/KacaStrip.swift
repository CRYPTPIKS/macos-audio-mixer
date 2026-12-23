import SwiftUI

/// Kaca tembus pandang dengan slider tebal, ala Pusat Kontrol macOS.
struct KacaStrip: View {
    let channel: Channel

    @Environment(\.colorScheme) private var colorScheme

    private let size = CGSize(width: 54, height: 176)

    private var dark: Bool { colorScheme == .dark }

    var body: some View {
        VStack(spacing: 0) {
            ChannelIcon(channel: channel, size: 32)
            slider.padding(.vertical, 10)
            ChannelName(channel: channel).font(.system(size: 12, weight: .semibold))
            OutputPicker(channel: channel)
                .font(.system(size: 10.5))
                .foregroundStyle(.secondary)
                .padding(.top, 4)
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity)
        .background(.white.opacity(dark ? 0.08 : 0.5), in: RoundedRectangle(cornerRadius: 18))
    }

    private var fill: Color {
        if channel.muted { return dark ? .white.opacity(0.22) : .white.opacity(0.55) }
        return channel.isMaster ? .accentColor : .white
    }

    /// Persen & ikon ditimpa di atas isi slider, jadi warnanya ngikut apa yang ada di belakangnya.
    private func ink(covered: Bool) -> Color {
        if channel.muted { return dark ? .white.opacity(0.8) : Color(hex: 0x3B3E49) }
        if covered { return channel.isMaster ? .white : Color(hex: 0x3B3E49) }
        return dark ? .white : Color(hex: 0x3B3E49)
    }

    private var slider: some View {
        ZStack(alignment: .bottom) {
            Color.black.opacity(dark ? 0.3 : 0.12)
            fill.frame(height: channel.offset(in: size.height))
        }
        .overlay(alignment: .top) {
            Text(channel.percent)
                .font(.system(size: 12, weight: .semibold).monospacedDigit())
                .foregroundStyle(ink(covered: channel.level > 0.9))
                .padding(.top, 10)
        }
        .frame(width: size.width, height: size.height)
        .clipShape(RoundedRectangle(cornerRadius: 17))
        .fader(channel, length: size.height)
        .overlay(alignment: .bottom) {
            MuteButton(channel: channel) {
                Image(systemName: channel.muted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                    .font(.system(size: 16))
                    .foregroundStyle(channel.muted ? Color.red : ink(covered: channel.level > 0.14))
                    .frame(width: size.width, height: 40)
            }
        }
    }
}
