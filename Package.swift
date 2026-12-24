// swift-tools-version:5.9
import PackageDescription

// MixerDSP & MixerCore bisa dites di mana aja; app-nya cuma ada di macOS.
var products: [Product] = []
var targets: [Target] = [
    .target(name: "MixerDSP"),
    .target(name: "MixerCore"),
    .testTarget(name: "MixerCoreTests", dependencies: ["MixerCore", "MixerDSP"]),
]

#if os(macOS)
targets.append(.target(name: "MixerUpdate", dependencies: ["MixerCore"]))
targets.append(.testTarget(name: "MixerUpdateTests", dependencies: ["MixerCore", "MixerUpdate"]))
products.append(.executable(name: "MacOsAudioMixer", targets: ["MacOsAudioMixer"]))
targets.append(
    .executableTarget(
        name: "MacOsAudioMixer",
        dependencies: ["MixerCore", "MixerDSP", "MixerUpdate"],
        linkerSettings: [
            .linkedFramework("AppKit"),
            .linkedFramework("AudioToolbox"),
            .linkedFramework("CoreAudio"),
            .linkedFramework("SwiftUI"),
        ]
    )
)
#endif

let package = Package(
    name: "MacOsAudioMixer",
    platforms: [.macOS("14.2")],
    products: products,
    targets: targets
)
