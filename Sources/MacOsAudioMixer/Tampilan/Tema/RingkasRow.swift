import SwiftUI

/// Satu baris tipis per aplikasi, slider mendatar. Paling hemat tempat.
struct RingkasRow: View {
    let channel: Channel

    static let height: CGFloat = 36
    private let length: CGFloat = 140
    private let knob: CGFloat = 16

    var body: some View {
        HStack(spacing: 10) {
            ChannelIcon(channel: channel, size: 22)
            ChannelName(channel: channel)
                .font(.system(size: 12, weight: .medium))
                .frame(width: 74, alignment: .leading)
            slider
            Text(channel.percent)
                .font(.system(size: 11).monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: 26, alignment: .trailing)
            MuteButton(channel: channel) {
                Image(systemName: channel.muted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                    .font(.system(size: 12))
                    .foregroundStyle(channel.muted ? Color.red : Color.secondary)
                    .frame(width: 22, height: 22)
            }
            OutputPicker(channel: channel)
                .font(.system(size: 10.5))
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 14)
        .frame(height: Self.height)
    }

    private var slider: some View {
        let travel = channel.offset(in: length - knob)
        return ZStack(alignment: .leading) {
            Capsule().fill(.primary.opacity(0.12)).frame(height: 4)
            Capsule()
                .fill(channel.muted ? Color.secondary : Color.accentColor)
                .frame(width: knob / 2 + travel, height: 4)
            Circle()
                .fill(.white)
                .shadow(color: .black.opacity(0.35), radius: 1.5, y: 0.5)
                .frame(width: knob, height: knob)
                .offset(x: travel)
        }
        .frame(width: length, height: 24)
        .fader(channel, length: length, knob: knob, axis: .horizontal)
    }
}
