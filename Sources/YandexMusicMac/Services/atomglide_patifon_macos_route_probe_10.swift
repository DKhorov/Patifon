/*
ATOMGLIDE LABS · PRODUCT TECHNICAL PASSPORT

Product Name:    AtomGlide Patifon
Product Build:   940384HJ32
Product ID:      2312388
Product Version: 1.0.0.0
Product Type:    Software for macOS
IOP:             3485-23472-23244
Product Company: AtomGlide Labs
Product Author:  Dmitry Khorov
Product Date:    01.01.2027
*/

import CoreAudio
import Foundation

@MainActor
final class AudioRouteMonitor: ObservableObject {
    @Published private(set) var outputDeviceName: String = "Системный выход"
    @Published private(set) var isAirPodsConnected: Bool = false

    private var listenerToken: RouteListenerToken?

    init() {
        refreshCurrentOutputDevice()
        installListener()
    }

    func refreshCurrentOutputDevice() {
        let info = Self.queryDefaultOutputDevice()
        outputDeviceName = info.name
        isAirPodsConnected = info.isAirPods
    }

    private func installListener() {
        let addr = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        let block: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
            Task { @MainActor [weak self] in
                self?.refreshCurrentOutputDevice()
            }
        }
        listenerToken = RouteListenerToken(address: addr, block: block)
    }

    nonisolated private static func queryDefaultOutputDevice() -> (name: String, isAirPods: Bool) {
        var devID = AudioDeviceID(0)
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        var addr = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        let status = AudioObjectGetPropertyData(
            AudioObjectID(kAudioObjectSystemObject),
            &addr,
            0,
            nil,
            &size,
            &devID
        )
        guard status == noErr, devID != 0 else {
            return ("Системный выход", false)
        }

        let name = getStringProperty(deviceID: devID, selector: kAudioObjectPropertyName) ?? "Аудиовыход"
        let manufacturer = getStringProperty(deviceID: devID, selector: kAudioObjectPropertyManufacturer) ?? ""
        let modelUID = getStringProperty(deviceID: devID, selector: kAudioDevicePropertyModelUID) ?? ""

        var transport: UInt32 = 0
        var tSize = UInt32(MemoryLayout<UInt32>.size)
        var tAddr = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyTransportType,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        AudioObjectGetPropertyData(devID, &tAddr, 0, nil, &tSize, &transport)

        let isBluetooth = (transport == kAudioDeviceTransportTypeBluetooth)
            || (transport == kAudioDeviceTransportTypeBluetoothLE)
        let lowerModel = modelUID.lowercased()
        let isAppleAudio = manufacturer.localizedCaseInsensitiveContains("apple")
            || manufacturer.localizedCaseInsensitiveContains("beats")
            || name.localizedCaseInsensitiveContains("airpods")
            || name.localizedCaseInsensitiveContains("beats")
            || lowerModel.hasSuffix(" 4c")
            || lowerModel == "4c"

        return (name, isBluetooth && isAppleAudio)
    }

    nonisolated private static func getStringProperty(
        deviceID: AudioDeviceID,
        selector: AudioObjectPropertySelector
    ) -> String? {
        var addr = AudioObjectPropertyAddress(
            mSelector: selector,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var value: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        let st = AudioObjectGetPropertyData(deviceID, &addr, 0, nil, &size, &value)
        return st == noErr ? value?.takeRetainedValue() as String? : nil
    }
}

private final class RouteListenerToken: @unchecked Sendable {
    private var address: AudioObjectPropertyAddress
    private let block: AudioObjectPropertyListenerBlock

    init(address: AudioObjectPropertyAddress, block: @escaping AudioObjectPropertyListenerBlock) {
        self.address = address
        self.block = block
        AudioObjectAddPropertyListenerBlock(
            AudioObjectID(kAudioObjectSystemObject),
            &self.address,
            DispatchQueue.main,
            block
        )
    }

    deinit {
        var addr = address
        AudioObjectRemovePropertyListenerBlock(
            AudioObjectID(kAudioObjectSystemObject),
            &addr,
            DispatchQueue.main,
            block
        )
    }
}
