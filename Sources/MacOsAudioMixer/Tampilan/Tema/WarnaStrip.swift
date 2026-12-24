import MixerCore
import SwiftUI

/// Gelap minimalis: ikon aplikasi jadi knob, warna jalurnya ikut ikon.
struct WarnaStrip: View {
    let channel: Channel

    private let height: CGFloat = 170
    private let knob: CGFloat = 36
    private let theme = Theme.warna

    private var tint: Color { channel.icon?.tint ?? Color(hex: 0xF3F4F6) }

    var body: some View {
        VStack(spacing: 0) {
            Text(channel.percent)
                .font(.system(size: 27, weight: .light).monospacedDigit())
                .foregroundStyle(channel.muted ? theme.secondaryText.opacity(0.7) : theme.text)
            fader.padding(.top, 10).padding(.bottom, 12)
            ChannelName(channel: channel)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(channel.muted ? theme.secondaryText : theme.text)
            OutputPicker(channel: channel)
                .font(.system(size: 10.5))
                .foregroundStyle(theme.secondaryText)
                .padding(.top, 3)
            MuteButton(channel: channel) {
                Image(systemName: channel.muted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                    .font(.system(size: 13))
                    .foregroundStyle(channel.muted ? Color(hex: 0x101217) : Color(hex: 0xC9CCD3))
                    .frame(width: 32, height: 32)
                    .background(channel.muted ? Color.white : Color.white.opacity(0.08), in: Circle())
            }
            .padding(.top, 10)
        }
        .padding(.horizontal, 6)
        .padding(.top, 8)
        .padding(.bottom, 16)
    }

    private var fader: some View {
        let travel = channel.offset(in: height - knob)
        return ZStack(alignment: .bottom) {
            Capsule().fill(.white.opacity(0.08)).frame(width: 8)
            Capsule()
                .fill(channel.muted ? AnyShapeStyle(Color(hex: 0x4A4E58)) : AnyShapeStyle(tint.gradient))
                .frame(width: 8, height: knob / 2 + travel)
                .shadow(color: channel.muted ? .clear : tint.opacity(0.35), radius: 7)
            handle
                .saturation(channel.muted ? 0 : 1)
                .brightness(channel.muted ? -0.15 : 0)
                .offset(y: -travel)
        }
        .frame(width: 60, height: height)
        .fader(channel, length: height, knob: knob)
    }

    @ViewBuilder private var handle: some View {
        if channel.isMaster {
            Image(systemName: "speaker.wave.2.fill")
                .font(.system(size: 14))
                .foregroundStyle(Color(hex: 0x101217))
                .frame(width: knob - 4, height: knob - 4)
                .background(Color(hex: 0xF3F4F6), in: RoundedRectangle(cornerRadius: 8))
                .frame(width: knob, height: knob)
        } else {
            // Alas gelap biar jalurnya nggak tembus waktu ikonnya redup.
            ChannelIcon(channel: channel, size: knob)
                .background(Color(hex: 0x101217), in: RoundedRectangle(cornerRadius: 8).inset(by: 3))
        }
    }
}
