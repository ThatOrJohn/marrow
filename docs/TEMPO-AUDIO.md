# Audio that follows the tempo

The plan for the main feature of 0.20.0. Steps 1 to 5 are done: the stretcher, which sounded good enough to go on, the song format, the engine, which plays clips that follow, where a clip's tempo comes from, and the tools for a clip. New takes follow the tempo, and **Follow tempo** makes any other clip do so. Step 6 is next. When it is done, or dropped, move what is still true into the [architecture notes](ARCHITECTURE.md) and delete this file.

## What the player does

1. Import a drum loop, or record a take, on an audio track.
2. Select the clip and press **Follow tempo**. A loop now fills whole bars.
3. Change the tempo, or draw a tempo lane. The clip gets faster or slower with the song and keeps its pitch.
4. If Osso guessed a loop's own tempo wrong, correct it with **Own tempo**, or halve or double it.

**Done when** a loop and a recorded take both stay on the beat through a tempo change and a tempo ramp, at their own pitch, in Song and on Live pads, and the song reopens and bounces the same.

## The song format

A `Region` gets two fields:

- `tempo`: the tempo the sound was made at, in ten-thousandths of a BPM, or 0 if nobody knows. At that precision, ten minutes of audio drift by less than a millisecond.
- `follow`: 0 or 1. It is separate, so that turning it off and on again doesn't forget the tempo.

`from`, `len` and both fades stay in frames of the sound. A clip that follows therefore keeps its length in bars, and one that doesn't keeps its length in seconds. Each field is one more `Part`, so there is no new command. `Len` still comes last in `PARTS`, and `Part.code` has to keep matching the order there, because `Cmd.decode` looks parts up by it.

Songs become version 17. In a version 16 song nothing follows, and it must render the same samples as before. Presets don't change.

`tempo` can be from 20 to 480 BPM, so that every guess for a loop fits. `Project.valid` refuses a clip that follows without one. Between two commands such a clip can exist, and plays as if it didn't follow.

## Where a clip is

Today the engine notes the frame a clip began on and counts from there. A clip that follows is placed by ticks instead: how far it is into its sound is the ticks since it began, times the frames of sound in a tick at its own tempo. Working that out anew for every block, from the clock, means that nothing adds up to a drift, and that tempo edits, ramps and Live pads need no cases of their own. On a Live pad the ticks come from the row, and the tempo from the scene.

**Swing must not bend audio.** `tick_at` undoes swing, so using it here would speed up and slow down every other sixteenth of a recording. Clips start on the swung place, as now, and from there run on straight time: `frame_with` and `tick_with` with a swing of 0, and the same in the engine.

Two helpers in `engine/regions.blood`, `place_in` and `tick_in`, turn a tick into a place in the sound and back. `region_end`, `cut`, `trimmed`, `hold_at`, `paint_region` and the fade handles all go through them, and nothing else may assume that a frame of sound is a frame of song. `clear_stretch`, `reorder_audio` and `print_audio` follow from `cut` and `region_end`. The engine places clips by its own clock instead: `Engine.lay_line` turns the frames of a block into ticks without swing, `origin` holds the one each clip started on, and `gather` works out its place from the two.

## Stretching

**While playing, not beforehand.** A stretched copy of each sound would keep the engine simple, but a ten-minute stereo sound is 230 MB, every tempo edit would make all of them again, and on a Live pad the scene sets the tempo, so the copy could be wrong. The library's `phase_vocoder_stretch` is for whole sounds at one fixed ratio, and allocates. It is useful as something to compare with.

**How.** The sound is played in overlapping grains of about 20 ms, at its own speed. They are laid down closer together or further apart than they were in the sound. Each new grain may shift by a few milliseconds to where it best continues the one before, which avoids a warble. Both sides shift together, so the stereo image stays.

- **At its own tempo, a clip plays the exact samples it does today.** So following costs nothing until the tempo changes.
- **Hits.** On a slowed loop, a grain that repeats an attack sounds like a double hit. A grain that would do so starts exactly on the hit instead, unshifted. `hear_hits` finds them already, in sounds of up to a minute. Hits are worked out from the sound, not saved, and have to be there before a song plays or is exported, or two bounces could differ.
- **State.** A `Stream` in `engine/streams.blood` is one place in one sound, being stretched: its last two grains, and a hit that is fading in over them. Each track's `Lane` has sixteen, made up front, so rendering doesn't allocate and tracks still share nothing. Eight clips that follow can sound at once on a track, and the other eight streams are for ones that are fading out. With more clips, the lowest clip numbers win, so that the result never depends on timing.
- **Cuts.** A stream belongs to a place in a sound, not to a clip. `Lane.join` gives every clip that is at that place the same one. So where a clip was split, or a section or a Live take was joined, the next clip goes on with the same grains, and the cut can't be heard. An edit fades from the old gain to the new one in the same way.
- **When hits are found.** `Lanes.listen` does it, for the sounds that a clip stretches. `Project.stretches` says which those are: a clip in a song that keeps to the clip's own tempo plays its exact samples, so it needs none. Otherwise every new take would hold up the window, and so would opening a song full of them. A bounce calls it before it starts. In the window, `hand_over` calls it, and `flush` holds back clip and tempo edits until it has, so the engine never stretches a sound without its hits. They can come in while the sound plays, and `Stretch.play` then finds its place among them. The first change of tempo still holds up the window, for up to half a second for each minute of sound that follows.
- **Cost.** Finding the shift is the expensive part, and falls in one block of about 1.3 ms. It searches coarsely first, which takes about 25 microseconds in the slowest block measured. Clips mustn't all do it in the same block, and hits on the same beat line them up. So each stream puts off its first grain, and the one after each hit, by zero to seven blocks, depending on its track and number.

