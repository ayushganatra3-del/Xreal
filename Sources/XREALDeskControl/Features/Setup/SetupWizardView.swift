import SwiftUI

/// First-run setup wizard, shown in its own window. Walks the user through
/// safety, device detection, firmware status, a recommended profile, and a
/// controls explainer, then records completion in `PreferencesStore`.
///
/// The wizard only reads device state and applies a recommended profile via the
/// managers; it never mutates `device.settings` or the profile arrays directly.
struct SetupWizardView: View {
    @EnvironmentObject var device: DeviceManager
    @EnvironmentObject var profiles: ProfileManager
    @EnvironmentObject var preferences: PreferencesStore

    @Environment(\.dismiss) private var dismiss

    /// Ordered steps of the wizard.
    enum Step: Int, CaseIterable {
        case welcome
        case detect
        case firmware
        case recommended
        case controls

        var title: String {
            switch self {
            case .welcome:     return "Welcome"
            case .detect:      return "Detect your glasses"
            case .firmware:    return "Firmware"
            case .recommended: return "Recommended settings"
            case .controls:    return "Using the controls"
            }
        }

        var symbolName: String {
            switch self {
            case .welcome:     return "hand.wave"
            case .detect:      return "eyeglasses"
            case .firmware:    return "cpu"
            case .recommended: return "wand.and.stars"
            case .controls:    return "slider.horizontal.3"
            }
        }
    }

    @State private var stepIndex = 0

