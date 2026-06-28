# XREAL DeskControl

A macOS menu-bar controller for **XREAL One** / **One Pro** glasses (it also detects the Air-series). DeskControl puts the controls that normally live in the on-glasses menus — brightness, electrochromic tint, virtual screen size / distance / position, display modes (Follow, Anchored, Side View, Ultrawide), and saved profiles — into a native macOS menu-bar app, plus global keyboard shortcuts, so you can adjust your glasses without diving into the in-lens UI.

---

## Safety

DeskControl is built to be safe by default. Read this before anything else.

- **Starts read-only every launch.** The app boots in read-only mode on *every* start, and read-only state is **never persisted** — there is no setting that quietly leaves writes enabled across restarts. (`DeviceManager.isReadOnly` defaults to `true`; `SettingsStore` deliberately does not save it.)
- **No firmware flashing in v1.** DeskControl never touches firmware. There is no flashing, no firmware write path, and no auto-update of device firmware.
- **No hidden writes.** Routine UI changes use the safe path (`WriteOptions.default`), which never overrides read-only. Nothing is written to the glasses behind your back.
- **Experimental commands require confirmation.** Every device write in v1 is flagged experimental. Running one from the Advanced tab requires an explicit confirmation (`runExperimental(_:confirmed:)`), and the *Confirm experimental* preference is on by default.
- **Unsupported models are clearly flagged.** A device on XREAL's vendor ID with an unrecognized product ID is surfaced as `ConnectionState.unsupported`, not silently treated as a known model.

### The honest part you should know

**XREAL's on-device control protocol is undocumented.** Because of that, v1 ships as a **complete, safe control *surface*** rather than a finished hardware controller:

- It **detects** the glasses, reads their USB device info, and shows the right controls and capabilities for the model.
- It **tracks and saves** your desired settings and profiles, so the whole UI, profile system, and shortcuts work end to end.
- It **does not yet write those settings to the hardware.** The command layer is a deliberate no-op: `ReadOnlyCommandSet` emits zero HID frames and reports every control write as `unsupported`.

In other words: your changes are real, persisted, and ready — DeskControl just won't guess at undocumented byte sequences and risk putting your glasses into an unintended state. See [docs/PROTOCOL.md](docs/PROTOCOL.md) for the full device story and how a verified protocol would be added.

---

## Build & Run

**Requirements**

- macOS 14 or later
- Xcode (with the macOS 14 SDK)
- [XcodeGen](https://github.com/yonimdo/XcodeGen): `brew install xcodegen`

**Steps**

```sh
cd path/to/Xreal
xcodegen generate
open XREALDeskControl.xcodeproj
```

Then build & run the **`XREALDeskControl`** scheme.

**Notes**

- The app runs **unsandboxed** (`ENABLE_APP_SANDBOX = NO` in `project.yml`) so `IOHIDManager` can enumerate USB HID devices. The entitlements file ships with the sandbox keys set to `false`; comments there explain the sandboxed path if you later distribute via the Mac App Store.
- `XREALDeskControl.xcodeproj` is **generated and git-ignored** — always regenerate it with `xcodegen generate` rather than editing it by hand.

---

## Features & development phases

| Phase | Scope | Status |
|------|-------|--------|
| **Phase 1** | Device detection, device-info readout, menu-bar shell | **Done** |
| **Phase 2** | Brightness / tint controls | **Done (as control surface)** |
| **Phase 3** | Profiles + global keyboard shortcuts | **Done** |
| **Phase 4** | Mode switching + ultrawide UI | **Present** |
| **Phase 5** | Installer / auto-update / crash logging | **Pending** |

"Done as surface" means the UI, validation, persistence, and intent plumbing are complete; the only missing piece is the verified protocol that turns an intent into bytes on the wire (see Safety, above).

---

## Supported models

All XREAL glasses share USB vendor ID **`0x3318`**. The product-ID → model table below comes from `XREALModelRegistry.knownModels`.

| Model | Product IDs | Family | Support tier |
|-------|-------------|--------|--------------|
| XREAL One Pro | `0x0435`, `0x0436` | One | **Recommended** |
| XREAL One | `0x0437`, `0x0438` | One | **Recommended** |
| XREAL One S | `0x043d`, `0x043e` | One | **Recommended** |
| XREAL Air | `0x0424` | Air | Compatible |
| XREAL Air 2 | `0x0428` | Air | Compatible |
| XREAL Air 2 Pro | `0x0432` | Air | Compatible |
| XREAL Air 2 Ultra | `0x0426` | Air | Compatible |

**Support tier** reflects how completely DeskControl understands each model: One-series glasses are **Recommended** (designed and tested around them, native on-device 3DoF and electrochromic dimming); Air-series glasses are **Compatible** (detected with relevant controls, but spatial features are host-driven). Product IDs are best-effort and should be verified against your own hardware — see the FAQ and [docs/PROTOCOL.md](docs/PROTOCOL.md).

---

## Keyboard shortcuts

Defaults all use **⌃⌥** (Control-Option) as a low-collision base. They can be rebound in the app's shortcut settings.

| Action | Default shortcut |
|--------|------------------|
| Increase brightness | **⌃⌥↑** |
| Decrease brightness | **⌃⌥↓** |
| Cycle tint | **⌃⌥T** |
| Toggle Movie mode | **⌃⌥M** |
| Recenter | **⌃⌥R** |
| Toggle transparency | **⌃⌥;** |

---

## FAQ

**Why don't my changes reach the glasses yet?**
Because XREAL's on-device control protocol is undocumented. DeskControl tracks and saves every change as a desired setting, but the v1 command layer (`ReadOnlyCommandSet`) intentionally emits no HID frames rather than guessing at unverified byte sequences. Once a verified protocol exists it can be dropped in without UI changes. See [docs/PROTOCOL.md](docs/PROTOCOL.md).

**My glasses connect but show as unsupported — why?**
Your device is on XREAL's vendor ID but its product ID isn't in `XREALModelRegistry.knownModels`. XREAL ships multiple board revisions per model, so the table can lag real hardware. Check the raw IDs in the Advanced tab and consider contributing the mapping.

**Does DeskControl change firmware?**
No. There is no firmware flashing or firmware writing of any kind in v1.

**Will it write to my glasses without asking?**
No. It starts read-only every launch, read-only is never persisted, routine changes never override it, and experimental writes require explicit confirmation.

---

## Disclaimer

DeskControl is an **independent, third-party** application. It is **not affiliated with, authorized, or endorsed by XREAL**. "XREAL", "Nreal", and product names are trademarks of their respective owners and are used here only to describe compatibility.
