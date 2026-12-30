# Combining takes

The plan for 0.21.0. Steps 1 to 5 are built: songs can hold takes, `Project.pick` chooses a phrase from one, and recording makes them. The Audio page shows them in rows, to choose from with a mouse or the keyboard. Recording and the mouse have been tried with a real microphone, and the joins sounded acceptable, so there is no longer fade for now. A thread of its own finds the hits in recordings. Step 6 is next. When it is done, move what is still true into the [architecture notes](ARCHITECTURE.md) and delete this file.

Combining takes, or *comping*, means recording the same part several times and building one good version from the best phrases of each. The release also makes splitting, fading and copying clips work from the keyboard, which choosing phrases needs, and stops the first change of tempo from holding up the window.

## What the player does

1. Choose a section on the ruler, such as bars 5 to 8, and press **R** on an audio track. The section repeats, and each time round is a new take.
2. Press **R** again to stop. The takes are listed in rows under the clips, and the newest complete one is heard.
3. Drag across a phrase in any row. That take is now heard there. Cmd-Z takes the choice back.
4. Play the section and go on until every phrase is right. The takes stay as they were recorded.

**Done when** you can build a vocal from three passes, undo the choice of a phrase, get back every original take, and do all of it without a mouse. The song reopens and bounces the same.

## Takes are clips that can't be heard

A `Region` gets one field, `take`: 0 for a clip that is heard, or the number of the row it waits in, from 1 to 16. Rows belong to a track. One row can hold takes of different parts of the song, but they never overlap.

Choosing a phrase copies that stretch of the take into a clip with `take` 0, in place of what was heard there. The copy plays the same sound file, so it costs a clip and no audio. The take itself isn't touched. That gives most of what we need for nothing:

- Undo, saving, moving a section and copying a track already work on clips.
- `Project.tidy` keeps the sounds of takes, because clips use them.
- No link is stored between a phrase and its take. The window compares them instead: they match if both have the same place in the same sound at the same tick. A phrase that is moved by hand no longer matches, which is true.

It is one more `Part`, so there is no new command for it. `Len` still comes last in `PARTS`, and `Part.code` has to match the order there. Songs become version 18, and in older songs every `take` is 0.

**What has to leave takes out.** Everything that means "what is heard" must skip clips with a `take`:

- in the engine, what plays, what modulators and Duck hear, and what is cut or located
- `Project.length` and `Project.stretches`
- `clear_stretch`, which empties what is heard and leaves the takes under it
- Live capture. It leaves takes where they are and never copies them
- in the window, clips on the timeline, and choosing a clip with a press or with the arrow keys

Moving, deleting or trimming one clip leaves its takes where they are. Moving a section takes them along.

## Choosing a phrase

`Project.pick(track, row, from, to)` in `engine/takes.blood` returns the edits, as one undo step, or `.None` if the song has no room for the clips:

1. Only the part of the stretch that the take covers changes. A short last pass can't leave a hole.
2. `clear_stretch` empties that part, and `cut` makes the copy. Both already handle clips that follow the tempo.
3. If the clip next to it is the same take, going on at the same place with the same gain, the two become one. Choosing back and forth mustn't use up clips.

**Joins.** Two different takes meet with the fade of 64 frames that every cut has, about 1.3 ms. That prevents a click, but a held vowel may still jump. Listen to real joins in step 3. If they are too abrupt, let both clips overlap by some 10 ms and fade across. Don't build that before hearing that it is needed.

## Recording several passes

Today a recording ignores the chosen section, replaces what was on the track and carries on to the end of the timeline. With a section chosen, it will now do this instead:

- From a stop, it counts in and starts at the section's first bar. If the song is already playing, it starts when that bar comes round.
- At the section's end, playback goes back to its start and recording goes on, without a gap or another count-in. The track's own clips stay silent, as they do now.
- **R** ends it. A last pass shorter than one beat isn't made into a take.
- It ends by itself, and says why, when the track has no free row for another pass, the song has no room for more clips, or the sound is ten minutes long.
- Changing the section ends it too.
- A single pass, stopped before the section comes round again, is treated like a recording without a section.
- While it waits for the section to come round, only the last ten to twenty seconds of input are kept.

**One file for all passes.** The input is written as one sound, and each take is a clip that starts further into it. Nothing has to be opened or closed between passes, so none can lose its first note. A line that runs over the end of the section is still in the file, and trimming the take brings it back.

**Where each pass starts** has to come from the engine. Working it out from the tempo would be wrong if that changed during the recording. The engine sends a new command, `Pass`, at each jump back, with the number of frames since the recording's first one. The device delay is the same as for the first pass, so the input's place is worked out only once per recording, as now. If the input and output are different devices, their clocks can drift apart a little over a long recording, as they already could in one long take.

`check_take` has to work for each pass, because the place in the song now jumps back. Each take gets the tempo of its own pass, or doesn't follow if the tempo changed during it.

