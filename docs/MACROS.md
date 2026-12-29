# Macros and MIDI Learn

The plan for 0.19.0. Macros work. MIDI Learn isn't built yet. When it is done, or dropped, move what is still true into the [architecture notes](ARCHITECTURE.md) and delete this file.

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
4. Built on 2026-12-29: controllers through `device_mac.c` and the engine, with picking up, gliding and recording. Tested with simulated MIDI, from the message to the saved song. Nothing in the window can teach a controller yet, so it can't be tried by hand until step 5.
5. **[Core]** **Learn** in the window, by mouse and by keyboard, and a list of what is learned. `Project.learn` and `Project.unlearn` make the edits, and `Engine.turn` already moves whatever is learned. What is missing:
   - The window can't hear a controller that hasn't been learned. `Engine.turn` stops when `learned[cc]` is 0, so while the window waits to learn, the engine has to tell it which one moved.
   - Right-clicking a knob does nothing yet. There has to be a way without the mouse too, and a way to cancel.
   - After learning, the controller still has to reach the knob before it moves it. Say so, or it looks broken.
   - What is learned has to follow a device that moves along the rack, and be forgotten when the device, its group or its track goes, in the same undo step. Look at `copy_slot`, `install`, `vacate`, `regroup` and `Project.duplicate`. A copy of a track learns nothing, because one controller moves one knob. Test it with racks edited at random, as the reaches are.
   - `Project.has_knob` says whether a knob is there. The window and the engine both ignore a controller whose knob is gone.
6. Quick Help and the README for Learn, and a starter sound that uses macros. Macros have theirs.
7. Before the release: a picture of Learn in `app.shot.main`, the version in `tools/Info.plist`, `docs/releases/0.19.0.md`, `docs/COMMERCIAL-GAPS.md`, the probe on its own, and the byte comparison with 0.18.0.

Still to do by hand: the README's steps for macros, listening to the result, **Save As** through its dialog, macros with VoiceOver, and a real MIDI controller.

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
