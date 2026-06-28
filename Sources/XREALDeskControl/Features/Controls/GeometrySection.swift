import SwiftUI

/// Virtual screen geometry: size, distance, and horizontal/vertical position.
/// Each slider drives a `DeviceManager` setter via a custom `Binding`; the
/// position sliders rebuild a whole `ScreenPosition` value on every change.
struct GeometrySection: View {
    @EnvironmentObject var device: DeviceManager

    var body: some View {
        let caps = device.capabilities
        let settings = device.settings

        SectionCard("Screen Geometry", systemImage: "rectangle.dashed") {
            VStack(alignment: .leading, spacing: 14) {
                LabeledSlider(
                    title: "Size",
                    systemImage: "arrow.up.left.and.arrow.down.right",
                    value: Binding(
                        get: { device.settings.screenSizeInches },
                        set: { device.setScreenSize($0) }
                    ),
                    range: ScreenGeometry.minScreenSizeInches...max(caps.maxScreenSizeInches, ScreenGeometry.minScreenSizeInches),
                    valueText: Format.inches(settings.screenSizeInches)
                )

                LabeledSlider(
                    title: "Distance",
                    systemImage: "ruler",
                    value: Binding(
                        get: { device.settings.screenDistanceMeters },
                        set: { device.setScreenDistance($0) }
                    ),
                    range: ScreenGeometry.distanceRange,
                    valueText: Format.meters(settings.screenDistanceMeters)
                )

                LabeledSlider(
                    title: "Horizontal",
                    systemImage: "arrow.left.and.right",
                    value: Binding(
                        get: { device.settings.position.horizontal },
                        set: { device.setScreenPosition(ScreenPosition(horizontal: $0, vertical: device.settings.position.vertical)) }
                    ),
                    range: ScreenGeometry.positionRange,
                    valueText: String(format: "%+.2f", settings.position.horizontal)
                )

                LabeledSlider(
                    title: "Vertical",
                    systemImage: "arrow.up.and.down",
                    value: Binding(
                        get: { device.settings.position.vertical },
                        set: { device.setScreenPosition(ScreenPosition(horizontal: device.settings.position.horizontal, vertical: $0)) }
                    ),
                    range: ScreenGeometry.positionRange,
                    valueText: String(format: "%+.2f", settings.position.vertical)
                )
            }
        }
    }
}

#if DEBUG
#Preview {
    GeometrySection()
        .withAppEnvironment(.preview())
        .padding()
        .frame(width: 520)
}
#endif
