# Roadmap

The goal is one program with Reason's rack, Logic's arranging and mixing, FL Studio's patterns, and Bitwig's modulation.

**Next** is what comes first. **Later** has no order or dates. Each piece of work should leave something you can play, and is finished when its "Done when" line is true. Move things here when priorities change.

## Picking something to work on

Work that isn't done yet is marked **[Starter]** or **[Core]**. The split is a judgment, so move an item if it turns out wrong.

**Starter** work has a pattern in the code to copy, stays mostly in one package, and has a test that proves it. **Core** work is where a mistake is easy to make and hard to see:

- the audio callback, threads, or anything that must not lock or allocate
- lining things up in time: recording, latency, tempo
- the song format, or how `Cmd` packs an edit into 64 bits
- design that later work builds on
- anything where the tests could pass and the sound still be wrong

Where something has both, the core work goes first, and leaves an interface and one worked example for the rest to follow.

To begin a starter task, read the item below, the [architecture notes](ARCHITECTURE.md), and the file named as its pattern. It is finished when the [checks](CONTRIBUTING.md#checks) pass and `app.probe.main -- full` reports no dropouts. Stop and ask if it turns out to need any of these, because then it is core work:

- a new `Cmd`, or a change to `Project` or its version
- a change to `device_mac.c`, or to the scheduling in `engine/engine.blood`
- removing a `@budget`, or loosening a test to make it pass

## Where we are

| Inspired by | Works now | Biggest gap |
|---|---|---|
| Reason | One instrument and twelve effects per track, in a chain that can split into four branches. Groups have macros, knobs that turn several others | Splits inside splits |
| Logic | 256-bar timeline, mute, solo, sends, buses with racks, sidechain, limiter, master strip, metronome, MIDI keyboards, automation, audio tracks with takes to combine | More than two buses, plugins on tracks |
| FL Studio | Eight patterns per track of up to eight bars, piano roll, keyboard recording, sampler that slices drum loops | Slices with effects of their own |
| Bitwig | Four song-wide modulators that can move any knob, three inside each device, and a Live grid that launches patterns, audio and scenes. MIDI controllers can learn to move any knob | Modulation per voice |

Known limits: 32 tracks, 12 effects per track, 256 bars, 1,024 points per automation lane, 4/4 only, a minimum window size, and macOS on Apple Silicon only.

## Next: a first song from someone who has never made music

Osso is for someone who has never made music first. They should be able to finish a song, then make another one without instructions. [Plugins](#plugins) matter most to people who already use another program, so they wait in Later.

Two milestones to try with new players, in the [playtests](#p0--check-what-players-can-do-unaided): a beat they like within ten minutes, and a song they have arranged, saved, exported and played outside Osso within thirty. Time spent exploring is fine. Time lost working out what to do next is not.

Everything planned for this is built. Voice memos, MP3s and other sound files can be [imported](GUIDE.md#importing-a-sound), or [dropped on the song from Finder](GUIDE.md#dropping-a-sound-from-finder). A song can be exported as a [smaller M4A file](GUIDE.md#sending-a-song-to-someone), and Osso offers to show it in Finder. What is left is to watch new players use it. What stops them decides what comes next.

### 1. Find the song after exporting it

The screen for this is built. What is left is to watch a new player use it.

**Done when** a new player finds and plays their export without help.

### 2. Learn by making something

Learn groups its lessons by topic. At the top, **Make your first song** shows each click from the first beat to a file. **A song of your own** then gives goals and no outlines: a beat, something low, something on top, a second part, an ending, and two versions to compare. A hint is there for whoever asks. In **Lo-Fi Beat**, the player moves a slice, compares straight and swung drums, adds a bass note and drops the drums for a short break. It ends by asking how the drums could come back bigger, which has more than one good answer. In **Bosso Nova**, the player adds the rim to a quiet groove, chooses a guitar for the chords, strips the middle back to the two of them and picks an ending. What is left is to watch new players use all four.

**Done when** a new player exports a song with two contrasting sections, then changes one thing and exports again without help. After the lo-fi beat, they can play two versions to explain a choice, and use the technique in a different song with the instructions closed.

### 3. Share it more easily

Both parts are built: a smaller M4A copy for sending to people, and dropping a sound from Finder onto a track or the Sampler. What is left is to check them by hand.

**Done when** the smaller copy plays on a phone, and a dropped file does the same as one chosen in the dialog.

## To check by hand

These are built and pass their tests, but they still need a full check by ear, by hand or on the right hardware. Delete a line once it's done. If something is wrong, open an issue.

**Listen**

- Each section of the [guide](GUIDE.md) with steps to try: [combining takes](GUIDE.md#combining-takes), with held notes across a join, [audio that follows the tempo](GUIDE.md#audio-that-follows-the-tempo), with real loops and takes, [macros](GUIDE.md#macros), Space Lead's included, [branches](GUIDE.md#splitting-into-branches), [modulators](GUIDE.md#modulators), [presets](GUIDE.md#presets) and [Duck](GUIDE.md#duck).
- The 24 starter sounds, with the [listening checklist](listening-checklist.md). Adjust the ones that don't earn their place.
- Slides on every instrument, above all Pluck, where a slide speeds the string up or slows it down, so it also dies away sooner or later.
- Swapping effects while a song plays, a filter sweep recorded by hand, and a song that speeds up and slows down.
- The limiter, with the master's Level raised. The demo at -14 and at -9 LUFS. An exported WAV file.
- The Audio page's **Too quiet**, with **Hear input** on in headphones, and a real voice near and far from the microphone.
- A recorded take against the beat. **Hear input** while singing, after running `app.mic.main`.

**Try with real equipment**

- Play and record a real MIDI keyboard, and check that it feels in time, over Bluetooth headphones too.
- Teach a real controller to move a knob and a macro.
- Load third-party effects as the master Audio Unit.
- Open a song on another Mac.
- Open tracks exported before their buses in another program, and check that they start together.

**Try with VoiceOver**

- Audio clips and their takes, clips that follow the tempo, macros, MIDI Learn, and the cursors in Arrange and Automate.
- The rack and mixer again, now that announcements are shorter. The workflow was last tried on 2026-12-28.
- Ask someone who uses VoiceOver every day to try the whole workflow.

**Try the dialogs**

- Export a song as M4A, send it to a phone and play it there.
- Drop a voice memo on an audio track, a Sampler, a drum track and the space below the tracks, in a small window and a big one.
- Choose a song in **Open a song**, and a WAV, a FLAC and an AAC file in the import dialog.
- Start a song from a MIDI file made by another program, from the File menu and from Home.

**Watch someone new**

- Someone who has never used a terminal downloads Osso, finishes the tutorial, and opens their song again the next day. See the [playtests](#p0--check-what-players-can-do-unaided).

## Done so far

The [release notes](https://github.com/ThatOrJohn/osso/releases) say what came when, and the [architecture notes](ARCHITECTURE.md) how it works. In short: an app to download, live playing and recording from MIDI keyboards, a piano roll, automation, audio tracks, a sampler that slices loops, a rack with branches, groups, macros and presets, MIDI Learn, buses, a limiter, stems, MIDI file export, a Live grid, sixteen lessons, audio that follows the tempo, and combining takes.

What those left out, in case someone needs it:

- **MIDI file import.** It makes a new song, and can't add to the one that is open. Volume, pan and pitch bends in the file are ignored.
- **Notes.** Notes have pitches of their own, so changing the key or scale doesn't transpose a song. Select all and use the arrow keys instead. The computer's keys record every note at the same length and loudness.
- **Automation.** The reach of a modulator can't be automated. The tempo's lane can be drawn but not recorded.
- **Takes.** None for notes from a keyboard. They have no names, colors or ratings, there is one combination at a time, and phrases are chosen on one track at a time.
- **Audio.** WAV, MP3, M4A, AIFF, FLAC and AAC files can be imported, but not Ogg or CAF. AAC and some MP3 files keep the short silence at their start. A sound can be up to ten minutes long, and a song holds 256 sounds and 512 clips.
- **Rack.** A branch can't be split again. Modulators act on a whole track, not on each voice. Groups can't be named.
- **Macros and controllers.** No macros on a whole track, names for macros, knobs that send steps instead of positions, 14-bit controllers, lights or motors on a controller, or mappings shared between songs.
- **Mixing.** A bus can't go into another bus. A Duck hears a track about 1.3 ms late, so that tracks can still render side by side. The limiter works on samples, not the true peaks between them.
- **Export.** MIDI files leave out slides, because there is no common way to write them. A track can't be split between threads, so an export takes at least as long as its busiest track.

## Later

### More devices

- **[Starter]** Add them one at a time. [Adding a device](ARCHITECTURE.md#adding-a-device) is the recipe, and the engine tests loop over every device. Someone still has to listen to each.

### More projects

- **[Starter]** If the [lo-fi beat](#2-learn-by-making-something) works in playtests, add others one at a time, reusing lessons that exist. Candidates are a trap beat, ambient music, a loop for a game and music from kitchen sounds.

**Done when** each one works from a fresh install and from the keyboard, can be resumed after quitting, and leaves an ordinary song to edit.

### Sounds and recordings

Add one when a project or a playtest needs it.

- **[Core]** Reverse a sample, and record a track back into the Sampler.
- **[Core]** Settings for the player's own microphone and room. Osso decides what is **Too quiet** by levels that are the same for everyone, `HUSH` and `QUIET` in `app/sounds.blood`, but a noisy room or a different microphone can need others. A short check could set them: stay silent, then play or sing as you will in the take. Keep them with the Mac and not in the song, remember them for each input, and offer a way back to the usual levels.
- **[Core]** Play a reference song at the same loudness as the mix, to compare them.

### Plugins

These wait until playtests show that players leave Osso for a plugin, or until people who already make music elsewhere are who we want to reach. The [comparison with commercial DAWs](COMMERCIAL-GAPS.md#suggested-order-and-acceptance-tests) says what they would miss.

One stereo AUv2 effect on the master works now, with generic sliders, and is saved with the song.

- **[Core]** Keep a crashing plugin from taking the song with it. That may mean running plugins in a separate process, so decide it before adding more places for them.
- **[Core]** Make up for the delay that plugins add, so that tracks stay in time.
- **[Core]** Add instruments, and effects on each track.

**Done when** a song with an Audio Unit instrument and effect plays, saves, reopens and bounces the same, and killing the plugin doesn't stop the music.

### Live from a controller

Knobs on a controller can move knobs in Osso. Its pads and buttons can't launch anything yet.

- **[Core]** Launch pads and scenes from a controller, on the engine thread.
- **[Starter]** Then let the player choose which button launches what, and save that. Pattern: MIDI Learn, in `app/teach.blood`.

**Done when** you can perform a song from the grid without touching the Mac, and the recording of it plays back the same.

### Work with an agent

Ask an AI agent of your own choosing to change a song, such as "make the drums busier in bar 8", over the Model Context Protocol (MCP). Osso includes no AI and sends nothing anywhere itself. Added on 2026-12-28, and looked into on 2027-01-01. Nothing is built.

- **[Core]** First, a command-line server that works on copies: read a song in musical terms, make checked edits, save the result as a new song and export a WAV. It never writes over a song, because an open one lives in the window and saving there would replace the agent's changes. If what comes out isn't musically useful, stop here.
  - Four tools to begin with: `read_song` for the tempo, key, tracks and which pattern plays in each bar; `read_bars` for one track's notes, by name and beat; `write_bars` to replace the notes in some bars of one track; and `save_copy` for the new song and its WAV.
  - To judge it, ask for about five things, such as a drum fill, a busier bar 8 and a bass line that follows the chords. Then listen, because the agent can't.
- **[Core]** Then the open song. It needs a way into the running app that doesn't touch the audio thread. Each request becomes ordinary `Cmd`s in one undo step, and is refused during a recording or a capture. The window shows that an agent is connected and what it changed. Off until the player turns it on, reachable only from the same Mac, and with no access to files outside the song.
  - The player may edit the song after the agent has read it. Refuse a request made from an older state of the song, and let the agent read it again.
  - Cmd-Z takes back the newest step, which may be the player's own. The window should make clear which step was the agent's.
- **[Starter]** More tools, one at a time, for mixing, arranging and sound design, once the first few set the pattern.

What to know before starting:

- **A bar has no notes of its own.** The timeline points at patterns, and a track has eight. Changing the pattern in bar 8 changes every bar that plays it, so `write_bars` has to put a copy in a free pattern and point bar 8 at that. If none is free, it says so. A pattern starts where its run of bars does, so a cut through a longer one can shift the bars after it: see "Section edits" in the [architecture notes](ARCHITECTURE.md#section-edits).
- **All of a request, or none of it.** `edit_all` in `app/state.blood` makes one undo step, but skips an edit that doesn't fit and carries on. Try the whole request on a copy of the song first.
- **Most of the first step exists.** `app/bounce.blood` already opens a song, checks it and writes a WAV without a window.
- **The protocol.** Blood 0.0.30 has an `mcp.stdio` package, marked early. The MCP revision of 2026-07-28 replaced the `initialize` handshake with `server/discover`, and older clients still need the handshake. Check that the package works with the clients people use before depending on it.

**Done when** you can ask an agent for a drum fill, hear it in the open song, and take it back with one Cmd-Z.

## Alongside everything

- **Listen to it.** Tests show that sound comes out and stays in range, not that it is good. The [listening checklist](listening-checklist.md) covers Phaser and the starter sounds. Phaser passed on 2026-12-28.
- **Teach each feature.** Update [in-app help and lessons](#in-app-help-and-lessons) as controls change. Explain what each action is for in the checks we ask players to try, too.
- **No dropouts.** `app.probe.main -- full` should report none before a merge.
- **Works offline.** Every introductory lesson and project works with networking off, without an account, plugins, downloads or extra gear. Where one uses a recording, offer a generated example.
- **Stay small.** Prefer patterns, presets and generated audio to a library of samples. **[Starter]** For each release, record the download size, installed size, cold launch time and idle memory, on the same Mac and macOS version, and write down how they were measured. Look into anything that gets worse before setting budgets.
- **Window basics.** Every page fills a bigger window, except in a lesson. **[Core]** Support smaller windows. **[Core]** Show more tracks on Arrange in a higher window, as Live does.
- **No mouse needed.** New editing should work from the keyboard and with VoiceOver. Pattern: the note cursor in `app/roll.blood`. The UI library shows knobs and faders to VoiceOver as buttons, because it has no sliders with increment and decrement actions. The sliders of the master Audio Unit do have them.
- **Old songs open.** Each format change comes with a conversion and a test. **[Core]**, always.

### In-app help and lessons

#### Done so far

**Home → Learn** has seventeen independent lessons. They are grouped by topic, and none has to come first. Open any lesson with its button, or with the letter or number on its card if it has one. Yellow outlines and animated examples guide each step. Osso checks the song as you work, so undoing an edit can reopen a step. Players can go back, skip ahead or leave at any time.

| Key | Lesson | Steps | What players do | In Learn since |
| --- | --- | ---: | --- | --- |
| A | Make your first song | 21 | Write drums, bass and a tune, arrange them, add echo, mix, save and export | 0.8.0 |
| B | A song of your own | 9 | Reach goals their own way: a beat, a low part, a top part, two parts that differ, an ending and two exports | 0.24.0, as goals since 0.27.0 |
| C | Lo-Fi Beat | 10 | Move a kick, choose the swing, finish the bass, drop the drums and bring them back bigger | 0.25.0 |
| D | Bosso Nova | 10 | Add the rim, finish the bass, choose a guitar, leave the two alone for four bars and choose an ending | 0.27.0 |
| 1 | Beats & Rhythm | 12 | Fill in hats, soften them with velocity, add swing and write a drum fill | 0.8.2 |
| 2 | Arrangement | 10 | Copy a loop to sixteen bars, then clear parts to make an intro, a breakdown and an ending | 0.9.0 |
| 3 | Live Performance | 13 | Launch a Lead pad, switch scenes, capture a take and hear it in Song mode | 0.11.0 |
| 4 | Slice a Loop | 12 | Slice a drum loop into time, repeat a clap, change the tempo and lay the new beat along the timeline | 0.20.0 |
| 5 | Mixing | 9 | Balance two tracks, pan the strings and send them to reverb | 0.8.1 |
| 6 | Sound Design | 9 | Shape strings into a pad with cutoff, attack, release and chorus | 0.8.2 |
| 7 | EQ, Compression & Buses | 13 | Cut the strings with EQ, compress the drums and move two tracks on one bus fader | 0.12.0 |
| 8 | Macros | 10 | Group a filter and a drive, then turn both with one knob, in opposite directions | 0.20.0 |
| 9 | Record audio | 8 | Choose an input, record over a drum beat and listen back | 0.8.0 |
| 0 | Combine Takes | 9 | Build one good tune from three takes that each go wrong somewhere | 0.22.0 |
| None | Follow the Tempo | 9 | Slow a song down, hear a recording drift, and have it follow the tempo | 0.22.0 |
| None | Automation | 8 | Place two level points to fade the strings while the drums stay steady | 0.8.1 |
| None | Shape a Build | 9 | Open a filter with one line, select its points and copy them along the song | 0.23.0 |

Each lesson has a separate practice song and bookmark. **Save** keeps the edits and the current step. **Resume** returns to saved work. **Review** starts the instructions again with the player's song intact. **Start over** moves that song to the Trash and begins with a new one. For 0.8.1 we saved Automation and Mixing at different steps, reopened both in a fresh process and verified their editors, edits and distinct audio renders. Tests also cover undo, completion and review.

**Quick Help** shipped in 0.8.0. The collapsible panel follows pointer hover and keyboard focus across the workstation. **Help ?** or `?` toggles it during playback. It checks for missing audio output, mute, solo, missing clips and empty patterns.

**Show me how** arrived in 0.8.2. When a lesson covers the control being explained, Quick Help names it and Cmd-L opens it. The links come from the feature list in `app/features.blood`. Quick Help also notices a track or master level at zero.

Quick Help now includes listening experiments for Level, Pan, Reverb, Delay, Swing, Cutoff, Attack, Release, Tight and Mix. Since 0.12.0 it says what each effect under **INSERT FX** is for before it is added.

**Help ? → No sound?** checks the selected track, master level and playback mode. It offers undoable solo and mute fixes, editor shortcuts and an on-demand check for a default recording input and microphone permission.

Learn’s **A/B** buttons compare dry and reverberant takes or strings, light and heavy drum-loop compression, straight and swung timing, bright and dark filters, flat and cut strings, and light and heavy drum compression. **My mix** restores the player’s setting.

#### P0 · Check what players can do unaided

Use the [playtest guide](learn-playtest.md) for every session. Fix the earliest obstacle that keeps coming back. If players can finish a song but can't start another, improve the teaching before adding anything else.

- **[Starter]** Watch someone new to DAWs make a first song without coaching. Note where they get stuck, listen to the result together and ask them to repeat an edit unaided. Keep the first lesson short.
- **[Starter]** Ask a player to switch between two unfinished lessons, reopen Osso the next day and resume both. Check whether Save, Resume and Review behave as they expect.
- **[Starter]** Ask someone to turn a phone recording into music. Ask someone else, starting with no files, to make a song they would send a friend.

#### P1 · Connect help to lessons and troubleshoot playback

- **[Core]** Share control descriptions and shortcuts across tooltips, Quick Help, lessons, searchable help and the keyboard reference.

#### P2 · Hear the difference and work in an open song

- **[Core]** Guide a task in the player's own song, such as a fade, vocal take or export. Keep changes undoable and offer a practice copy before experimenting.
- **[Core]** Explain intervals, scales and chords with the notes in the player's own song. Let them hear alternatives before an edit, which they can undo.

#### P3 · Practice independently and expand the tracks

- **[Core]** Offer an optional challenge without highlighted controls. For example, ask the player to fade out the last four bars of a different track. Check the result and offer a hint on request. Another could ask for a new song within a limit, such as four notes or one recorded sound, with only Quick Help.
- **[Starter]** Teach listening. In one lesson, the player takes a starter song apart to find what carries the pulse. In another, they fix a deliberately muddy mix with level, arrangement or EQ and compare it with the original. Match loudness in comparisons where practical, so that louder doesn't always win.
- **[Starter]** Add one lesson at a time using the walkthroughs in the [guide](GUIDE.md), `app/courses.blood` and `app/lesson.blood`. Aim for 3–8 minutes per follow-up lesson. Keep every lesson open without prerequisites. Test the actual edit, save, switching lessons, reopening and review in `app/courses_tests.blood`.

`blood run app.coverage.main` prints every feature with its Quick Help topics and its lesson, gaps first. The list is in `app/features.blood`. MIDI Learn can wait, because its lesson needs a controller.

Lessons that exist could also go further: accent single hits, build bass lines and chords from scales, layer parts, build transitions, and put an effect on a bus. The Learn screen has room for a few more: see the [architecture notes](ARCHITECTURE.md).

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

1. **Patching works like Bitwig's.** Devices sit in a chain that can hold parallel branches, not free cables everywhere. The rack and plugin hosting build on this.
2. **macOS first.** Other platforms would be nice but aren't a goal. Keep platform code inside `device/` so the option stays open, and don't delay features for it.
3. **The name is Osso.** Chosen on 2026-12-25, in place of "Blood DAW". *Osso* is Italian for bone, and bone marrow is where blood is made. No trademark search has been done, and one is needed before selling anything under it.
4. **The license is GPLv3 or later.** Chosen on 2026-12-25, so that nobody can sell a closed version. Blood is MIT, and its third-party notices list only licenses that fit with this. A downloadable app has to come with those notices, and with a way to get the source. Before accepting code from anyone else, decide whether to ask for the right to relicense it.
5. **New players come first.** Chosen on 2026-12-30. Osso is for people who have never made music before it is for people moving from another program. Hosting more plugins waits until playtests show a need for it.
