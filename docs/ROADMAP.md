# Roadmap

The goal is one program with Reason's rack, Logic's arranging and mixing, FL Studio's patterns, and Bitwig's modulation.

Milestones are in order, without dates. Each should leave something you can play, and is finished when its "Done when" line is true. Change the order here when priorities change.

## Which model does what

Work that isn't done yet is marked **[Sonnet]** or **[Opus]**. The split is a judgment from building milestones 1 to 4, not a measurement, so move an item if it turns out wrong.

**Sonnet** gets work that has a pattern in the code to copy, stays mostly in one package, and has a test that proves it. **Opus** gets work where a mistake is easy to make and hard to see:

- the audio callback, threads, or anything that must not lock or allocate
- lining things up in time: recording, latency, tempo
- the song format, or how `Cmd` packs an edit into 64 bits
- design that later milestones build on
- anything where the tests could pass and the sound still be wrong

Where a milestone has both, Opus goes first, and leaves an interface and one worked example for Sonnet to follow.

A Sonnet task should be started with: the item below, `docs/ARCHITECTURE.md`, and the file named as its pattern. It is finished when the checks in the README pass and `app.probe.main -- full` reports no dropouts. It should stop and hand over to Opus if it finds it has to:

- add a `Cmd`, or change `Project` or its version
- edit `device_mac.c`, or the scheduling in `engine/engine.blood`
- remove a `@budget`, or loosen a test to make it pass

## Where we are

| Borrowed from | Works now | Biggest gap |
|---|---|---|
| Reason | One instrument and twelve effects per track, in a chain that can split into four branches | Splits inside splits, and knobs that turn several others |
| Logic | 64-bar timeline, mute, solo, sends, master strip, metronome, MIDI keyboards, automation, audio tracks | Buses, EQ, comping takes |
| FL Studio | Eight patterns per track of up to eight bars, piano roll, keyboard recording, sampler | Sliced audio |
| Bitwig | Four song-wide modulators that can move any knob, and three inside each device | Modulation per voice, clip launching |

Known limits: 16 tracks, 12 effects per track, 64 bars, 4/4 only, a fixed window size, and macOS on Apple Silicon only.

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

Built on 2026-12-25. A test records a sweep through the window and the engine, saves it, and checks that playing and bouncing it give the same samples. Still to do: sweep a filter by hand, and listen. Two things to know:

- Lanes play along the timeline only. While patterns loop, each knob stays where it was left.
- The reach of a modulator isn't a knob, so it can't be automated yet.
- The tempo has a lane, but it can only be drawn, not recorded. Built on 2026-12-25 and tested against the time a ramp should take. Still to do: listen to a song speed up and slow down.

### 4. Audio tracks

- Import WAV files, and record from a microphone or interface.
- Audio clips on the timeline: trim, split, fade and gain.
- A sampler instrument.
- Songs become a folder or bundle, because they need to carry audio.

**Done when** you can record a vocal over a beat, trim it, and reopen the song on another Mac.

Built on 2026-12-25. A test records a made-up input over a beat through the window and the engine, checks that the take lines up to the frame, trims it, and gets the same samples from a copy of the folder. Still to do: record a real voice, choose a file in the open panel, open a song on another Mac, and listen. Things to know:

- **Hear input** plays the input through headphones, without the track's effects. Built on 2026-12-25 and tested with made-up devices at five rates and with drifting clocks. Still to do: run `app.mic.main`, and sing with it.
- A sound can be up to ten minutes long, and a song holds 256 sounds and 512 clips.
- Changing the tempo moves clips but doesn't stretch them.
- Only WAV files can be imported.

### Loose ends from milestones 1 to 4

- New devices are built by the window and handed over, and each fades into the next, so swapping one can't click or hold up the music. Built on 2026-12-25 and tested with a steady tone. Still to do: swap effects while a song plays, and listen.
- Notes have a pan of their own, and can be slides, which bend a sounding note to another pitch. Built on 2026-12-25 and tested by measuring pitch before, during and after a slide on every instrument. Still to do: listen, above all to Pluck, where a slide speeds the string up or slows it down, so it also dies away sooner or later.

### 5. The patchable rack

- Up to twelve effects per track, in a chain that can split into parallel branches, as in Bitwig. Built on 2026-12-25. Tested by adding up branches rendered alone, by rewiring a steady tone, and by comparing two version 7 songs from before and after, which bounce to the same bytes. Still to do: follow the steps for splitting in the README, and listen. A branch can't be split again yet.
- Three modulators inside every device, which can follow its notes. Built on 2026-12-25. Tested by following them block by block, and by comparing two songs from before and after, which bounce to the same bytes. Still to do: follow the steps for **Mod** in the README, and listen. They act on a whole track, not on each voice.
- Groups of effects, and presets of an effect, a group or a track's whole rack. Built on 2026-12-25. Tested by loading a preset into another song and comparing the sound, sample for sample, by editing a rack at random and checking its groups after each edit, and by comparing the demo from before and after, which bounces to the same bytes. Still to do: follow the steps for presets in the README, and listen. No presets come with the app yet: someone has to make some that sound good. A group has no name or knobs of its own.
- **[Opus]** Knobs on a group that each turn several of its devices' knobs, as in Reason's Combinator. They need slots in `params`, so the song and preset formats both change.
- **[Sonnet]** More devices, one at a time. "Adding a device" in the architecture notes is the recipe, and the engine tests loop over every device. Someone still has to listen to each.

