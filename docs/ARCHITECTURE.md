# Architecture

| Package | Holds |
|---|---|
| `engine/` | The song, sequencer, modulation, racks and mixer. No I/O, so tests and bounces run the same code as the speakers. |
| `device/` | Audio output and input, CoreMIDI input, the menus and file dialogs, the master Audio Unit, and the lock-free queues between threads. |
| `app/` | The window, song files, and the command-line tools. |
| `tools/` | Building `Osso.app`, and checking and publishing releases. |

## Threads

```
window ──commands──> engine thread ──audio ring──> CoreAudio callback
window <──telemetry── engine thread <──jobs──> three helper threads
CoreMIDI ──notes──> engine thread
window <──recorded notes and knob moves── engine thread
window ──sounds, new devices──> engine thread
window <──old devices── engine thread
window <──orders, outcomes──> export thread <──tracks──> three helper threads
window <──sounds to look at, done──> scout thread
audio input ──ring──> window
audio input ──ring──> CoreAudio callback
```

- **Window:** draws the song and turns gestures into `Cmd`s. `update` in `app/state.blood` is the only place that edits its copy.
- **Engine thread:** applies commands between blocks of 64 frames, decides which notes start when, shares out the tracks, and mixes.
- **Helpers:** render tracks. While a block renders, tracks share nothing, so the result is the same samples whichever thread renders what.
- **Export thread:** renders WAV and M4A files, with an engine and helpers of its own. See "Exporting".
- **Scout thread:** finds the hits in recordings. See "Clips that follow the tempo".
- **CoreMIDI:** calls us on its own thread, which only queues notes, the pedal and all-notes-off, and keeps the latest position of every other controller. The engine thread reads them itself, so the window can't delay a note. Changes to what is plugged in are only reported while the main thread runs its run loop, so `midi_start` belongs there.
- **CoreAudio callback:** copies finished audio, and mixes in the input when the player asked to hear it. It is C only.

## Rules

1. The CoreAudio callback never locks, allocates or runs Blood code.
2. Rendering doesn't allocate or free. `@budget(max_heap_allocs: 0)` stops the program at an allocation. The window makes devices, and frees old ones: see "Changing a device".
3. The window and the engine each hold a `Project` and apply the same `Cmd`s, so every song edit must be a `Cmd`. Undo is the inverse `Cmd`.
4. Every knob is one slot from 0 to 1, addressed by `param(strip, slot, knob)`. Anything that moves a knob works on slots, never on a particular knob.
5. A pitched note sounds until nothing keeps it going: a pattern, a preview, a key or the pedal. Clear the one that ended and call `Engine.settle`; never send a note-off directly. If MIDI is lost or unplugged, the engine lets go of every key.
6. Track numbers never move. Removing a track only takes away its instrument, which is how undo brings back the rest.

## Live sections

A Live launch selects both an instrument pattern and a section of the timeline. The temporary span divides the first 64 bars into eight columns of up to eight bars each. `Engine.next_source` predicts the same downbeat for tempo lookahead, controls and region playback. Each track has a separate clock. The master clock also drives bus and tempo automation. A discontinuous row cuts and locates its own regions, leaving continuous rows alone. Ordinary Pattern mode sets the span to zero.

The audio thread reports the source bar for each row and the master alongside instrument clip choices. The window collects the pass without editing any source material until capture stops. `Project.performance` in `engine/live.blood` joins adjacent source bars, pins automation at jumps and checks the available lane and region capacity before returning edits. Audio enters at its source offset and ends according to the captured tempo. The window applies ordinary commands in one undo step. No separate performance file is needed.

`CaptureAt` says which bar the take is written from. After the song means after the last bar the song uses and the last one that a pad can read, so a take never changes its own sources. `State.capture_from` works that out.

## MIDI files

`Project.midi_file` in `engine/midi.blood` walks the timeline as the engine does and writes a format 1 file, with 960 ticks to a quarter note like the song itself. Swing is baked into where notes are. A pitch that starts again ends its earlier note first, and notes stop at the end of the song.

`Project.from_midi` in `engine/midi_in.blood` goes the other way, and always makes a new song. The file can come from anywhere, so `Scan` never reads past its end, and a damaged file is refused whole.

1. Each channel of each track in the file becomes a part, with its notes in song time.
2. `best_cut` cuts a part into pieces of 1, 2, 4 or 8 bars, and equal pieces share a pattern. It picks the size that needs the fewest tracks, then the fewest bars to edit. Notes ring past the end of their pattern, so cutting between bars never shortens one.
3. `keep_time` writes tempo changes as steps in the tempo's lane, at sixteenths. A tempo that never stands still would need too many points, so it is sloped.
4. `drum_of` and `kind_of` choose the closest drums and instruments.

`app/songs.blood` saves the song before opening it, and `Next.FromMidi` carries the message about what was left out.

## Tracks on show

`app/rows.blood` decides which tracks the window shows: 16, or more on Live in a higher window. The track list, timeline, Live pads and Mixer all draw `State.rows`, and `update` scrolls to a track whenever another one is selected. With more than 64 bars across, `clip_row` paints each track in one piece instead of making a control for every clip.

A bigger window gives its extra room to the page, except in a lesson, whose outlines count on the smallest size. `wider` and `taller` in `app/view.blood` ask the window while drawing. `State` has no window to ask, so `track_height` notes the extra height in `State.tall` after each event, and `State.spare` turns that into more tracks on Live and more rows of takes. A press reads its place from the size the control was drawn at, never from a constant. The tests are in `app/wide_tests.blood`.

