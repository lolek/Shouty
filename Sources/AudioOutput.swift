// AudioOutput — lists the Mac's sound output devices (speakers, headphones, displays…).

import CoreAudio
import Foundation

enum AudioOutput {
    struct Device {
        let uid: String
        let name: String
    }

    static func devices() -> [Device] {
        var address = address(kAudioHardwarePropertyDevices)
        let system = AudioObjectID(kAudioObjectSystemObject)
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(system, &address, 0, nil, &size) == noErr else { return [] }
        var ids = [AudioDeviceID](repeating: 0, count: Int(size) / MemoryLayout<AudioDeviceID>.size)
        guard AudioObjectGetPropertyData(system, &address, 0, nil, &size, &ids) == noErr else { return [] }

        let found: [Device] = ids.compactMap { id in
            guard hasOutput(id),
                  let uid = string(id, kAudioDevicePropertyDeviceUID),
                  let name = string(id, kAudioObjectPropertyName)
            else { return nil }
            return Device(uid: uid, name: name)
        }
        return numbered(found)
    }

    /// Two identical displays report the same name; tell them apart as "… (1)" and "… (2)".
    private static func numbered(_ devices: [Device]) -> [Device] {
        let total = Dictionary(grouping: devices, by: \.name).mapValues(\.count)
        var seen: [String: Int] = [:]
        return devices.map { device in
            guard total[device.name, default: 0] > 1 else { return device }
            seen[device.name, default: 0] += 1
            return Device(uid: device.uid, name: "\(device.name) (\(seen[device.name, default: 0]))")
        }
    }

    private static func address(_ selector: AudioObjectPropertySelector,
                                _ scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal)
        -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: selector, mScope: scope,
                                   mElement: kAudioObjectPropertyElementMain)
    }

    /// Microphones and other input-only devices have no output streams.
    private static func hasOutput(_ id: AudioDeviceID) -> Bool {
        var address = address(kAudioDevicePropertyStreams, kAudioObjectPropertyScopeOutput)
        var size: UInt32 = 0
        return AudioObjectGetPropertyDataSize(id, &address, 0, nil, &size) == noErr && size > 0
    }

    private static func string(_ id: AudioDeviceID, _ selector: AudioObjectPropertySelector) -> String? {
        var address = address(selector)
        var value: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        guard AudioObjectGetPropertyData(id, &address, 0, nil, &size, &value) == noErr else { return nil }
        return value?.takeRetainedValue() as String?
    }
}
