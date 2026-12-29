# Macros and MIDI Learn

The plan for 0.19.0. Macros and MIDI Learn work, and what is left is under "Order of work". When that is done, move what is still true into the [architecture notes](ARCHITECTURE.md) and delete this file.

## What the player does

1. Group two or more effects. The group gets four knobs of its own, called macros.
2. Press **Assign** on a macro, then drag knobs inside the group to say how far, and which way, it pushes each one.
3. Turn the macro, automate it, or let one of the song's modulators move it, like any other knob.
4. Right-click any knob, choose **Learn**, and move a knob or slider on a MIDI controller. From then on that one moves it.

**Done when** a controller moves a macro that turns two knobs in opposite directions, a recorded move of it plays back and bounces the same, all of it survives saving and reopening, and every step can be done from the keyboard.

## Macros

A strip can have six groups, because each has at least two of its twelve effects. So groups are numbered 1 to 6, and a macro belongs to a group's number. Moving a group along the rack then leaves its macros alone.

- **The knob** is a slot in `params`, from 0 to 1, after all the rack's slots: `macro(strip, group, k)`. Automation, the song's modulators and recording work on slots, so they need nothing new. Code that divides a slot's number to find its strip does, and has to call `strip_of` instead.
- **The reach** is `macro_depth[p * MACROS + k]`, from -1 to 1: how far macro `k` of the group that knob `p` is in pushes it. It is kept with the knob it moves, as an inner modulator's is, so `copy_slot` takes it along, and `install` and `vacate` reset it.
- **The sound** is the knob's own value plus reach times macro. A macro at 0 changes nothing, so grouping still can't change the sound, and older songs keep their samples.
- Macros are worked out after automation and the song's modulators, and before the modulators inside devices. All of them add up before anything is cut off at 0 and 1. A macro can't move another macro.
- An effect that leaves its group loses its reaches, in the same undo step. A new group starts with its macros at 0, whatever an earlier group with that number left behind.

New command: `MacroDepth { p, k, v }`. The macro itself moves by `Param`.

## MIDI Learn

- `Project.learned` has a place for each of 128 controllers on 16 channels, holding the slot it moves plus one, or 0. It is saved with the song. One controller moves one slot, and one slot has one controller. To move several knobs, use a macro.
- New command: `Learn { cc, v }`, undone like any other.
- While a knob waits to learn, `Listen` has the engine leave every knob alone. It answers with a `Learn` for the first controller that moves three steps or more, because one at rest can flicker. The window makes the edit.
- `copy_slot` takes along what was learned, `reset` forgets it, and `regroup` settles which of the two counts for a knob that moved. A copy of a track learns nothing.
- The pedal (64) and the messages from 120 up keep their meaning and can't be learned. Neither can bank select (0 and 32), or the messages that pick a parameter by number (6, 38 and 96 to 101).
- `device_mac.c` lets controllers through to the engine thread, apart from the notes. It keeps only the latest position of each one, so there is no queue to fill up: nothing can cost a note-off, or lose where a knob ended up.
- The engine plays the new position at once, over the top of its copy of the song, and tells the window with `Turn`. Only the window edits the song. Its edit comes back like any other, followed by its answer, and once the knob has rested the engine lets go. So both copies end the same, whatever else is edited meanwhile. See `engine/turning.blood` and `app/steer.blood`.
- **Picking up.** A controller's knob is rarely where the one on the screen is. It does nothing until it reaches or passes that value, so nothing jumps.
- A move is one undo step, ending when the knob has rested for half a second. While automation is being recorded it takes the same path as a hand on the screen, with `Touch` and `Untouch`. Only one knob records at a time. Undo, or a hand on the same knob on the screen, takes it away from the controller, which then has to reach it again.
- There are only 128 positions, so the engine glides between them.

## The formats

Songs become version 16. A version 15 song gets macros at 0, no reaches and nothing learned. Its groups are renumbered 1 to 6, and the tempo's lane moves, because it comes after the knobs'. It must render the same samples as before.

Presets become version 4. A preset of a group, or of a whole rack, carries its macros and their reaches. What was learned belongs to the song and stays behind.

## Order of work