**Done when** a track can run two effect branches side by side, a preset of it loads into another song, and every version 7 song still sounds the same.

## Later

### 6. Plugins

- **[Opus]** Host Audio Units first, then CLAP or VST3. Blood has no plugin hosting, so this needs a C or Objective-C layer like the one in `device/`.
- **[Opus]** Keep a crashing plugin from taking the song with it. That may mean running plugins in a separate process, so decide it before writing the host.
- **[Opus]** Make up for the delay that plugins add, so that tracks stay in time.
- **[Sonnet]** A plugin browser with search and favorites, once the host can list what is installed.
- **[Sonnet]** Plain knobs for a plugin without a window of its own. Pattern: the device cards in `app/view.blood`.

**Done when** a song with an Audio Unit instrument and effect plays, saves, reopens and bounces the same, and killing the plugin doesn't stop the music.

### 7. Mixing and finishing

- **[Opus]** Buses, routing and sidechain inputs. Tracks are rendered in parallel because they share nothing; routing ends that, so it needs a new order of work.
- **[Opus]** A limiter that looks ahead, with its delay made up for.
- **[Sonnet]** An EQ, as an effect. Pattern: the filter in `engine/unit.blood`. An effect card has room for three knobs, so start with low, mid and high.
- **[Sonnet]** Export stems: one bounce per track. Pattern: `app/bounce.blood`. Decide first what happens to the shared reverb, delay and master, and say so in the README.
- **[Sonnet]** Loudness targets for bounces. `app.bounce.main` already measures loudness and true peak.
- **[Sonnet]** A mixer page with every track's level, pan, sends and meter. The knobs all exist already.

**Done when** a song can be mixed through buses, and its stems add up to the mix before the master.

### 8. Live performance

- **[Opus]** Launch clips and scenes from a grid, in time, and record the result to the timeline.
- **[Opus]** Let controller messages through from `device_mac.c`, which drops all but the pedal now, and play them on the engine thread.
- **[Sonnet]** Choosing which controller moves which knob, and saving that, once the messages arrive. Pattern: **Assign** for modulators.
- **[Sonnet]** The grid's drawing and mouse handling, once launching works. Pattern: the timeline in `app/view.blood`.

**Done when** you can perform a song from the grid, and the recording of it plays back the same.

## Alongside every milestone

- **Listen to it.** Tests show that sound comes out and stays in range, not that it is good.
- **A tutorial.** Someone who has never used a DAW should be able to make a song by following it. It should explain what each thing is for, not only which button to press, and checks we ask of a player should be written the same way. Built on 2026-12-25: `app.learn.main` goes from an empty window to a short saved song in 20 steps, with moving pictures for what is easier to see than to read. Tested by pressing whatever it outlines until the song is finished. Still to do: have someone new to DAWs follow it, and listen to the song it makes.
- **[Sonnet]** More lessons, one at a time: modulators, automation, splits, presets, and recording audio. The steps in the README are the starting point. Pattern: `app/lesson.blood`. The window has no way to start a lesson yet, because it can't open another song.
- **No dropouts.** `app.probe.main -- full` should report none before a merge.
- **Window basics.** **[Sonnet]** for scrolling, open and save dialogs (pattern: `device/panel_mac.m`), autosave and accessibility, one at a time. Opening another song from the window has to ask about unsaved work, as closing does. **[Opus]** for resizing, because the drawing and the mouse handling both assume fixed sizes.
- **Old songs open.** Each format change comes with a conversion and a test. **[Opus]**, always.

## Decisions

Made on 2026-12-24:

1. **Patching works like Bitwig's.** Devices sit in a chain that can hold parallel branches, not free cables everywhere. Milestone 5 and plugin hosting build on this.
2. **macOS first.** Other platforms would be nice but aren't a goal. Keep platform code inside `device/` so the option stays open, and don't delay features for it.
3. **The name is Marrow.** Chosen on 2026-12-25, in place of "Blood DAW". Marrow is where blood is made. No trademark search has been done, and one is needed before selling anything under it.
4. **The license is GPLv3 or later.** Chosen on 2026-12-25, so that nobody can sell a closed version. Blood is MIT, and its third-party notices list only licenses that fit with this. A downloadable app has to come with those notices, and with a way to get the source. Before accepting code from anyone else, decide whether to ask for the right to relicense it.
