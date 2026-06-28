import SwiftUI

/// The Display Controls tab: the primary control surface for the connected
/// glasses. All controls drive `DeviceManager` via custom `Binding`s rather than
/// mutating the value-type `settings` directly, so writes go through the
/// safety-gated transmit path.
struct ControlsTabView: View {
    @EnvironmentObject var device: DeviceManager

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if device.isReadOnly {
                    CalloutBanner(
                        kind: .warning,
                        message: "Read-only mode is on. Changes are saved locally only — v1 does not write to the hardware yet."
                    )
                }

                BrightnessSection()
                TintSection()
                GeometrySection()
                ModeSection()

                if let outcome = device.lastOutcome {
                    Text(outcome.message)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

#if DEBUG
#Preview {
    ControlsTabView()
        .withAppEnvironment(.preview())
        .frame(width: 600, height: 700)
}
#endif