1. Built on 2026-12-29: the format, in `engine/macros.blood`: macro slots, `macro_depth`, `learned`, both commands, version 16 and its conversion. The demo, and a version 15 song with groups, a tempo lane and automation, export to the same bytes as in 0.18.0.
2. Built on 2026-12-29: macros in the engine, group edits and presets. `regroup` clears what a group leaves behind, so no edit to a rack can forget to.
3. Built on 2026-12-29: macros in the window, in `app/macros.blood`. **Macros** on a group's tray shows them where the song's modulators are, and **Assign** works as it does there. Tested by pressing the real controls, once by mouse and once with only Tab, Enter and the arrow keys. Still to do: follow the steps for macros in the README, and listen, and try it with VoiceOver.
4. Built on 2026-12-29: controllers through `device_mac.c` and the engine, with picking up, gliding and recording. Tested with simulated MIDI, from the message to the saved song.
5. Built on 2026-12-29: **Learn** in the window, in `app/teach.blood`. Right-click a knob, or Tab to it and press Cmd-K. A panel waits for a controller to move, and Escape cancels. Then a notice says where the controller has to be to take hold. Cmd-K anywhere else, or **Mix → Learned MIDI Controllers**, lists what was learned and forgets it. What was learned follows its device along the rack, and is forgotten with it. Tested with simulated MIDI and by pressing the real keys. The right-click menu was tried by hand, with the pretend controller in `tools/pretend_knob.swift`.
6. Next: Quick Help and the README for Learn, and a starter sound that uses macros. Macros have their own help and README steps.
   - Quick Help, in `app/help.blood`: a knob's help comes from `dial_help`. Say that a right-click or Cmd-K teaches it to a controller, and what the green dot means. `editor_help` has nothing yet for the waiting panel (`teach`, where `mods` usually is) or its **Cancel**. While a knob waits, the hint without Quick Help is still the page's own once the notice goes.
   - README: a section on Learn beside the one on macros, with what it is for, the steps by mouse and by keyboard, taking hold, **Forget**, and that one controller moves one knob, so use a macro to move several. Add Cmd-K to the keyboard section, and Learn and macros to "What works". In the steps, use **Reso** on the demo's bass. A modulator of the song already moves its **Cutoff**, so that seems to carry on after the controller stops.
   - The starter sound, in `engine/starters.blood`: `starter_sound` makes no groups yet. Give its effects a `group`, and set `reach` and `macros`. Leave the macros at 0, so that the sound is as before until one is turned. There are four sounds for each instrument, so change one that has two effects instead of adding one. Good candidates are Space Lead and Echo Pluck. The tests in `engine/starters_tests.blood` check loudness; also check it with the macro turned all the way up. Someone has to listen to it.
7. Before the release:
   - The version in `tools/Info.plist`, `docs/releases/0.19.0.md` and `docs/COMMERCIAL-GAPS.md`.
   - The README's **Recovery** paragraph still says that saving upgrades songs to format 14. It is 16 now, which 0.18.0 and earlier can't open.
   - `app.probe.main -- full` with nothing else running, and the byte comparison with 0.18.0. Do that again although it passed after step 1, because the engine has changed since.
   - Move what is still true here into the architecture notes, and delete this file.

Still to do by hand: the README's steps for macros, listening to the result, **Save As** through its dialog, macros and Learn with VoiceOver, and a real MIDI controller.

## Tests

- A version 15 song with groups, automation and a tempo lane bounces to the same bytes after conversion.
- `MacroDepth` and `Learn` survive encoding and undo exactly.
- One macro moves two knobs in opposite directions, and both follow it block by block.
- Racks edited at random never leave a reach on an effect outside a group.
- A preset of a group with macros sounds the same in another song.
- A flood of controller messages never loses a note-off.
- A controller far from the knob does nothing until it gets there.
- After any number of moves, the window's song and the engine's are equal.
- A recorded move plays back and bounces to the same samples, with one thread and with four.
- `app.probe.main -- full` reports no dropouts.

Tests can't say how it feels to turn a real knob. Someone with a MIDI controller has to try it.

## Left out

Macros on a whole track, naming macros, knobs that send steps instead of positions, 14-bit controllers, lights or motors on a controller, and mappings shared between songs.
