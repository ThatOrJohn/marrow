# Help and lesson coverage

The plan for keeping Quick Help and lessons complete as Osso changes, and for filling the first gaps, in 0.20.0. Each step stands alone: this file, the code and the documents it links to are all you need. When the last step is done, move what is still true into the [architecture notes](ARCHITECTURE.md) and delete this file.

| Step | What | Status | Needs |
|---|---|---|---|
| 1 | The feature list and its report | Done | |
| 2 | **[Starter]** A test that every control has help | Done | 1 |
| 3 | **[Starter]** Shared names for controls | Done | 2 |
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

Done. `FEATURES` in `app/features.blood` had 59 features then, 34 of them without a lesson. **Show me how** follows it, through `lesson_about` in `app/help.blood`. `app/features_tests.blood` checks that topics are unique, that lesson steps exist, and that every knob and effect is listed.

A topic is the name before the first `  ·  ` in a hint. Two controls can share a name, such as Rate on a modulator and on a Chorus, and then they share a feature. Record is the exception: on a track without audio, `lesson_about` looks up "Record notes".

## Step 2: every control has help

Done. The "Tab finds help" tests in `app/help_tests.blood` press Tab through each view and check that every stop has a name, that `FEATURES` has it, and that the words fit. There are no exceptions. What only takes a mouse is checked by hand-written lines in the test after them.

What the next steps need to know:

- The stops that VoiceOver reads only as "group" are areas that take scrolling or a press anywhere: the track list and its rows, the Mixer, the Live grid, the ruler and the bars under the notes. The toolkit makes a Tab stop of each. They have hints now, but VoiceOver still says only "group".
- A page's general hint used to hide a missing one, because it has a name too. `area` in `app/help.blood` leaves that name out when the focus is on a control with no hint of its own.
- The tests' font is wider than the real one, so `fits` is too strict for a knob's hint. The walks count letters instead: see `HINT_ROOM`.
- The buttons of **No sound?** aren't covered. That panel takes the place of Quick Help while it is open.

## Step 3: shared names

Done. `app/names.blood` has a constant for each button and page that a lesson tells the player to press. The button, its hint, `FEATURES` and the lessons all use it. Renaming one changes all four, and no words changed for players.

What the next steps need to know:

- In a new lesson, write `"Press ${DUPLICATE}."`, not the name itself. If a button has no constant yet, such as Slice, Macros or Assign, add one and use it in all four places.
- Devices and knobs have constants there too, such as `BELLS_NAME` and `CUTOFF_NAME`, which take the name from `engine/devices.blood`. A `const` can be built from others, even with `engine.knob_name` or `"${A}, ${B}"`.
- Two knobs can share a name today and not tomorrow. The Gain on Bell EQ is `GAIN_NAME` and the Gain on Squeeze is `MAKEUP_NAME`.
- The button says "Capture to song" but its hint starts with "Capture", so that hint and its topic are still text.
- Some names in the lessons are still text: drum rows such as Kick, and Master, Mix, To Master, To Bus A and INSERT FX.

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
