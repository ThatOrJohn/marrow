# Blood DAW

A music workstation written in [Blood](https://github.com/anomalyco/blood), aiming for Reason's rack, Logic's mixing and arranging, FL Studio's patterns and Bitwig's modulation in one program. macOS on Apple Silicon.

```sh
blood run --release app.main                  # opens song.json, or the demo if there isn't one
blood run --release app.main -- my.json       # opens or creates my.json
blood run --release app.bounce.main -- my.json out.wav   # renders a WAV without a window
blood run --release app.probe.main            # silent check for audio dropouts; add "-- full" for 16 busy tracks
```

## What works

- Up to 16 tracks. Each holds one instrument (drums, bass, strings, lead, bells or pluck) and three effects (filter, drive, chorus, echo, reverb, squeeze, crush or duck). The master has three effect slots too.
- Eight 16-step patterns per track. Notes stay in the song's key and scale.
- A 64-bar timeline of patterns. **Song** plays it; **Pattern** loops each track's current pattern instead.
- Four modulators (LFOs, random, kick follower). Press **Assign**, then drag any knob to set how far it moves.
- Mute, solo, shared reverb and delay, kick-driven pumping, glue compression, stereo width.
- Undo and redo for every edit, and JSON songs. Songs from earlier versions still open; saving one updates it.

| Key | Does |
|---|---|
| Space | Play or stop |
| 1-8 | Choose the selected track's pattern |
| A S D F G H J K L ; | Play the selected track |
| Cmd-Z, Shift-Cmd-Z, Cmd-S | Undo, redo, save |

## How it fits together

- `engine/`: the song, sequencer, modulation, racks and mixer. It does no I/O, so tests and bounces run the same code as the speakers.
- `device/`: CoreAudio output, and the lock-free queues between threads.
- `app/`: the window.

The window and the engine each keep a copy of the song and apply the same `Cmd`s to it. The CoreAudio callback only copies finished audio, so it never runs Blood code, waits for a lock or allocates.

Audio renders in blocks of 64 frames. The engine thread decides which notes start when, then it and three helper threads each take tracks until none are left, and the engine thread mixes them. Tracks share nothing, so the result is the same samples whichever thread renders what.

Every knob is one numbered slot from 0 to 1. Modulators work on slots, not on particular knobs, and automation can do the same.

## Checks

```sh
blood check
blood test engine --release   # optimized, because these render a lot of audio
blood test device app
blood run app.shot.main -- DIR   # saves pictures of the window
```
