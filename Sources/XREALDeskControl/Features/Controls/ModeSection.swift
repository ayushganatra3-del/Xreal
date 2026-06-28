import SwiftUI

/// Primary display mode picker plus capability-gated feature toggles and a
/// recenter action. The mode picker reflects `settings.primaryMode` and writes
/// back through `setPrimaryMode`; each toggle disables itself with a note when
/// the matching capability flag is false.
struct ModeSection: View {
    @EnvironmentObject var device: DeviceManager

    var body: some View {
        let caps = device.capabilities
        let settings = device.settings

        SectionCard("Modes", systemImage: "square.stack.3d.up") {
            VStack(alignment: .leading, spacing: 12) {
                Picker(
                    "Primary mode",
                    selection: Binding(
                        get: { device.settings.primaryMode },
                        set: { device.setPrimaryMode($0) }
                    )
                ) {
                    ForEach(caps.supportedModes) { mode in
                        Label(mode.displayName, systemImage: mode.symbolName).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .disabled(caps.supportedModes.isEmpty)

                Divider()

                featureToggle(
                    title: "Anchor",
                    systemImage: "pin.fill",
                    isOn: settings.anchored,
                    isAvailable: caps.supportsOnboard3DoF,
                    note: "On-device anchoring isn't supported on this model.",
                    set: { device.setAnchored($0) }
                )

                featureToggle(
                    title: "Side View",
                    systemImage: "rectangle.inset.topright.filled",
                    isOn: settings.sideViewEnabled,
                    isAvailable: caps.supportsSideView,
                    note: "Side View isn't supported on this model.",
                    set: { device.setSideView($0) }
                )

                featureToggle(
                    title: "Ultrawide",
                    systemImage: "rectangle.expand.vertical",
                    isOn: settings.ultrawideEnabled,
                    isAvailable: caps.supportsUltrawide,
                    note: "Ultrawide isn't supported on this model.",
                    set: { device.setUltrawide($0) }
                )

                Divider()

                Button {
                    device.recenter()
                } label: {
                    Label("Recenter", systemImage: "scope")
                }
            }
        }
    }

    @ViewBuilder
    private func featureToggle(
        title: String,
        systemImage: String,
        isOn: Bool,
        isAvailable: Bool,
        note: String,
        set: @escaping (Bool) -> Void
    ) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Toggle(isOn: Binding(get: { isOn }, set: set)) {
                Label(title, systemImage: systemImage)
            }
            .disabled(!isAvailable)
            if !isAvailable {
                Text(note)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .opacity(isAvailable ? 1 : 0.55)
    }
}

#if DEBUG
#Preview {
    ModeSection()
        .withAppEnvironment(.preview())
        .padding()
        .frame(width: 520)
}
#endif
