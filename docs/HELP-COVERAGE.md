# Help and lesson coverage

The plan for keeping Quick Help and lessons complete as Osso changes, and for filling the first gaps, in 0.20.0. Each step stands alone: this file, the code and the documents it links to are all you need. When the last step is done, move what is still true into the [architecture notes](ARCHITECTURE.md) and delete this file.

| Step | What | Status | Needs |
|---|---|---|---|
| 1 | The feature list and its report | Done | |
| 2 | **[Starter]** A test that every control has help | To do | 1 |
| 3 | **[Starter]** Shared names for controls | To do | 2 |
| 4 | **[Starter]** Room for more lessons in Learn | To do | 1 |
| 5 | **[Core]** A lesson on slicing a loop | To do | 4 |
| 6 | **[Starter]** A lesson on macros | To do | 4, and 5 as the pattern |
| 7 | Close the plan | To do | 2 to 6 |

The main feature of 0.20.0 is a separate decision, not made yet. The [gaps document](COMMERCIAL-GAPS.md) suggests tempo-following audio and take comping.

## Before any step

1. Read this section and your step. Read "The tutorial" and "What has help and a lesson" in the [architecture notes](ARCHITECTURE.md).
2. Check `git status` and `git log`, because the table above can be out of date.
3. Blood is a young language, so don't guess its syntax. Its guide comes with the toolchain, at `~/.blood/toolchains/v0.0.25/share/skill/SKILL.md`. The version is in `workspace.blood`. Copy patterns from nearby code.
4. Do one step only. Don't change `engine/`, the song format or `device/` for any of them. If a step seems to need that, stop and ask.

**The rule that was agreed:** a control without help fails the tests. A feature without a lesson is only reported as a gap.

**Finished** means the step's "Done when" is true, and these pass:

```sh
blood check
blood test device app --release
blood run app.coverage.main
```

No engine code should change, so the engine suite can wait for the pull request, where GitHub runs everything. If the window changed, look at it too: `blood run app.shot.main -- DIR lesson` or `help`. Then set the step's status here to Done, with anything the next step needs to know. Leave the work uncommitted for review unless you were asked to commit.

Things that cost time before:

- A test can't print. Assert instead, or write a small program with a `main`, like `app/coverage.blood`.
- After `act` or `send_all`, a test's scene isn't redrawn. `help_input` in `app/help_tests.blood` updates the state and redraws.
- The `run` helper in the app tests ticks the window every 12 blocks, so run at least 12.
- Don't run `app.shot.main` and `tools/make_app.sh` at the same time. One build cancels the other.

## Step 1: the feature list

Done. `FEATURES` in `app/features.blood` has 59 features, 34 of them without a lesson. **Show me how** follows it, through `lesson_about` in `app/help.blood`. `app/features_tests.blood` checks that topics are unique, that lesson steps exist, and that every knob and effect is listed.

A topic is the name before the first `  ·  ` in a hint. Two controls can share a name, such as Rate on a modulator and on a Chorus, and then they share a feature. Record is the exception: on a track without audio, `lesson_about` looks up "Record notes".

## Step 2: every control has help

**Why:** `editor_help` in `app/help.blood` is a chain of conditions. A new control that nobody adds to it gets general text, and nothing says so.

**What is known.** A trial walked seven views with Tab: Arrange, Notes, Automate, Mixer, Live, an audio track's Notes, and the master. It reached between 87 and 166 controls in each, and the whole run took nine seconds, build included. 151 stops showed a hint with no name. They were these, over and over:

- Tab stops that VoiceOver reads only as "group", about nine in most views. Find out what they are first. They may be track rows.
- Track names in the track list, channel names in the Mixer, and device names on the rack's cards.
- **Use pattern 1 on every track**, **Quantize as I record**, and the **Velocity** switch under the notes.
- **Stop** on each row in Live.
- **Presets** under **INSERT FX**, **No sound?** and **Hide help**.

Most of these have a sentence already, and only lack a name in front of it.

**Do this**

1. In `app/help_tests.blood`, write a helper that takes a `State`, opens a scene with Quick Help on, and presses Tab until the focus is none or comes back to a control it has seen. At each stop, call `track_help`, invalidate and step the scene, as `help_after` does, then take the name from the panel's title. The title is `Quick Help   /   NAME`, and can have more after six spaces: see `help_lines`.
2. Assert that each stop has a name, and that `feature_of(name)` finds it. Call the hint function for the name if parsing the title gets awkward. Record needs the exception above.
3. Allow exceptions in one short list, by control, each with a reason. **Hide help** is a fair one.
4. Give the controls above names, and add the names to `FEATURES`. Keep each hint short enough for its line. A test in the same file checks the fit.
5. Cover the views that the trial didn't: a sliced sampler, an audio track with clips, a chosen section on the ruler, a group's macros, the modulators inside a device, a knob waiting for a controller, and both pickers, for an instrument and an effect. Split them over several tests, so that a failure says which view it was.
6. Tab doesn't reach what only takes a mouse, such as bars, clips and the bars under the notes. Check those by hand with `check_point`, and say in a comment that a new one needs adding.
7. In the architecture notes, change point 2 of "What has help and a lesson", which says that other controls aren't checked.

**Done when** removing any one hint from `editor_help` or `tool_help` for a control that Tab reaches makes a test fail. Try it with three hints on different pages, then put them back.

## Step 3: shared names

**Why:** a lesson says "press Duplicate", the button says Duplicate, and the hint starts with Duplicate, each typed separately. Renaming the button leaves the other two wrong, and no test notices.

**Do this**

