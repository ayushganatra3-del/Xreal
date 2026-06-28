import SwiftUI

/// Electrochromic tint selector. Renders a button per available `TintLevel`, each
/// showing the level name and a preview swatch using `previewOpacity`.
struct TintSection: View {
    @EnvironmentObject var device: DeviceManager

    var body: some View {
        let caps = device.capabilities

        SectionCard("Tint", systemImage: "moonphase.waning.crescent") {
            if caps.supportsTint {
                let selected = device.settings.tint
                HStack(spacing: 8) {
                    ForEach(caps.tintLevels) { level in
                        tintButton(level, isSelected: level == selected)
                    }
                }
            } else {
                Text("Not available on this model.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func tintButton(_ level: TintLevel, isSelected: Bool) -> some View {
        Button {
            device.setTint(level)
        } label: {
            VStack(spacing: 6) {
                ZStack {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(.gray.opacity(0.25))
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(Color.black.opacity(level.previewOpacity))
                    Image(systemName: level.symbolName)
                        .foregroundStyle(level.previewOpacity > 0.5 ? .white : .primary)
                }
                .frame(height: 36)

                Text(level.displayName)
                    .font(.caption)
            }
            .padding(6)
            .frame(maxWidth: .infinity)
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(isSelected ? Color.accentColor : .clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
        .help(level.detail)
    }
}

#if DEBUG
#Preview {
    TintSection()
        .withAppEnvironment(.preview())
        .padding()
        .frame(width: 520)
}
#endif
