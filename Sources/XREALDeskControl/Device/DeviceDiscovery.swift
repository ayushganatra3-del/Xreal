import Foundation

#if canImport(IOKit)
import IOKit
import IOKit.hid

/// Real `DeviceDiscovering` implementation using `IOHIDManager`, matching the
/// XREAL/Nreal vendor ID and reporting each connect/disconnect on the main queue.
final class DeviceDiscovery: DeviceDiscovering {
    var onConnect: ((HIDTransport) -> Void)?
    var onDisconnect: ((USBIdentifier) -> Void)?

    private let manager: IOHIDManager
    private var started = false

    init() {
        manager = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
    }

    func start() {
        guard !started else { return }

        let matching: [String: Any] = [kIOHIDVendorIDKey: XREALModelRegistry.vendorID]
        IOHIDManagerSetDeviceMatching(manager, matching as CFDictionary)

        let context = Unmanaged.passUnretained(self).toOpaque()

        IOHIDManagerRegisterDeviceMatchingCallback(manager, { context, _, _, device in
            guard let context else { return }
            let discovery = Unmanaged<DeviceDiscovery>.fromOpaque(context).takeUnretainedValue()
            discovery.handleMatched(device)
        }, context)

        IOHIDManagerRegisterDeviceRemovalCallback(manager, { context, _, _, device in
            guard let context else { return }
            let discovery = Unmanaged<DeviceDiscovery>.fromOpaque(context).takeUnretainedValue()
            discovery.handleRemoved(device)
        }, context)

        IOHIDManagerScheduleWithRunLoop(manager, CFRunLoopGetMain(), CFRunLoopMode.defaultMode.rawValue)
        IOHIDManagerOpen(manager, IOOptionBits(kIOHIDOptionsTypeNone))
        started = true
    }

    func stop() {
        guard started else { return }
        IOHIDManagerRegisterDeviceMatchingCallback(manager, nil, nil)
        IOHIDManagerRegisterDeviceRemovalCallback(manager, nil, nil)
        IOHIDManagerUnscheduleFromRunLoop(manager, CFRunLoopGetMain(), CFRunLoopMode.defaultMode.rawValue)
        IOHIDManagerClose(manager, IOOptionBits(kIOHIDOptionsTypeNone))
        started = false
    }

    private func handleMatched(_ device: IOHIDDevice) {
        let transport = IOKitHIDTransport(device: device)
        DispatchQueue.main.async { [weak self] in
            self?.onConnect?(transport)
        }
    }

    private func handleRemoved(_ device: IOHIDDevice) {
        let vid = IOKitHIDTransport.intProperty(device, kIOHIDVendorIDKey) ?? 0
        let pid = IOKitHIDTransport.intProperty(device, kIOHIDProductIDKey) ?? 0
        let identifier = USBIdentifier(vendorID: vid, productID: pid)
        DispatchQueue.main.async { [weak self] in
            self?.onDisconnect?(identifier)
        }
    }
}
#endif
