# Device protocol — the honest story

This document is deliberately candid about what DeskControl knows and does not know about talking to XREAL glasses, and where a future contributor plugs in a verified protocol.

## What hardware we target

All XREAL glasses enumerate on USB vendor ID **`0x3318`** (`XREALModelRegistry.vendorID`). DeskControl maps product IDs to models via `XREALModelRegistry.knownModels`:

| Product ID | Model |
|------------|-------|
| `0x0435` | XREAL One Pro |
| `0x0436` | XREAL One Pro |
| `0x0437` | XREAL One |
| `0x0438` | XREAL One |
| `0x043d` | XREAL One S |
| `0x043e` | XREAL One S |
| `0x0424` | XREAL Air |
| `0x0428` | XREAL Air 2 |
| `0x0432` | XREAL Air 2 Pro |
| `0x0426` | XREAL Air 2 Ultra |

A device on `0x3318` whose product ID is **not** in this table is reported as `ConnectionState.unsupported(USBIdentifier)` — never guessed into a known model.

> **Provenance:** these vendor/product IDs were derived from **open-source XREAL / Nreal drivers** (notably [wheaney/XRLinuxDriver](https://github.com/wheaney/XRLinuxDriver)). XREAL has shipped multiple board revisions per model, so treat every PID as **best-effort**. Verify the raw IDs reported by your own glasses in the app's **Advanced tab** before trusting a mapping, and contribute corrections.

## What is known vs unknown

**Known — USB enumeration and device facts.** Via `IOHIDManager` (`IOKitHIDTransport` / `DeviceDiscovery`), DeskControl can reliably read static device info into `DeviceInfo`:

- vendor ID and product ID (→ model)
- product, manufacturer, and serial-number strings
- USB location ID
- interface count and other raw attributes

**Unknown — the control protocol.** XREAL does not publish the on-device control protocol. DeskControl does **not** know the verified command bytes for:

- brightness
- electrochromic tint
- screen geometry (size / distance / position)
- display modes (Follow / Anchored / Side View / Ultrawide)
- recenter
- reading the firmware version

Because these are unverified, DeskControl refuses to guess at byte sequences — sending the wrong report risks putting the glasses into an unintended state.

## The v1 command layer: `ReadOnlyCommandSet`

The seam between "user intent" and "bytes on the wire" is the `DeviceCommandSet` protocol:

```swift
protocol DeviceCommandSet: Sendable {
    var name: String { get }
    func frames(for command: DeviceCommand, model: XREALModel) throws -> [HIDFrame]
    func canEncode(_ command: DeviceCommand, model: XREALModel) -> Bool
}
```

v1 ships exactly one implementation, used for every model:

```swift
struct ReadOnlyCommandSet: DeviceCommandSet {
    let name = "read-only"
    func frames(for command: DeviceCommand, model: XREALModel) throws -> [HIDFrame] {
        throw DeviceError.commandUnsupported(command.displayName)   // emits no frames
    }
    func canEncode(_ command: DeviceCommand, model: XREALModel) -> Bool { false }
}
```

So in v1 **every control write throws `commandUnsupported` and produces zero HID frames.** `DeviceManager.transmit` catches that and reports the command as `TransmitOutcome.unsupported` — the desired setting is still saved locally, but nothing reaches the hardware. This is what makes DeskControl a complete, safe control *surface*.

## Where a future contributor adds a verified protocol

When a verified protocol exists, the change is localized — **no UI changes are needed**:

1. Implement `DeviceCommandSet` for the family/model, e.g. `struct XREALOneCommandSet: DeviceCommandSet`. In `frames(for:model:)`, return the real `[HIDFrame]` for each `DeviceCommand`; throw `DeviceError.commandUnsupported` for anything the model genuinely can't do, and make `canEncode` agree.
2. Return it from the **`commandSetProvider`** closure passed to `DeviceManager`:

   ```swift
   DeviceManager(
       discovery: discovery,
       commandSetProvider: { model in
           switch model.family {
           case .one: return XREALOneCommandSet()
           case .air: return ReadOnlyCommandSet()   // until verified
           }
       },
       log: log
   )
   ```

   (Wire this in `AppEnvironment.live()`, which today omits the argument and gets the `ReadOnlyCommandSet` default.)

That is the whole integration. `DeviceManager` already validates, clamps, gates on read-only, and routes frames to `HIDTransport.send` — it just starts receiving non-empty frame arrays.

## No-hidden-writes guarantee

This holds regardless of which command set is installed:

- `DeviceManager.isReadOnly` starts `true` on every launch and is **never persisted**.
- Routine UI changes use `WriteOptions.default`, which never overrides read-only.
- The only write path that bypasses read-only is `runExperimental(_:confirmed:)`, which requires an explicit `confirmed: true` after a user confirmation (and the *Confirm experimental* preference defaults on).
- Every send is logged through `AppLog`, and the on-the-wire result is published as `TransmitOutcome` so the UI can state plainly whether a change reached the glasses.
