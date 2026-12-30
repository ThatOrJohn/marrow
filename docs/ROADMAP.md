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
| Reason | One instrument and twelve effects per track, in a chain that can split into four branches. Groups have macros, knobs that turn several others | Splits inside splits |
| Logic | 256-bar timeline, mute, solo, sends, buses with racks, sidechain, limiter, master strip, metronome, MIDI keyboards, automation, audio tracks | Comping takes, more than two buses |
| FL Studio | Eight patterns per track of up to eight bars, piano roll, keyboard recording, sampler that slices drum loops | Slices with effects of their own |
| Bitwig | Four song-wide modulators that can move any knob, three inside each device, and a Live grid that launches patterns, audio and scenes. MIDI controllers can learn to move any knob | Modulation per voice |

Known limits: 32 tracks, 12 effects per track, 256 bars, 1,024 points per automation lane, 4/4 only, a minimum window size, and macOS on Apple Silicon only.

## Next

### 0.18.0: chop a loop

- **[Core]** Slice a drum loop in the Sampler: find the hits, put each on its own key, and write a pattern that plays them in order. The [architecture notes](ARCHITECTURE.md#slices) have the design. The song format changes.
- Export every track before its bus, as a second choice in the File menu. Each file has the track's effects, fader and pan, but not the bus's effects or fader. The stems stay as they were, and the window says which set adds up to the mix. Built on 2026-12-28. Still to do: open the files in another program and check that they start together.
- Move and trim audio clips from the keyboard, in `app/tape_keys.blood`. Built on 2026-12-29. Tested by pressing the keys through the window. Still to do: try it with VoiceOver.
- Go through the starter sounds in the [listening checklist](listening-checklist.md) before the release.

**Done when** you can chop a drum loop, rearrange it, change the tempo, and have it reopen and bounce the same, and when a track on a bus with effects can be exported on its own.

### 0.19.0: turn real knobs

- **[Core]** Macros: four knobs on a group that each turn several of its effects' knobs. The [architecture notes](ARCHITECTURE.md#macros) have the design. The song and preset formats change. Built on 2026-12-29. Still to do: follow the steps for macros in the README, listen to the results, Space Lead's macro included, and try them with VoiceOver.
- **[Core]** MIDI Learn: move a knob or slider on a controller to choose what it moves, and save that with the song. Built on 2026-12-29, and tested with simulated MIDI. Still to do: try it with a real controller, and with VoiceOver.
- **Save As** copies the open song and its sounds under a new name, and carries on in the copy. Built on 2026-12-29, and tried by hand through its dialog.

**Done when** a controller moves a macro that turns two knobs in opposite directions, a recorded move of it plays back and bounces the same, and all of it survives saving and reopening.

Left out: macros on a whole track, naming macros, knobs that send steps instead of positions, 14-bit controllers, lights or motors on a controller, and mappings shared between songs.

### 0.20.0: learn what is there

- Every control has help in Quick Help, and a test keeps it so. Built on 2026-12-29.
- Lessons on slicing a loop and on macros, with room for more in Learn. Built on 2026-12-29, followed by hand and listened to.
- **Start over** in Learn puts a lesson's practice song in the Trash and begins again with a new one. Built on 2026-12-29, and tried by hand.
- The Audio page names the input that macOS has chosen, warns of Bluetooth, and shows the input's level while it is open. Built on 2026-12-29, and tried by hand with a real microphone.
- **[Core]** Audio clips that follow the song's tempo and keep their pitch. The [architecture notes](ARCHITECTURE.md#clips-that-follow-the-tempo) have the design. The song format changes. Built on 2026-12-29. Tested by timing clicks through tempo changes and a ramp, by measuring the pitch of a steady tone, and by comparing bounces of a reopened song. Still to do: follow the steps in the README, listen to real loops and takes at other tempos, and try the controls with VoiceOver. The first change of tempo can hold up the window while it finds the hits in the recordings. Combining takes comes next.

**Done when** a loop and a recorded take both stay on the beat through a tempo change and a tempo ramp, at their own pitch, in Song and on Live pads, and the song reopens and bounces the same.

Left for later: a lesson on audio that follows the tempo. `app.coverage.main` lists it as a gap.

### First: an app to download

The people the tutorial is for need something to double-click.

- `tools/make_app.sh` builds `Osso.app`, and the window can start, open and switch songs, and the tutorial. Built on 2026-12-25. Tested by pressing through the built app, and opening songs as Finder does. A real microphone was recorded from the app on 2026-12-25. Still to do: choose a song in the **Open a song** dialog by hand.
- It is on GitHub Releases, since 2026-12-25. macOS warns about apps that Apple hasn't notarized, and notarizing needs a paid membership: see "Paying for it". The steps for opening such a copy are in the README, and a downloaded copy of 0.2.0 was opened on 2026-12-25.
- **Export WAV**, on Home, makes a sound file of the song. Built on 2026-12-25. Tested by comparing the file with a bounce, byte for byte, and by exporting, replacing and stopping in the built app. Still to do: listen to the file.
- Exporting shares out the tracks between four threads, as playing does. Built on 2026-12-25. Tested by comparing it with one thread, sample for sample. On an M1, a song with 16 busy tracks takes 2.5 s instead of 6.9 s, but the demo only 8 s instead of 10 s, because Strings is most of its work and a track can't be split.

**Done when** someone who has never used a terminal can download Osso, finish the tutorial, and open their song again the next day.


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
- Changing the tempo moves clips. Since 0.20.0 it also stretches the ones that follow it.
- Only WAV files can be imported.

### Loose ends from milestones 1 to 4

- New devices are built by the window and handed over, and each fades into the next, so swapping one can't click or hold up the music. Built on 2026-12-25 and tested with a steady tone. Still to do: swap effects while a song plays, and listen.
- Notes have a pan of their own, and can be slides, which bend a sounding note to another pitch. Built on 2026-12-25 and tested by measuring pitch before, during and after a slide on every instrument. Still to do: listen, above all to Pluck, where a slide speeds the string up or slows it down, so it also dies away sooner or later.

### 5. The patchable rack

- Up to twelve effects per track, in a chain that can split into parallel branches, as in Bitwig. Built on 2026-12-25. Tested by adding up branches rendered alone, by rewiring a steady tone, and by comparing two version 7 songs from before and after, which bounce to the same bytes. Still to do: follow the steps for splitting in the README, and listen. A branch can't be split again yet.
- Three modulators inside every device, which can follow its notes. Built on 2026-12-25. Tested by following them block by block, and by comparing two songs from before and after, which bounce to the same bytes. Still to do: follow the steps for **Mod** in the README, and listen. They act on a whole track, not on each voice.
- Groups of effects, and presets of an effect, a group or a track's whole rack. Built on 2026-12-25. Tested by loading a preset into another song and comparing the sound, sample for sample, by editing a rack at random and checking its groups after each edit, and by comparing the demo from before and after, which bounces to the same bytes. Still to do: follow the steps for presets in the README, and listen. 24 starter sounds come with the app since 0.9.0. Still to do: follow the [listening checklist](listening-checklist.md) and adjust the ones that don't earn their place. A group has no name or knobs of its own.
- **[Core]** Knobs on a group that each turn several of its devices' knobs, as in Reason's Combinator. They need slots in `params`, so the song and preset formats both change.
- **[Starter]** More devices, one at a time. "Adding a device" in the architecture notes is the recipe, and the engine tests loop over every device. Someone still has to listen to each.

**Done when** a track can run two effect branches side by side, a preset of it loads into another song, and every version 7 song still sounds the same.

## Later

### 6. Plugins

- 0.4.0 adds one stereo AUv2 master effect with generic parameter sliders in `device/au_mac.m`. **[Core]** Add per-track effects and instruments.
- The master Audio Unit is saved with the song, with its settings and bypass. Built on 2026-12-28. Tested with Apple's Low Pass Filter, which renders the same samples after saving and reopening, and with an effect that isn't installed. Still to do: try third-party effects.
- **[Core]** Keep a crashing plugin from taking the song with it. That may mean running plugins in a separate process, so decide it before writing the host.
- **[Core]** Make up for the delay that plugins add, so that tracks stay in time.
- The master Audio Unit browser searches installed AUv2 effects by name and remembers favorites on this Mac. The native test covers filtering, empty results and adding, reopening and removing a favorite.
- The generic editor shows live slider values with standard and plug-in-defined units. Tested with Apple’s Low Pass Filter, including Cancel.

**Done when** a song with an Audio Unit instrument and effect plays, saves, reopens and bounces the same, and killing the plugin doesn't stop the music.

### 7. Mixing and finishing

- Two buses with racks, sends and automation of their own, and a Duck that can listen to any track. Built on 2026-12-26. Tested by comparing songs from before and after: the demo exports to the same bytes, and one that uses buses differs by less than 0.000001 of full scale. Still to do: follow the steps for Duck in the README, and listen. A bus can't go into another bus, and a Duck hears a track about 1.3 ms late, so that tracks can still render side by side.
- A limiter that looks 5 ms ahead, with its delay made up for in exports and recordings. Built on 2026-12-26. Tested with noise and spikes far over full scale. Still to do: turn it on, raise the master's Level, and listen. It limits samples, not the true peaks between them.
- 0.4.0 adds a stackable parametric Bell EQ.
- Stems for tracks, buses with effects, and the shared returns. Built on 2026-12-26. A test adds them up and compares the sum with what goes into the master.
- MIDI file export, from the File menu or with `app.bounce.main`. Built on 2026-12-28 for 0.17.0. Tested by reading the files back, with Apple's own MIDI file reader, and by opening an export in another music program. Slides are left out, because MIDI files have no common way to write them. Importing MIDI files isn't built.
- `app.bounce.main --lufs N` brings a bounce to a loudness target, with true peaks kept under -1 dBTP. Built on 2026-12-26. Tested with tones, and by bouncing the demo at several targets. Still to do: listen to the demo at -14 and at -9.
- **Shipped in 0.6.0** **Export WAV** in the window can aim for a loudness, from -36 to -6 LUFS.
- The mixer page shows channels, buses, levels and meters. When the knobs no longer fit side by side, the Mixer stacks draggable send values on tracks and buses, and Space and Damp on the master.

**Done when** a song can be mixed through buses, and its stems add up to the mix before the master.

### 8. Live performance

- **Shipped in 0.6.0** Launch instrument patterns and scenes on bar lines and capture them to the timeline.
- **Shipped in 0.7.0** Launch audio sections and automation, write knob moves into the playing section and capture the performance as editable clips and lanes.
- **Built for 0.17.0** Capture a take after the end of the song, so that the pads it was played from stay as they were.
- **[Core]** Let controller messages through from `device_mac.c`, which drops all but the pedal now, and play them on the engine thread.
- **[Starter]** Choosing which controller moves which knob, and saving that, once the messages arrive. Pattern: **Assign** for modulators.

**Done when** you can perform a song from the grid, and the recording of it plays back the same.

### 9. Work with an agent

Ask an AI agent of your own choosing to change a song, such as "make the drums busier in bar 8", over the Model Context Protocol (MCP). Osso includes no AI and sends nothing anywhere itself. Added on 2026-12-28. Nothing is built.

- **[Core]** First, a command-line server that works on copies: read a song in musical terms, make checked edits, save the result as a new song and export a WAV. It never writes over a song, because an open one lives in the window and saving there would replace the agent's changes. If what comes out isn't musically useful, stop here.
- **[Core]** Then the open song. It needs a way into the running app that doesn't touch the audio thread. Each request becomes ordinary `Cmd`s in one undo step, and is refused during a recording or a capture. The window shows that an agent is connected and what it changed. Off until the player turns it on, reachable only from the same Mac, and with no access to files outside the song.
- **[Starter]** More tools, one at a time, for mixing, arranging and sound design, once the first few set the pattern.

**Done when** you can ask an agent for a drum fill, hear it in the open song, and take it back with one Cmd-Z.

## Alongside every milestone

- **Listen to it.** Tests show that sound comes out and stays in range, not that it is good. The [listening checklist](listening-checklist.md) covers Phaser and the starter sounds. Phaser passed on 2026-12-28. The starter sounds are still to do.
- **Teach each feature.** Update [in-app help and lessons](#in-app-help-and-lessons) as controls change. Explain what each action is for in the checks we ask players to try, too.
- **No dropouts.** `app.probe.main -- full` should report none before a merge.
- **Window basics.** 0.4.0 adds recovery snapshots, keyboard track navigation, screen reader announcements and wider Arrange and Mixer layouts. In 0.18.0, Notes fills a bigger window, with more pitches and wider bars: see `Sheet` in `app/roll_view.blood`. **[Core]** Do the same for Automate, Live and audio clips, and support smaller windows. Also in 0.18.0, the arrow keys choose, move and trim audio clips. Splitting, fading and copying them still take a mouse. In 0.16.0, the arrow keys move a cursor along an automation lane, and Enter and Delete add, move and erase points there. Tested by pressing the keys through the window. Still to do: try it with VoiceOver. In 0.15.0, the arrow keys move a cursor over the bars in Arrange, and Enter and Delete place and clear patterns there. Tested by pressing the keys through the window. Still to do: try it with VoiceOver. Also in 0.15.0, arrows and Enter launch scenes, individual pads and stops in Live, including during capture. Delete or Backspace stops a track without leaving its pad. VoiceOver identifies the track, scene, contents and launch state. Pattern: the note cursor in `app/roll.blood`. In 0.14.0, the arrow keys move a cursor in the piano roll and drum grid, and Enter writes or erases a note there. Tab reaches rack knobs, mixer faders and sends. Arrows adjust them and Option makes smaller changes. VoiceOver can activate these controls for arrow-key adjustment and read channel names, values and mixer button states. The workflow was tried with VoiceOver on 2026-12-28, before the announcements were shortened. Still to do: listen again, and ask someone who uses VoiceOver every day to try the workflow. The UI library exposes these controls as buttons and lacks native slider increment and decrement actions. Master Audio Unit sliders now support arrow keys, fine adjustment with Option, reset with 0 and VoiceOver increment and decrement actions.
- **Old songs open.** Each format change comes with a conversion and a test. **[Core]**, always.

### In-app help and lessons

#### Done so far

**Home → Learn** has eleven independent lessons. Open any lesson with its button, or one of the first ten with its number key. **0** opens the tenth. Yellow outlines and animated examples guide each step. Osso checks the song as you work, so undoing an edit can reopen a step. Players can go back, skip ahead or leave at any time.

| Key | Lesson | Steps | What players do | In Learn since |
| --- | --- | ---: | --- | --- |
| 1 | Make your first song | 20 | Write drums, bass and a tune, arrange them, add echo, mix and save | 0.8.0 |
| 2 | Record audio | 8 | Choose an input, record over a drum beat and listen back | 0.8.0 |
| 3 | Automation | 8 | Place two level points to fade the strings while the drums stay steady | 0.8.1 |
| 4 | Mixing | 9 | Balance two tracks, pan the strings and send them to reverb | 0.8.1 |
| 5 | Beats & Rhythm | 12 | Fill in hats, soften them with velocity, add swing and write a drum fill | 0.8.2 |
| 6 | Sound Design | 9 | Shape strings into a pad with cutoff, attack, release and chorus | 0.8.2 |
| 7 | Arrangement | 10 | Copy a loop to sixteen bars, then clear parts to make an intro, a breakdown and an ending | 0.9.0 |
| 8 | Live Performance | 13 | Launch a Lead pad, switch scenes, capture a take and hear it in Song mode | 0.11.0 |
| 9 | EQ, Compression & Buses | 13 | Cut the strings with EQ, compress the drums and move two tracks on one bus fader | 0.12.0 |
| 0 | Slice a Loop | 12 | Slice a drum loop into time, repeat a clap, change the tempo and lay the new beat along the timeline | 0.20.0 |
| None | Macros | 10 | Group a filter and a drive, then turn both with one knob, in opposite directions | 0.20.0 |

Each lesson has a separate practice song and bookmark. **Save** keeps the edits and the current step. **Resume** returns to saved work. **Review** starts the instructions again with the player's song intact. **Start over** moves that song to the Trash and begins with a new one. For 0.8.1 we saved Automation and Mixing at different steps, reopened both in a fresh process and verified their editors, edits and distinct audio renders. Tests also cover undo, completion and review.

**Quick Help** shipped in 0.8.0. The collapsible panel follows pointer hover and keyboard focus across the workstation. **Help ?** or `?` toggles it during playback. It checks for missing audio output, mute, solo, missing clips and empty patterns.

**Show me how** arrived in 0.8.2. When a lesson covers the control being explained, Quick Help names it and Cmd-L opens it. The links come from the feature list in `app/features.blood`. Quick Help also notices a track or master level at zero.

Quick Help now includes listening experiments for Level, Pan, Reverb, Delay, Swing, Cutoff, Attack, Release, Tight and Mix. Since 0.12.0 it says what each effect under **INSERT FX** is for before it is added.

**Help ? → No sound?** checks the selected track, master level and playback mode. It offers undoable solo and mute fixes, editor shortcuts and an on-demand check for a default recording input and microphone permission.

Learn’s **A/B** buttons compare dry and reverberant takes or strings, light and heavy drum-loop compression, straight and swung timing, bright and dark filters, flat and cut strings, and light and heavy drum compression. **My mix** restores the player’s setting.

#### P0 · Check what players can do unaided

Use the [playtest guide](learn-playtest.md) for both sessions.

- **[Starter]** Watch someone new to DAWs make a first song without coaching. Note where they get stuck, listen to the result together and ask them to repeat an edit unaided. Keep the first lesson short.
- **[Starter]** Ask a player to switch between two unfinished lessons, reopen Osso the next day and resume both. Check whether Save, Resume and Review behave as they expect.

#### P1 · Connect help to lessons and troubleshoot playback

- **[Core]** Share control descriptions and shortcuts across tooltips, Quick Help, lessons, searchable help and the keyboard reference.

#### P2 · Hear the difference and work in an open song

- **[Core]** Guide a task in the player's own song, such as a fade, vocal take or export. Keep changes undoable and offer a practice copy before experimenting.

#### P3 · Practice independently and expand the tracks

- **[Core]** Offer an optional challenge without highlighted controls. For example, ask the player to fade out the last four bars of a different track. Check the result and offer a hint on request.
- **[Starter]** Add one lesson at a time using the README walkthroughs, `app/courses.blood` and `app/lesson.blood`. Aim for 3–8 minutes per follow-up lesson. Keep every lesson open without prerequisites. Test the actual edit, save, switching lessons, reopening and review in `app/courses_tests.blood`.

`blood run app.coverage.main` prints every feature with its Quick Help topics and its lesson, gaps first. The list is in `app/features.blood`. MIDI Learn can wait, because its lesson needs a controller.

Lessons that exist could also go further: accent single hits, build bass lines and chords from scales, layer parts, build transitions, edit several automation points, and put an effect on a bus.

The [architecture notes](ARCHITECTURE.md#what-has-help-and-a-lesson) say what a new control, feature or lesson needs.

**Done when** a beginner can finish and share a song without leaving Osso for instructions, and an experienced player can hide all teaching aids and work uninterrupted.

## Paying for it

Osso has no budget. It uses what is free for open source projects, and pays for anything else only out of what it brings in. So there is no domain, and no promise that every release will be notarized by Apple.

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
3. **The name is Osso.** Chosen on 2026-12-25, in place of "Blood DAW". *Osso* is Italian for bone, and bone marrow is where blood is made. No trademark search has been done, and one is needed before selling anything under it.
4. **The license is GPLv3 or later.** Chosen on 2026-12-25, so that nobody can sell a closed version. Blood is MIT, and its third-party notices list only licenses that fit with this. A downloadable app has to come with those notices, and with a way to get the source. Before accepting code from anyone else, decide whether to ask for the right to relicense it.
