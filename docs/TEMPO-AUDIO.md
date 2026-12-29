# Audio that follows the tempo

The plan for the main feature of 0.20.0. Steps 1 and 2 are done: the stretcher, which sounded good enough to go on, and the song format. Nothing in the window makes a clip follow yet, and the engine would still play one unstretched. Step 3 is next. When it is done, or dropped, move what is still true into the [architecture notes](ARCHITECTURE.md) and delete this file.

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

Two helpers in `engine/regions.blood`, `place_in` and `tick_in`, turn a tick into a place in the sound and back. `region_end`, `cut`, `trimmed`, `hold_at`, `paint_region` and the fade handles all go through them, and nothing else may assume that a frame of sound is a frame of song. `clear_stretch`, `reorder_audio` and `print_audio` follow from `cut` and `region_end`. In the engine, `locate`, `cut_region` and `gather` still make that assumption, for step 3 to change.

## Stretching

**While playing, not beforehand.** A stretched copy of each sound would keep the engine simple, but a ten-minute stereo sound is 230 MB, every tempo edit would make all of them again, and on a Live pad the scene sets the tempo, so the copy could be wrong. The library's `phase_vocoder_stretch` is for whole sounds at one fixed ratio, and allocates. It is useful as something to compare with.

**How.** The sound is played in overlapping grains of about 20 ms, at its own speed. They are laid down closer together or further apart than they were in the sound. Each new grain may shift by a few milliseconds to where it best continues the one before, which avoids a warble. Both sides shift together, so the stereo image stays.

- **At its own tempo, a clip plays the exact samples it does today.** So following costs nothing until the tempo changes.
- **Hits.** On a slowed loop, a grain that repeats an attack sounds like a double hit. A grain that would do so starts exactly on the hit instead, unshifted. `hear_hits` finds them already, in sounds of up to a minute. Hits are worked out from the sound, not saved, and have to be there before a song plays or is exported, or two bounces could differ.
- **State.** Each sounding clip that follows needs to know its last two grains, and a hit that is fading in over them. That lives in its `Lane`, made up front, so rendering doesn't allocate and tracks still share nothing. There is room for eight at once on a track. With more, the lowest clip numbers win, so that the result never depends on timing.
- **Cuts.** Splitting a clip, moving a section and Live capture all leave clips that carry on where another stops. Such a clip takes over the grains of the one before, so that a cut can't be heard. One that is cut off fades out over the grains it already has.
- **Cost.** Finding the shift is the expensive part, and falls in one block of about 1.3 ms. It searches coarsely first, which takes about 25 microseconds in the slowest block measured. Clips mustn't all do it in the same block, and hits on the same beat line them up, so step 3 has to spread them out.

Between about three quarters and one and a half times the original speed this should sound good on drums and single voices. Chords and full mixes will show it first, and extremes will sound rough. The clip stays in time regardless.

## Where the tempo comes from

- **Recording.** A take stores the song's tempo and follows it from the start, which can't be heard until the tempo changes. If the tempo changed during the take, no single number is right, so it stores 0, doesn't follow, and Osso says why.
- **Importing.** A clip doesn't follow until asked, because a whole song or a single hit shouldn't be stretched by a guess.
- **Turning it on without a tempo.** An untrimmed sound that is close to 1, 2, 4 or 8 bars long is taken for a loop, with `loop_bars` and `loop_tempo`, as slicing does. Anything else gets the song's tempo where the clip starts, which changes nothing yet.

## In the window

The row of tools above the clips is full. The selected clip gets a second row, with its name, **Gain**, **Follow tempo**, **Own tempo**, **Half** and **Double**, and the clips get that much less height. Each is one undo step and works from the keyboard, and the clip's spoken text says whether it follows. The names go in `app/names.blood`, with hints in `app/help.blood` and an entry in `FEATURES`.

## Order of work

1. **Done.** The stretcher alone, in `engine/stretch.blood`, and a small program that writes a WAV file stretched by a given amount. Listen to a busy loop, a sparse loop, a voice and a chord, at 75%, 90%, 110% and 150% of their speed, beside the library's vocoder. Measure the slowest block. The program is `app.stretch.main`.
2. **Done.** The format: both fields, version 17 and its conversion, and the two helpers with everything that has to use them. The tests are in `engine/following_tests.blood`.
3. **[Core]** Clips that follow, in the engine: Song, Live, seeking, cutting, tails and exports, with hits ready in time.
4. **[Core]** Recording a take's tempo, and guessing a loop's.
5. **[Starter]** The second row of tools, the keyboard and VoiceOver. Pattern: **Gain** in `app/tape_view.blood`, and `app/tape_keys.blood`.
6. **[Starter]** Quick Help, the README, which now says that clips don't stretch, and the release notes. Say if a lesson is left for later.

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
- `app.probe.main -- full` reports no dropouts with a clip that follows on every track. 32 full tracks without any already reach about 77% on an M1, so this may force a cheaper search.

Tests can't say whether it sounds good. Someone has to listen to real loops and takes, slower and faster.

## Left out

Moving single beats inside a clip by hand, takes recorded while the tempo moves, finding the tempo of a whole song, changing pitch without speed, stretching slices in the Sampler, and combining takes, which is the next item in the [comparison with commercial DAWs](COMMERCIAL-GAPS.md).
