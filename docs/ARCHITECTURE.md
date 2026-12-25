# Architecture

| Package | Holds |
|---|---|
| `engine/` | The song, sequencer, modulation, racks and mixer. No I/O, so tests and bounces run the same code as the speakers. |
| `device/` | CoreAudio output, CoreMIDI input, and the lock-free queues between threads. |
| `app/` | The window, song files, and the command-line tools. |

## Threads

```
window ──commands──> engine thread ──audio ring──> CoreAudio callback
window <──telemetry── engine thread <──jobs──> three helper threads
CoreMIDI ──notes──> engine thread
window <──recorded notes and knob moves── engine thread
```

- **Window:** draws the song and turns gestures into `Cmd`s. `update` in `app/state.blood` is the only place that edits its copy.
- **Engine thread:** applies commands between blocks of 64 frames, decides which notes start when, shares out the tracks, and mixes.
- **Helpers:** render tracks. Tracks share nothing, so the result is the same samples whichever thread renders what.
- **CoreMIDI:** calls us on its own thread, which only queues notes, the pedal and all-notes-off. The engine thread reads them itself, so the window can't delay a note. Changes to what is plugged in are only reported while the main thread runs its run loop, so `midi_start` belongs there.
- **CoreAudio callback:** copies finished audio. It is C only.

## Rules

1. The CoreAudio callback never locks, allocates or runs Blood code.
2. Rendering doesn't allocate. `@budget(max_heap_allocs: 0)` makes the compiler enforce it. Installing a device is the one exception on the engine thread.
3. The window and the engine each hold a `Project` and apply the same `Cmd`s, so every song edit must be a `Cmd`. Undo is the inverse `Cmd`.
4. Every knob is one slot from 0 to 1, addressed by `param(strip, slot, knob)`. Anything that moves a knob works on slots, never on a particular knob.
5. A pitched note sounds until nothing keeps it going: a pattern, a preview, a key or the pedal. Clear the one that ended and call `Engine.settle`; never send a note-off directly. If MIDI is lost or unplugged, the engine lets go of every key.
6. Track numbers never move. Removing a track only takes away its instrument, which is how undo brings back the rest.

## Time and recording

Time in a song is counted in ticks, 240 to a sixteenth. The engine steps through them one at a time, placing each on its exact frame, so an edit to a pattern is heard as soon as playback reaches it. Swing changes how long sixteenths last, never where notes are stored.

A pattern's notes are a sorted list, and one `Note` command sets or erases a single place in it. The engine reserves room for full patterns up front, so edits don't allocate there. It does the same for lanes.

Recording takes this path:

1. CoreMIDI stamps each key with the time it was played. `device_mac.c` works out how far behind the engine the speakers were then, including the output device's own delay.
2. `Engine.place` turns that into the tick the player was hearing, undoing swing, and quantizes it if asked.
3. When the key and pedal are both up, the engine hands the window a finished `Note` command. It doesn't touch its own song.
4. The window applies it like any other edit and sends it back. A `Record` command ends the take, and everything in it becomes one undo step.

A quantized note can land ahead of where playback is. The engine skips it once, because the player has already heard it.

While notes are dragged in the piano roll, only the drawing changes. Letting go makes the edit.

## Automation

`Project.lanes` has a list of points for every slot in `params`, sorted by time and joined by straight lines. `Engine.control` reads them once a block, at `Engine.spot`, in place of the knob's own value; modulation is added on top. `spot` is -1 while patterns loop, so lanes don't apply, and stays put when playback stops, so a fade-out's tail doesn't spring back.

Recording a knob takes the same path as recording a key:

1. The first movement sends `Touch`, and letting go sends `Untouch`. In between, the knob counts and its lane doesn't.
2. Once a block, `Engine.watch` looks at the knob and works out where in the song the player was hearing. `Sweep` keeps only the points needed to stay within 0.4% of the movement.
3. The engine hands the window each `Point`, then an `Untouch`, also if the music stopped first. It doesn't touch its own song.
4. The window replaces that stretch of the lane with `redrawn`, which keeps the values on either side. The points and the knob's own movement are one undo step.

A point's value is a whole number out of 65535, so that it fits in a command and undo is exact.

## Songs

A song is a `Project` saved as JSON, with a `version`. `Project.valid` must accept a file before the engine sees it, because the engine indexes without checking again.

When the format changes, raise the version, keep a copy of the old struct in `engine/old_songs.blood`, convert it there, and add a test. Songs store device kinds as numbers, so only add devices at the end of the tables.

## Adding a device

1. In `engine/devices.blood`, add its name to the end of `INSTRUMENT_NAMES` or `EFFECT_NAMES`, and eight knob names and starting values to the matching tables. An instrument also needs a `BASE_NOTE`. Update the array lengths.
2. In `engine/lane.blood`, create it in `Lane.install` and turn its knobs into settings in `Lane.configure`.
3. For an effect, process a frame in `Effect.step`. For an instrument, start and stop notes in `Lane.handle` and render in `Lane.play`.

The window picks it up from the tables, but an effect card only has room for three knobs. The engine tests already loop over every device, checking that instruments make a sound and that effects change the sound without passing full scale.
