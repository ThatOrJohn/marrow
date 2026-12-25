# Architecture

| Package | Holds |
|---|---|
| `engine/` | The song, sequencer, modulation, racks and mixer. No I/O, so tests and bounces run the same code as the speakers. |
| `device/` | CoreAudio output, and the lock-free queues between threads. |
| `app/` | The window, song files, and the command-line tools. |

## Threads

```
window ──commands──> engine thread ──audio ring──> CoreAudio callback
window <──telemetry── engine thread <──jobs──> three helper threads
```

- **Window:** draws the song and turns gestures into `Cmd`s. `update` in `app/state.blood` is the only place that edits its copy.
- **Engine thread:** applies commands between blocks of 64 frames, decides which notes start when, shares out the tracks, and mixes.
- **Helpers:** render tracks. Tracks share nothing, so the result is the same samples whichever thread renders what.
- **CoreAudio callback:** copies finished audio. It is C only.

## Rules

1. The CoreAudio callback never locks, allocates or runs Blood code.
2. Rendering doesn't allocate. `@budget(max_heap_allocs: 0)` makes the compiler enforce it. Installing a device is the one exception on the engine thread.
3. The window and the engine each hold a `Project` and apply the same `Cmd`s, so every song edit must be a `Cmd`. Undo is the inverse `Cmd`.
4. Every knob is one slot from 0 to 1, addressed by `param(strip, slot, knob)`. Anything that moves a knob works on slots, never on a particular knob.
5. Track numbers never move. Removing a track only takes away its instrument, which is how undo brings back the rest.

## Songs

A song is a `Project` saved as JSON, with a `version`. `Project.valid` must accept a file before the engine sees it, because the engine indexes without checking again.

When the format changes, raise the version, keep a copy of the old struct in `engine/old_songs.blood`, convert it there, and add a test. Songs store device kinds as numbers, so only add devices at the end of the tables.

## Adding a device

1. In `engine/devices.blood`, add its name to the end of `INSTRUMENT_NAMES` or `EFFECT_NAMES`, and eight knob names and starting values to the matching tables. An instrument also needs a `BASE_NOTE`. Update the array lengths.
2. In `engine/lane.blood`, create it in `Lane.install` and turn its knobs into settings in `Lane.configure`.
3. For an effect, process a frame in `Effect.step`. For an instrument, start and stop notes in `Lane.handle` and render in `Lane.play`.

The window picks it up from the tables, but an effect card only has room for three knobs. The engine tests already loop over every device, checking that instruments make a sound and that effects change the sound without passing full scale.
