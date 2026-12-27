# Roadmap

The goal is one program with Reason's rack, Logic's arranging and mixing, FL Studio's patterns, and Bitwig's modulation.

Milestones are in order, without dates. Each should leave something you can play, and is finished when its "Done when" line is true. Change the order here when priorities change.

## Picking something to work on

Work that isn't done yet is marked **[Starter]** or **[Core]**. The split is a judgment, so move an item if it turns out wrong.

**Starter** work has a pattern in the code to copy, stays mostly in one package, and has a test that proves it. **Core** work is where a mistake is easy to make and hard to see:

- the audio callback, threads, or anything that must not lock or allocate
- lining things up in time: recording, latency, tempo
- the song format, or how `Cmd` packs an edit into 64 bits
- design that later milestones build on
- anything where the tests could pass and the sound still be wrong

Where a milestone has both, the core work goes first, and leaves an interface and one worked example for the rest to follow.

To begin a starter task, read the item below, the [architecture notes](ARCHITECTURE.md), and the file named as its pattern. It is finished when the checks in the README pass and `app.probe.main -- full` reports no dropouts. Stop and ask if it turns out to need any of these, because then it is core work:

- a new `Cmd`, or a change to `Project` or its version
- a change to `device_mac.c`, or to the scheduling in `engine/engine.blood`
- removing a `@budget`, or loosening a test to make it pass

## Where we are

| Inspired by | Works now | Biggest gap |
|---|---|---|
| Reason | One instrument and twelve effects per track, in a chain that can split into four branches | Splits inside splits, and knobs that turn several others |
| Logic | 64-bar timeline, mute, solo, sends, buses with racks, sidechain, limiter, master strip, metronome, MIDI keyboards, automation, audio tracks | Comping takes, more than two buses |
| FL Studio | Eight patterns per track of up to eight bars, piano roll, keyboard recording, sampler | Sliced audio |
| Bitwig | Four song-wide modulators that can move any knob, and three inside each device | Modulation per voice, clip launching |

Known limits: 16 tracks, 12 effects per track, 64 bars, 4/4 only, a minimum window size, and macOS on Apple Silicon only.

## Next

### First: an app to download

The people the tutorial is for need something to double-click.

- `tools/make_app.sh` builds `Marrow.app`, and the window can start, open and switch songs, and the tutorial. Built on 2026-12-25. Tested by pressing through the built app, and opening songs as Finder does. A real microphone was recorded from the app on 2026-12-25. Still to do: choose a song in the **Open a song** dialog by hand.
- It is on GitHub Releases, since 2026-12-25. macOS warns about apps that Apple hasn't notarized, and notarizing needs a paid membership: see "Paying for it". The steps for opening such a copy are in the README, and a downloaded copy of 0.2.0 was opened on 2026-12-25.
- **Export WAV**, on Home, makes a sound file of the song. Built on 2026-12-25. Tested by comparing the file with a bounce, byte for byte, and by exporting, replacing and stopping in the built app. Still to do: listen to the file.
- Exporting shares out the tracks between four threads, as playing does. Built on 2026-12-25. Tested by comparing it with one thread, sample for sample. On an M1, a song with 16 busy tracks takes 2.5 s instead of 6.9 s, but the demo only 8 s instead of 10 s, because Strings is most of its work and a track can't be split.

**Done when** someone who has never used a terminal can download Marrow, finish the tutorial, and open their song again the next day.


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

Built on 2026-12-25. A test records a made-up input over a beat through the window and the engine, checks that the take lines up to the frame, trims it, and gets the same samples from a copy of the folder. A first recording from a real microphone, on 2026-12-25, looked good. Still to do: check by ear that a take is in time with the beat, choose a file in the open panel, open a song on another Mac, and listen. Things to know:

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
- **[Core]** Knobs on a group that each turn several of its devices' knobs, as in Reason's Combinator. They need slots in `params`, so the song and preset formats both change.
- **[Starter]** More devices, one at a time. "Adding a device" in the architecture notes is the recipe, and the engine tests loop over every device. Someone still has to listen to each.

**Done when** a track can run two effect branches side by side, a preset of it loads into another song, and every version 7 song still sounds the same.

## Later

### 6. Plugins

