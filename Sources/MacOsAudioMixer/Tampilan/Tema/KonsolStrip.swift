import MixerCore
import SwiftUI

/// Mirip konsol studio: knob logam, skala dB, tombol BISU.
struct KonsolStrip: View {
    let channel: Channel

    private let height: CGFloat = 190
    private let knob: CGFloat = 34
    private let theme = Theme.konsol
    private let amber = Color(hex: 0xE8B04A)

    /// Posisi fader = akar gain (lihat `Volume.gain`), jadi −6 dB ada di 71%.
    private static let marks: [(label: String, position: CGFloat)] =
        [("0", 1), ("−6", 0.708), ("−12", 0.501), ("−24", 0.251), ("−∞", 0)]

    var body: some View {
        VStack(spacing: 0) {
            ChannelIcon(channel: channel, size: 34)
            ChannelName(channel: channel).font(.system(size: 12, weight: .medium)).padding(.top, 7)
            fader.padding(.vertical, 12)
            Text(channel.volume == nil ? "–" : "\(channel.percent)%")
                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                .foregroundStyle(amber)
                .frame(width: 62, height: 24)
                .background(Color(hex: 0x0C0D0C), in: RoundedRectangle(cornerRadius: 4))
            MuteButton(channel: channel) {
                Text("BISU")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(channel.muted ? .white : theme.secondaryText)
                    .frame(width: 62, height: 24)
                    .background(channel.muted ? Color(hex: 0xD9442F) : Color(hex: 0x34353A), in: RoundedRectangle(cornerRadius: 4))
                    .overlay(alignment: .top) { Color.white.opacity(0.12).frame(height: 1).padding(.horizontal, 3) }
                    .shadow(color: channel.muted ? Color(hex: 0xD9442F).opacity(0.5) : .black.opacity(0.6), radius: channel.muted ? 6 : 1, y: channel.muted ? 0 : 1)
            }
            .padding(.vertical, 9)
            OutputPicker(channel: channel).font(.system(size: 10.5)).foregroundStyle(theme.secondaryText)
        }
        .padding(.horizontal, 6)
        .padding(.top, 14)
        .padding(.bottom, 12)
        .frame(maxWidth: .infinity)
        .background(channel.isMaster ? Color(hex: 0x27282C) : .clear)
    }

    private var fader: some View {
        ZStack(alignment: .bottom) {
            ForEach(Self.marks, id: \.label) { mark in
                HStack(spacing: 4) {
                    Text(mark.label)
                        .font(.system(size: 9))
                        .foregroundStyle(theme.secondaryText.opacity(0.8))
                        .frame(width: 22, alignment: .trailing)
                    tick
                    Spacer(minLength: 0)
                    tick
                    Spacer().frame(width: 22)
                }
                .frame(height: 12)
                .offset(y: -(knob / 2 - 6) - (height - knob) * mark.position)
            }
            Capsule()
                .fill(Color(hex: 0x08090A))
                .overlay(Capsule().strokeBorder(.white.opacity(0.07)))
                .frame(width: 6, height: height - knob + 6)
                .padding(.bottom, knob / 2 - 3)
            cap.offset(y: -channel.offset(in: height - knob))
        }
        .frame(width: 92, height: height)
        .fader(channel, length: height, knob: knob)
    }

    private var tick: some View {
        Color(hex: 0x5C5A55).frame(width: 8, height: 1)
    }

    private var cap: some View {
        let metal = channel.isMaster
            ? [Color(hex: 0xEDE9DF), Color(hex: 0xB4B0A6), Color(hex: 0xD6D2C8)]
            : [Color(hex: 0x64656B), Color(hex: 0x37383C), Color(hex: 0x4C4D52)]
        let line = channel.muted ? Color(hex: 0x9A968F) : channel.isMaster ? Color(hex: 0xC8452F) : amber
        return RoundedRectangle(cornerRadius: 4)
            .fill(LinearGradient(colors: metal, startPoint: .top, endPoint: .bottom))
            .overlay(line.frame(height: 3))
            .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(.white.opacity(0.18)))
            .frame(width: 30, height: knob)
            .shadow(color: .black.opacity(0.65), radius: 5, y: 4)
    }
}
