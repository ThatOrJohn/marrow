# Osso guide

How to do things in Osso, by task. New to music software? Start with **Learn → Make your first song** in the app, and come back when you want to know more.

Many sections have steps to try on the demo, which is on the Home screen. For shortcuts, working without a mouse and VoiceOver, see [Keyboard and VoiceOver](KEYBOARD.md).

- [Finding your way](#finding-your-way): [Starter songs](#starter-songs), [Starting from a MIDI file](#starting-from-a-midi-file), [Starter sounds](#starter-sounds)
- [Learn](#learn): [Make your first song](#make-your-first-song), [A song of your own](#a-song-of-your-own), [Lo-Fi Beat](#lo-fi-beat), [Bosso Nova](#bosso-nova), [Compare two sounds](#compare-two-sounds)
- [Quick Help](#quick-help): [No sound?](#no-sound)
- [Tracks and patterns](#tracks-and-patterns): [Working with tracks](#working-with-tracks), [Many tracks](#many-tracks)
- [Notes](#notes): [Slides](#slides), [Velocity and pan](#velocity-and-pan), [Playing and recording a MIDI keyboard](#playing-and-recording-a-midi-keyboard)
- [Arranging](#arranging): [Sections](#sections)
- [Automation](#automation): [Tempo changes](#tempo-changes)
- [Audio tracks](#audio-tracks): [Importing a sound](#importing-a-sound), [Recording from a microphone](#recording-from-a-microphone), [Combining takes](#combining-takes), [Audio that follows the tempo](#audio-that-follows-the-tempo)
- [The Sampler](#the-sampler): [Slicing a drum loop](#slicing-a-drum-loop)
- [The rack](#the-rack): [Splitting into branches](#splitting-into-branches), [Groups](#groups), [Macros](#macros), [Modulators](#modulators), [Duck](#duck), [Presets](#presets), [Knobs on a MIDI controller](#knobs-on-a-midi-controller)
- [Mixing](#mixing): [Buses](#buses), [Bell EQ and Phaser](#bell-eq-and-phaser), [Limiter](#limiter), [Audio Units](#audio-units)
- [Playing a set in Live](#playing-a-set-in-live)
- [Sending a song to someone](#sending-a-song-to-someone): [Loudness](#loudness), [Stems](#stems), [Tracks before their buses](#tracks-before-their-buses), [MIDI files](#midi-files)
- [Saving and recovery](#saving-and-recovery)

## Finding your way

Osso opens on a choice of a new song, a starter song, one of yours, the lessons, or the demo. **Home**, the house at the top left, brings that back. Songs are kept in the Osso folder inside Music unless you choose another place, and double-clicking one in Finder opens it.

Some buttons along the top are symbols: a house for **Home**, a triangle for **Play** (a square while it plays), a red circle for **Record**, a metronome for **Click**, and arrows curving left and right for **Undo** and **Redo**. These instructions use their names. To see a button's name in the app, press **?** to open Quick Help and point at the button.

**Upgrading from Marrow?** Marrow is what Osso used to be called. Osso uses your existing Marrow folders in Music and Application Support unless the corresponding Osso folder already exists. Existing songs and presets keep their names.

### Starter songs

**Home → Starter songs** has four short songs to begin from: **Night Drive**, **Rainy Window**, **First Light** and **Warehouse**. Choose one and name your copy. It is a song like any other, so change the notes, the sounds, the tempo or the order. Choosing it again gives you a fresh copy.

### Starting from a MIDI file

A MIDI file holds the notes of a song, but no sound. Many programs can make one, and you can find them for well-known tunes. Taking one apart is a good way to see how a song is built, and it gives you something to try sounds and mixing on.

1. Choose **File → New Song from MIDI File**. On **Home**, choose **Open song** and pick the MIDI file there.
2. Name the new song. The MIDI file and the song you had open stay as they are.
3. Osso opens the new song and says how many tracks and notes came along.
4. Press **Play**. Then select a track and click its instrument's name to try another sound.

The tempo and its changes, the markers and the key come along. Bars that repeat share one pattern, so changing it changes them all. Osso picks the instrument closest to what the file asks for, and turns on the master's [Limiter](#limiter), because many tracks at once can be loud.

- A part with more than eight different patterns carries on in another track with the same instrument.
- Notes that the sustain pedal holds are written as long as they sound. Swing stays in the notes, so the **Swing** knob starts at zero.
- Volume, pan, pitch bends and effects in the file are ignored.
- Osso's bars always have four beats. A song in 3/4 sounds right, but its bars don't line up with the ones on the timeline.
- A song has room for 256 bars and 32 tracks. If anything is left out, Osso says how many notes.

### Starter sounds

Osso also comes with 24 sounds, four for each instrument from Drums to Pluck. To try them:

1. Press **Add track**. To change the sound of a track that you have, press the instrument's name on its card instead.
2. Press an instrument, such as **Strings**. This adds the track, and the row below shows its sounds.
3. Press a sound. You hear a note of it, or the change in the music if the song is playing.
4. Press another to compare, or another instrument to swap it. The track keeps its notes. **Undo** goes back one choice at a time.
5. Press **Close** to keep the last one.

The sound you have now is lit. **Plain** is the instrument with its starting settings and no effects. If you have saved presets, **Saved presets** shows them.

**Space Lead** comes with a macro, a knob that turns several others. Press **Macros** on the line above the rack, then drag **Macro 1** up from 0 while the lead plays. It moves further away, with more echoes in a bigger room.

## Learn

**Learn** on the Home screen lists the lessons by topic, with whole songs to make at the top. Start anywhere. To open one from the keyboard, press the key on its card: a letter for a song, or a number for another lesson. Cards without a key open with their button.

- **Make your first song** takes 21 steps, with no instrument needed. It shows you each click, from the first beat to a file you can send.
- **A song of your own** takes 9 steps, with no instrument needed. Each is a goal, such as a beat or a second part, and how you get there is up to you.
- **Lo-Fi Beat** takes 10 steps, with no instrument needed. You loosen up a beat, drop the drums and choose how to bring them back.
- **Bosso Nova** takes 10 steps, with no instrument needed. You add the rim that makes a bossa nova sway, then strip the song back to a guitar.
- **Record audio** takes 8 steps. You record your voice, claps or an instrument over a four-bar drum beat, then listen back. You need a microphone and headphones. The microphone stays off until you press **Record** or turn on **Hear input**.
- **Automation** takes 8 steps. Place two points on the Strings level lane to fade the chords over a steady drum beat. Listen back in Song mode.
- **Mixing** takes 9 steps. Balance the strings against the drums, pan them to the right and send some of their sound to reverb. Use headphones or stereo speakers to hear the placement.
- **Beats & Rhythm** takes 12 steps. Fill in the hats, soften them with velocity, add swing and write a drum fill for the fourth bar.
- **Sound Design** takes 9 steps. Turn bright strings into a soft pad with Cutoff, Attack, Release and a chorus.
- **Arrangement** takes 10 steps. Copy a four-bar loop until it is sixteen bars long, then take parts away to make an intro, a breakdown and an ending.
- **Live Performance** takes 13 steps. Launch one pad, switch whole scenes and capture the change from scene 2 to scene 3. Play it back in Song mode and save your take.
- **EQ, Compression & Buses** takes 13 steps. Cut the crowded part of the strings with Bell EQ, even out the drums with Squeeze, then send the strings and bells to Bus A and move them on one fader.
- **Slice a Loop** takes 12 steps. Hear a drum loop drift from the beat, slice it into time, repeat one of its claps, change the tempo and put your new beat in the song. Osso makes the loop itself, so you don't need one.
- **Macros** takes 10 steps. Group a filter and a drive on the bass, then make one knob that opens the filter as the drive backs off.
- **Combine Takes** takes 9 steps. Three takes of a tune are ready, and each goes wrong in a different place. Choose the good bars of each to make one clean tune. You don't need a microphone.
- **Follow the Tempo** takes 9 steps. Slow a song down, hear its recording leave the beat, then press **Follow tempo** to bring it back. Osso makes the recording itself here too.
- **Shape a Build** takes 9 steps. Open the strings' filter with one straight line, select its points and copy them two bars on.

Each lesson has its own practice song in `Music/Osso`, so switching lessons never changes your other songs. Press **Save** before you leave: a lesson resumes at the last step backed by saved work. A finished lesson starts again from the first step, with your song as you left it.

To begin a lesson again with a new practice song, press **Start over** below **Resume** or **Review**. Osso asks first, then moves the old song to the Trash. To keep it, take it out of the Trash and give it another name.

### Make your first song

This lesson explains each step in a strip across the window, and outlines what to press in yellow. It notices when you have done a step and moves on, and says so if you stray. You write a beat, a bass line and a tune, lay them along the timeline, add an echo, mix a little, save, and export the song as a file. No keyboard or music knowledge is needed, but headphones help.

### A song of your own

**Make your first song** shows you every click. This lesson starts from an empty song and gives you goals instead, with nothing outlined. Any way of reaching a goal counts, and most wait until you press **Next**, so that you can go on trying things.

1. Pick a mood, which sets the tempo and the key.
2. Make a beat, then add something low and something on top. Use any instruments, or a recording of your own.
3. Make a second part that sounds different, and decide how the song ends.
4. Save, and export the song.
5. Change one thing, export it again under another name, and compare the two files.

Stuck? Press **Give me a hint**. It looks at where you are, tells you one thing to do next, and outlines the button if there is one.

If you began this lesson before 0.27.0, your song is still there. **Resume** goes on from what it already has. To begin with an empty song, press **Start over**.

### Lo-Fi Beat

The drums, bass and chords are ready, so you can hear what each change does. The drums are a loop that Osso has already cut into slices.

1. Move one kick so that it lands late.
2. Compare straight and swung drums, and set the swing you like.
3. Add the last note of the bass line.
4. Take the drums away for two bars, then decide how to make their return feel bigger.

The last choice has more than one good answer. **Undo** and **Redo** switch between your version and the one before. Play both, and say why you would keep one.

### Bosso Nova

Soft drums, bass and chords are ready. What they lack is the rim, the dry click that gives a bossa nova its sway.

1. Write the rim's five hits and hear the groove change.
2. Finish the bass line.
3. Choose a guitar sound for the chords.
4. Rest the bass for four bars, and swap the drums for the rim alone.
5. Decide which parts play the last two bars.

The guitar and the ending are up to you, so those steps wait until you press **Next**.

### Compare two sounds

Click **A** or **B** in the lesson strip to start a listening example. Switch back and forth without restarting the loop. The highlighted button shows what you hear. Both settings are examples. **My mix** restores your own setting while playback continues. Stopping, editing or leaving the step also restores it.

- In **Record audio** after a take, or in **Mixing** on Strings, compare dry sound with reverb.
- In **Beats & Rhythm**, compare light and heavy master compression. From the Swing step onward, compare straight and swung sixteenths.
- In **Lo-Fi Beat**, at the step on swing, compare straight and swung drums.
- In **EQ, Compression & Buses**, compare flat strings with an EQ cut, then light and heavy compression on the drums.
- In **Sound Design**, compare bright and dark filter settings on Strings.

Automatic step changes pause during the comparison. The buttons stay hidden during recording and when an automation lane controls the setting.

## Quick Help

Click **Help ?** to expand Quick Help below the rack. Click **Hide help** to restore the usual editor hints. **?** toggles the panel from the keyboard. Point at controls in the top bar, track list, editors, Live grid, mixer and rack to see what they do. Try hovering over a knob to learn what to listen for. Use **Tab** and **Shift-Tab** to read about the next or previous focusable control without activating it. Point at another control to see its hint, then move into empty space to return to the keyboard hint.

When a lesson covers what you are pointing at, Quick Help shows **Show me how**. Keep the pointer there, or reach the control with **Tab**, and press **Cmd-L** to open the lesson. It has its own practice song, and Osso asks about unsaved changes first. To come back, press **Home**, then **Open song**.

### No sound?

If you can't hear anything, open **Help ? → No sound?**. Select a track to check its playback. The panel stays open as you change tracks or fix a problem. **Clear solo** turns off all active solos in one undoable step. **Unmute** affects only the selected track. For a level at zero, open **Show Mixer** and raise the indicated fader slowly.

Choose **Check input** to check the Mac’s default input and microphone permission without starting the microphone. After changing devices or permissions, choose **Recheck**. Use **Playback** to return to track checks or **Done** to return to Quick Help.

Click empty space to clear focus and select a track with **Cmd-Up** or **Cmd-Down** to check for common playback problems, including mute, solo, missing clips, empty patterns and a level at zero. Help leaves the song and playback alone. Notices take priority over hints.

## Tracks and patterns

Up to 32 tracks. Each holds one instrument (drums, bass, strings, lead, bells, pluck or sampler), or audio clips, and up to twelve effects (filter, drive, chorus, echo, reverb, squeeze, crush, duck, Bell EQ or phaser). The master and both buses take twelve effects too.

Each track has eight patterns, each 1, 2, 4 or 8 bars long. A note can have any pitch, start, length and velocity, and its own place between left and right.

The timeline holds 256 bars of patterns, over eight minutes at 120 BPM, and zooms out as the song grows. What is playing lights up. A long pattern plays through the bars you lay it over, then repeats. **Song** plays it; **Pattern** loops each track's current pattern instead.

### Working with tracks

Right-click a row or use the Track menu. Cmd-R renames, Cmd-D duplicates, and Cmd-[ or Cmd-] moves a row. Cmd-Up and Cmd-Down select tracks. A duplicate has independent notes, automation, regions and effects. Audio files are shared. Expand the window for more space on every page. Automate and Audio get wider bars and more height, Audio shows more rows of takes, and Live shows larger pads, or more tracks at once. In a lesson, only the Mixer grows. Screen readers receive selection and status announcements.

To delete a whole track, click its name and then **Delete** beside **Add track**. In the Mixer, select a channel and click **Delete track** on its instrument card. Master stays in every song. Delete without Cmd still edits the selection in the editor.

### Many tracks

Osso shows 16 tracks at a time. With more than that, scroll over the track list, the timeline, the Live pads or the Mixer to see the others. The top of the track list says which are on show, such as 5–20/24. Cmd-Up and Cmd-Down go through all of them. Every track you add gives your Mac more to do, and **Engine** at the bottom right says how much. Sound breaks up near 100%.

## Notes

Use the piano roll on the Notes page to draw, select, move, stretch, copy and quantize notes, with a velocity lane. It shades the song's scale but doesn't hold you to it.

| Do this | To |
|---|---|
| Click, or drag right | Write a note. On drums, dragging writes a row of hits and clicking a hit clears it |
| Drag a note, or its right end | Move or stretch it, with the rest of the selection |
| Shift-drag, Shift-click, Cmd-A, Escape | Select a box, one more note, everything, nothing |
| Option-drag, or Cmd-C and Cmd-V | Copy. Pasting into the same pattern carries on after the original |
| Control-drag, or Delete | Erase |
| Arrow keys, Shift-Up, Shift-Down | Move the selection by a grid line, a semitone or an octave. With nothing selected, move the cursor |
| Enter, Shift-Enter | Write or erase a note at the cursor, or select it |
| Option-Left, Option-Right | Shorten or lengthen the selection, or the note at the cursor |
| Option-Up, Option-Down | Raise or lower its velocity, or its pan while pans are on show |
| Q | Quantize the selection, or the whole pattern |
| B | Turn the selected notes into slides, or back into notes |
| Scroll | See other pitches |

### Slides

A slide makes no sound of its own. It bends a note that is still playing to its pitch, starting where the slide starts and arriving where it ends. To hear one, choose any instrument but drums:

1. Draw a long note, such as a whole bar.
2. Draw a shorter one on another row, somewhere under or over the first. It is selected once drawn, so press **B**. It turns into a wedge.
3. Press **Pattern**, then Space. The long note glides to the wedge's row and stays there until it ends.

If nothing bends, the first note was already over when the slide began: make it longer. With several notes playing, a slide takes the nearest one. To move a whole chord, draw one slide for each of its notes, all starting together. Keys you are holding on a keyboard don't slide, and neither do drums.

### Velocity and pan

The bars under the roll show how hard each note plays. Press **Velocity** beside them to see **Pan** instead, which is where each note sits between your left and right ear. Up is right, down is left, and the line is the middle. On drums, the middle is each drum's usual place in the kit. A slide's own velocity and pan do nothing.

### Playing and recording a MIDI keyboard

Any MIDI keyboard plays the selected track, with velocity and sustain pedal, at any pitch. Plug one in whenever you like. On drums, every octave plays the kit, laid out like General MIDI.

Press **R** to record from a MIDI keyboard into the current pattern, with a bar of count-in. It loops and adds to what is there, keeps your timing and dynamics unless you ask it to quantize, and undoes in one step.

**Click** turns on a metronome, which exports leave out.

## Arranging

Arrange shows the notes inside each pattern when the rows are tall enough. Choose a pattern below the timeline, then drag across bars to place it.

The Arrange menu can also choose the bars to loop, with **Set Loop Start at Cue** and **Loop Through Cue**. The cue is the green mark on the ruler, or the cursor if you are using the arrow keys. Clear Loop returns to normal playback. To mark a section, click a bar and choose **Name Marker at Cue**. Yellow ticks identify markers. Jump between them from Arrange, or click a marked bar to see its name. Cmd-= and Cmd-minus zoom around the cue. Use Previous Page and Next Page to move through the song, or Cmd-0 to fit it. Markers are saved. When zoomed in, scroll sideways to see other bars. Loop and zoom are temporary and don't shorten exports.

### Sections

A section is a run of bars on every track at once, such as a verse. Turn one loop into a whole song by repeating it, then changing each copy. Drag across the bar numbers to choose one. It is shaded through every track as you drag, and its bars are named below the timeline, so check both before you let go. It loops when you press Play, and these buttons take the place of the pattern buttons:

| Press | To |
|---|---|
| **Duplicate** (Shift-Cmd-D) | Play the section again right after itself. The rest of the song moves along |
| **Insert empty bars** | Make room in front of it, as long as the section is |
| **Move to bar** | Put it in front of another bar. Click that bar's number first |
| **Delete bars** | Take it out and close the gap |
| **Clear** (Esc) | Stop looping it, and choose nothing |

Patterns, audio clips, automation, tempo changes and markers all move together, and one Undo takes it all back. Audio is cut at the edges of the section, and keeps playing from the same place in the recording. A pattern always starts from its beginning where its clip does, so cutting through a long one can change which part of it plays. Osso says so when that happens. A song holds up to 256 bars, and Osso refuses an edit that would push music past the end. To hear it on the demo:

1. Drag across the bar numbers from 5 to 8, and press Space. That part loops.
2. Press **Duplicate**. Bars 9 to 12 are now a copy, and they are chosen.
3. Press **Clear**, click bar 5 and press Space. The part plays twice before the song goes on.
4. Press **Undo** to put the song back.

## Automation

Any knob can be automated, with a lane along the song. Record it by moving the knob while the song plays, or draw it. Select several points to move, copy or erase them together. Bounces include it.

On the Automate page, press a knob to see its lane. A mark under a knob means it has one.

| Do this | To |
|---|---|
| Drag, or click | Draw a curve, or add a point |
| Drag a point | Move it, with the rest of the selection |
| Cmd-drag, Cmd-click, Cmd-A, Escape | Select a box, one more point, everything, nothing |
| Option-drag, or Cmd-C and Cmd-V | Copy. Pasting into the same lane carries on after the original |
| Arrow keys, Shift-Up, Shift-Down | Move the selection by a grid line, 1% or 10%. With nothing selected, move the cursor |
| Enter, Shift-Enter | Add, move or erase a point at the cursor, or select it |
| Option-Left, Option-Right | Jump to the point before or after |
| Delete | Erase the selection, or the point at the cursor |
| Shift-drag | Draw a straight line |
| Control-drag | Erase points |
| Scroll | See other bars, when zoomed in |

A copy takes the place of whatever was in the stretch it lands on. Lanes play in **Song** and on launched Live pads. Moving a knob without recording it overrides its lane until you let go.

### Tempo changes

The tempo can change along the song, in jumps or by gradual speeding up and slowing down. Notes, clips, echoes, modulators and the metronome all follow.

To set the tempo, drag the **BPM** number at the top up or down, or press **-** and **+** beside it for one beat per minute at a time. The tempo has a lane too: press the number to see it, between 40 and 240. BPM turns green once the lane has points, and the number then shows the tempo where the song is.

- To speed up or slow down gradually, click a point where the change starts and another where it ends.
- To change at once, click a point at bar 1 first, to hold the tempo the song has now. Then shift-drag a level line over the bars that should differ. The tempo jumps at both ends of it.

Press a track's name to go back to its knobs. Audio clips speed up and slow down with the tempo if they [follow it](#audio-that-follows-the-tempo). Others keep their original speed, and drift from the beat when the tempo changes. Live scenes follow the tempo lane. Ordinary Pattern playback keeps the tempo you set by dragging the number.

## Audio tracks

On an audio track you can [import a sound file](#importing-a-sound), or record from a microphone or interface over the song, with a bar of count-in. Clips move, trim, split, copy and fade, and each has its own gain. A clip can also follow the song's tempo at its own pitch. None of that changes the recording itself.

On an audio track, the Notes page becomes the Audio page. Recording and importing both start at the green mark on the ruler.

### Importing a sound

Press **I** on an audio or Sampler track and choose a file. Osso reads WAV, MP3, M4A, AIFF, FLAC and AAC files. It keeps a WAV copy in the song, so you can move or delete the original. A sound can be up to ten minutes long. If a file can't be used, Osso says why and leaves the song alone.

**To use a voice memo from your iPhone**, send it to your Mac, with AirDrop for example. Then import it like any other file.

**If a loop starts a little late**, it may be an AAC file, or an MP3 that doesn't say where its music begins. Those start with a short silence, often less than a twentieth of a second. Trim the start of the clip, or raise **Start** on the Sampler. WAV, AIFF and FLAC files don't have this.

### Dropping a sound from Finder

You can also drag a sound file from Finder and drop it on the song:

| Drop it on | What happens |
| --- | --- |
| An audio track, on the **Arrange** page | It starts at the bar where you let go |
| An audio track's name | It starts at the green mark on the ruler |
| A Sampler track, or its name | The Sampler plays it |
| The empty space below the tracks | It gets an audio track of its own. On the timeline, it starts at the bar where you let go |
| Any other page | It goes to the selected track if that is an audio or Sampler track. Otherwise it gets an audio track of its own |

While you drag, a yellow outline shows the track and bar where the sound will go. No outline means that it can't go there. Then Osso says where the sound went, and **Undo** takes it back. Drop one file at a time. Tracks that play notes, such as Drums, can't take a sound, so nothing changes if you drop one there.

**Try it:** put a voice memo on your desktop, and make the Osso window small enough to see both. Open **Arrange**, drag the memo below the last track, and let go under bar 3. A new audio track appears with your recording at bar 3. Press Space to hear it with the song.

| Do this | To |
|---|---|
| Drag a clip, or press Left or Right | Move it |
| Up, Down | Select the clip before or after |
| Drag its left or right end | Trim it |
| Shift-Left, Shift-Right | Trim its start by a grid line |
| Option-Left, Option-Right | Trim its end by a grid line |
| Drag a square at its top, or **Fade in** or **Fade out** | Fade it in or out. You can also Tab to those two and use the arrow keys |
| Shift-click, or press Enter | Split it. **Enter** shows a line to cut at, **Left** and **Right** move it, and **Enter** again cuts there |
| Option-drag, or Cmd-C and Cmd-V | Copy it. Pasting puts the copy after the original, a whole number of beats on |
| Control-click, or Delete | Erase it |
| Drag **Gain**, or Tab to it and use the arrow keys | Make the selected clip louder or quieter |
| Press **Follow tempo** | Have the selected clip speed up and slow down with the song, or stop |

### Recording from a microphone

The Audio page names the microphone that macOS has chosen, so you can see that it's the right one before you record. To use another, choose it in **System Settings**, **Sound**. Osso warns you if the microphone or the output is on Bluetooth. A Bluetooth microphone often sounds poor, and Bluetooth headphones play late, which makes it hard to stay on the beat. Wired headphones and a built-in or USB microphone avoid both.

The meter moves while you record or while **Hear input** is on. The rest of the time the microphone is off. To set your level, put on headphones, turn on **Hear input** and play or sing as loudly as you will in the take. If the meter turns red, turn down the gain on the microphone or in **System Settings**. A recording that was too loud stays distorted, whatever you do afterwards. If Osso says **Too quiet**, turn the gain up or move closer to the microphone. You can turn a quiet recording up later, but its hiss gets louder too. Osso also tells you if a finished take is very quiet.

**Hear input** plays the microphone through your headphones while an audio track is selected, whether you are recording or not. At the right is how late you hear yourself, in milliseconds: about 10 feels immediate, 20 starts to feel off, and Bluetooth headphones add far too much to sing with. It is dry, without the track's effects, and doesn't change what is recorded. If your microphone or interface has direct monitoring of its own, use one or the other, or you hear yourself twice. Wear headphones, or the microphone picks up the beat. The app won't play the input through the Mac's own speakers, a screen or AirPlay, because it would howl, but it can't tell when other outputs are speakers. The first time, macOS asks to let Osso use the microphone. If you run Osso from source, it asks for the app you started it from, such as Terminal.

### Combining takes

**Learn → Combine Takes** teaches this with takes that are ready to use.

Few people sing a whole verse perfectly in one go. Record it a few times instead, then put the best phrases together. Musicians call this *comping*.

The Audio page then shows two kinds of thing:

- **Clips** are the big waveforms at the top. They are what you hear.
- **Takes** are the small, numbered rows under them. Each is one pass, kept as you recorded it. You don't hear a row itself, only the phrases you choose from it, and those parts of it are bright.

Choosing a phrase puts a copy of it among the clips. The take stays whole, so you can always choose again.

To try it on the demo, with headphones on:

1. Press **Add track**, then **Audio**. Press **Cmd-2** for the Audio page.
2. Drag across the bar numbers from 5 to 8. That section is what you will record.
3. Press **R**. After a bar of count-in, sing, hum or clap until the section has gone round three times. Do something a little different each time, so you can tell the takes apart.
4. Press **R** again to stop. The takes appear in rows, and you hear the newest complete one.
5. Press **Space** to play the section round and round. Drag across part of row 1. That part lights up, and you now hear take 1 there.
6. Choose phrases from the other rows until you like the whole. **Cmd-Z** takes back one choice at a time.

| Do this | To |
|---|---|
| Drag across a take | Hear it there. The ends snap to the grid, so press **Grid** for finer steps |
| Click a take | Hear it for one phrase, from the cut before to the cut after |
| Press a row's number | Hear all of that take in the section, or in the bars on show if there is no section |
| Control-click a take | Delete it. Phrases you chose from it stay |
| Press **Takes** | Hide the rows, or show them again |

**If you can hear a join,** move it to a breath or a gap between words. A held note rarely matches from one take to the next. Set **Grid** finer and drag across the phrase again, a little longer or shorter.

**From the keyboard.** Plain arrows work on clips, and **Option-Up** and **Option-Down** on takes. To swap one phrase:

1. Press **Down** to select the clip, then **Enter** to show a line. Move it to the start of the phrase with **Left** and **Right**, and press **Enter** to cut.
2. The part after the cut is now selected. Press **Enter** again, move the line to the end of the phrase, and cut there too.
3. Press **Up** to select the phrase between the cuts. Now **Option-Up** and **Option-Down** try the takes above and below in its place.

To choose the section without a mouse as well, see [Arrange](KEYBOARD.md#arrange) on the keyboard page.

**Recording without a section** makes one long recording, from the green mark until you stop. If it covers a clip, the old clip isn't lost: both become takes, and you hear the new one. The same goes for a single pass over a section.

**When does it stop by itself?** After ten minutes, when a track has 16 takes of the same bars, or when the song can't hold more clips. Osso says which. Changing the section ends the recording too. A last pass shorter than a beat is dropped.

### Audio that follows the tempo

**Learn → Follow the Tempo** teaches this with a recording that is ready to use.

A recording has a speed of its own. If the song's tempo changes, the recording drifts off the beat. With **Follow tempo** on, the clip gets faster or slower with the song instead, and keeps its pitch, so a voice doesn't turn deeper or squeakier.

- **What you record** follows from the start. The exception is a take during which the tempo changed. Osso tells you when that happens.
- **What you import** keeps its original speed until you select its clip and press **Follow tempo**.

To hear it, with headphones on:

1. Open the demo. Press **Add track**, then **Audio**. Press **Cmd-2** for the Audio page.
2. Press **R**. After a bar of count-in, clap on every beat for four bars or so, then press **R** again.
3. In the track list, press **S** on the drums and on your new track, so that you hear only those two.
4. Drag **BPM** at the top down to about 100, and play the song from where you recorded. Your claps are slower and still on the beat.
5. Click your clip to select it, press **Follow tempo** to turn it off, and play again. Now the claps run ahead of the drums. **Cmd-Z** turns it back on.

**If a loop is off the beat.** Osso has to know the tempo that a clip was made at. For an imported loop it guesses that from its length. If the length doesn't look like a loop's, or you have trimmed it, it takes the song's tempo. While the clip follows, you can correct it:

| If the loop | Do this |
|---|---|
| Plays at half the speed it should | Press **Half** |
| Plays twice as fast as it should | Press **Double** |
| Drifts off the beat | Drag **Own tempo**, or Tab to it and use the arrow keys, with **Option** for tenths. If you know the loop's tempo, set it to that |

Turning **Follow tempo** off and on again keeps the tempo you set.

**How far can it go?** Between about three quarters and one and a half times the original speed, drums and single voices should sound good. Chords and full mixes sound rough sooner. In a recording longer than a minute, slowed drum hits can sound doubled, because Osso looks for hits only in shorter ones. Up to eight clips that follow can sound at once on a track. Osso finds the hits in the background. If you change the tempo before it is done, it says that it is preparing the audio, and you hear the change a moment later.

## The Sampler

The Sampler plays any [sound file that Osso can import](#importing-a-sound) across the keyboard. Choose one with **I**, or [drop it from Finder](#dropping-a-sound-from-finder). Middle C is its original pitch. Its card shows the waveform, with where Start and End are.

### Slicing a drum loop

**Slice**, on the sampler's card, cuts a drum loop of up to a minute at its hits. Each slice gets a key, from C2 up, and a pattern plays them in order at the song's tempo. Move, copy or erase its notes to make a new beat.

**Fewer** and **More** change how many slices there are, and **Loop fills** how many bars the loop takes. Under the notes is the whole loop with its slices numbered. Click one to hear it. Drag a line to move it, Shift-click to add one, and Control-click a line to remove it. Notes you have moved around keep playing the same sounds.

From the keyboard, Tab to the waveform: Left and Right go from slice to slice, Option-Left and Option-Right move the line by 10 ms, or 1 ms with Shift, Enter cuts the slice in half, and Delete joins it to the one before. The button beside it switches to velocity and pan.

## The rack

The line above the rack is the way the selected track's sound goes. `>` leads on to the next effect, and `+` is between branches that play side by side. Press a name there to bring its card on show, or **Add effect** to put one at the end.

| On an effect's card, press | To |
|---|---|
| Its name | Put another effect there, or remove it |
| **Split** | Play it beside the sound without it. The effect becomes branch A, and branch B is **Dry**: nothing in it yet |
| **Join** | Add it to the end of the last branch of the split before it |
| **Mod** | See the modulators inside it, or go back to the song's. It is green when they move something |
| Its letter | Move it to the next branch, and after D back to the main chain |
| **<** | Swap it with the one before it |

### Splitting into branches

Why split? An effect in a chain changes everything that goes through it. In a branch, the original can carry on underneath. To hear it on the demo:

1. Press **Bass** in the track list, then **Add effect**, then **Crush**. Turn its **Mix** all the way up, and press Space. The bass turns harsh, and loses some of its weight.
2. Press **Split** on the Crush card. The clean bass is back, with the harsh one beside it.
3. Turn the two **Level** knobs to balance them. At 50 a branch is as loud as what came in. A split starts both at 35, which is half each, so that the whole stays about as loud.
4. Press **Dry** and choose **Chorus**. Now both branches change the sound, without either hearing the other.

If you hear no difference, make sure that the song is somewhere the bass plays, such as bars 3 to 8.

### Groups

Effects that belong together can be a group. Press the name of the second one, then **Group with** the one before it. A group shares a tray on the line above the rack, and always holds a split whole.

| On a group, press | To |
|---|---|
| **<** on its first effect | Move the whole group past what comes before it. On its other effects, **<** only moves them inside the group |
| **Macros** at the end of its tray | See its four macros, or go back to the song's modulators. It is lit when they turn something |
| An effect's name, then **Ungroup** | Leave the effects where they are, but apart |
| An effect's name, then **Remove group** | Take all of them out |

### Macros

A macro is one knob that turns several, each as far as you like and either way. Why use one? Some changes only sound right together, such as opening a filter while easing off the drive. To make one, on the demo:

1. Press **Bass** in the track list, then **Add effect**, then **Filter**. Press **Add effect** again, then **Drive**.
2. Press **Drive** on its card, then **Group with Filter**, then **Close**. Both names now sit in one tray, which ends in **Macros**.
3. On the **Filter** card, turn **Cutoff** down to about 20. The bass gets dull. The Bass card has a Cutoff too: leave that one.
4. Press **Macros**. In the row above, press **Assign** beside **Macro 1**. The knobs it can't turn go grey, and the numbers under the others now say how far the macro turns them, from -100 to +100. Drag the Filter card's **Cutoff** up to about +60, and the Drive card's **Drive** down to about -30. Then press **Done**, and the numbers show the knobs' own settings again.
5. Press Space, and drag **Macro 1** up from 0. The bass opens up as the drive backs off.

At 0 a macro changes nothing. Macros can be automated, and moved by the song's modulators, like any knob. Without a mouse, Tab reaches them and **Assign**, and the arrow keys turn them. Taking a group apart takes its macros with it.

### Modulators

A modulator moves a knob for you, over and over. The song's four can move any knob. The three behind **Mod** belong to one device, and are the only ones that can follow its track's notes.

The four that belong to the song can be LFOs, random, or follow the kick. Press **Assign** beside one, then drag any knob to set how far it moves. The three inside a device go where it goes, and have two more shapes:

| Shape | Does |
|---|---|
| **Fall** | Jumps up when a note starts, then falls back over the length beside it, such as 1/4 |
| **Per note** | Moves somewhere new for each note, and waits there for the next. In a song, the same note always gets the same place |

They listen to the whole track, so a new note starts the fall again for notes that are still sounding. On an audio track, each clip that starts counts as a note, and on the master, any note you can hear.

Why use them? A sound that is the same on every note soon gets dull. To hear one, on the demo:

1. Press **Bass** in the track list, then **S** beside it, to hear it alone. Click bar 5 on the ruler and press Space. Every note has much the same tone.
2. Press **Mod** on the Bass card. The row above now says **Inside Bass**, and the first modulator is a **Fall** over 1/4.
3. Press its **Assign**, then drag the card's **Cutoff** up until it reads about +40. Cutoff decides how bright the sound is. Each note now starts bright and closes down, like "wow". A green arc on the knob shows how far it goes.
4. Press **1/4** a few times to change how long the fall takes: 1/16 is a click at the front, and 1 bar hardly closes. Then press **Done**.
5. Press **Assign** on **Per note**, and drag **Reso** to about +30. Now each note rings differently.

If nothing changes, check that the bass is playing, and that the numbers under the knobs aren't 0. While you assign, a knob that shows "-" is on another device, out of reach. Press **S** again when you are done.

### Duck

**Duck** turns a track down while something else sounds, which makes room for it. It can follow every kick in the song, or any one track. To hear it, on the demo:

1. Press **Strings** in the track list. Its rack has a **Duck** card.
2. Drag **Key** up a little, until it reads **Drums**. Duck now listens to the whole drum track, not only its kicks.
3. Drag **Amount** to 100, and **Sense** to 80 or so. Higher Sense reacts to quieter sound.
4. Click bar 5 on the ruler and press Space. The strings dip at each drum hit and swell back. If they don't, check that Drums isn't muted: a track you can't hear doesn't duck anything.
5. Drag Key down to **Kicks** to hear how it was.

A preset doesn't remember which track Key was on, because another song has other tracks.

### Presets

A preset is a sound you keep, to use in any song. Press a device's name to save one or to choose one:

| Press the name of | Then **Save preset** keeps | And a preset you choose replaces |
|---|---|---|
| An instrument | It and all of its track's effects | The same. The notes and the **Mix** card stay |
| An effect | That effect | That effect |
| An effect in a group | The whole group | The whole group |

**Add track** and **Add effect** offer presets too. For a track with an instrument from Drums to Pluck, press **Saved presets** to see them. A preset holds every knob on its cards, what is behind **Mod**, a group's macros, and a sampler's sound. It leaves out the song's four modulators, automation and the **Mix** card, because those belong to the song.

Why use them? Building a good sound takes a while, and you will want it again. To try it on the demo:

1. Press **Bass** in the track list, then **Add effect**, then **Drive**. Press **Add effect** again, then **Echo**. The line above the rack now ends in Drive and Echo.
2. Press **Echo** on its card, then **Group with Drive**. Both names now sit in one tray.
3. Press **Save preset**, type `Dirty echo`, and press Return.
4. Press **Close**, then **Lead** in the track list, then **Add effect**. `Dirty echo` is beside **Presets**: press it. The lead now has both effects, set the way the bass had them.
5. Press **Close**, then **S** beside Lead to hear it alone. Click bar 5 on the ruler and press Space. The lead is rougher than before, and repeats itself. Press **Undo** to hear it without.

After you press a preset the choice stays open, so you can press one after another while the music plays. If you see no preset, check that you pressed an effect and not an instrument, because each only offers its own kind.

Presets are folders in `~/Library/Application Support/Osso/Presets`. In Finder, press Shift-Cmd-G and paste that to rename or delete them, or to copy them to another Mac.

### Knobs on a MIDI controller

If your MIDI keyboard or controller has knobs or sliders, they can move the ones on the screen. Why? You can listen while you turn, without looking for the pointer, and record the move as automation. To try it on the demo:

1. Plug in the controller. The bottom right of the window says **1 MIDI input**.
2. Press **Bass** in the track list. On the **Bass** card, right-click **Reso** and choose **Learn MIDI Controller**.
3. Move a knob or slider on the controller. A green dot appears beside **Reso**, and a message says which controller it learned.
4. Press Space, then turn the controller slowly from one end to the other. Nothing happens until it reaches the value of the knob on the screen. Then it takes hold, and the knob follows. That way the sound never jumps.

Without a mouse, press **Tab** until you reach the knob, then **Cmd-K**, and move the controller. **Escape** cancels.

If you move the knob on the screen, or undo, the controller lets go. Turn it to where the knob is now to take hold again.

One controller moves one knob, and each knob has one controller. If a controller already moved another knob, it leaves that one for the new one. To move several knobs together, teach it a [macro](#macros).

To take a knob away from its controller, right-click it and choose **Forget MIDI Controller**. **Mix → Learned MIDI Controllers** lists everything learned in this song, with **Forget** beside each. What was learned is saved with the song. The sustain pedal can't be taught, because it already holds notes.

## Mixing

Mixer puts every channel and the master side by side. On narrow channels, drag up or down on the stacked Reverb and Delay values to adjust sends. Space and Damp work the same way on the master. Drag a fader to set its level or click a channel name to see its rack. Click an effect in Insert FX to append it, or use Add effect to browse presets.

Every track has mute, solo, and sends to a shared reverb and delay. The master adds stereo **Width**, **Pump**, which dips the music at each kick, and **Glue**, a compressor over the whole mix.

### Buses

A bus is a channel that several tracks go through together, so that one effect or fader works on all of them. In the Mixer, press **To Master** on a track to send it to Bus A, press again for Bus B, and once more for the master. Click **Bus A** to open its rack: it takes effects, presets, modulators and automation like a track. Its Level goes from 0 to 150, and 100 changes nothing. A track's own Reverb and Delay sends leave before the bus's effects. Mix → Bus A Level sets an exact number.

### Bell EQ and Phaser

Bell EQ sweeps from 30 Hz to about 17.6 kHz. Gain is flat at 50, with 15 dB of cut or boost at either end. Higher Q narrows the band. Stack cards for multiple bands.

**Phaser** sweeps two notches up and down through the sound. Press **Phaser** under **INSERT FX** in the rack. Rate sets the speed, Depth how far the notches travel, and Mix how deep they cut. It is easiest to hear on Strings.

### Limiter

Press **Limiter off** on the master to turn it on. It turns the song down just before a peak that would be too loud, and lets it back up after, so you can raise the master's Level without crackling. Nothing comes out above -1 dBFS, just under the loudest a file can hold. While it is on, you hear everything 5 ms later. Recordings and exports make up for that. A master Audio Unit comes after the limiter, and can go over it again.

### Audio Units

Mix → Master Audio Unit loads one compatible in-process stereo AUv2 effect at 48 kHz. Choose only trusted plug-ins. Type part of an effect’s name to narrow the menu. Select an effect and click **Add Favorite** to remember it on this Mac. **Favorites only** filters the menu, and **Remove Favorite** clears a favorite. These choices survive Cancel. Click **Configure** to edit the effect. Tab to a slider and use the arrow keys to adjust it. Hold Option for finer changes on continuous sliders. Press **0** to restore the plug-in’s default for that slider. VoiceOver reads the value and unit. Apply sends the changes to playback and export. Cancel discards them. This first version supports up to 48 writable parameters, with no latency compensation, instrument hosting or AUv3 support. The insert applies to playback and WAV export, in the window and from the command line. Press Cmd-S to save the effect, its settings and whether it is bypassed with the song. Choose the same effect again to go on from its current settings. Undo doesn't cover the insert. If a song's effect isn't installed on this Mac, Osso says so, plays the song without it, and keeps its settings in the song until you remove or replace it. The signed app may reject third-party units under macOS library validation.

## Playing a set in Live

Open the demo and press **Live** (Cmd-5). Press **2** for the opening groove, **3** to bring in the lead and bells, then **5** for a breakdown. Each numbered column plays the corresponding pattern on every instrument. A dash is a rest. A pad shows a preview of the notes you wrote on the Notes page.

**Play from the keyboard.** Press an arrow key to focus the first scene. Move down to a track and across to a pad, then press **Enter** to launch it. Press **Delete** or **Backspace** to stop just that track. Focus stays on the pad so **Enter** can launch it again. Move right past scene 8 to reach **Stop** for that track or **Stop all** in the header. VoiceOver reads the track, scene, pad contents and playback state. You can keep using the arrows and Enter during capture.

**Add audio.** Import a WAV or record a take on an Audio track. Open Live and look for its waveform. Each column loops the bars shown at the top, including any part of a recording that crosses into those bars. While stopped, click **1 bar / scene** to cycle through 1, 2, 4 and 8 bars. At 2 bars per scene, the third column plays bars 5–6. At 8, the grid covers the first 64 bars. This setting lasts until you change songs. Instrument patterns keep their own lengths.

**Play.** Click a pad to switch just that track. Click a heading or press **1–8** to launch a whole scene. Yellow means queued for the next bar. **Stop** silences one row and **Stop all** clears the grid while the clock keeps running. Space stops playback. Audio that [follows the tempo](#audio-that-follows-the-tempo) plays at the scene's tempo. Other audio keeps its original speed.

**Automate.** A pad plays its track's mixer and rack automation from the bars above it. The white line previews the first lane when there's room. Bus, master and tempo lanes follow the scene. Try launching scene 1, then clicking the audio pad in column 3. The audio and its knobs will loop section 3 while the rest stays on section 1. Press **Write** or **W** and turn a knob to record directly into those source bars. Press W again to finish. You can also draw the curve in Automate. To loop only instrument patterns, choose **Pattern** outside Live.

**Capture to song** restarts your selection and listens until you stop, or until the song has all 256 bars. Play scenes or pads, then press Space. A partial last bar counts as a whole bar. On stop, capture **replaces instrument clips, audio regions and automation from bar 1** through the end of the pass. That also changes what those bars play in Live. It keeps later bars and the original sound files. Edits such as Write are available before and after capture. If there isn't room for all the regions or points, the song stays unchanged.

To keep the start of the song as it is, press **From bar 1** beside the capture button while nothing is being captured. It changes to **After the song**, and the text next to it says which bar the take will start at. Your pads then stay as they were, because the take goes after everything they play. This is the way to build a song out of several takes. With long scenes there can be a gap before the take: at 8 bars per scene, the pads read the first 64 bars, so the take starts at bar 65 or later. Drag across the empty bar numbers and press **Delete bars** to close it, once you are done with those pads.

Choose **Song** and press Play to hear the result, or open Arrange and Automate to edit it. Cuts use the same trims and short fades as Arrange. Check long fades that cross a cut. **Undo** restores the entire pass in one step. Save to keep it.

## Sending a song to someone

A song's folder only opens in Osso. To send a song to someone, export it as a sound file:

1. Press **Home**, then **Export song**. Cmd-E does the same.
2. Choose a name and a place. For **File type**, choose **M4A** to send it to people, or **WAV** for full quality. Leave **Loudness** at **Keep mix level** or select a target from -36 to -6 LUFS, then press **Export**. The music stops while the file is made. That can take from seconds to a few minutes, depending on the song and the Mac, and **Cancel** gives up without leaving a file.
3. When the song is ready, press **Show in Finder**, or Enter. The file is selected there, so press Space to hear it. **Back to song**, or Escape, returns without leaving Osso.

Listen away from Osso as well, on other headphones or speakers. What is too loud or too quiet is easier to notice there.

Osso offers to show stems, separate tracks and MIDI files in the same way.

The file holds the timeline from bar 1 to the last bar with something in it, and two more seconds for echoes to fade. It has whatever you would hear with **Song**, so check that no track is muted or soloed by mistake. The metronome is left out. If Osso says that the timeline is empty, your patterns aren't laid out along it yet: drag along a track on the **Arrange** page. Exporting doesn't save the song.

**Which file type?** An M4A file is about a ninth the size of a WAV file, so it is quick to send, and phones and computers play it. It leaves out detail that is hard to hear. Choose WAV, which is 24-bit and leaves nothing out, to keep a copy, to upload the song to a music service, or to work on it in another program.

### Loudness

A song that is quieter or louder than others is awkward in a playlist, and services that stream music ask for a certain loudness: often -14, or -16. European broadcast uses -23. A number nearer 0 is louder, and it can be from -36 to -6. To fit under -1 dBTP, a little below the loudest a file can hold, the loudest moments may be turned down. Osso says so when it does that, and when a song can't get as loud as you asked. Listen to the file, because a lot of turning down takes the punch out of drums. In the app the target applies after the master Audio Unit. It only affects this export. Stems always keep their relative levels. [From source](CONTRIBUTING.md#running-from-source), `app.bounce.main` can aim for a loudness too.

### Stems

Stems are the parts of a song as separate files, for mixing somewhere else. Choose File → Export Stems and select a parent folder. Each track gets a numbered stereo WAV in a new Stems folder, with its effects, fader, pan and bus level. A bus with effects gets one file in place of its tracks, because its effects work on all of them at once. **Delay and Reverb** holds what the shared sends make. Laid on top of each other, the files add up to the song as it goes into the master. They share the full timeline and two-second tail, and ignore mute and solo. Master processing is left out. Cancelling leaves completed files in place.

### Tracks before their buses

If someone else is going to mix the song, they may want every track by itself, even those that share a bus with effects. Choose File → Export Tracks Before Buses. Every track gets its own file in a new Tracks folder, with its effects, fader and pan, but without the effects, level and pan of its bus. **Delay and Reverb** comes along as in the stems. When your buses change the sound, these files don't add up to your mix. Use Export Stems for files that do.

### MIDI files

A MIDI file holds the notes of a song but not its sound, so you can carry on with them in another music program and give them instruments there. Choose File → Export MIDI. The file has a track for each instrument, with its notes as they fall along the timeline, how hard each is played, and swing. The tempo, its changes and your markers go along too. Drums are laid out like General MIDI, on channel 10. Muted tracks are included. Audio tracks, effects, pans and automation have no place in such a file. Slides are left out as well, and Osso says how many there were.

To go the other way, see [Starting from a MIDI file](#starting-from-a-midi-file).

## Saving and recovery

A song is a folder, `NAME.osso`, with its sounds inside, so copying the folder to another Mac copies everything. Opening an older `NAME.json` and saving makes `NAME.osso` beside it, and leaves the old file alone. Older `NAME.marrow` and `NAME.daw` songs still open, and save where they are.

Closing the window or quitting with unsaved work asks whether to save it first.

Every edit to a song can be undone and redone. Songs from earlier versions still open.

**File → Save As** is for trying something without risking the song you have. It copies the song and its sounds under a new name, and you carry on in the copy. The first song stays as you last saved it, without the changes you made since. It never replaces a song that is already there.

Completed edits are snapshotted about every 30 seconds while dirty. Active takes and gestures wait until finished. Reopen the song after a crash to load the snapshot as unsaved work. Save to keep it or close without saving to discard it. Explicit Save still writes the main song. Saving upgrades older songs to format 18, which Osso 0.20.0 and earlier can't open, so keep a copy for older versions.