- 0.4.0 adds one session-only stereo AUv2 master effect with generic parameter sliders in `device/au_mac.m`. **[Core]** Add persistent state, per-track effects and instruments.
- **[Core]** Keep a crashing plugin from taking the song with it. That may mean running plugins in a separate process, so decide it before writing the host.
- **[Core]** Make up for the delay that plugins add, so that tracks stay in time.
- **[Starter]** A plugin browser with search and favorites, once the host can list what is installed.
- **[Starter]** Extend the generic editor with units and value readouts.

**Done when** a song with an Audio Unit instrument and effect plays, saves, reopens and bounces the same, and killing the plugin doesn't stop the music.

### 7. Mixing and finishing

- Two buses with racks, sends and automation of their own, and a Duck that can listen to any track. Built on 2026-12-26. Tested by comparing songs from before and after: the demo exports to the same bytes, and one that uses buses differs by less than 0.000001 of full scale. Still to do: follow the steps for Duck in the README, and listen. A bus can't go into another bus, and a Duck hears a track about 1.3 ms late, so that tracks can still render side by side.
- A limiter that looks 5 ms ahead, with its delay made up for in exports and recordings. Built on 2026-12-26. Tested with noise and spikes far over full scale. Still to do: turn it on, raise the master's Level, and listen. It limits samples, not the true peaks between them.
- 0.4.0 adds a stackable parametric Bell EQ.
- Stems for tracks, buses with effects, and the shared returns. Built on 2026-12-26. A test adds them up and compares the sum with what goes into the master.
- `app.bounce.main --lufs N` brings a bounce to a loudness target, with true peaks kept under -1 dBTP. Built on 2026-12-26. Tested with tones, and by bouncing the demo at several targets. Still to do: listen to the demo at -14 and at -9.
- **[Starter]** Choosing a loudness target for **Export WAV** in the window. Pattern: `app/bounce.blood`.
- The mixer page shows channels, buses, levels and meters. **[Starter]** Show send controls when there are too many channels for them to fit side by side.

**Done when** a song can be mixed through buses, and its stems add up to the mix before the master.

### 8. Live performance

- **Shipped in 0.6.0** Launch instrument patterns and scenes on bar lines and capture them to the timeline.
- **Shipped in 0.7.0** Launch audio sections and automation, write knob moves into the playing section and capture the performance as editable clips and lanes.
- **[Core]** Let controller messages through from `device_mac.c`, which drops all but the pedal now, and play them on the engine thread.
- **[Starter]** Choosing which controller moves which knob, and saving that, once the messages arrive. Pattern: **Assign** for modulators.

**Done when** you can perform a song from the grid, and the recording of it plays back the same.

## Alongside every milestone

