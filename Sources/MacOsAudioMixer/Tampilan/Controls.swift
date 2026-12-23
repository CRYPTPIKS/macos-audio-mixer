import MixerCore
import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB, red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255)
    }
}

// MARK: Geser volume

private struct VolumeAccessibility: ViewModifier {
    let channel: Channel

    func body(content: Content) -> some View {
        content
            .disabled(channel.volume == nil)
            .help(channel.volume == nil ? "\(channel.output) nggak bisa diatur volumenya dari Mac" : "")
            .accessibilityElement()
            .accessibilityLabel("Volume \(channel.name)")
            .accessibilityValue("\(channel.percent) persen")
            .accessibilityAdjustableAction { direction in
                channel.setVolume(Volume.clamp(channel.level + (direction == .increment ? 0.05 : -0.05)))
            }
    }
}

/// Bikin gambar apa pun jadi fader. Knob dipegang di mana aja nggak loncat; klik di luar knob = lompat ke
/// situ; klik dua kali = 100%.
private struct FaderDrag: ViewModifier {
    let channel: Channel
    let length: CGFloat
    let knob: CGFloat
    let axis: Axis
    /// Jarak titik pegang dari tengah knob.
    @State private var grab: CGFloat?

    func body(content: Content) -> some View {
        content
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { drag in
                        let start = along(drag.startLocation)
                        let center = knob / 2 + channel.offset(in: length - knob)
                        let grab: CGFloat = self.grab ?? (abs(start - center) <= knob / 2 ? start - center : 0)
                        self.grab = grab
                        channel.setVolume(
                            Volume.position(
                                at: Double(along(drag.location) - grab), length: Double(length), knob: Double(knob)))
                    }
                    .onEnded { _ in grab = nil }
            )
            .simultaneousGesture(TapGesture(count: 2).onEnded { channel.setVolume(1) })
            .modifier(VolumeAccessibility(channel: channel))
    }

    private func along(_ point: CGPoint) -> CGFloat {
        axis == .vertical ? length - point.y : point.x
    }
}

/// Kenop putar: geser naik/turun, 160 pt = 0 sampai 100%.
private struct KnobDrag: ViewModifier {
    let channel: Channel
    @State private var start: Double?

    func body(content: Content) -> some View {
        content
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 1)
                    .onChanged { drag in
                        let start = self.start ?? channel.level
                        self.start = start
                        channel.setVolume(Volume.clamp(start - Double(drag.translation.height) / 160))
                    }
                    .onEnded { _ in start = nil }
            )
            .simultaneousGesture(TapGesture(count: 2).onEnded { channel.setVolume(1) })
            .modifier(VolumeAccessibility(channel: channel))
    }
}

extension View {
    func fader(_ channel: Channel, length: CGFloat, knob: CGFloat = 0, axis: Axis = .vertical) -> some View {
        modifier(FaderDrag(channel: channel, length: length, knob: knob, axis: axis))
    }

    func rotaryKnob(_ channel: Channel) -> some View {
        modifier(KnobDrag(channel: channel))
    }
}

// MARK: Potongan yang dipakai semua tema

struct ChannelIcon: View {
    let channel: Channel
    let size: CGFloat

    var body: some View {
        Group {
            if let icon = channel.icon {
                Image(nsImage: icon.image).resizable()
            } else {
                Image(systemName: "hifispeaker.2.fill").font(.system(size: size * 0.62))
            }
        }
        .frame(width: size, height: size)
        .opacity(channel.isPlaying ? 1 : 0.5)
        .overlay(alignment: .bottomTrailing) {
            if let error = channel.error {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 12))
                    .foregroundStyle(.yellow)
                    .help(error)
            }
        }
    }
}

struct ChannelName: View {
    let channel: Channel

    var body: some View {
        Text(channel.name)
            .lineLimit(1)
            .truncationMode(.middle)
            .help(channel.name)
    }
}

struct MuteButton<Label: View>: View {
    let channel: Channel
    @ViewBuilder let label: Label

    var body: some View {
        Button(action: channel.toggleMute) { label.contentShape(Rectangle()) }
            .buttonStyle(.plain)
            .disabled(!channel.canMute)
            .help(channel.muted ? "Nyalain suara" : "Bisukan")
            .accessibilityLabel(channel.muted ? "Nyalain suara \(channel.name)" : "Bisukan \(channel.name)")
    }
}

/// Nama output, diklik buat ganti. Di Master, ini ngeganti output utama macOS.
struct OutputPicker: View {
    let channel: Channel

    var body: some View {
        if let outputs = channel.outputs {
            Menu {
                Picker("Output", selection: Binding(get: { outputs.selected }, set: outputs.select)) {
                    if outputs.followsSystem { Text("Ikut sistem").tag(String?.none) }
                    ForEach(outputs.devices) { Text($0.name).tag(String?.some($0.id)) }
                }
                .pickerStyle(.inline)
                .labelsHidden()
            } label: {
                HStack(spacing: 3) {
                    name
                    Image(systemName: "chevron.down").font(.system(size: 7, weight: .bold))
                }
                .contentShape(Rectangle())
            }
            .menuStyle(.button)
            .buttonStyle(.plain)
            .menuIndicator(.hidden)
            .help("Output \(channel.name): \(channel.output)")
        } else {
            name.help(channel.output)
        }
    }

    private var name: some View {
        Text(channel.output).lineLimit(1)
    }
}

/// Latar tembus pandang yang nge-blur isi layar di belakang jendela.
struct BehindWindowBlur: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .popover
        view.blendingMode = .behindWindow
        view.state = .active
        return view
    }

    func updateNSView(_ view: NSVisualEffectView, context: Context) {}
}
