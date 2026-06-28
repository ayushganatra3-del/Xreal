import SwiftUI
import AppKit

/// Tappable list of built-in and custom profiles. Applying a row calls
/// `ProfileManager.apply(_:)`; the currently active profile is highlighted.
struct MenuBarProfileList: View {
    @EnvironmentObject private var profiles: ProfileManager

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(profiles.builtInProfiles) { profile in
                row(for: profile)
            }

            if !profiles.customProfiles.isEmpty {
                Divider()
                    .padding(.vertical, 2)
                ForEach(profiles.customProfiles) { profile in
                    row(for: profile)
                }
            }
        }
    }

    private func row(for profile: Profile) -> some View {
        let isActive = profiles.activeProfileID == profile.id
        return Button {
            profiles.apply(profile)
        } label: {
            HStack(spacing: 8) {
                Image(systemName: profile.symbolName)
                    .frame(width: 18)
                    .foregroundStyle(isActive ? Color.accentColor : .secondary)
                Text(profile.name)
                    .foregroundStyle(.primary)
                Spacer(minLength: 8)
                if isActive {
                    Image(systemName: "checkmark")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.accentColor)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                isActive ? Color.accentColor.opacity(0.14) : Color.clear,
                in: RoundedRectangle(cornerRadius: 7, style: .continuous)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help("Apply the \(profile.name) profile")
    }
}

#if DEBUG
#Preview {
    MenuBarProfileList()
        .padding()
        .frame(width: 320)
        .withAppEnvironment(.preview())
}
#endif
