import SwiftUI

/// Sheet for creating or editing a `Profile`. Operates on a local copy of the
/// profile and its `DisplaySettings`; nothing is committed until "Save", which
/// calls back through `ProfileManager` (add for new profiles, update for edits).
///
/// The editor is intentionally self-contained and not tied to a connected
/// device: brightness uses a fixed level count so a profile can be authored even
/// with no glasses attached.
struct ProfileEditorView: View {
    /// Whether this editor is creating a brand-new profile (`add`) or editing an
    /// existing one (`update`). Drives the title and which manager method runs.
    enum Mode {
        case create
        case edit
    }

    let mode: Mode
    /// Called with the edited profile when the user taps Save.
    let onSave: (Profile) -> Void

    @Environment(\.dismiss) private var dismiss

    @State private var name: String
    @State private var symbolName: String
    @State private var settings: DisplaySettings

    /// Immutable facts carried over from the original profile.
    private let profileID: UUID
    private let isBuiltIn: Bool

    /// Brightness levels for the editor's slider. The editor isn't bound to a
    /// connected device, so we use the One Pro count as a stable reference.
    private let brightnessCount = XREALModel.onePro.capabilities.brightnessLevelCount

    /// A few SF Symbol presets offered as quick choices alongside the text field.
    private let symbolChoices = [
        "slider.horizontal.3", "chevron.left.forwardslash.chevron.right",
        "film", "books.vertical", "moon.stars", "airplane",
        "sun.max", "eye", "display", "gamecontroller",
    ]

    init(mode: Mode, profile: Profile, onSave: @escaping (Profile) -> Void) {
        self.mode = mode
        self.onSave = onSave
        self.profileID = profile.id
        self.isBuiltIn = profile.isBuiltIn
        _name = State(initialValue: profile.name)
        _symbolName = State(initialValue: profile.symbolName)
        _settings = State(initialValue: profile.settings)
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    identitySection
                    displaySection
                    placementSection
                }
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            Divider()
            footer
        }
        .frame(width: 460, height: 560)
    }

    // MARK: - Header / footer

    private var header: some View {
        HStack {
            Label(mode == .create ? "New Profile" : "Edit Profile",
                  systemImage: symbolName.isEmpty ? "slider.horizontal.3" : symbolName)
                .font(.title3.bold())
            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
    }

    private var footer: some View {
        HStack {
            Button("Cancel", role: .cancel) { dismiss() }
                .keyboardShortcut(.cancelAction)
            Spacer()
            Button("Save") { save() }
                .keyboardShortcut(.defaultAction)
                .buttonStyle(.borderedProminent)
                .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
    }

    // MARK: - Sections

    private var identitySection: some View {
        SectionCard("Profile", systemImage: "tag") {
            VStack(alignment: .leading, spacing: 12) {
                TextField("Name", text: $name)
                    .textFieldStyle(.roundedBorder)

                VStack(alignment: .leading, spacing: 6) {
                    Text("SF Symbol")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                    TextField("symbolName", text: $symbolName)
                        .textFieldStyle(.roundedBorder)
                    symbolPicker
                }

                if isBuiltIn {
                    CalloutBanner(
                        kind: .info,
                        message: "This is a built-in profile. Edits are kept; use “Reset built-ins” on the Profiles tab to restore the shipped defaults."
                    )
                }
            }
        }
    }

    private var symbolPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(symbolChoices, id: \.self) { choice in
                    Button {
                        symbolName = choice
                    } label: {
                        Image(systemName: choice)
                            .frame(width: 26, height: 26)
                            .background(
                                symbolName == choice ? Color.accentColor.opacity(0.25) : Color.secondary.opacity(0.12),
                                in: RoundedRectangle(cornerRadius: 6, style: .continuous)
                            )
                    }
                    .buttonStyle(.plain)
                    .help(choice)
                }
            }
            .padding(.vertical, 2)
        }
    }

    private var displaySection: some View {
        SectionCard("Display", systemImage: "sun.max") {
            VStack(alignment: .leading, spacing: 14) {
                LabeledSlider(
                    title: "Brightness",
                    systemImage: "sun.max.fill",
                    value: Binding(
                        get: { Double(settings.brightness) },
                        set: { settings.brightness = Int($0.rounded()) }
                    ),
                    range: 0...Double(max(brightnessCount - 1, 1)),
                    step: 1,
                    valueText: Format.brightnessPercent(level: settings.brightness, count: brightnessCount)
                )

                Picker("Tint", selection: $settings.tint) {
                    ForEach(TintLevel.allCases) { tint in
                        Text(tint.displayName).tag(tint)
                    }
                }
                .pickerStyle(.segmented)
            }
        }
    }

    private var placementSection: some View {
        SectionCard("Placement", systemImage: "rectangle.3.offgrid") {
            VStack(alignment: .leading, spacing: 14) {
                LabeledSlider(
                    title: "Screen size",
                    systemImage: "arrow.up.left.and.arrow.down.right",
                    value: $settings.screenSizeInches,
                    range: ScreenGeometry.minScreenSizeInches...XREALModel.onePro.capabilities.maxScreenSizeInches,
                    valueText: Format.inches(settings.screenSizeInches)
                )

                LabeledSlider(
                    title: "Distance",
                    systemImage: "arrow.left.and.right",
                    value: $settings.screenDistanceMeters,
                    range: ScreenGeometry.distanceRange,
                    valueText: Format.meters(settings.screenDistanceMeters)
                )

                LabeledSlider(
                    title: "Horizontal position",
                    systemImage: "arrow.left.and.right.square",
                    value: $settings.position.horizontal,
                    range: ScreenGeometry.positionRange,
                    valueText: String(format: "%+.2f", settings.position.horizontal)
                )

                LabeledSlider(
                    title: "Vertical position",
                    systemImage: "arrow.up.and.down.square",
                    value: $settings.position.vertical,
                    range: ScreenGeometry.positionRange,
                    valueText: String(format: "%+.2f", settings.position.vertical)
                )

                Picker("Mode", selection: Binding(
                    get: { settings.primaryMode },
                    set: { settings = settings.settingPrimaryMode($0) }
                )) {
                    ForEach(DisplayMode.allCases) { mode in
                        Text(mode.displayName).tag(mode)
                    }
                }
                .pickerStyle(.menu)
            }
        }
    }

    // MARK: - Save

    private func save() {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let symbol = symbolName.trimmingCharacters(in: .whitespacesAndNewlines)
        let edited = Profile(
            id: profileID,
            name: trimmed,
            symbolName: symbol.isEmpty ? "slider.horizontal.3" : symbol,
            isBuiltIn: isBuiltIn,
            settings: settings
        )
        onSave(edited)
        dismiss()
    }
}

#if DEBUG
#Preview("Edit") {
    ProfileEditorView(mode: .edit, profile: .coding) { _ in }
        .withAppEnvironment(.preview())
}

#Preview("Create") {
    ProfileEditorView(
        mode: .create,
        profile: Profile(name: "", symbolName: "slider.horizontal.3", settings: .default)
    ) { _ in }
        .withAppEnvironment(.preview())
}
#endif
