import MixerCore
import SwiftUI

/// Deretan lampu LED di panel hitam.
struct LedStrip: View {
    let channel: Channel

    private static let count = 20
    private let segment = CGSize(width: 42, height: 6)
    private let gap: CGFloat = 3
    private let theme = Theme.led

    private var height: CGFloat { CGFloat(Self.count) * (segment.height + gap) - gap }

    private func color(_ index: Int) -> Color {
        switch index {
        case ..<13: Color(hex: 0x35E07A)
        case ..<17: Color(hex: 0xF5C542)
        default: Color(hex: 0xFF5247)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            Text(channel.volume.map { String(format: "%03d", Volume.percent($0)) } ?? "---")
                .font(.system(size: 22, weight: .bold, design: .monospaced))
                .foregroundStyle(channel.muted ? Color(hex: 0x2C4A37) : Color(hex: 0x35E07A))
                .shadow(color: channel.muted ? .clear : Color(hex: 0x35E07A).opacity(0.5), radius: 5)
            lights.padding(.vertical, 10)
            ChannelIcon(channel: channel, size: 28)
            ChannelName(channel: channel)
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .padding(.top, 6)
            OutputPicker(channel: channel)
                .font(.system(size: 9.5, design: .monospaced))
                .foregroundStyle(theme.secondaryText)
                .padding(.top, 4)
            MuteButton(channel: channel) {
                Text("BISU")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(channel.muted ? Color.black : theme.secondaryText)
                    .frame(width: 54, height: 22)
                    .background(channel.muted ? Color(hex: 0xFF5247) : .clear, in: RoundedRectangle(cornerRadius: 3))
                    .overlay(RoundedRectangle(cornerRadius: 3).strokeBorder(channel.muted ? Color(hex: 0xFF5247) : Color(hex: 0x33443A)))
                    .shadow(color: channel.muted ? Color(hex: 0xFF5247).opacity(0.6) : .clear, radius: 6)
            }
            .padding(.top, 10)
        }
        .padding(.horizontal, 5)
        .padding(.top, 10)
        .padding(.bottom, 14)
    }

    private var lights: some View {
        VStack(spacing: gap) {
            ForEach((0..<Self.count).reversed(), id: \.self) { index in
                let lit = Double(index) + 0.5 <= channel.level * Double(Self.count)
                RoundedRectangle(cornerRadius: 1.5)
                    .fill(color(index).opacity(lit ? (channel.muted ? 0.3 : 1) : 0.12))
                    .frame(width: segment.width, height: segment.height)
                    .shadow(color: lit && !channel.muted ? color(index).opacity(0.55) : .clear, radius: 3)
            }
        }
        .frame(width: 60, height: height)
        .fader(channel, length: height)
    }
}
