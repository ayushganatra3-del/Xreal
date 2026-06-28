import SwiftUI
import AppKit

/// The Shortcuts settings pane: a master enable toggle, one recorder row per
/// `ShortcutAction`, and a reset-to-defaults action.
struct ShortcutsTabView: View {
    @EnvironmentObject var shortcuts: ShortcutManager

    var body: some View {
        Form {
            Section {
                Toggle("Enable global keyboard shortcuts", isOn: $shortcuts.isEnabled)
            } footer: {
                Text("Global shortcuts work even when DeskControl isn't the active app. They require at least one modifier key (⌃⌥⇧⌘).")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Shortcuts") {
                ForEach(ShortcutAction.allCases) { action in
                    shortcutRow(action)
                }
            }
            .disabled(!shortcuts.isEnabled)

            Section {
                Button("Reset to Defaults") {
                    shortcuts.resetToDefaults()
                }
            }
        }
        .formStyle(.grouped)
    }

    private func shortcutRow(_ action: ShortcutAction) -> some View {
        HStack(spacing: 10) {
            Label(action.title, systemImage: action.symbolName)
            Spacer()
            KeyRecorderField(action: action)
            Button {
                shortcuts.setBinding(nil, for: action)
            } label: {
                Image(systemName: "xmark.circle.fill")
            }
            .buttonStyle(.borderless)
            .foregroundStyle(.secondary)
            .help("Clear shortcut")
        }
    }
}

/// A button that records a key combo. Tapping it starts recording; the next
/// modified key-down is captured into the binding. A local `.keyDown` monitor is
/// installed only while recording and is always torn down afterward.
struct KeyRecorderField: View {
    @EnvironmentObject var shortcuts: ShortcutManager
    let action: ShortcutAction

    @State private var isRecording = false
    @State private var monitor: Any?

    var body: some View {
        Button {
            if isRecording { stopRecording() } else { startRecording() }
        } label: {
            Text(label)
                .frame(minWidth: 90)
                .monospacedDigit()
        }
        .buttonStyle(.bordered)
        .tint(isRecording ? .accentColor : nil)
        .onDisappear { stopRecording() }
    }

    private var label: String {
        if isRecording { return "Press keys…" }
        return shortcuts.binding(for: action)?.displayString ?? "Record shortcut"
    }

    private func startRecording() {
        isRecording = true
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            // Escape cancels without changing the binding.
            if event.keyCode == 0x35 {
                stopRecording()
                return nil
            }
            if let combo = KeyCombo(event: event) {
                shortcuts.setBinding(combo, for: action)
                stopRecording()
                return nil
            }
            // No modifier held: swallow the event and keep waiting.
            return nil
        }
    }

    private func stopRecording() {
        if let monitor {
            NSEvent.removeMonitor(monitor)
            self.monitor = nil
        }
        isRecording = false
    }
}

#if DEBUG
#Preview {
    ShortcutsTabView()
        .withAppEnvironment(.preview())
        .frame(width: 560, height: 460)
}
#endif
