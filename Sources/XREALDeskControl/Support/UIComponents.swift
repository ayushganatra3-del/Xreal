import SwiftUI

/// A titled card used to group related controls. Shared by the controls,
/// profiles, advanced, and setup panes so spacing/borders stay consistent.
struct SectionCard<Content: View>: View {
    let title: String
    var systemImage: String?
    var footnote: String?
    @ViewBuilder var content: () -> Content

    init(_ title: String, systemImage: String? = nil, footnote: String? = nil, @ViewBuilder content: @escaping () -> Content) {
        self.title = title
        self.systemImage = systemImage
        self.footnote = footnote
        self.content = content
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label {
                Text(title).font(.headline)
            } icon: {
                if let systemImage { Image(systemName: systemImage) }
            }
            content()
            if let footnote {
                Text(footnote)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.quaternary.opacity(0.4), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

/// A slider with a leading label/icon and a trailing value readout.
struct LabeledSlider: View {
    let title: String
    var systemImage: String?
    @Binding var value: Double
    let range: ClosedRange<Double>
    var step: Double?
    let valueText: String
    var isEnabled: Bool = true
    var disabledNote: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Label {
                    Text(title)
                } icon: {
                    if let systemImage { Image(systemName: systemImage) }
                }
                Spacer()
                Text(valueText)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            if let step {
                Slider(value: $value, in: range, step: step)
                    .disabled(!isEnabled)
            } else {
                Slider(value: $value, in: range)
                    .disabled(!isEnabled)
            }
            if !isEnabled, let disabledNote {
                Text(disabledNote)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .opacity(isEnabled ? 1 : 0.55)
    }
}

/// A key/value diagnostic row used in Setup and Advanced.
struct InfoRow: View {
    let label: String
    let value: String
    var monospaced: Bool = false

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label)
                .foregroundStyle(.secondary)
            Spacer(minLength: 12)
            Text(value)
                .multilineTextAlignment(.trailing)
                .textSelection(.enabled)
                .modifier(MonospacedIf(monospaced))
        }
        .font(.callout)
    }
}

private struct MonospacedIf: ViewModifier {
    let active: Bool
    init(_ active: Bool) { self.active = active }
    func body(content: Content) -> some View {
        if active { content.monospaced() } else { content }
    }
}

/// Small colored status pill, e.g. connection state or support tier.
struct StatusPill: View {
    let text: String
    let color: Color
    var systemImage: String?

    var body: some View {
        Label {
            Text(text)
        } icon: {
            if let systemImage { Image(systemName: systemImage) }
        }
        .font(.caption.weight(.medium))
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(color.opacity(0.18), in: Capsule())
        .foregroundStyle(color)
    }
}

/// A capability availability chip ("Tint ✓" / "Ultrawide ✕").
struct CapabilityBadge: View {
    let text: String
    let isAvailable: Bool

    var body: some View {
        StatusPill(
            text: text,
            color: isAvailable ? .green : .secondary,
            systemImage: isAvailable ? "checkmark" : "minus"
        )
    }
}

/// Inline callout banner for info, warnings, and dangerous-action notices.
struct CalloutBanner: View {
    enum Kind {
        case info, warning, danger

        var color: Color {
            switch self {
            case .info:    return .accentColor
            case .warning: return .orange
            case .danger:  return .red
            }
        }

        var symbolName: String {
            switch self {
            case .info:    return "info.circle.fill"
            case .warning: return "exclamationmark.triangle.fill"
            case .danger:  return "exclamationmark.octagon.fill"
            }
        }
    }

    let kind: Kind
    let message: String

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: kind.symbolName)
                .foregroundStyle(kind.color)
            Text(message)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .font(.callout)
        .padding(10)
        .background(kind.color.opacity(0.12), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}
