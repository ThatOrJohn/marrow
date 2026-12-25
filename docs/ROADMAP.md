# Roadmap

The goal is one program with Reason's rack, Logic's arranging and mixing, FL Studio's patterns, and Bitwig's modulation.

Milestones are in order, without dates. Each should leave something you can play, and is finished when its "Done when" line is true. Change the order here when priorities change.

## Where we are

| Borrowed from | Works now | Biggest gap |
|---|---|---|
| Reason | One instrument and three reorderable effects per track | Longer chains with parallel branches |
| Logic | 64-bar timeline, mute, solo, sends, master strip, metronome, MIDI keyboards, automation | Audio tracks |
| FL Studio | Eight patterns per track of up to eight bars, piano roll, keyboard recording | Per-note pan and slides, sliced audio |
| Bitwig | Four song-wide modulators that can move any knob | Per-device modulators, clip launching |

Known limits: 16 tracks, 64 bars, 4/4 only, a fixed window size, and macOS on Apple Silicon only.

## Next

### 1. Play it live

- Notes, velocity and sustain pedal from any connected MIDI keyboard, including one plugged in while the app runs.
- Any pitch, not only notes in the song's scale.
- A metronome.

**Done when** you can plug in a keyboard and play any track over the demo.

Built on 2026-12-24 and tested with a virtual keyboard. Still to do: play it on a real one, and listen.

### 2. Real notes, and recording them

- Any pitch, start, length and velocity, and patterns longer than one bar.
- Record from a keyboard into the current pattern, with a count-in and optional quantize.
- A piano roll with select, move and copy.

**Done when** a recorded take keeps its timing and dynamics, can be edited note by note, and undoes in one step.

Built on 2026-12-25 and tested with simulated keys through the live engine. Still to do: record a take on a real keyboard, and check that it feels in time, over Bluetooth headphones too. Two things to know:

- Changing the key or scale no longer transposes the song, because notes now have pitches of their own. Select all and use the arrow keys instead.
- The computer's keys can be recorded too, but every note comes out the same length and loudness.

### 3. Automation

- Lanes on the timeline for any knob, drawn by hand or recorded by moving it.
- Every knob already has a numbered slot that modulators use. Automation should use the same one.

**Done when** a filter sweep recorded from the screen plays back and bounces identically.

Built on 2026-12-25. A test records a sweep through the window and the engine, saves it, and checks that playing and bouncing it give the same samples. Still to do: sweep a filter by hand, and listen. Three things to know:

- Lanes play along the timeline only. While patterns loop, each knob stays where it was left.
- Tempo and the reach of a modulator aren't knobs, so they can't be automated yet.
- Points are moved one at a time. Selecting and copying them, as in the piano roll, would come next.

### 4. Audio tracks

- Import WAV files, and record from a microphone or interface.
- Audio clips on the timeline: trim, split, fade and gain.
- A sampler instrument.
- Songs become a folder or bundle, because they need to carry audio.

**Done when** you can record a vocal over a beat, trim it, and reopen the song on another Mac.

## Later

### 5. The patchable rack

- Any number of devices per track, in a chain that can split into parallel branches, as in Bitwig.
- Device groups and saved presets.
- Modulators that live inside a device.

### 6. Plugins

- Host Audio Units first, then CLAP or VST3.
- Blood has no plugin hosting, so this needs a C or Objective-C layer like the one in `device/`.
- A crashing plugin should not take the song with it. That may mean running plugins in a separate process.

### 7. Mixing and finishing

- Buses, routing, sidechain inputs, EQ and a limiter.
- Export stems, and loudness targets.

### 8. Live performance

- Launch clips and scenes from a grid, and record the result to the timeline.
- Map MIDI controllers to any knob.

## Alongside every milestone

- **Listen to it.** Tests show that sound comes out and stays in range, not that it is good.
- **No dropouts.** `app.probe.main -- full` should report none before a merge.
- **Swap devices without clicks.** Installing one allocates memory on the engine thread. Build it elsewhere and hand it over.
- **Window basics.** Resizing, scrolling, open and save dialogs, a warning before closing unsaved work, autosave, and accessibility.
- **CI.** Nothing runs the checks on pull requests yet.
- **Old songs open.** Each format change comes with a conversion and a test.

## Decisions

Made on 2026-12-24:

1. **Patching works like Bitwig's.** Devices sit in a chain that can hold parallel branches, not free cables everywhere. Milestone 5 and plugin hosting build on this.
2. **macOS first.** Other platforms would be nice but aren't a goal. Keep platform code inside `device/` so the option stays open, and don't delay features for it.
3. **The name is "Blood DAW" for now.**
