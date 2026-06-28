import Carbon.HIToolbox

/// Thin wrapper around Carbon's `RegisterEventHotKey` for system-wide hotkeys.
///
/// Carbon hot keys work without Accessibility permissions (unlike a CGEventTap),
/// which keeps first-run friction low. One shared event handler dispatches to the
/// registered closures by hot-key id.
final class HotKeyCenter {
    private var handlers: [UInt32: () -> Void] = [:]
    private var refs: [UInt32: EventHotKeyRef] = [:]
    private var nextID: UInt32 = 1
    private var eventHandlerRef: EventHandlerRef?
    private let signature: OSType

    init() {
        signature = HotKeyCenter.fourCharCode("XDCK")
        installHandler()
    }

    deinit {
        unregisterAll()
        if let eventHandlerRef { RemoveEventHandler(eventHandlerRef) }
    }

    /// Register a hotkey. Returns an id used to unregister it, or `nil` on failure
    /// (e.g. the combination is already taken by another app).
    @discardableResult
    func register(keyCode: UInt16, carbonModifiers: UInt32, handler: @escaping () -> Void) -> UInt32? {
        let id = nextID
        nextID += 1
        let hotKeyID = EventHotKeyID(signature: signature, id: id)
        var ref: EventHotKeyRef?
        let status = RegisterEventHotKey(
            UInt32(keyCode),
            carbonModifiers,
            hotKeyID,
            GetEventDispatcherTarget(),
            0,
            &ref
        )
        guard status == noErr, let ref else { return nil }
        refs[id] = ref
        handlers[id] = handler
        return id
    }

    func unregister(id: UInt32) {
        if let ref = refs[id] { UnregisterEventHotKey(ref) }
        refs[id] = nil
        handlers[id] = nil
    }

    func unregisterAll() {
        for ref in refs.values { UnregisterEventHotKey(ref) }
        refs.removeAll()
        handlers.removeAll()
    }

    fileprivate func dispatch(id: UInt32) {
        handlers[id]?()
    }

    private func installHandler() {
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let context = Unmanaged.passUnretained(self).toOpaque()
        InstallEventHandler(
            GetEventDispatcherTarget(),
            { _, event, context in
                guard let event, let context else { return OSStatus(eventNotHandledErr) }
                var hotKeyID = EventHotKeyID()
                let status = GetEventParameter(
                    event,
                    EventParamName(kEventParamDirectObject),
                    EventParamType(typeEventHotKeyID),
                    nil,
                    MemoryLayout<EventHotKeyID>.size,
                    nil,
                    &hotKeyID
                )
                guard status == noErr else { return status }
                let center = Unmanaged<HotKeyCenter>.fromOpaque(context).takeUnretainedValue()
                center.dispatch(id: hotKeyID.id)
                return noErr
            },
            1,
            &spec,
            context,
            &eventHandlerRef
        )
    }

    private static func fourCharCode(_ string: String) -> OSType {
        var result: OSType = 0
        for scalar in string.unicodeScalars.prefix(4) {
            result = (result << 8) + OSType(scalar.value & 0xFF)
        }
        return result
    }
}