Between about three quarters and one and a half times the original speed this should sound good on drums and single voices. Chords and full mixes will show it first, and extremes will sound rough. The clip stays in time regardless.

## Where the tempo comes from

- **Recording.** A take stores the song's tempo and follows it from the start, which can't be heard until the tempo changes. If the tempo changed during the take, no single number is right, so it stores 0, doesn't follow, and Osso says why. `check_take` looks at the stretch since its last check before every edit to the tempo, and at the end, so a tempo that was changed and put back is noticed too.
- **Importing.** A clip doesn't follow until asked, because a whole song or a single hit shouldn't be stretched by a guess.
- **Turning it on without a tempo.** `Project.following` gives the clip as it should be. An untrimmed sound is taken for a loop of 1, 2, 4 or 8 bars, with `loop_bars` and `loop_tempo`, as slicing does, but only if that gives it a whole tempo, to 0.02 BPM, or one within 4% of the song's. Loops are nearly always made at a whole tempo, and few other sounds are as long as that by chance. Anything else gets the song's tempo where the clip starts, which changes nothing yet. A loop at an odd tempo that is far from the song's needs **Own tempo**.

## In the window

What has to do with the input is in a row of its own, `tape_inputs`, so the row above it, `tape_tools`, has room for the selected clip: its name, **Gain**, **Follow tempo**, **Own tempo**, **Half** and **Double**. The last three show only while the clip follows, because until then there is nothing to correct. Each is one undo step and works from the keyboard: **Tab** reaches them, **Enter** presses a button, and the arrow keys change a number. **Own tempo** goes to whole numbers, or to tenths with **Option**. The clip's spoken text says when it follows. The names go in `app/names.blood`, with hints in `app/help.blood` and an entry in `FEATURES`.

## Order of work

1. **Done.** The stretcher alone, in `engine/stretch.blood`, and a small program that writes a WAV file stretched by a given amount. Listen to a busy loop, a sparse loop, a voice and a chord, at 75%, 90%, 110% and 150% of their speed, beside the library's vocoder. Measure the slowest block. The program is `app.stretch.main`.
2. **Done.** The format: both fields, version 17 and its conversion, and the two helpers with everything that has to use them. The tests are in `engine/following_tests.blood`.
3. **Done.** Clips that follow, in the engine: Song, Live, seeking, cutting, tails and exports, with hits ready in time. The tests are in `engine/flowing_tests.blood`.
4. **Done.** Recording a take's tempo, and guessing a loop's. **Follow tempo** only has to `reshape` the clip into what `Project.following` returns. The tests are in `engine/following_tests.blood` and `app/audio_tests.blood`.
5. **Done.** The tools for the selected clip, the keyboard and VoiceOver, with their hints and their entry in `FEATURES`, which the tests ask for. They are in `app/tape_view.blood` and `app/tape_keys.blood`, and the tests in `app/audio_tests.blood` and `app/tape_keys_tests.blood`.
6. **[Starter]** The README, which now says that clips don't stretch, and the release notes. Say if a lesson is left for later.

## Tests

- A version 16 song with clips and a tempo lane bounces to the same bytes after conversion.
- A clip that follows at its own tempo gives the same samples as one that doesn't, with swing too.
- A steady tone keeps its pitch within 1 Hz, and its level, at half and double speed and through a ramp.
- Clicks on every beat of a sound land within 2 ms of the song's beats, at several tempos, through a ramp, after a seek and on a Live pad under another scene's tempo. Each is heard once.
- A clip that follows and is split in several places sounds the same as the whole one.
- Dragging the tempo, seeking and editing never click.
- Trimming, splitting, clearing a stretch, moving a section and Live capture keep a clip that follows on the same beats.
- Reopened and bounced, a song gives the same samples, with one thread and with four.
- Playing and editing clips that follow never allocates in the engine.
- `app.probe.main -- clips` reports no dropouts. It is `full` with a slowed clip on 25 of the tracks instead of their instruments, all starting together, and reached 45% on 2026-12-29. `full` itself reached 75%.

Tests can't say whether it sounds good. Someone has to listen to real loops and takes, slower and faster.

## Left out

Moving single beats inside a clip by hand, takes recorded while the tempo moves, finding the tempo of a whole song, changing pitch without speed, stretching slices in the Sampler, and combining takes, which is the next item in the [comparison with commercial DAWs](COMMERCIAL-GAPS.md).
