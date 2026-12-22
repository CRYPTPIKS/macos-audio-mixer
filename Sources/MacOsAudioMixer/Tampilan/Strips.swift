import MixerCore
import SwiftUI

/// Kerangka satu kolom mixer: ikon, nama, fader, persen, mute, output.
struct Strip<Icon: View, Output: View>: View {
    let name: String
    let volume: Double?
    let muted: Bool
    var canMute = true
    let onVolume: (Double) -> Void
    let onMute: () -> Void
    @ViewBuilder let icon: Icon
    @ViewBuilder let output: Output

    var body: some View {
        VStack(spacing: 8) {
            icon.frame(width: 32, height: 32)
            Text(name)
                .font(.caption.weight(.medium))
                .lineLimit(1)
                .truncationMode(.middle)
                .help(name)
            Fader(label: name, value: volume ?? 1, dimmed: muted, onChange: onVolume)
                .disabled(volume == nil)
            Text(volume.map { "\(Volume.percent($0))%" } ?? "–")
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
            Button(action: onMute) {
                Image(systemName: muted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                    .frame(width: 18, height: 14)
                    .foregroundStyle(muted ? Color.red : Color.primary)
            }
            .disabled(!canMute)
            .help(muted ? "Nyalain suara" : "Bisukan")
            .accessibilityLabel(muted ? "Nyalain suara \(name)" : "Bisukan \(name)")
            output.frame(height: 22).padding(.horizontal, 6)
        }
        .frame(width: 92)
        .padding(.vertical, 10)
    }
}

struct MasterStrip: View {
    @ObservedObject var model: MixerModel
    let master: MasterState

    var body: some View {
        Strip(
            name: "Master", volume: master.volume, muted: master.muted, canMute: master.canMute,
            onVolume: model.setMaster(volume:), onMute: model.toggleMasterMute
        ) {
            Image(systemName: "hifispeaker.2.fill").font(.system(size: 22)).foregroundStyle(.secondary)
        } output: {
            Text(master.deviceName)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.middle)
        }
        .help(master.volume == nil
            ? "\(master.deviceName) nggak bisa diatur volumenya dari Mac"
            : "Volume \(master.deviceName)")
    }
}

struct AppStrip: View {
    @ObservedObject var model: MixerModel
    let app: AudioApp

    var body: some View {
        let setting = model.setting(for: app)
        Strip(
            name: app.name, volume: setting.volume, muted: setting.muted,
            onVolume: { volume in model.update(app) { $0.volume = volume } },
            onMute: { model.update(app) { $0.muted.toggle() } }
        ) {
            Image(nsImage: model.icon(for: app))
                .resizable()
                .opacity(app.isPlaying ? 1 : 0.5)
                .overlay(alignment: .bottomTrailing) {
                    if let error = model.snapshot.errors[app.id] {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(.yellow)
                            .help(error)
                    }
                }
        } output: {
            Menu {
                Picker("Output", selection: Binding(
                    get: { setting.outputID },
                    set: { id in model.update(app) { $0.outputID = id } }
                )) {
                    Text("Ikut sistem").tag(String?.none)
                    ForEach(model.snapshot.devices) { Text($0.name).tag(String?.some($0.id)) }
                }
                .pickerStyle(.inline)
                .labelsHidden()
            } label: {
                Text(model.outputLabel(for: app)).font(.caption2).lineLimit(1)
            }
            .menuStyle(.borderlessButton)
            .help("Output \(app.name): \(model.outputLabel(for: app))")
        }
    }
}