**Without a section** recording works as before, with one difference: what it replaces isn't lost. Clips that it covers are kept whole in a free row, unless a take already has the same audio there, and the new recording gets a row too. A recording over empty bars stays an ordinary clip without a row.

## In the window

**Takes** on the Audio page opens the rows under the clips. It opens by itself after a recording that made takes. Up to six rows fit, and more scroll. What is heard stays on top.

| Do this | To |
|---|---|
| Drag across a take | Hear it there. The ends snap to the grid |
| Click a take | Hear it for the phrase that is on top there, from cut to cut |
| Press a row's number | Hear all of that take. Only takes in the bars on show count, or in the section if there is one, so finished parts of the song stay as they are |
| Control-click a take | Delete it. Phrases already chosen from it stay |

The parts of each take that are heard are bright, and the rest is dim.

## From the keyboard

| Keys | Do |
|---|---|
| **Enter** on a selected clip | Show a line to cut at, where the song is, or in the middle of the clip. **Left** and **Right** move it by a grid line, **Enter** cuts, **Escape** puts it away |
| **Option-Up**, **Option-Down** | Hear the take above or below for the selected clip |
| **Cmd-C**, **Cmd-V** | Copy the clip and paste it after itself, a whole number of beats on, as with notes |
| **Tab** to **Fade in** or **Fade out**, then arrows | Set the selected clip's fades. They work like **Gain** |

So choosing a phrase takes a cut on either side of it, then **Option-Down** until it sounds right. VoiceOver says which take is heard, such as "Take 3 of 5, bar 6 beat 1 to bar 7 beat 3". The cuts stay while takes are tried, even when the same take is on the other side of one. Otherwise the phrase would grow, and the next key would change more than was meant. `Project.try_take` is `pick` without the joining.

## Finding hits without holding up the window

`Lanes.listen` takes about half a second for a minute of sound, on the window's thread. More takes make that worse. A thread of its own will do it instead, following the pattern in `app/export.blood`.

- New recordings go to it right away, so the hits are nearly always there before the tempo changes. Sounds that `Project.stretches` names go first.
- `flush` still holds back edits to clips and tempo until their hits are there, or two bounces could differ. Edits behind those wait too, because their order matters, but the window keeps drawing. If that can be noticed, say that Osso is preparing the audio.
- A bounce still finds the hits itself, before it starts.

## Order of work

1. **Done.** The format and the engine's side: `take`, version 18 and its conversion, everything that has to leave takes out, and `Project.pick`. The tests are in `engine/takes_tests.blood`.
2. **Done.** Recording: repeating a section, `Pass`, making takes, and keeping what a recording replaces. `Project.record` places the takes, and `next_round` and `finish_tape` in `app/sounds.blood` work out the passes. The tests are in `app/takes_tests.blood` and `engine/takes_tests.blood`.
3. **Done.** The rows, with a mouse, in `app/takes.blood` and `app/takes_view.blood`. Choosing a take that is already heard there does nothing, so a phrase keeps its own gain. The tests are in `app/takes_tests.blood`.
4. **Done.** The keyboard and VoiceOver, with splitting, fades and copying, in `app/tape_keys.blood` and `step_take` in `app/takes.blood`. **Fade in** and **Fade out** are beside the input, because the row with **Gain** is full. The tests are in `app/tape_keys_tests.blood` and `app/takes_tests.blood`.
5. **Done.** Finding hits on a thread of its own, in `app/scout.blood`. Playing waits for them too, if a song opens with stretched clips. The tests are in `app/scout_tests.blood`, and `app.probe.main` finds hits while it plays.
6. **[Starter]** Quick Help, the guide and keyboard pages, which say that splitting needs a mouse, the comparison with commercial DAWs, and the release notes. Say if a lesson is left for later.

## Tests

- A version 17 song with clips bounces to the same bytes after conversion.
- Adding takes to a song changes nothing in its bounce, its length or its Live capture.
- After any series of choices, every take is as it was. Undoing them all gives back the first song exactly.
- Choosing the take that is already heard changes no samples. Choosing back and forth uses no more clips.
- Choosing a phrase keeps the audio on the same beats, with and without **Follow tempo**, and across a tempo ramp.
- With a pretend input that clicks on every beat, each of three passes puts its clicks on the beat to the frame, also when the tempo changes during the second one.
- The recording ends by itself, keeping every complete pass, when it runs out of rows, clips or time.
- Recording twice over the same bars without a section keeps the first recording as a take.
- Moving a section, copying a track, saving and reopening keep the takes.
- Repeating a section and choosing takes while playing never allocates in the engine or clicks.
- `app.probe.main -- full` reports no dropouts, also while hits are being found.

Tests can't say whether a join sounds natural. Someone has to sing or play three passes, combine them and listen.

## Left out

Takes of notes from a keyboard, colors, names or ratings for takes, more than one combination to switch between, choosing the best take automatically, lining takes up with each other, and choosing phrases on several tracks at once.
