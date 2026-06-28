import Foundation
import Combine

/// Central, observable owner of the glasses connection and desired display state.
///
/// The UI talks only to this object. It:
///  - watches for devices via an injected `DeviceDiscovering`,
///  - publishes `connectionState`, the desired `settings`, and `isReadOnly`,
///  - turns control intents into safety-gated transmit attempts.
///
/// Safety model (see also `DeviceCommandSet`):
///  - Local desired state always updates so the UI and profiles work as a clean
///    control surface.
///  - `isReadOnly` starts `true` on every launch and is never persisted, so the
///    app can never silently write to hardware after a restart.
///  - With the v1 `ReadOnlyCommandSet`, no control command produces any frames,
///    so even with read-only disabled nothing is written — transmit reports the
///    command as `unsupported`. There are no hidden writes.
@MainActor
final class DeviceManager: ObservableObject {
    @Published private(set) var connectionState: ConnectionState = .disconnected
    @Published var settings: DisplaySettings
    @Published private(set) var isReadOnly: Bool
    /// The most recent transmit result, for transient UI feedback.
    @Published private(set) var lastOutcome: TransmitOutcome?

    private let discovery: DeviceDiscovering
    private let commandSetProvider: (XREALModel) -> DeviceCommandSet
    private let log: AppLog

    private var transports: [USBIdentifier: HIDTransport] = [:]
    private var activeID: USBIdentifier?

    init(
        discovery: DeviceDiscovering,
        commandSetProvider: @escaping (XREALModel) -> DeviceCommandSet = { _ in ReadOnlyCommandSet() },
        log: AppLog,
        initialSettings: DisplaySettings = .default,
        startReadOnly: Bool = true
    ) {
        self.discovery = discovery
        self.commandSetProvider = commandSetProvider
        self.log = log
        self.settings = initialSettings
        self.isReadOnly = startReadOnly

        discovery.onConnect = { [weak self] transport in
            self?.handleConnect(transport)
        }
        discovery.onDisconnect = { [weak self] identifier in
            self?.handleDisconnect(identifier)
        }
    }

    // MARK: - Lifecycle

    func start() {
        if case .disconnected = connectionState {
            connectionState = .scanning
        }
        discovery.start()
        log.info("Started scanning for XREAL glasses (vendor \(String(format: "0x%04x", XREALModelRegistry.vendorID))).")
    }

    func stop() {
        discovery.stop()
    }

    // MARK: - Derived state

    var isConnected: Bool { connectionState.isConnected }

    var deviceInfo: DeviceInfo? { connectionState.deviceInfo }

    /// Capabilities of the connected model, or sensible defaults when nothing is
    /// connected so the controls remain a usable planning surface.
    var capabilities: DeviceCapabilities {
        connectionState.deviceInfo?.capabilities ?? XREALModel.onePro.capabilities
    }

    /// Whether the active command set can actually encode a command for the
    /// connected model. Always `false` in v1.
    func canSend(_ command: DeviceCommand) -> Bool {
        guard let model = connectionState.deviceInfo?.model else { return false }
        return commandSetProvider(model).canEncode(command, model: model)
    }

    // MARK: - Connection handling

    private func handleConnect(_ transport: HIDTransport) {
        transports[transport.usbIdentifier] = transport
        guard activeID == nil else { return } // already have an active device
        guard XREALModelRegistry.model(for: transport.usbIdentifier) != nil else {
            // Known XREAL vendor but unrecognized product.
            connectionState = .unsupported(transport.usbIdentifier)
            log.warn("Connected unrecognized XREAL device \(transport.usbIdentifier).")
            return
        }
        activate(transport)
    }

    private func activate(_ transport: HIDTransport) {
        do {
            try transport.open()
            let info = try transport.readDeviceInfo()
            activeID = transport.usbIdentifier
            settings = settings.clamped(to: info.capabilities)
            connectionState = .connected(info)
            log.info("Connected \(info.displayName) (\(info.usbIdentifier)) — \(info.supportTier.label).")
        } catch let error as DeviceError {
            connectionState = .error(error.localizedDescription)
            log.error("Failed to open \(transport.usbIdentifier): \(error.localizedDescription)")
        } catch {
            connectionState = .error(error.localizedDescription)
            log.error("Failed to open \(transport.usbIdentifier): \(error.localizedDescription)")
        }
    }

    private func handleDisconnect(_ identifier: USBIdentifier) {
        transports[identifier]?.close()
        transports[identifier] = nil

        guard identifier == activeID else { return }
        activeID = nil
        log.info("Disconnected \(identifier).")

        // Promote another known device if one is still present, else go idle.
        if let next = transports.values.first(where: { XREALModelRegistry.model(for: $0.usbIdentifier) != nil }) {
            activate(next)
        } else if !transports.isEmpty {
            connectionState = .unsupported(transports.keys.first!)
        } else {
            connectionState = .scanning
        }
    }

    // MARK: - Control intents (each updates desired state, then transmits)

    func setBrightness(_ level: Int) {
        let clamped = capabilities.clampBrightness(level)
        settings.brightness = clamped
        transmit(.setBrightness(clamped))
    }

    func adjustBrightness(by delta: Int) {
        setBrightness(settings.brightness + delta)
    }

