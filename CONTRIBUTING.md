# Contributing to XREAL DeskControl

Thanks for helping. DeskControl is a native SwiftUI + AppKit menu-bar app (macOS 14, Swift 5.9, no third-party packages). Please read the **Safety invariants** below before writing any code that touches the device layer — they are the whole point of the project.

## Building

The Xcode project is **generated** with [XcodeGen](https://github.com/yonimdo/XcodeGen) and is **git-ignored** — never commit `XREALDeskControl.xcodeproj`.

```sh
brew install xcodegen          # one-time
cd path/to/Xreal
xcodegen generate              # (re)generate the project from project.yml
open XREALDeskControl.xcodeproj
```

Build & run the **`XREALDeskControl`** scheme. Run the `XREALDeskControlTests` target for the test suite. The app runs **unsandboxed** (`ENABLE_APP_SANDBOX = NO`) so `IOHIDManager` can enumerate USB HID devices; do not enable the sandbox without reworking the transport (see `docs/PROTOCOL.md`).

Whenever you add, move, or rename a source file, edit `project.yml` if needed and re-run `xcodegen generate`.

## Where things live

The layout mirrors the runtime architecture (full map in `docs/ARCHITECTURE.md`):

```
Sources/XREALDeskControl/
├── Models/        Value types (XREALModel, DisplaySettings, capabilities, …)
├── Device/        HID + command-set layer (HIDTransport, DeviceManager, DeviceCommandSet)
├── Controllers/   ProfileManager, SettingsStore, PreferencesStore
├── Shortcuts/     HotKeyCenter, ShortcutManager, ShortcutAction, KeyCombo
├── Logging/       AppLog, DebugLogExporter
├── Features/      SwiftUI views (MenuBar/, Controls/, About/)
├── Support/       Shared UI components + Format helpers
└── App/           @main, AppEnvironment (DI), settings scene, Info.plist, entitlements
```

Reuse the shared building blocks in `Support/` (`SectionCard`, `LabeledSlider`, `InfoRow`, `StatusPill`, `CapabilityBadge`, `CalloutBanner`, `Format.*`) rather than reimplementing them. Controllers reach views via `@EnvironmentObject`; they are constructed and injected by `AppEnvironment`.

## Safety invariants you MUST preserve

These are non-negotiable. A change that weakens any of them will not be accepted.

1. **Read-only by default, never persisted.** `DeviceManager.isReadOnly` must default to `true` on every launch and must never be written to `SettingsStore` (or any persistence). The app must never silently resume writing after a restart.
2. **No hidden writes.** Routine UI changes must use `WriteOptions.default` (which never overrides read-only). Do not add code paths that write to the glasses without going through the `DeviceManager` safety gate.
3. **Experimental writes require explicit confirmation.** The only path that bypasses read-only is `runExperimental(_:confirmed:)`, and it must keep requiring `confirmed: true` after a user confirmation. Keep the *Confirm experimental* preference defaulting on.
4. **No firmware flashing.** Do not add any firmware write/flash path in v1.
5. **Flag unsupported hardware honestly.** Unknown product IDs on the XREAL vendor must surface as `ConnectionState.unsupported`, not be coerced into a known model. Mark Air-series as `compatible`, One-series as `recommended`.
6. **Be honest in the UI.** Use `TransmitOutcome` / `didReachHardware` so the UI never implies a change reached hardware when it didn't.

## The command-set extension point

The verified control protocol — the one missing piece in v1 — plugs in at exactly one seam, with **no UI changes required**:

1. Implement the `DeviceCommandSet` protocol (e.g. `struct XREALOneCommandSet: DeviceCommandSet`) in `Device/`, returning real `[HIDFrame]`s from `frames(for:model:)` and keeping `canEncode` in sync. Throw `DeviceError.commandUnsupported` for commands a model genuinely cannot perform.
2. Return your set from the **`commandSetProvider`** closure passed to `DeviceManager` (wire it in `AppEnvironment.live()`; today it falls back to the `ReadOnlyCommandSet` default).

`DeviceManager` already handles clamping, validation, the read-only/experimental gate, logging, and routing frames to `HIDTransport.send`. Until a protocol is verified against real hardware (check raw IDs in the Advanced tab), leave the default `ReadOnlyCommandSet` in place. See `docs/PROTOCOL.md` for the full rationale.

## Disclaimer

DeskControl is an independent, third-party project and is not affiliated with or endorsed by XREAL.
