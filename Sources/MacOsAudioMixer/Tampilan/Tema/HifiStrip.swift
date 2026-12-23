import MixerCore
import SwiftUI

/// Amplifier jadul warna krem: kenop putar aluminium, diputar dengan geser naik/turun.
struct HifiStrip: View {
    let channel: Channel

    private let theme = Theme.hifi
    private let accent = Color(hex: 0xD9541E)
    private let ticks = 21

    /// Kenop muter 270°, dari kiri bawah (0%) ke kanan bawah (100%).
    private func angle(_ level: Double) -> Angle { .degrees(-135 + 270 * level) }

    var body: some View {
        VStack(spacing: 0) {
            ChannelIcon(channel: channel, size: 28)
            ChannelName(channel: channel).font(.system(size: 12, weight: .semibold)).padding(.top, 6)
            knob.padding(.top, 12)
            Text(channel.percent)
                .font(.system(size: 20, weight: .medium, design: .rounded).monospacedDigit())
                .foregroundStyle(channel.muted ? theme.secondaryText.opacity(0.6) : theme.text)
                .padding(.top, 2)
            MuteButton(channel: channel) { muteSwitch }.padding(.vertical, 12)
            OutputPicker(channel: channel).font(.system(size: 10.5)).foregroundStyle(theme.secondaryText)
        }
        .padding(.horizontal, 6)
        .padding(.top, 14)
        .padding(.bottom, 14)
        .frame(maxWidth: .infinity)
    }

    private var knob: some View {
        ZStack {
            ForEach(0..<ticks, id: \.self) { index in
                let position = Double(index) / Double(ticks - 1)
                let lit = !channel.muted && channel.level > 0 && position <= channel.level + 0.001
                Capsule()
                    .fill(lit ? accent : Color(hex: 0xB9AD94))
                    .frame(width: 2, height: index % 5 == 0 ? 8 : 5)
                    .offset(y: -40)
                    .rotationEffect(angle(position))
            }
            Circle()
                .fill(LinearGradient(colors: [Color(hex: 0xC9C5BC), Color(hex: 0x8F8B82)], startPoint: .top, endPoint: .bottom))
                .frame(width: 62, height: 62)
                .shadow(color: Color(hex: 0x3B342A).opacity(0.4), radius: 5, y: 4)
            Circle()
                .fill(AngularGradient(colors: Self.brushed, center: .center))
                .frame(width: 56, height: 56)
            Capsule()
                .fill(channel.muted ? theme.secondaryText : accent)
                .frame(width: 4, height: 15)
                .offset(y: -18)
                .rotationEffect(angle(channel.level))
        }
        .frame(width: 92, height: 84)
        .rotaryKnob(channel)
    }

    /// Kilap logam yang disikat melingkar.
    private static let brushed: [Color] = [0xF4F2ED, 0xC4C0B7, 0xF4F2ED, 0xB9B5AB, 0xF4F2ED, 0xC4C0B7, 0xF4F2ED, 0xB9B5AB, 0xF4F2ED]
        .map { Color(hex: $0) }

    /// Saklar geser: kanan = bunyi, kiri = bisu.
    private var muteSwitch: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(channel.muted ? Color(hex: 0xB9AD94) : accent)
                .frame(width: 6, height: 6)
            ZStack(alignment: channel.muted ? .leading : .trailing) {
                Capsule().fill(Color(hex: 0x3B342A).opacity(channel.muted ? 0.35 : 0.85))
                Circle().fill(Color(hex: 0xF4F2ED)).padding(2)
            }
            .frame(width: 32, height: 16)
            Text(channel.muted ? "Bisu" : "Nyala")
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(theme.secondaryText)
                .frame(width: 30, alignment: .leading)
        }
        .frame(height: 20)
    }
}