- **Listen to it.** Tests show that sound comes out and stays in range, not that it is good.
- **Teach each feature.** Update [in-app help and lessons](#in-app-help-and-lessons) as controls change. Explain what each action is for in the checks we ask players to try, too.
- **No dropouts.** `app.probe.main -- full` should report none before a merge.
- **Window basics.** 0.4.0 adds recovery snapshots, keyboard track navigation, screen reader announcements and wider Arrange and Mixer layouts. **[Core]** Expand the remaining editors and support smaller windows. **[Starter]** More keyboard and VoiceOver coverage for knobs and grids.
- **Old songs open.** Each format change comes with a conversion and a test. **[Core]**, always.

### In-app help and lessons

Keep **Make Your First Song** short. Built on 2026-12-25, `app.learn.main` goes from an empty window to a saved song in 20 steps. It shows moving pictures and checks the song as you work, so you can take another route, undo a step or come back later. Following the outlines works in testing. We still need to see what a new player learns.

#### P0 · Test the first song and add Quick Help

- Watch someone new to DAWs try the tutorial without coaching. Note where they get stuck, listen to the result together and ask them to repeat an edit unaided. Fix confusing steps before adding more.
- **Shipped in 0.8.0** The collapsible **Quick Help** panel below the rack follows hover and keyboard focus across the transport, tracks, editors, mixer, Live grid, modulators, rack and tutorial. Use **Help ?** or `?` to toggle it without interrupting playback. Cover each control's purpose, when to use it, what to listen for, shortcuts and gestures. Offer a small experiment and a **Show me how** link where there's a lesson.
- For example, on a compressor's **Attack** knob, explain how a slower attack lets more of the initial hit through. Invite the player to turn it up slowly over a drum loop.
- Keep one source for control descriptions and shortcuts across tooltips, Quick Help, lessons, searchable help and the keyboard reference.

#### P1 · Open Learn and get unstuck

- **Shipped in 0.8.0** **Learn** opens **Make your first song** and **Record audio** in separate practice songs and resumes each one. As lessons are added, keep letting players start any of them, skip ahead and resume without prerequisites. Aim for 3–8 minutes per follow-up lesson. Open a suitable practice song and leave the player with something musical they made.
- **Added after 0.8.0** Automation teaches a two-point level fade. Mixing covers fader balance, pan and reverb sends. Each has a separate practice song and bookmark.
- **[Starter]** Write one lesson at a time. Use the README walkthroughs, `app/lesson.blood` and `app/courses.blood`. Keep the checks based on what changed in the song.
- Quick Help now checks audio output, mute, solo and empty tracks or patterns on selection. Expand this into **Why can't I hear anything?** on demand. Check the current song and devices for soloed or muted tracks, disconnected inputs, an empty arrangement and recording setup problems. Explain the cause and offer to show the relevant control or apply a specific fix. For example, if the drums are soloed and the bass is silent, offer **Show me** and **Clear solo**.

#### P2 · Hear the difference and try it in your song

- Let players switch between before and after in help while the same passage loops. Try dry and reverberant vocals, drums with and without compression, straight and swung rhythms, and different filter settings.
- Start a guided task from help in the open song. Walk through a fade, punchier drums, a vocal take, movement in a sound or an export. Make edits undoable and offer a practice copy before experimenting.

#### P3 · Practice independently and expand the tracks

After a lesson, offer an optional challenge with a musical goal and no highlighted controls. For example, ask the player to fade out the last four bars on a different track. Check the result and let them ask for a hint.

Build out these tracks as the features arrive, starting with the P1 lessons. Keep advanced lessons open to anyone.

| Track | What to try |
| --- | --- |
| Your First Song | Make a beat, bass line and tune, arrange them, add echo, mix and save |
| Beats & Rhythm | Vary velocity, add swing and write a fill |
| Melody & Harmony | Build bass lines and chords from scales and layer parts |
| Recording | Set up a microphone, record and edit takes |
| Sound Design | Shape oscillators with envelopes, filters and modulators |
| Arrangement | Build sections, transitions and automation |
| Mixing | Set gain, use EQ and compression, place sounds with spatial effects |
| Live Performance | Launch clips and move between scenes |
| Finishing & Sharing | Check final levels, export and share a song |
| Power User | Use shortcuts, routing, splits and presets to speed up repeated work |

**Done when** a beginner can finish and share a song without leaving Marrow for instructions, and an experienced player can hide all teaching aids and work uninterrupted.

## Paying for it

Marrow has no budget. It uses what is free for open source projects, and pays for anything else only out of what it brings in. So there is no domain, and no promise that every release will be notarized by Apple.

The source stays free. Apple's yearly membership, which notarizing needs, is something we are considering, not something promised. Donations help with the project's costs in general: giving doesn't buy the membership, a notarized release or any feature.

These are ideas for covering costs, and none is decided:

- Donations.
- Charging for the ready-to-run app, while anyone can still build it for free.
- Packs of presets and sounds.
- More lessons inside the app. The first stays free.

Ruled out: subscriptions, ads, and locking basic features.

## Decisions

Made on 2026-12-24, unless they say otherwise:

1. **Patching works like Bitwig's.** Devices sit in a chain that can hold parallel branches, not free cables everywhere. Milestone 5 and plugin hosting build on this.
2. **macOS first.** Other platforms would be nice but aren't a goal. Keep platform code inside `device/` so the option stays open, and don't delay features for it.
3. **The name is Marrow.** Chosen on 2026-12-25, in place of "Blood DAW". Marrow is where blood is made. No trademark search has been done, and one is needed before selling anything under it.
4. **The license is GPLv3 or later.** Chosen on 2026-12-25, so that nobody can sell a closed version. Blood is MIT, and its third-party notices list only licenses that fit with this. A downloadable app has to come with those notices, and with a way to get the source. Before accepting code from anyone else, decide whether to ask for the right to relicense it.