## Section edits

`Project.section_order` in `engine/sections.blood` describes duplicating, inserting, deleting or moving bars as a list: for each bar of the new song, the old bar it plays, or silence. `Project.reorder` turns any such list into ordinary commands for patterns, markers, automation, tempo and audio, so undo and the engine need nothing new. It checks that everything fits before returning any of them.

Automation is pinned on both sides of each cut, so that every bar keeps the values it had. A pin that changes nothing is left out. Audio is cut in frames, against the new tempo. A pattern has no offset of its own in the timeline: it starts where its run of bars does. So a cut through a long one can shift it, and `Project.shifted` finds that, for the window to say so.

The section chosen on the ruler is also the loop, in `State.cycle_start` and `cycle_end`.

## Time and recording

Time in a song is counted in ticks, 240 to a sixteenth. The engine steps through them one at a time, placing each on its exact frame, so an edit to a pattern is heard as soon as playback reaches it. Swing changes how long sixteenths last, never where notes are stored.

A pattern's notes are a sorted list, and one `Note` command sets or erases a single place in it. The engine reserves room for full patterns up front, so edits don't allocate there. It does the same for lanes.

The tempo's lane is `lanes[TEMPO]`, after the knobs' lanes; `params` has no slot for it, so nothing modulates it. In `engine/tempo.blood`, each sixteenth gets one tempo, the lane's halfway through it, and `paces` and `starts` keep their lengths and running total. `apply` updates both with every edit, so `frame_at` and `tick_at` are quick enough for the engine. Never work out a time from `Project.tempo` alone: that is only the tempo of looping patterns, or of a song without a tempo lane. `Engine.tempo` is the one in the current block.

Swing moves the line between the two sixteenths of an eighth and never changes their sum, even when their tempos differ. A count-in goes at the tempo of the bar it leads into. `Repeats` stands in for the library's delay, which clicks when its time changes.

Recording takes this path:

1. CoreMIDI stamps each key with the time it was played. `device_mac.c` works out how far behind the engine the speakers were then, including the output device's own delay.
2. `Engine.place` turns that into the tick the player was hearing, undoing swing, and quantizes it if asked.
3. When the key and pedal are both up, the engine hands the window a finished `Note` command. It doesn't touch its own song.
4. The window applies it like any other edit and sends it back. A `Record` command ends the take, and everything in it becomes one undo step.

A quantized note can land ahead of where playback is. The engine skips it once, because the player has already heard it.

While notes are dragged in the piano roll, only the drawing changes. Letting go makes the edit.

## Slides

A slide is a `Note` with `slide` set. It makes no sound; it moves a note that the same pattern has going.

1. After a tick's notes have started, `Engine.start_slides` picks a note for each slide: the nearest, but in order, so voices never cross. `Held.to` is where a note is going. `Held.midi` stays the key that started it, which is how it is found to be ended.
2. The instrument gets a `Slide` event, with its length already in frames, so swing and tempo changes are accounted for.
3. `Unit.tones` has a `Tone` for each voice, whatever the instrument, and works out its bend. How that reaches the sound differs, and is in `engine/tone.blood`. A voice that has never slid takes the same path as before slides existed, so old songs keep their exact samples.

`Note.pan` goes along with the `On` event. In the middle, each instrument puts the note where it always did.

A `Note` command fills most of its 64 bits: it is marked by `NOTE_BIT` instead of a number, and has three bits to spare. The highest bit of its pattern slot sits apart from the rest, where songs once had half as many patterns.

## Slices

`Project.cuts` holds a sorted list of frames for each track, at most 64, and is empty for an ordinary sampler. Slice `i` runs from cut `i` to the next one, or to the end of the sound. Anything before the first cut isn't played. The cuts belong to the track, not to the sound, so two tracks can chop one loop differently, and presets carry them.

- **Editing.** `Cut { t, at, on }` adds or removes a cut, and undoes itself with `on` turned around. Moving one is both, in one undo step. Choosing another sound clears the cuts in the same step. The edits are in `engine/slices.blood`, and the window's part in `app/slicing.blood`.
- **Playing.** Key 36 plays slice 0 at its own pitch, key 37 slice 1, and so on up to 99. A note finds its slice when it starts and keeps it, so editing cuts never moves a note that is sounding. **Start** and **End** are shares of each slice. Each slice runs `EDGE` frames into the next and fades out as that one fades in, with gains that add up to one, so slices played back to back don't click or dip. Room for 64 cuts is set aside on every track up front, so rendering doesn't allocate.
- **Finding hits.** `engine/onsets.blood` takes samples and a sensitivity and returns cuts, without I/O or state. It adds up how much each frequency band has risen over the moments before, which catches a hat over a ringing kick. Each cut goes a little ahead of its hit, so that the fade in doesn't soften the attack. A sound can be up to a minute long.
- **The pattern.** The loop is taken to be 1, 2, 4 or 8 bars long, whichever is closest at the song's tempo. Notes aren't quantized, so its feel stays. While the pattern is just as **Slice** wrote it, **Fewer**, **More** and **Loop fills** rewrite it. Once a note is changed it is the player's, and they leave it alone. Nothing is stored for this: `Project.loop_pattern` compares the notes with what it would write.
- **Lines moved by hand.** Adding or removing one renumbers the slices after it, so notes on them move along by a key, in all eight patterns. **Fewer** and **More** find the hits anew, so there notes stay put and lines put in by hand are lost, which Osso says.

