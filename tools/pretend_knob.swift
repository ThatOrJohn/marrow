// A pretend MIDI controller, for trying Learn without a real one: turns controller 21 on channel 1 slowly up and
// down until you press Control-C. `swiftc -o /tmp/pretend_knob tools/pretend_knob.swift && /tmp/pretend_knob`
import CoreMIDI
import Foundation
var client = MIDIClientRef(), source = MIDIEndpointRef()
guard MIDIClientCreateWithBlock("Pretend knob" as CFString, &client, nil) == noErr,
      MIDISourceCreateWithProtocol(client, "Pretend knob" as CFString, ._1_0, &source) == noErr else { fatalError("No MIDI") }
print("Turning controller 21 up and down. Control-C stops.")
var i = 0
while true {
    let v = UInt32(i % 254 < 127 ? i % 254 : 254 - i % 254)
    var list = MIDIEventList()
    let p = MIDIEventListInit(&list, ._1_0)
    var word: UInt32 = 0x20B01500 | v
    _ = MIDIEventListAdd(&list, MemoryLayout<MIDIEventList>.size, p, 0, 1, &word)
    MIDIReceivedEventList(source, &list)
    i += 1
    usleep(40_000)
}
