# Blood DAW

A music workstation written in [Blood](https://github.com/anomalyco/blood), aiming for Reason's rack, Logic's mixing and arranging, FL Studio's patterns and Bitwig's modulation in one program. macOS on Apple Silicon.

```sh
blood run --release app.main                  # opens song.json, or the demo if there isn't one
blood run --release app.main -- my.json       # opens or creates my.json
blood run --release app.bounce.main -- my.json out.wav   # renders a WAV without a window
blood run --release app.probe.main            # silent check for audio dropouts on this machine
```

## What works

- Four tracks: drums, and three analog-style synths, each with a 16-step grid. Synth grids stay in the song's key and scale.
- Four scenes, switched on the bar line.
- Four modulators (LFOs, random, kick follower). Press **Assign**, then drag any knob to set how far it moves.
- Mute, solo, reverb and delay sends, kick-driven pumping, glue compression, stereo width.
- Undo and redo for every edit, and JSON songs.

| Key | Does |
|---|---|
| Space | Play or stop |
| 1-4 | Launch a scene |
| A S D F G H J K L ; | Play the selected track |
| Cmd-Z, Shift-Cmd-Z, Cmd-S | Undo, redo, save |

## How it fits together

- `engine/`: the song, sequencer, modulation and mixer. It does no I/O, so tests and bounces run the same code as the speakers.
- `device/`: CoreAudio output, and the lock-free queues between threads.
- `app/`: the window.

The window and the engine each keep a copy of the song and apply the same `Cmd`s to it. The CoreAudio callback only copies finished audio, so it never runs Blood code, waits for a lock or allocates.

Every knob is one numbered slot from 0 to 1. Modulators work on slots, not on particular knobs, and automation can do the same.

## Checks

```sh
blood check
blood test engine --release   # optimized, because these render a lot of audio
blood test device app
blood run app.shot.main -- DIR   # saves pictures of the window
```
