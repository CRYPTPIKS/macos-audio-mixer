import MixerCore
import SwiftUI

/// Fader vertikal. Klik dua kali = balik ke 100%.
struct Fader: View {
    let label: String
    let value: Double
    var dimmed = false
    let onChange: (Double) -> Void

    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.colorScheme) private var colorScheme

    private let height: CGFloat = 150
    private let knob = CGSize(width: 30, height: 16)

    private var travel: CGFloat { height - knob.height }

    var body: some View {
        ZStack(alignment: .bottom) {
            Capsule()
                .fill(.quaternary)
                .frame(width: 6)
            Capsule()
                .fill(dimmed || !isEnabled ? AnyShapeStyle(.tertiary) : AnyShapeStyle(Color.accentColor))
                .frame(width: 6, height: knob.height / 2 + travel * value)
            RoundedRectangle(cornerRadius: 5)
                .fill(Color(white: colorScheme == .dark ? 0.42 : 1))
                .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(.separator))
                .overlay(Rectangle().fill(.secondary).frame(height: 1).padding(.horizontal, 7))
                .shadow(color: .black.opacity(0.25), radius: 1.5, y: 1)
                .frame(width: knob.width, height: knob.height)
                .offset(y: -travel * value)
        }
        .frame(width: 44, height: height)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0).onChanged { drag in
                onChange(Volume.clamp(1 - Double((drag.location.y - knob.height / 2) / travel)))
            }
        )
        .simultaneousGesture(TapGesture(count: 2).onEnded { onChange(1) })
        .opacity(isEnabled ? 1 : 0.5)
        .accessibilityElement()
        .accessibilityLabel("Volume \(label)")
        .accessibilityValue("\(Volume.percent(value)) persen")
        .accessibilityAdjustableAction { direction in
            onChange(Volume.clamp(value + (direction == .increment ? 0.05 : -0.05)))
        }
    }
}