    private var step: Step { Step(rawValue: stepIndex) ?? .welcome }
    private var isFirst: Bool { stepIndex == 0 }
    private var isLast: Bool { stepIndex == Step.allCases.count - 1 }

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            ScrollView {
                content
                    .padding(24)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            Divider()
            footer
        }
        .frame(width: 560, height: 600)
    }

    // MARK: - Chrome

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                Image(systemName: step.symbolName)
                    .font(.system(size: 28))
                    .foregroundStyle(.tint)
                VStack(alignment: .leading, spacing: 2) {
                    Text(step.title).font(.title2.bold())
                    Text("Step \(stepIndex + 1) of \(Step.allCases.count)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            ProgressView(value: Double(stepIndex + 1), total: Double(Step.allCases.count))
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 16)
    }

    private var footer: some View {
        HStack {
            Button("Back") { goBack() }
                .disabled(isFirst)

            Spacer()

            if isLast {
                Button("Finish") { finish() }
                    .keyboardShortcut(.defaultAction)
                    .buttonStyle(.borderedProminent)
            } else {
                Button("Continue") { goForward() }
                    .keyboardShortcut(.defaultAction)
                    .buttonStyle(.borderedProminent)
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 16)
    }

    // MARK: - Step content

    @ViewBuilder
    private var content: some View {
        switch step {
        case .welcome:     welcomeStep
        case .detect:      detectStep
        case .firmware:    firmwareStep
        case .recommended: recommendedStep
        case .controls:    controlsStep
        }
    }

    private var welcomeStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("DeskControl is a safe, third-party companion for your XREAL glasses. Let's get set up.")
                .font(.title3)
                .fixedSize(horizontal: false, vertical: true)

            SectionCard("Your safety comes first", systemImage: "checkmark.shield") {
                VStack(alignment: .leading, spacing: 8) {
                    bullet("Starts read-only on every launch — nothing is written to the glasses until you opt in.")
                    bullet("No firmware flashing, ever.")
                    bullet("No hidden writes: every change is something you trigger.")
                    bullet("Experimental commands always ask for confirmation first.")
                }
            }

            CalloutBanner(
                kind: .info,
                message: "XREAL's on-device protocol isn't publicly documented, so v1 is an experimental, read-only control surface. It tracks and saves your desired settings but does not write them to the hardware."
            )
        }
    }

    @ViewBuilder
    private var detectStep: some View {
        switch device.connectionState {
        case let .connected(info):
            VStack(alignment: .leading, spacing: 16) {
                SectionCard("Detected", systemImage: "eyeglasses") {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text(info.displayName).font(.title3.bold())
                            StatusPill(
                                text: info.supportTier.label,
                                color: info.supportTier.color,
                                systemImage: "checkmark.seal"
                            )
                            Spacer()
                        }
                        InfoRow(label: "USB", value: info.usbIdentifier.description, monospaced: true)
                        InfoRow(label: "Manufacturer", value: info.manufacturer)
                        InfoRow(label: "Product", value: info.productName)
                        InfoRow(label: "Serial", value: info.serialNumber ?? "—", monospaced: true)
                    }
                }
                if info.supportTier == .compatible {
                    CalloutBanner(
                        kind: .info,
                        message: "This is an Air-series model. It's detected and usable, but spatial features are host-driven and some controls won't apply."
                    )
                }
            }

        case .scanning, .disconnected:
            VStack(alignment: .leading, spacing: 16) {
                SectionCard("Plug in your glasses", systemImage: "cable.connector") {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Plug in your XREAL glasses via USB-C. DeskControl will detect them automatically.")
                            .fixedSize(horizontal: false, vertical: true)
                        HStack(spacing: 8) {
                            ProgressView()
                                .controlSize(.small)
                            Text("Looking for glasses…")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                Text("You can continue without glasses connected — DeskControl still works as a planning surface.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

        case let .unsupported(identifier):
            VStack(alignment: .leading, spacing: 16) {
                CalloutBanner(
                    kind: .warning,
                    message: "An XREAL device was found but its product ID isn't recognized, so controls are disabled. You can still explore the app."
                )
                SectionCard("Unrecognized device", systemImage: "questionmark.circle") {
                    InfoRow(label: "USB", value: identifier.description, monospaced: true)
                }
            }

        case let .error(message):
            CalloutBanner(kind: .danger, message: "Couldn't read the connected device: \(message)")
        }
    }

    private var firmwareStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionCard("Firmware", systemImage: "cpu") {
                InfoRow(
                    label: "Reported version",
                    value: device.deviceInfo?.firmwareVersion ?? "Unknown (read-only mode)",
                    monospaced: true
                )
            }
            CalloutBanner(
                kind: .info,
                message: "v1 doesn't read firmware from the glasses yet — the on-device protocol isn't documented. The version stays unknown until a read command is verified safe."
            )
        }
    }

    private var recommendedStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("DeskControl can apply a sensible starting profile so you have a good baseline. You can change everything later on the Profiles tab.")
                .fixedSize(horizontal: false, vertical: true)

            SectionCard("Recommended profile", systemImage: "wand.and.stars") {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 10) {
                        Image(systemName: recommendedProfile.symbolName)
                            .font(.title3)
                            .foregroundStyle(.tint)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(recommendedProfile.name).font(.headline)
                            Text(recommendedRationale)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer()
                    }
                    Button {
                        profiles.apply(recommendedProfile)
                    } label: {
                        Label("Apply “\(recommendedProfile.name)”", systemImage: "checkmark.circle")
                    }
                    .buttonStyle(.borderedProminent)
                }
            }

            if device.isReadOnly {
                CalloutBanner(
                    kind: .info,
                    message: "Read-only mode is on, so applying a profile updates DeskControl's saved settings without writing to the glasses."
                )
            }
        }
    }

    private var controlsStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("You're all set. Here's a quick tour of the controls.")
                .font(.title3)

            SectionCard("What you can adjust", systemImage: "slider.horizontal.3") {
                VStack(alignment: .leading, spacing: 8) {
                    bullet("Brightness — a discrete level shown as a percentage.")
                    bullet("Tint — Clear, Shade, or Theatre electrochromic dimming on supported models.")
                    bullet("Modes — Follow, Anchored, Side View, and Ultrawide placement.")
                    bullet("Profiles — save and switch between named settings bundles.")
                }
            }

            SectionCard("Keyboard shortcuts", systemImage: "keyboard") {
                VStack(alignment: .leading, spacing: 8) {
                    bullet("Increase / decrease brightness.")
                    bullet("Cycle tint and toggle Movie mode.")
                    bullet("Recenter the screen and toggle transparency.")
                    Text("Customize these in Settings → Shortcuts.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    // MARK: - Helpers

    /// One-series glasses get the Coding profile; otherwise Movie.
    private var recommendedProfile: Profile {
        if let model = device.deviceInfo?.model, model.family == .one {
            return .coding
        }
        return .movie
    }

    private var recommendedRationale: String {
        if device.deviceInfo?.model.family == .one {
            return "A comfortable, anchored desk setup tuned for reading and code."
        }
        return "A larger, dimmer, theatre-tinted layout that suits media playback."
    }

    private func bullet(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "circle.fill").font(.system(size: 5)).padding(.top, 6)
            Text(text).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }

    // MARK: - Navigation

    private func goBack() {
        guard stepIndex > 0 else { return }
        stepIndex -= 1
    }

    private func goForward() {
        guard stepIndex < Step.allCases.count - 1 else { return }
        stepIndex += 1
    }

    private func finish() {
        preferences.hasCompletedSetup = true
        dismiss()
    }
}

#if DEBUG
#Preview("Connected") {
    SetupWizardView()
        .withAppEnvironment(.preview())
}

#Preview("Disconnected") {
    SetupWizardView()
        .withAppEnvironment(.preview(connected: false))
}
#endif
