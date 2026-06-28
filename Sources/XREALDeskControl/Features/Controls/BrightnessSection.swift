import SwiftUI

/// Brightness control. Maps the device's discrete `Int` brightness level onto the
/// `Double`-based `LabeledSlider`, writing back through `DeviceManager.setBrightness`.
struct BrightnessSection: View {
    @EnvironmentObject var device: DeviceManager

    var body: some View {
        let caps = device.capabilities
        let count = caps.brightnessLevelCount
        // Valid levels are 0...(count - 1). Guard against count < 2 so the slider
        // range stays valid even on models without a usable brightness scale.
        let upper = Double(max(count - 1, 0))
        let level = device.settings.brightness

        SectionCard("Brightness", systemImage: "sun.max") {
            LabeledSlider(
                title: "Level",
                systemImage: "sun.max.fill",
                value: Binding(
                    get: { Double(device.settings.brightness) },
                    set: { device.setBrightness(Int($0.rounded())) }
                ),
                range: 0...max(upper, 1),
                step: 1,
                valueText: "\(caps.brightnessPercent(level)) · \(Format.brightnessLevel(level: level, count: count))",
                isEnabled: caps.supportsBrightness,
                disabledNote: "This model doesn't expose a brightness control."
            )
        }
    }
}

#if DEBUG
#Preview {
    BrightnessSection()
        .withAppEnvironment(.preview())
        .padding()
        .frame(width: 520)
}
#endif