A slice isn't stretched. Slower than the original, there are small gaps between slices. Faster, each is cut short by the end of its note. Also left out: effects or knobs for one slice, choosing which slices choke each other, and slicing a clip straight from the timeline.

Tests can't say whether the cuts are musical. After changing how hits are found, slice a few real loops, busy and sparse, and listen.

## Audio

`Project.regions` holds the clips on audio tracks. Each `Region` plays `len` frames of a sound, starting `from` frames into it, at tick `at`. Editing one never changes the sound. Its slot number never moves, and `len` 0 means the slot is free. A region's place is in ticks and its length in frames, so changing the tempo moves clips but doesn't stretch them, unless they [follow the tempo](#clips-that-follow-the-tempo).

`Project.sounds` lists file names. Only the window uses them, so they aren't edited through `Cmd`. The samples go to the engine through `Lanes.put`, always as stereo at 48 kHz. A sound number means the same thing on both sides. Sounds that nothing uses are dropped from the list when a song is opened, never while it is open, because undo may need them. Their files are never deleted.

Recording audio takes this path:

1. `State` opens the input, then sends `Record`. The engine counts in a bar, or waits for the next bar if the song is playing. With a section chosen, it starts at the section's first bar instead.
2. On the first frame of the take, `Engine.mark` gives its place in the block. The driver passes that to `Sys.mark` before writing the block, and `device_mac.c` works out when that frame will be heard. `Began` tells the window which bar it was.
3. The window drains the input every tick. `Sys.in_lead` says how many frames came in before the marked one was heard, so the take lines up with what the player heard, not with when the engine rendered it.
4. When the engine sends back `Record` off, the window writes the WAV file and adds the region, or [several takes](#takes), as one undo step. The count-in stays in the file, before `from`, so trimming the start outwards can bring back an early breath. The clip follows the tempo it was played at, unless that changed during the take.

Hearing the input is separate, in `device/hear_mac.c`, and can't change a take. It opens the input a second time, in chunks of 128 frames, and the output callback mixes it in after the engine's queue, which would add 11 ms. The input and output have clocks of their own, often at different rates, so the callback resamples, and plays up to 0.2% fast or slow to hold its small buffer steady. If that runs dry it fades, then keeps more in hand. `mind_input` in `app/sounds.blood` switches it on and off, and starts it again when the input changes. It is silenced on CoreAudio's own thread when the output becomes a loudspeaker, without waiting for the window.

The Audio page's line about the input opens nothing, so it needs no permission. `mind_devices` asks macOS for the names only when `Sys.devices_moved` says that another input or output was chosen. The meter shows what a take or **Hear input** is getting already, and never opens the input by itself. `mind_level` counts the ticks in which something came in, but too quietly, so an empty room doesn't count as too quiet.

Tests call `Sys.in_pretend` and `Sys.hear_pretend`, and feed samples in, so they never open a microphone.

## Takes

A take is a `Region` that can't be heard. `Region.take` is 0 for a clip, or the row that the take waits in, from 1 to `TAKE_ROWS`. Rows belong to a track. One can hold takes of different parts of the song, but they never overlap.

Choosing a phrase copies that stretch of the take into a clip, in place of what was heard there. The copy plays the same file, and the take isn't touched, so undo, saving, moving sections and copying tracks need no cases of their own. **Anything that means "what is heard" must skip takes**, which `Region.heard` tells: playback, modulators, Duck, the song's length, `clear_stretch`, Live capture, and choosing clips in the window.

Nothing stores which take a phrase came from. `Project.take_of` and `heard_parts` compare them instead: they match if both have the same place in the same sound at the same tick. A phrase moved by hand no longer matches, which is true.

**Choosing.** `Project.pick` in `engine/takes.blood` returns the edits, or `.None` if the song has no room for the clips. It changes only what the take covers, so a short pass can't leave a hole. A neighbor that is the same take, carrying on with the same gain, becomes one clip with it, or choosing back and forth would use up clips. `try_take`, for the keyboard, keeps the cuts instead. Otherwise the phrase would grow, and the next key would change more than was meant.

**Joins** have only the fade of 64 frames, about 1.3 ms, that every cut has. If held notes turn out to jump, let both clips overlap by some 10 ms and fade across.

**Recording several passes** makes one file, and each take starts further into it. Nothing opens or closes between passes, so none can lose its first note. The engine sends `Pass` at each jump back, with the frames since the recording's first one. Working that out from the tempo would be wrong if it changed on the way. `next_round` and `finish_tape` in `app/sounds.blood` turn those into takes, each with the tempo of its own pass, and `Project.record` places them. `Project.pass_limit` says before each pass whether there is room for it. The device delay is worked out once per recording. If the input and output are different devices, their clocks can drift apart a little in a long one.

What a recording covers is kept as a take too, unless a take already has the same audio there. Over empty bars, a single pass is an ordinary clip.

The window's side is in `app/takes.blood` and `app/takes_view.blood`, and the keys for clips in `app/tape_keys.blood`. Tests can't say whether a join sounds natural. After changing how they are made, record three passes, combine them and listen.

## Clips that follow the tempo

`Region.tempo` is the tempo a sound was made at, in ten-thousandths of a BPM, or 0 if nobody knows. At that precision, ten minutes of audio drift by less than a millisecond. `Region.follow` is separate, so that turning it off and on again doesn't forget the tempo. `from`, `len` and both fades stay in frames of the sound, so a clip that follows keeps its length in bars, and any other its length in seconds.

`Project.valid` refuses a clip that follows without a tempo. Between two commands such a clip can exist, and plays as if it didn't follow.

**Its place** comes from ticks: those since it began, times the frames of sound in a tick at its own tempo. The engine works that out anew for every block, so nothing adds up to a drift, and tempo edits, ramps and Live pads need no cases of their own. On a Live pad the ticks come from the row, and the tempo from the scene.

- Swing must not bend audio. A clip starts on the swung place and runs on straight time from there: `frame_with` and `tick_with` with a swing of 0.
- Outside the engine, `place_in` and `tick_in` in `engine/regions.blood` turn a tick into a place in the sound and back. Nothing else may assume that a frame of sound is a frame of song.
- The engine uses its own clock. `Engine.lay_line` turns the frames of a block into ticks without swing, `origin` holds the one each clip started on, and `gather` works out its place from the two.

**Stretching** happens while playing, in `engine/stretch.blood`. Stretched copies would take 230 MB for ten minutes, go stale with every tempo edit, and be wrong on a Live pad, where the scene sets the tempo. The sound is played in overlapping grains of about 20 ms at its own speed, laid closer together or further apart than they were. Each may shift by a few milliseconds to where it best continues the one before, both sides together, so the stereo image stays.

- At its own tempo, a clip plays the exact samples of one that doesn't follow.
- A grain that would repeat an attack starts exactly on the hit instead, or a slowed drum would sound double. `stretch_hits` finds the hits, but only in sounds of up to a minute.
- Finding the shift is the expensive part, and falls in one block. Each stream puts off its first grain, and the one after each hit, by zero to seven blocks, so that clips on the same beat don't all do it at once.

**Streams.** A `Stream` in `engine/streams.blood` is one place in one sound, being stretched. It belongs to no clip: `Lane.join` gives every clip at that place the same one, so a cut can't be heard, and an edit fades from the old gain to the new one. Each track has sixteen, made up front: eight for clips that sound, and eight for ones that are fading out. With more clips, the lowest clip numbers win, so the result never depends on timing.

**Hits have to be there before the engine stretches a sound**, or two bounces could differ. They are worked out from the sound and not saved. `Lanes.listen` finds them for the clips that `Project.stretches` names, which leaves out a clip that plays at its own tempo. A bounce calls it first.

In the window, a thread of its own does it, in `app/scout.blood`, because a minute of sound takes about half a second. `mind_hits` runs after `hand_over` and gives it one sound at a time: first those that are stretched now, then those of every other clip or take that follows the tempo, so the hits are nearly always there before the tempo changes. Until they are, `flush` holds back clip and tempo edits, and everything after those, because their order matters. It also holds back starting to play, since a song can open with stretched clips. Stopping goes ahead of waiting edits. After a third of a second, a notice says that the audio is being prepared.

**Its own tempo** comes from one of these:

- A take gets the song's, and follows it. If the tempo changed during the take, no single number is right, so it stores 0 and doesn't follow. `check_take` looks before every edit to the tempo, and at the end, so a tempo that was changed and put back is noticed too.
- An imported clip doesn't follow until asked. `Project.following` then takes an untrimmed sound for a loop of 1, 2, 4 or 8 bars, but only if that gives a whole tempo, to 0.02 BPM, or one within 4% of the song's. Anything else gets the song's tempo where the clip starts, which changes nothing yet.

`app.stretch.main` writes a WAV file stretched by a given amount, beside the audio library's vocoder if you like. Tests can't say whether that sounds good, so listen to real loops and takes after changing it. `app.probe.main -- clips` is `full` with a slowed clip on 25 of the tracks instead of their instruments, all starting together. It reached 45% on 2026-12-29, and `full` itself 75%.

Left out: moving single beats inside a clip by hand, takes that follow although the tempo moved while they were recorded, finding the tempo of a whole song, changing pitch without speed, and stretching slices in the Sampler.

## The rack

A strip has 14 slots: its mixer, its instrument and twelve effects. The effects stand in a line, and `Project.branch` says which branch each is in, or 0 for the main chain. Neighbors in branches make up a split. Every branch hears what came into the split, runs through its own effects in order, and their ends are added. An empty slot on the main chain keeps two splits apart, and an empty one in a branch is the dry sound.

An effect can only hear ones before it in the line, so there can't be a loop. `engine/wiring.blood` turns the branches into a gain from every effect to every later one. After a `Branch` command the gains glide to the new ones over 20 ms, which can't click, and a change in the middle of another starts from wherever that had got to. While everything is on the main chain, none of this runs, so songs from before branches keep their exact samples.

An effect's last knob, `LEVEL`, is how loud it is, and only counts in a branch. It is an ordinary slot in `params`, so it can be modulated and automated. Installing another effect leaves it alone.

`Project.group` marks neighboring effects as a group. The engine reads it only to find a group's macros: see "Macros". A group has at least two slots and never holds part of a split, and `regroup` in `engine/group.blood` keeps it so: whatever edits a rack has to pass its commands through that last. `move_back` moves groups and splits past each other whole, and refuses a move that would make two splits touch, because they would become one.

Slots are places, not devices. Moving an effect along copies everything in its slot, and the engine gets a new `Unit`, so what was ringing in an echo or reverb fades out. `split`, `reroute` and `take_out` in `engine/project.blood` work out those edits.

## Buses and the limiter

Strip 32 is the master, and 33 and 34 are the buses. Before format 14 there were 16 tracks, so these three were 16 to 18. `Project.from_v13` moves them, and `draw_of` in `engine/inner.blood` still gives every strip the random numbers it had, so that old songs sound the same. `ROUTE` in `Project.settings` says where each track goes. Tracks render in parallel as ever, and `Engine.mix` then runs each bus's rack on the engine thread, before the master's.

1. While a bus's rack is empty, its tracks go past it, with drums still apart from the rest, because the master's pump leaves drums alone. A rack can't keep them apart, so what comes out of one is pumped unless every track on the bus is drums. Changing from one to the other is a crossfade.
2. A bus's Level is a plain gain, `bus_gain`, from before buses had racks. `bus_goal` leaves both sides alone when its pan is in the middle.
3. A Duck whose Key names a track follows how loud that was in the block before. `prepare` hands every lane the same numbers before any of them renders, so the samples still don't depend on which thread does what.

`engine/limiter.blood` is the last thing on the master before the metronome. It holds the song back by `AHEAD` frames. `Engine.late` says so to `app/main.blood`, which adds it to what the device reports, so that recordings land where the player heard them. `roll` drops as many from the start of an export.

`Project.stems` lists what to print so that the files add up to `SUM`, everything that goes into the master. A test checks it. `Project.tracks_alone` lists every track as it is before its bus instead, which `Engine.mix` takes from the lane before the bus's gain. `bounce_parts` prints any number of them in one render, and `make_parts` in `app/export.blood` asks for as many at a time as fit in memory.

## Presets

A `Preset`, in `engine/preset.blood`, is a run of rack slots: for each, its device, branch, group, knobs and inner modulators. With `instrument` it is a track's whole rack, and otherwise one effect or a group. It holds only what belongs to the devices. The song's modulators, automation and the mixer stay behind, and what they did to a slot is cleared when a preset is put there, as with any new device.

1. `preset_of` makes one from a song. `use_rack` and `use_effects` work out the `Cmd`s that put one in, so it is undone and reaches the engine like any other edit.
2. `use_effects` moves later effects to fit, leaves an empty slot where two splits would touch, and refuses a preset with branches inside a branch.
3. On disk, a preset is `NAME.ossopreset`, a folder with `preset.json` and a sampler's sound in `audio`: see `app/presets.blood`. A sound is copied into the song when the preset is used, so songs never depend on presets.

`Preset.valid` must accept a file before anything else sees it. Presets have a version of their own, `Preset.renew` brings old ones up to date, and store kinds and knobs by number as songs do. When what a slot holds changes, raise it, and convert old ones as songs are.

### Starter sounds and songs

`engine/starters.blood` holds the sounds that come with Osso, as `Preset`s built from tables of knobs. They use no files and no recordings. `engine/starter_songs.blood` builds the starter songs from them. A song copies what it uses, so changing either file changes no saved song. The tests hold each sound near the loudness of its plain instrument, and each song in its key and below clipping. Whether they sound good still takes someone to listen.

## Modulators inside a device

Every slot but the mixer's has three modulators of its own, numbered by `inner(strip, slot, i)`, in `engine/inner.blood`. They reach only that slot's knobs, so `copy_slot` takes them along, and `install` and `vacate` reset them. Presets carry them for the same reason.

1. `Engine.control` works out automation and the song's modulators at the start of a block, and finishes only the mixers' knobs, which the sequencer needs.
2. The block's notes are found next. `Engine.strike` tells a track's modulators, and the master's, about each one.
3. `Engine.move_inners` then adds the inner modulators, and only now keeps every knob from 0 to 1, so that the two kinds add up before anything is cut off. A note starts with the knobs already where it puts them, up to a block early.

Fall and Per note are per track, not per voice. Per note draws by the note's place in the song, so it doesn't matter where playback began. Nothing draws by slot, so moving a device along the rack doesn't change its sound.

The window sees the values for the selected strip only, from `TEL_INNER` on.

## Macros

A strip can have six groups, because each has at least two of its twelve effects. So groups are numbered 1 to 6, and a macro belongs to a group's number. Moving a group along the rack then leaves its macros alone. The format is in `engine/macros.blood`, and the window's part in `app/macros.blood`.

- **The knob** is a slot in `params`, from 0 to 1, after all the rack's slots: `macro(strip, group, k)`. Automation, the song's modulators and recording work on slots, so they treat it like any other. Code that divides a slot's number to find its strip has to call `strip_of` instead.
- **The reach** is `macro_depth[p * MACROS + k]`, from -1 to 1: how far macro `k` of the group that knob `p` is in pushes it. A `MacroDepth` command sets it. It is kept with the knob it moves, as an inner modulator's is, so `copy_slot` takes it along, and `install` and `vacate` reset it.
- **The sound** is the knob's own value plus reach times macro. A macro at 0 changes nothing, so grouping can't change the sound.

Macros are worked out after automation and the song's modulators, and before the modulators inside devices. All of them add up before anything is cut off at 0 and 1. A macro can't move another macro.

`regroup` clears what an effect leaves behind when it goes, in the same undo step, so no edit to a rack can forget to. A new group starts with its macros at 0. A preset of a group, or of a whole rack, carries its macros and their reaches.

## MIDI Learn

`Project.learned` has a place for each of 128 controllers on 16 channels, holding the slot it moves plus one, or 0. One controller moves one slot, and one slot has one controller. `Learn { cc, v }` sets it, undone like any other edit. `copy_slot` takes along what was learned, `reset` forgets it, and `regroup` settles which of the two counts for a knob that moved. A copy of a track learns nothing, and presets leave it behind.

The pedal (64) and the messages from 120 up keep their meaning and can't be learned. Neither can bank select (0 and 32), or the messages that pick a parameter by number (6, 38 and 96 to 101).

1. While a knob waits to learn, `Listen` has the engine leave every knob alone. It answers with a `Learn` for the first controller that moves three steps or more, because one at rest can flicker. The window makes the edit. See `app/teach.blood`.
2. `device_mac.c` keeps only the latest position of each controller, apart from the notes. There is no queue to fill up, so nothing can cost a note-off, or lose where a knob ended up.
3. A controller does nothing until it reaches or passes the value its knob has, so nothing jumps. The engine glides between its 128 positions.
4. The engine plays the new position at once, over the top of its copy of the song, and tells the window with `Turn`. Only the window edits the song. Its edit comes back like any other, followed by its answer, and once the knob has rested the engine lets go. So both copies end the same, whatever else is edited meanwhile. See `engine/turning.blood` and `app/steer.blood`.
5. A move is one undo step, ending when the knob has rested for half a second. While automation is being recorded it uses `Touch` and `Untouch`, like a hand on the screen, and only one knob records at a time. Undo, or a hand on the same knob on the screen, takes it away from the controller, which then has to reach it again.

`tools/pretend_knob.swift` is a pretend controller, for trying this without a real one.

## Changing a device

A `Unit` is one device with everything it needs to sound, and a `Place` is a rack slot. Both are in `engine/unit.blood`.

1. The window makes the edit, but `flush` holds a `Device` command back, and everything after it, until `hand_over` has built its `Unit` with `Lanes.supply`. Every `Device` command needs that once, so a test or tool that sends its own has to do the same.
2. The engine thread finds the unit made for that slot and gives it to the `Place`. The old one stays, with its knobs as they were.
3. An instrument is heard at once, and the old one's notes fade out over 20 ms. An effect first listens for 20 ms with its input fading in, because a delay line that starts in the middle of a wave clicks when that comes out. Then the two crossfade.
4. The engine puts the old unit in `spent`, and the window frees it.

A change during another waits for it. If several are waiting, only the last is heard. Taking a track's instrument away also closes its fader, and the lane is mixed until it is `idle`.

## Automation

`Project.lanes` has a list of points for every slot in `params`, sorted by time and joined by straight lines. `Engine.control` reads them once a block, at `Engine.spot`, in place of the knob's own value; modulation is added on top. `spot` is -1 while patterns loop, so lanes don't apply, and stays put when playback stops, so a fade-out's tail doesn't spring back.

Recording a knob takes the same path as recording a key:

1. The first movement sends `Touch`, and letting go sends `Untouch`. In between, the knob counts and its lane doesn't.
2. Once a block, `Engine.watch` looks at the knob and works out where in the song the player was hearing. `Sweep` keeps only the points needed to stay within 0.4% of the movement.
3. The engine hands the window each `Point`, then an `Untouch`, also if the music stopped first. It doesn't touch its own song.
4. The window replaces that stretch of the lane with `redrawn`, which keeps the values on either side. The points and the knob's own movement are one undo step.

A point's value is a whole number out of 65535, so that it fits in a command and undo is exact.

The keyboard cursor is in `app/lane_keys.blood`. `State.lane_v` is the height that Up and Down gave it, or `.None` while it follows the curve, so it needs no updating when the lane changes under it.

## Changing songs

One window shows one song after another, and each gets an engine of its own.

1. `update` only sets `State.next`, asks about unsaved work, then sets `State.leaving`. So tests follow it without an engine.
2. `run_songs` in `app/main.blood` then stops the engine and waits for it, calls `Sys.reset`, and makes the next `State`.
3. `daw_reset` empties every queue between the two threads. Anything `device_mac.c` keeps from one block to the next has to be cleared there.

The file dialogs, songs double-clicked in Finder and sounds dropped on the window are in `device/panel_mac.m`.

### Moving the window

The page is drawn under a title bar that nobody sees, and macOS only treats a thin strip at the top as one. `mind_top_row` in `device/panel_mac.m` makes the whole top row work like a toolbar: a drag moves the window, by a button too, and a double-click between the buttons zooms it. After each event, `sync_focus` tells it what is under the pointer. A control on that row with a use of its own for drags, like the tempo, has to be named in `pointer_over` in `app/access.blood`.

### Dropped files

The UI library doesn't take drops, so `OssoDrops` does: a view of ours that lies under the library's. AppKit looks for a view that accepts files wherever the pointer is, so it needs nothing drawn, and it turns away every click. It has to stay under the page. The library takes a view on top for a sibling of its own and sends keys there.

`daw_dropped` hands over the first path, how many files there were, and the place in points from the top left. After each event, `catch_drop` in `app/drops.blood` asks for it. `landing_of` finds what is there from the scene's own rectangles, and the result goes to `update` as `.Drop`, so tests need no window. `drop_sound` then uses the same `import_at` as the dialog.

While files are over the window, `OssoDrops` notes where and posts an empty event, because the window sleeps when nothing happens. `watch_drag` then keeps what is there in `State.over`, and `drop_aim` says what to outline. It and `drop_sound` share `drop_target`, so a sound goes where the outline was.

## Exporting

`State.export` holds the file being made, and while it does, the window shows only that. So the song can't change, and playing is stopped to leave the processor to the export.

1. `start_export` in `app/export.blood` only sets it. `mind_export` runs after every `update`, like `hand_over`, and passes a copy of the song to `run_exporter` on a thread of its own.
2. That copies the sounds out of the `Lanes` that are playing, so the file has what the player hears, saved or not, and calls `engine.bounce_while`. `app.bounce.main` does the same, so both make the same file.
3. `bounce_while` shares out each block's tracks between four threads, through the `Crew` in `engine/crew.blood`. The jobs in `device_mac.c` are for the live engine, which keeps running meanwhile. `bounce_with` renders on one thread, and a test checks that both give the same samples.
4. `bounce_while` asks after each slice whether to go on. The file is only written once all of it is there, so stopping leaves nothing behind.
5. When it is done, `State.exported` holds where it went, and the window offers to show it in Finder with `daw_reveal` in `device/panel_mac.m`. MIDI files take only this step.

The name's ending says which kind of file to make. For M4A, `encode_m4a` in `app/encode.blood` passes the finished mix to macOS through `device/encode_mac.c`, at 256 kbps. That works in memory, so stopping it leaves no file either.

A track is never split between threads, so an export takes at least as long as its busiest track. In the demo that is Strings, with two thirds of the work.

Leaving the song calls `Exporter.finish`, which stops an export and ends the thread.

## Songs

A song is a folder. `song.json` in it is a `Project` with a `version`, and `audio` holds its WAV files. `find_song` turns whatever path was given into the folder and the file to read. `Project.valid` must accept a file before the engine sees it, because the engine indexes without checking again.

`read_sound` in `app/decode.blood` reads a file that the player imports, and says why if it can't. It goes by what is in the file, not its name. Anything but a WAV is decoded by macOS, in `device/decode_mac.c`, and becomes a WAV file at its own rate before it goes into the song. So opening and exporting a song only ever read WAV, and the song format doesn't know about the others. `kind_of` there tells the kinds of file apart by their first bytes. AAC files, and MP3s without a LAME or Xing tag, don't say how much silence their encoder put first, so it stays in. This happens on the window's thread while the engine plays on. To take another encoding, add it to `known` there, with a test that nothing is missing at either end.

When the format changes, raise the version, keep a copy of the old struct in `engine/old_songs.blood`, convert it there, and add a test. Songs store device kinds as numbers, so only add devices at the end of the tables.

`Project.master_au` is the master's Audio Unit as text: a property list with the effect's identity, name, bypass and its own state (`ClassInfo`), in base64. Only `device/au_mac.m` reads it.

1. After a menu command changes the insert, `keep_master_au` in `app/commands.blood` copies the text from `Sys.au_state` into the song and marks it unsaved. So saves and recovery copies need nothing more.
2. `run_songs` calls `bring_master_au` before a song's engine starts, and `app.bounce.main` calls `Sys.au_restore` itself.
3. If the effect can't be loaded, `au_mac.m` holds on to the text exactly as it was, so saving the song on a Mac without the effect loses nothing. `State.au_lost` says why, and an export repeats it.

## The tutorial

`State.lesson` says which step of `TASKS` is on show, and is `.None` outside the tutorial. The song never knows about it. `app/lesson.blood` has the steps and `app/lesson_view.blood` draws them.

1. `step_done` judges each step from `State` alone, never from which button was pressed. So undo reopens a step, any way of doing it counts, and `begin_lesson` can find the place in a song that is opened again.
2. `lesson_aim` gives the `Msg` to send next. A button outlines itself if that is the one it sends, so nothing has to know where buttons are. Notes and bars get outlines from `notes_of` and `bars_of`.
3. `detour` notices when the player is on the wrong track, page or pattern, and aims at the way back.

The other lessons are in `app/courses.blood`. `COURSES` there lists every lesson in the order of the Learn screen, with its title, folder, bookmark, topic and what its card says. `lesson_key` gives each a key: letters for the songs, and 1 to 9, then 0, for the other lessons in order. Add a new one after the others of its topic. A new song leaves the numbers alone. To add a lesson, add a `Course`, its entry, and its steps in `Course.count` and `Lesson.current`. `Course.song` gives the song it starts from. The slicing lesson also needs a sound: `supply_loop` in `app/slicing_lesson.blood` renders it when `open_next` finds it missing, and writes it to the song's `audio` folder. A lesson's strip takes the row where the modulators and macros are. The macros lesson needs both, so `State.macros_fit` allows them there on Arrange, and `State.middle_h` makes the timeline lower to fit them. Never change a folder or bookmark name, or players lose their place. A step that leaves its mark on the song belongs in `practice_trace`, so that a lesson can find its place without a bookmark.

To add a step, add it to `Task` and `TASKS`, then to each `match` on `Task`. If the finished step shows in the song, leave it out of the exceptions in `leaves_a_trace`. The first test in `app/lesson_tests.blood` follows every step by pressing what is outlined.

A new lesson follows the slicing, macros, takes, curves, lo-fi and bossa nova ones, which each have a file for how their steps are judged, the way back and the warnings:

- Without a song of its own in `Course.song`, it starts from the practice song. `resume_course` decides which page and track it resumes on.
- Tests keep a step's words short: under 200 letters for what to do, and under 260 for why. About 35 letters of a goal fit on one line of the Learn screen, and two lines fit.
- Its `Topic` puts it in a group on the Learn screen. `Songs`, along the top, is for whole songs, in two rows of two. Below, each topic has a column, and the last column holds two. The first two columns have room for five cards each, and the last for five in all. A test fills every place. A fifth song would need a third row, and the columns would lose a card each.
- `follow_step` in `app/lesson.blood` does a step for the tests and pictures. It turns knobs, writes and erases notes and lays bars. `State.lesson_drag` tells it how far to drag a knob, and which way, and `State.tempo_drag` does the same for the tempo. It also chooses from takes, selects clips and drags in the lane.
- A practice song can come with recordings. `practice_sound` in `app/takes_lesson.blood` renders each by its file name, and `supply_sounds` writes the ones that the song's folder doesn't have. It never writes over a file.
- A step with several good answers belongs in `takes_a_choice` in `app/own_lesson.blood`, so that it waits for Next. `own_example` does those steps for the tests and pictures, and `lofi_example` and `bossa_example` those of the lo-fi beat and the bossa nova.
- The steps of A song of your own are goals, judged by what is in the song and never by which instrument or button was used. `role_of` says whether a track is the beat, the low part or the top one, and `contrasts` compares stretches of four bars by what is heard in them. They have no detours and outline nothing. `own_hint` works out one next move from where the player is, and `own_aim` outlines its button only while the hint is open.
- `Lesson.exported` and `Lesson.edited` are the only things a step is judged by that aren't in the song or on the screen. `mind_export` sets the first and `mind_lesson` the second, and both go when the step does.
- Add its folder and bookmark to the test that keeps those names.

**Start over**, on the Learn screen, calls `start_over` in `app/courses.blood`. It moves the practice song's folder to the Trash with `Sys.trash`, bookmark and all, then opens the lesson, which finds nothing and starts anew. If that lesson is the song that is open, its edits are saved first, so the copy in the Trash has them. If anything fails, the lesson stays where it was. Tests pass their own stand-in for the Trash, because the real one only takes real files.

### What has help and a lesson

`FEATURES` in `app/features.blood` lists what a player can do, the names that start its hints in Quick Help, and the lesson step that teaches it. **Show me how** follows it. `blood run app.coverage.main` prints it, gaps first.

1. A new feature needs an entry. If it has no lesson yet, say `.Gap`. If it can do without one, say `.NotNeeded` and why.
2. A new control needs a hint in `app/help.blood` that starts with a name, and that name in an entry. The "Tab finds help" tests in `app/help_tests.blood` press Tab through each view and fail if either is missing. A new view needs a walk there. What only takes a mouse, such as bars, clips and notes, needs a line in the test after them. A hint for a whole area goes through `area`, which leaves out its name on a control that has none of its own.
3. If a lesson mentions a button, page, device or knob, its name is a constant in `app/names.blood`. Use it for the button, the start of the hint, the topic in `FEATURES` and the lesson's words, so that renaming it changes them all.
4. When a feature changes, read its hints and its lesson again. Before a release, do this for everything in the release notes. No test can tell that a sentence is no longer true.

A control without help fails the tests. A feature without a lesson is only reported.

- Two controls can share a name, such as Rate on a modulator and on a Chorus, and then they share a feature. Record is the exception: on a track without audio, `lesson_about` looks up "Record notes".
- The toolkit makes a Tab stop of every area that scrolls or takes a press anywhere, such as the track list and the ruler. They have hints, but VoiceOver says only "group".
- The tests' font is wider than the real one, so the walks count letters instead of measuring a hint: see `HINT_ROOM`.
- The buttons of **No sound?** aren't covered. That panel takes the place of Quick Help while it is open.

### Writing tests for the window

- A test can't print. Assert instead, or write a small program with a `main`, like `app/coverage.blood`.
- After `act` or `send_all`, a test's scene isn't redrawn. `help_input` in `app/help_tests.blood` updates the state and redraws.
- The `run` helper ticks the window every 12 blocks, so run at least 12.
- Don't run `app.shot.main` and `tools/make_app.sh` at the same time. One build cancels the other.

## Adding a device

1. In `engine/devices.blood`, add its name to the end of `INSTRUMENT_NAMES` or `EFFECT_NAMES`, and eight knob names and starting values to the matching tables. An instrument also needs a `BASE_NOTE`. Update the array lengths.
2. In `engine/unit.blood`, create it in `Unit.new` and turn its knobs into settings in `Unit.configure`.
3. For an effect, process a frame in `Unit.step`. For an instrument, start and stop notes in `Unit.handle` and render in `Unit.play`. Call `Unit.begin` for each note, follow the voice's `Tone` as it bends, and use `pan`. Add it to `PITCHED` in `engine/tone_tests.blood`.

The window picks it up from the tables, but an effect card only has room for three knobs, and the last one is taken: see "The rack". The engine tests already loop over every device, checking that instruments make a sound and that effects change the sound without passing full scale.
