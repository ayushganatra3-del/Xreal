# Architecture

DeskControl is a pure SwiftUI + AppKit menu-bar app (macOS 14, Swift 5.9, no third-party packages). Every long-lived controller is owned by a single `AppEnvironment` and injected into the SwiftUI view tree as `@EnvironmentObject`. Views express *intent*; one object (`DeviceManager`) owns the safety gate and the device connection.

## Module map

```
Sources/XREALDeskControl/
├── Models/            Value types: the domain model
│   ├── XREALModel.swift          model enum + XREALModelRegistry (VID/PID table)
│   ├── USBIdentifier.swift       vendorID / productID + hex helpers
│   ├── DeviceInfo.swift          static device facts + supportTier
│   ├── DeviceCapabilities.swift  per-model capability matrix
│   ├── ConnectionState.swift     disconnected/scanning/connected/unsupported/error
│   ├── DisplaySettings.swift     desired display state (brightness, tint, geometry, mode)
│   ├── ScreenGeometry.swift      ranges + clamping for size/distance/position
│   ├── TintLevel.swift / DisplayMode.swift / Profile.swift / DeviceError.swift
│
├── Device/            HID + command-set layer (the hardware seam)
│   ├── HIDTransport.swift         protocol: open/close/readDeviceInfo/send
│   ├── IOKitHIDTransport.swift    real hardware via IOHIDManager
│   ├── MockHIDTransport.swift     previews / tests / no-glasses runs
│   ├── DeviceDiscovering.swift    discovery protocol + MockDeviceDiscovery
│   ├── DeviceDiscovery.swift      real IOKit-backed discovery
│   ├── DeviceCommand.swift        control intents + WriteOptions + TransmitOutcome
│   ├── DeviceCommandSet.swift     protocol + ReadOnlyCommandSet (v1 no-op)
│   ├── HIDFrame.swift             raw report bytes
│   └── DeviceManager.swift        observable owner of connection + desired state
│
├── Controllers/       App-level state and persistence
│   ├── ProfileManager.swift       built-in + custom profiles
│   ├── SettingsStore.swift        JSON-over-UserDefaults persistence
│   └── PreferencesStore.swift     user preferences + launch-at-login
│
├── Shortcuts/         Global keyboard shortcuts
│   ├── HotKeyCenter.swift          low-level global hotkey registration
│   ├── ShortcutManager.swift       binds ShortcutAction → DeviceManager calls
│   ├── ShortcutAction.swift        the actions + default combos
│   └── KeyCombo.swift              keycode + modifiers + display string
│
├── Logging/
│   ├── AppLog.swift                in-memory, observable log buffer
│   └── DebugLogExporter.swift      writes a diagnostic report
│
├── Features/          SwiftUI views (the control surface)
│   ├── MenuBar/                    menu-bar root, status header, quick controls, profile list
│   ├── Controls/                   Controls tab: brightness/tint/geometry/mode sections
│   └── About/                      About tab
│
├── Support/           Shared UI + formatting
│   ├── UIComponents.swift          SectionCard, LabeledSlider, InfoRow, StatusPill, …
│   └── Formatting.swift            Format.* helpers + presentation extensions
│
└── App/
    ├── XREALDeskControlApp.swift   @main; MenuBarExtra + Settings scenes
    ├── AppEnvironment.swift        builds & wires every controller; injects them
    ├── SettingsRootView.swift      settings window root
    ├── Info.plist / *.entitlements
```

## Data flow

A user gesture never talks to the transport directly. It flows through the manager and a safety gate:

```
SwiftUI View (Binding set)
      │  e.g. device.setBrightness(120)
      ▼
DeviceManager — control intent
      │  • clamps & updates local `settings` (desired state always updates)
      │  • calls transmit(command)
      ▼
Safety gate (DeviceManager.computeTransmit)
      │  1. connected?           → no  ⇒ .notConnected
      │  2. read-only on and not bypassed? ⇒ .skippedReadOnly
      │  3. experimental confirmed? (Advanced tab only, via runExperimental)
      ▼
DeviceCommandSet.frames(for:model:)
      │  v1 ReadOnlyCommandSet throws .commandUnsupported ⇒ .unsupported
      │  (a real command set returns [HIDFrame])
      ▼
HIDTransport.send(frame)        ⇒ .sent  (the only outcome that reaches hardware)
```

The outcome is published as `DeviceManager.lastOutcome` (a `TransmitOutcome`) so the UI can be honest about whether a change reached the glasses (`didReachHardware`). Because v1 uses `ReadOnlyCommandSet`, the gate stops at the command-set step and nothing is ever written — there are no hidden writes.

Two safety properties are structural, not incidental:

- **Local state always updates** regardless of the transmit result, so the UI, profiles, and shortcuts behave as a clean control surface even with no glasses attached.
- **Routine changes use `WriteOptions.default`**, which never sets `bypassReadOnly`. Only `runExperimental(_:confirmed:)` uses `WriteOptions.confirmedExperimental`, and only after an explicit confirmation.

## EnvironmentObject wiring

`AppEnvironment` (an `ObservableObject`) is built once by `@main` via `AppEnvironment.live()` and owns:

| Property | Type | Role |
|----------|------|------|
| `device` | `DeviceManager` | connection + desired state + safety gate |
| `profiles` | `ProfileManager` | built-in + custom profiles |
| `shortcuts` | `ShortcutManager` | global hotkeys |
| `preferences` | `PreferencesStore` | user preferences |
| `log` | `AppLog` | observable log buffer |
| `store` | `SettingsStore` | persistence |

`live()` wires them together (discovery → device → profiles → shortcuts) and injects each into the view tree as an `@EnvironmentObject`, so any view reaches a controller with e.g. `@EnvironmentObject var device: DeviceManager`. For previews and tests, `AppEnvironment.preview(model:connected:)` builds the same graph against a `MockDeviceDiscovery` / `MockHIDTransport` with a throwaway `UserDefaults` suite.

## Persistence

`SettingsStore` is JSON-over-`UserDefaults` with an injectable `UserDefaults` (a throwaway suite keeps it unit-testable). It persists four things, keyed under `deskcontrol.*.v1`: profiles, the last desired `DisplaySettings`, shortcut bindings, and `Preferences`.

- **Read-only is never persisted.** It is owned by `DeviceManager.isReadOnly`, defaults to `true`, and has no `SettingsStore` key — so the app cannot silently resume writing after a restart.
- **Desired settings are debounced before saving.** `AppEnvironment.start()` subscribes to `device.$settings`, debounces 300 ms on the main run loop, and writes the result via `store.saveLastSettings(_:)`, so rapid slider drags don't thrash `UserDefaults`.
- **Preferences save eagerly.** `PreferencesStore` persists on each `didSet`; the `launchAtLogin` toggle also registers/unregisters the login item via `SMAppService`.