1. Make `app/names.blood` with a constant for each button and page that `words_of` in `app/lesson.blood` tells the player to press. Among them are Add track, Add effect, Arrange, Notes, Automate, Mixer, Live, Song, Pattern, Play, Stop, Record, Save, Duplicate, Capture to song, Import WAV and Hear input.
2. Use each constant in three places: the button's label in the view, the start of its hint in `app/help.blood`, and the lesson's words, as `"Press ${NAME}."`.
3. Knobs, instruments and effects have names already, in `engine/devices.blood`. In lesson words, take them from there with `engine.EFFECT_NAMES`, `engine.INSTRUMENT_NAMES` and `engine.knob_name`, by the constants in `app/lesson.blood` and `app/courses.blood`, such as `CHORUS` and `BELL_EQ`.
4. Topics in `FEATURES` can stay as text if a constant can't be built from others. The test from step 2 fails when they no longer match.
5. Leave other names alone. Converting every string is a lot of change for little gain.

No words that a player sees should change. Before you start, save the output of a small temporary program that prints `words_of` for every `Task`. Compare it at the end, then delete the program.

**Done when** the printed words are identical, and changing one constant, such as Duplicate, changes the button, the hint and the lesson together.

## Step 4: room for more lessons

**Why:** the Learn screen is full. Nine rows fill the height of the window, and keys 1 to 9 are all taken.

**Do this**

1. In `learn_screen` in `app/view.blood`, lay the lessons out in two columns, in order down the first and then the second. `course_row` holds one row. Shorten its goals if they no longer fit. The smallest window is `WIN_W` by `WIN_H`.
2. Give the tenth lesson key **0**. Later ones are reached with Tab and Enter, or by clicking. The line at the bottom says which keys work.
3. Adding a course touches many places by hand. Put what you can in one table in `app/courses.blood`: title, folder, bookmark, steps, key, goal, what it needs and color. In `State`, one list of labels can replace the nine fields like `shaping_label`. Folder and bookmark names must stay exactly as they are, or players lose their place.
4. Change the test "all nine lessons fit on the Learn screen and answer to their keys" in `app/courses_tests.blood` for the new layout. It must still check that every row is inside the window. Also try twelve rows, to know there is room.

**Done when** the nine lessons look right in two columns, resume as before, and a tenth only needs an entry in the table and its steps.

## Step 5: a lesson on slicing

**Why:** slicing is the largest feature without a lesson. The [slicing plan](SLICING.md) describes how it works.

**Settle this first.** The lesson needs a drum loop, and Osso doesn't come with one. The suggestion is to make it when the practice song is created: bounce a short beat with `engine.bounce_with`, and save it as a WAV in the practice song's `audio` folder. That adds nothing to the download and raises no question of rights. The other lessons only build a `Project`, in `Course.song`, so find where a new practice song is first saved, and how `load_sounds` finds its sounds. `app/slicing_tests.blood` has tests that make a loop and slice it. If this doesn't work out, stop and ask before adding a sound file to the app.

Check that the slicer finds the hits in that loop at its starting sensitivity. Give the loop another tempo than the song, so that slicing audibly brings it into time.

**The steps,** about ten, in the voice of the other lessons: what to do, then what to listen for.

1. What slicing is for, then Next.
2. Play the loop as it is. It drifts from the beat.
3. Press **Slice** on the sampler's card. Each hit gets a key, and a pattern plays them in order.
4. Play again. The loop is in time.
5. Open Notes, and click a slice in the strip under the notes to hear it.
6. Move or erase a few notes to make a new beat. Say exactly which ones.
7. Change the tempo. The beat follows, and the pitch stays.
8. Stop, save, finish.

**Do this**

1. Add `Course.Slicing` and its tasks. "The tutorial" in the architecture notes says how. The compiler points out each `match` that needs the new tasks.
2. Judge every step from `State`, never from which button was pressed. Undo must reopen a step.
3. In `FEATURES`, change "Slice a drum loop" from `.Gap` to `.Taught`. **Show me how** then works by itself. Add the course to the list in `app/features_tests.blood`.
4. Follow the pattern of the other lesson tests in `app/courses_tests.blood`: do the real edits, undo, save, switch lessons, reopen, resume and review. Check too that rendering the finished song differs from the song at the start.
5. Add the lesson to the README's Learn section and the table in the roadmap.

**Done when** the tests above pass, the lesson can be finished without a microphone or a MIDI keyboard, and someone has followed it by hand and listened.

## Step 6: a lesson on macros

**Why:** a macro is hard to discover. It takes a group, then **Macros**, then **Assign**.

Start from the "Macros" section of the README, which is a tested walkthrough on the demo's bass. Use Reso and not Cutoff on the Bass card if the lesson touches it, because one of the demo's modulators moves that Cutoff. A practice song without modulators avoids the question.

**The steps,** about nine: what a macro is for; add **Filter**, then **Drive**; group them; lower the filter's **Cutoff**; open **Macros**; press **Assign** on Macro 1, drag **Cutoff** up and **Drive** down, and press **Done**; play and turn the macro from 0; stop, save and finish.

Then do the same five things as in step 5, for "Turn several knobs with a macro". `app/macros_tests.blood` shows how tests reach a macro and what it turns.

**Done when** the tests pass, the macro moves two knobs in opposite directions, undo reopens the assigning step, and someone has followed the lesson by hand and listened.

## Step 7: close the plan

1. Run `blood run app.coverage.main`. Read the hints and lesson of each feature that changed in 0.20.0.
2. Move anything still true into the architecture notes. If the slicing lesson is done, do the same for `docs/SLICING.md`, as its first paragraph asks.
3. Update the links in the roadmap, then delete this file.
4. Add the work to `docs/releases/0.20.0.md`. The version bump belongs to the release, not to this plan.
