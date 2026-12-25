# Blood DAW

A music workstation written in [Blood](https://github.com/anomalyco/blood), aiming for Reason's rack, Logic's mixing and arranging, FL Studio's patterns and Bitwig's modulation in one program. macOS on Apple Silicon.

```sh
blood run --release app.main                  # opens song.json, or the demo if there isn't one
blood run --release app.main -- my.json       # opens or creates my.json
blood run --release app.bounce.main -- my.json out.wav   # renders a WAV without a window
blood run --release app.probe.main            # silent check for MIDI input and audio dropouts; add "-- full" for 16 busy tracks
```

## What works

- Up to 16 tracks. Each holds one instrument (drums, bass, strings, lead, bells or pluck) and three effects (filter, drive, chorus, echo, reverb, squeeze, crush or duck). The master has three effect slots too.
- Eight 16-step patterns per track. Notes stay in the song's key and scale.
- A 64-bar timeline of patterns. **Song** plays it; **Pattern** loops each track's current pattern instead.
- Four modulators (LFOs, random, kick follower). Press **Assign**, then drag any knob to set how far it moves.
- Any MIDI keyboard plays the selected track, with velocity and sustain pedal, at any pitch. Plug one in whenever you like. On drums, every octave plays the kit, laid out like General MIDI.
- A metronome (**Click**), which bounces leave out.
- Mute, solo, shared reverb and delay, kick-driven pumping, glue compression, stereo width.
- Undo and redo for every edit, and JSON songs. Songs from earlier versions still open; saving one updates it.

| Key | Does |
|---|---|
| Space | Play or stop |
| 1-8 | Choose the selected track's pattern |
| A S D F G H J K L ; | Play the selected track |
| C | Turn the metronome on or off |
| Cmd-Z, Shift-Cmd-Z, Cmd-S | Undo, redo, save |

## Docs

- [Roadmap](docs/ROADMAP.md): what's next, and what's undecided
- [Architecture](docs/ARCHITECTURE.md): how it fits together, the rules that keep audio safe, and how to add a device

## Checks

```sh
blood check
blood test engine --release   # optimized, because these render a lot of audio
blood test device app
blood run app.shot.main -- DIR   # saves pictures of the window
```
