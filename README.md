# Blood DAW

A music workstation written in [Blood](https://github.com/anomalyco/blood), aiming for Reason's rack, Logic's mixing and arranging, FL Studio's patterns and Bitwig's modulation in one program. macOS on Apple Silicon.

```sh
blood run --release app.main                  # opens song.json, or the demo if there isn't one
blood run --release app.main -- my.json       # opens or creates my.json
blood run --release app.bounce.main -- my.json out.wav   # renders a WAV without a window
blood run --release app.probe.main            # silent check for MIDI input, recording, automation and audio dropouts; add "-- full" for 16 busy tracks
```

## What works

- Up to 16 tracks. Each holds one instrument (drums, bass, strings, lead, bells or pluck) and three effects (filter, drive, chorus, echo, reverb, squeeze, crush or duck). The master has three effect slots too.
- Eight patterns per track, each 1, 2, 4 or 8 bars long. A note can have any pitch, start, length and velocity.
- A piano roll to draw, select, move, stretch, copy and quantize notes, with a velocity lane. It shades the song's scale but doesn't hold you to it.
- Recording from a MIDI keyboard into the current pattern, with a bar of count-in. It loops and adds to what is there, keeps your timing and dynamics unless you ask it to quantize, and undoes in one step.
- A 64-bar timeline of patterns. A long pattern plays through the bars you lay it over, then repeats. **Song** plays it; **Pattern** loops each track's current pattern instead.
- Four modulators (LFOs, random, kick follower). Press **Assign**, then drag any knob to set how far it moves.
- Automation for any knob, with a lane along the song. Record it by moving the knob while the song plays, or draw it. Bounces include it.
- Any MIDI keyboard plays the selected track, with velocity and sustain pedal, at any pitch. Plug one in whenever you like. On drums, every octave plays the kit, laid out like General MIDI.
- A metronome (**Click**), which bounces leave out.
- Mute, solo, shared reverb and delay, kick-driven pumping, glue compression, stereo width.
- Undo and redo for every edit, and JSON songs. Songs from earlier versions still open; saving one updates it.

| Key | Does |
|---|---|
| Space | Play or stop |
| R | Record into the selected track's pattern, or stop |
| 1-8 | Choose the selected track's pattern |
| A S D F G H J K L ; | Play the selected track |
| W | Record knobs as you move them, or stop doing so |
| C | Turn the metronome on or off |
| Cmd-Z, Shift-Cmd-Z, Cmd-S | Undo, redo, save |

In the piano roll:

| Do this | To |
|---|---|
| Click, or drag right | Write a note. On drums, dragging writes a row of hits and clicking a hit clears it |
| Drag a note, or its right end | Move or stretch it, with the rest of the selection |
| Shift-drag, Shift-click, Cmd-A, Escape | Select a box, one more note, everything, nothing |
| Option-drag, or Cmd-C and Cmd-V | Copy. Pasting into the same pattern carries on after the original |
| Right-drag, or Delete | Erase |
| Arrow keys, Shift-Up, Shift-Down | Move the selection by a grid line, a semitone or an octave |
| Q | Quantize the selection, or the whole pattern |
| Scroll | See other pitches |

On the Automate page, press a knob to see its lane. A mark under a knob means it has one.

| Do this | To |
|---|---|
| Drag, or click | Draw a curve, or add a point |
| Drag a point | Move it |
| Shift-drag | Draw a straight line |
| Right-drag | Erase points |
| Scroll | See other bars, when zoomed in |

Lanes play with **Song**, not **Pattern**. Moving a knob without recording it overrides its lane until you let go.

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
