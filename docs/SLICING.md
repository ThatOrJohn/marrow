# Beat slicing

A loop can be sliced, played and rearranged, and the cuts moved by hand. The lesson is done too. When the [help and lesson plan](HELP-COVERAGE.md) closes, move what is still true into the [architecture notes](ARCHITECTURE.md) and delete this file.

## What the player does

1. Add a **Sampler** track and import a drum loop.
2. Press **Slice**. Osso finds the hits, draws a line at each on the waveform, and gives each slice a key, from C2 up.
3. Osso also writes a pattern that plays the slices in order, so the loop sounds as it did, now at the song's tempo.
4. Move, copy or erase those notes in the piano roll to make a new beat.

**Fewer** and **More** go to the next sensitivity that finds another number of hits. Lines can be added, dragged and erased by hand. Pressing **Slice** again goes back to an ordinary sampler.

**Done when** you can chop a drum loop, rearrange it, change the tempo, and have it reopen and bounce the same.

## The song format

`Project.cuts` holds a sorted list of frames for each track, at most 64. It is empty for an ordinary sampler. Slice `i` runs from cut `i` to the next one, or to the end of the sound. Anything before the first cut isn't played.

- The cuts belong to the track, not to the sound, so two tracks can chop one loop differently.
- One new command, `Cut { t, at, on }`, adds or removes a cut. A frame needs 25 bits for a ten-minute sound, and the command has 32 for it. Its inverse is the same command with `on` turned around. Adding a cut that is there, removing one that isn't, or adding a 65th changes nothing.
- Moving a cut is a removal and an addition in one undo step.
- Songs become version 15. A version 14 song gets no cuts, and must render the same samples as before.
- Choosing another sound for the track clears its cuts, in the same undo step. Duplicating a track copies them. They stay with a removed track, as its sound does, so that undo brings them back, and a new track in its place starts without any.
- A sampler preset carries its cuts, because they mean nothing without the sound. Presets become version 3.

## Playing a slice

- Key 36 plays slice 0 at the pitch it was recorded at, key 37 plays slice 1, and so on up to 99. A key with no slice is silent.
- **Tune**, slides, **Attack**, **Release** and **Cutoff** work as they do now. **Start** and **End** become shares of each slice, so neither knob goes dead.
- A note finds its slice when it starts, and keeps it. Editing the cuts never moves a note that is sounding.
- Each slice runs `EDGE` frames (64) into the next and fades out over them, while the next fades in over the same frames. The two gains add up to one, so slices played back to back don't click or dip. Where the sound itself ends there is nothing to run into, so the last slice fades out before that.
- The engine sets aside room for 64 cuts on every track up front. `Lane` gets a copy with the rest of its block, so rendering still doesn't allocate.

## Finding the hits

`engine/onsets.blood`: samples and a sensitivity in, cuts out. It has no I/O and no state, so tests can call it directly.

1. Take a short FFT every 3 ms, with `audio.fft_radix2_inplace`. Both sides go in together, not mixed to mono, where opposite sides would cancel out.
2. Add up how much each band has risen over the loudest of a few looks just before. That catches a hi-hat over a ringing kick, which loudness alone misses.
3. Keep peaks that stand out from their surroundings. Sensitivity sets how far. Peaks closer than 30 ms count as one.
4. Near each peak, find where the sound just after is loudest beside the sound just before. The cut goes `EDGE` frames ahead of that, so that the hit's attack isn't lost in the slice's fade in.
5. If there are more than 64, keep the strongest.
6. Cut at the very start too, unless it is silent up to the first hit. Silence gets no cuts.

The sound has to be 60 seconds or shorter to be sliced. The library can find where a clip starts, but not every hit in it, so this part is ours.

## Writing the pattern

The loop is taken to be 1, 2, 4 or 8 bars long: whichever is closest to its real length at the song's tempo. **Loop fills** changes that. A cut that is some share of the way through the sound becomes a note that share of the way through the pattern. Notes aren't quantized, so the feel of the loop stays.

It goes in the selected pattern if that is empty, or else in the track's first empty one. If all eight are in use, the loop is sliced but no pattern is written, and Osso says so. Cuts and notes are one undo step.

While the pattern is still just as **Slice** wrote it, it follows the slices: **Fewer**, **More** and **Loop fills** rewrite it, and taking the slices away empties it. Once a note is changed it is the player's, and none of them touch it. Nothing is stored for this: `Project.loop_pattern` compares the notes with what it would write.

When a line is added or taken away by hand, the slices after it get other numbers. Notes on them move along by a key, in all eight patterns, so a beat somebody has made stays the same. Notes on a slice that was cut in two play its first part, and notes on one that was joined play both. **Fewer** and **More** find the hits anew, so there notes stay where they are, and lines put in by hand are lost, which Osso says.

A slice isn't stretched. Slower than the original, there are small gaps between slices. Faster, each is cut short by its note ending.

## Order of work

1. Built on 2026-12-28: `Project.cuts`, `Cut`, version 15, the conversion, and presets, in `engine/slices.blood`. A song saved by 0.17.0 with a sampler renders the same bytes.
2. Built on 2026-12-28: playing slices, in `engine/sampler.blood`, tested in `engine/slice_sound_tests.blood`. Nothing in the window makes or shows slices yet.
3. Built on 2026-12-28: finding the hits, in `engine/onsets.blood`. A loop cut there and played back in order is the same loop, to within rounding. A minute of sound takes about a quarter of a second, so the window can wait for it.
4. Built on 2026-12-28: writing the pattern, and **Slice** on the sampler's card, in `app/slicing.blood`. On a sliced sampler the computer's keys play the first slices in a row.
5. Built on 2026-12-28: adding, dragging and erasing cuts by mouse and by keyboard, in the wide waveform under the notes, `slice_strip` in `app/slicing.blood`. The edits are in `engine/slices.blood`.
6. Built on 2026-12-29: a lesson, **Slice a Loop**, in `app/slicing_lesson.blood`. Followed by hand and listened to the same day.

## Tests

- A version 14 song with a sampler renders the same samples after conversion.
- `Cut` survives encoding, and undoes exactly, also at 64 cuts.
- Made-up loops with hits at known places: each is found within 5 ms, including quiet hats over a long kick. A steady tone and hiss have none after the start, and silence has none at all.
- A steady tone cut in several places and played back in order stays level across the cuts.
- The same sliced song, saved, reopened and bounced, gives the same samples, with one thread and with four.
- At twice the tempo, notes land on the same beats.
- `app.probe.main -- full` reports no dropouts.

Tests can't say whether the cuts are musical. Someone has to slice a few real loops, busy and sparse, and listen.

## Left out

Stretching, effects or knobs for a single slice, choosing which slices choke each other, and slicing a clip straight from the timeline.
