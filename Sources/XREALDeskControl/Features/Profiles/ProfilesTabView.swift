import SwiftUI

/// Profiles tab: lists the built-in and custom profiles, highlights the active
/// one, and offers per-row Apply / Edit / Duplicate / Delete plus toolbar
/// actions for creating, capturing, and resetting profiles.
///
/// All mutations go through `ProfileManager`; the arrays are never touched
/// directly.
struct ProfilesTabView: View {
    @EnvironmentObject var profiles: ProfileManager

    /// Drives the editor sheet. `nil` when closed.
    @State private var editorTarget: EditorTarget?
    /// Drives the "save current settings as profile" name prompt.
    @State private var showSavePrompt = false
    @State private var saveName = ""

    /// Identifies whether the editor is creating or editing, carrying the seed.
    private struct EditorTarget: Identifiable {
        let id = UUID()
        let mode: ProfileEditorView.Mode
        let profile: Profile
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                toolbar

                profileSection(
                    title: "Built-in",
                    systemImage: "shippingbox",
                    footnote: "Shipped with DeskControl. They can be edited or duplicated; use “Reset built-ins” to restore defaults.",
                    items: profiles.builtInProfiles
                )

                profileSection(
                    title: "Custom",
                    systemImage: "person.crop.circle",
                    footnote: profiles.customProfiles.isEmpty ? "No custom profiles yet. Create one or save your current settings." : nil,
                    items: profiles.customProfiles
                )
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .sheet(item: $editorTarget) { target in
            ProfileEditorView(mode: target.mode, profile: target.profile) { edited in
                switch target.mode {
                case .create: profiles.add(edited)
                case .edit:   profiles.update(edited)
                }
            }
        }
        .alert("Save current settings as profile", isPresented: $showSavePrompt) {
            TextField("Profile name", text: $saveName)
            Button("Cancel", role: .cancel) { saveName = "" }
            Button("Save") {
                let trimmed = saveName.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty { profiles.saveCurrentAsProfile(name: trimmed) }
                saveName = ""
            }
        } message: {
            Text("Captures the live display settings as a new custom profile.")
        }
    }

    // MARK: - Toolbar

    private var toolbar: some View {
        HStack(spacing: 10) {
            Button {
                editorTarget = EditorTarget(
                    mode: .create,
                    profile: Profile(name: "", symbolName: "slider.horizontal.3", settings: .default)
                )
            } label: {
                Label("New Profile", systemImage: "plus")
            }

            Button {
                saveName = ""
                showSavePrompt = true
            } label: {
                Label("Save current settings as profile…", systemImage: "square.and.arrow.down")
            }

            Spacer()

            Button(role: .destructive) {
                profiles.resetBuiltIns()
            } label: {
                Label("Reset built-ins", systemImage: "arrow.counterclockwise")
            }
        }
    }

    // MARK: - Sections

    @ViewBuilder
    private func profileSection(title: String, systemImage: String, footnote: String?, items: [Profile]) -> some View {
        SectionCard(title, systemImage: systemImage, footnote: footnote) {
            if items.isEmpty {
                Text("Nothing here yet.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            } else {
                VStack(spacing: 8) {
                    ForEach(items) { profile in
                        ProfileRow(
                            profile: profile,
                            isActive: profile.id == profiles.activeProfileID,
                            onApply: { profiles.apply(profile) },
                            onEdit: { editorTarget = EditorTarget(mode: .edit, profile: profile) },
                            onDuplicate: { profiles.duplicate(profile) },
                            onDelete: { profiles.delete(profile) }
                        )
                    }
                }
            }
        }
    }
}

/// A single profile row: icon, name, a short settings summary, and actions.
private struct ProfileRow: View {
    let profile: Profile
    let isActive: Bool
    let onApply: () -> Void
    let onEdit: () -> Void
    let onDuplicate: () -> Void
    let onDelete: () -> Void

    /// Brightness shown device-independently using the One Pro level count, since
    /// the row isn't tied to a connected device.
    private var summary: String {
        let s = profile.settings
        let brightness = Format.brightnessPercent(
            level: s.brightness,
            count: XREALModel.onePro.capabilities.brightnessLevelCount
        )
        return "\(brightness) · \(s.tint.displayName) · \(s.primaryMode.displayName)"
    }

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: profile.symbolName)
                .font(.title3)
                .frame(width: 28)
                .foregroundStyle(.tint)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 8) {
                    Text(profile.name).font(.headline)
                    if isActive {
                        StatusPill(text: "Active", color: .green, systemImage: "checkmark.circle.fill")
                    }
                }
                Text(summary)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 8)

            Button("Apply", action: onApply)
                .buttonStyle(.borderedProminent)

            Menu {
                Button { onEdit() } label: { Label("Edit…", systemImage: "pencil") }
                Button { onDuplicate() } label: { Label("Duplicate", systemImage: "plus.square.on.square") }
                if !profile.isBuiltIn {
                    Divider()
                    Button(role: .destructive) { onDelete() } label: { Label("Delete", systemImage: "trash") }
                }
            } label: {
                Image(systemName: "ellipsis.circle")
            }
            .menuStyle(.borderlessButton)
            .frame(width: 28)
        }
        .padding(10)
        .background(
            (isActive ? Color.accentColor.opacity(0.12) : Color.secondary.opacity(0.06)),
            in: RoundedRectangle(cornerRadius: 8, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(isActive ? Color.accentColor.opacity(0.5) : .clear, lineWidth: 1)
        )
    }
}

#if DEBUG
#Preview {
    ProfilesTabView()
        .withAppEnvironment(.preview())
        .frame(width: 640, height: 560)
}
#endif