    func setTint(_ tint: TintLevel) {
        guard capabilities.supportsTint else {
            recordOutcome(.unsupported(.setTint(tint)))
            return
        }
        settings.tint = tint
        transmit(.setTint(tint))
    }

    func cycleTint() {
        let levels = capabilities.tintLevels.isEmpty ? TintLevel.allCases : capabilities.tintLevels
        setTint(settings.tint.next(in: levels))
    }

    func setScreenSize(_ inches: Double) {
        let clamped = ScreenGeometry.clampSize(inches, max: capabilities.maxScreenSizeInches)
        settings.screenSizeInches = clamped
        transmit(.setScreenSize(clamped))
    }

    func setScreenDistance(_ meters: Double) {
        let clamped = ScreenGeometry.clampDistance(meters)
        settings.screenDistanceMeters = clamped
        transmit(.setScreenDistance(clamped))
    }

    func setScreenPosition(_ position: ScreenPosition) {
        let clamped = position.clamped()
        settings.position = clamped
        transmit(.setScreenPosition(clamped))
    }

    func setAnchored(_ anchored: Bool) {
        guard capabilities.supportsOnboard3DoF else {
            recordOutcome(.unsupported(.setAnchored(anchored)))
            return
        }
        settings.anchored = anchored
        transmit(.setAnchored(anchored))
    }

    func setSideView(_ enabled: Bool) {
        guard capabilities.supportsSideView else {
            recordOutcome(.unsupported(.setSideView(enabled)))
            return
        }
        settings.sideViewEnabled = enabled
        transmit(.setSideView(enabled))
    }

    func setUltrawide(_ enabled: Bool) {
        guard capabilities.supportsUltrawide else {
            recordOutcome(.unsupported(.setUltrawide(enabled)))
            return
        }
        settings.ultrawideEnabled = enabled
        transmit(.setUltrawide(enabled))
    }

    func setPrimaryMode(_ mode: DisplayMode) {
        settings = settings.settingPrimaryMode(mode).clamped(to: capabilities)
        switch mode {
        case .follow, .anchored: transmit(.setAnchored(settings.anchored))
        case .sideView:          transmit(.setSideView(true))
        case .ultrawide:         transmit(.setUltrawide(true))
        }
    }

    func recenter() {
        transmit(.recenter)
    }

    /// Apply a full settings bundle (used by profiles), transmitting each field.
    func apply(_ newSettings: DisplaySettings) {
        settings = newSettings.clamped(to: capabilities)
        let commands: [DeviceCommand] = [
            .setBrightness(settings.brightness),
            .setTint(settings.tint),
            .setScreenSize(settings.screenSizeInches),
            .setScreenDistance(settings.screenDistanceMeters),
            .setScreenPosition(settings.position),
            .setAnchored(settings.anchored),
            .setSideView(settings.sideViewEnabled),
            .setUltrawide(settings.ultrawideEnabled),
        ]
        var finalOutcome: TransmitOutcome = .notConnected
        for command in commands {
            finalOutcome = transmit(command, record: false)
        }
        recordOutcome(finalOutcome)
    }

    // MARK: - Read-only & experimental

    func setReadOnly(_ readOnly: Bool) {
        isReadOnly = readOnly
        log.warn(readOnly
            ? "Read-only mode ON — changes are saved locally only."
            : "Read-only mode OFF — DeskControl may attempt to write to the glasses.")
    }

    /// Run a deliberately experimental command from the Advanced tab. Requires an
    /// explicit `confirmed` flag (the UI shows a confirmation first) and bypasses
    /// read-only for this single action only.
    @discardableResult
    func runExperimental(_ command: DeviceCommand, confirmed: Bool) -> TransmitOutcome {
        guard confirmed else {
            let outcome = TransmitOutcome.skippedNeedsConfirmation(command)
            recordOutcome(outcome)
            return outcome
        }
        return transmit(command, options: .confirmedExperimental)
    }

    // MARK: - Transmit

    @discardableResult
    private func transmit(_ command: DeviceCommand, options: WriteOptions = .default, record: Bool = true) -> TransmitOutcome {
        let outcome = computeTransmit(command, options: options)
        if record { recordOutcome(outcome) }
        return outcome
    }

    private func computeTransmit(_ command: DeviceCommand, options: WriteOptions) -> TransmitOutcome {
        guard case let .connected(info) = connectionState, let transport = activeID.flatMap({ transports[$0] }) else {
            return .notConnected
        }
        if isReadOnly && !options.bypassReadOnly {
            return .skippedReadOnly(command)
        }
        do {
            let frames = try commandSetProvider(info.model).frames(for: command, model: info.model)
            for frame in frames {
                try transport.send(frame)
                log.debug("TX \(frame.debugDescription)")
            }
            return .sent(command)
        } catch DeviceError.commandUnsupported {
            return .unsupported(command)
        } catch {
            return .failed(command, error.localizedDescription)
        }
    }

    private func recordOutcome(_ outcome: TransmitOutcome) {
        lastOutcome = outcome
        switch outcome {
        case .sent:
            log.info(outcome.message)
        case .failed:
            log.error(outcome.message)
        case .notConnected, .skippedReadOnly, .skippedNeedsConfirmation, .unsupported:
            log.debug(outcome.message)
        }
    }
}
