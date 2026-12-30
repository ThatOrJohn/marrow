# Osso

A music workstation written in [Blood](https://github.com/anomalyco/blood), inspired by Reason's rack, Logic's mixing and arranging, FL Studio's patterns and Bitwig's modulation. It isn't connected with any of them. macOS on Apple Silicon.

[Download the app](https://github.com/ThatOrJohn/osso/releases/latest) for Apple Silicon Macs. macOS stops it the first time, so see [how to open it](#opening-it-the-first-time). To build it yourself, or to run Osso from source, install [Blood 0.0.26](https://github.com/anomalyco/blood/releases/tag/v0.0.26), then run `blood pkg fetch` once in this folder.

## The app

```sh
tools/make_app.sh    # makes build/Osso.app, and a zip of it to share; needs Xcode's command line tools
open build/Osso.app
```

It opens on a choice of a new song, a starter song, one of yours, the lessons, or the demo. **Home**, the house at the top left, brings that back. Songs are kept in the Osso folder inside Music unless you choose another place, and double-clicking one in Finder opens it.

Some buttons along the top are symbols: a house for **Home**, a triangle for **Play** (a square while it plays), a red circle for **Record**, a metronome for **Click**, and arrows curving left and right for **Undo** and **Redo**. These instructions use their names. To see a button's name in the app, press **?** to open Quick Help and point at the button.

**Upgrading from Marrow?** Osso uses your existing Marrow folders in Music and Application Support unless the corresponding Osso folder already exists. Existing songs and presets keep their names.

### Opening it the first time

The first time, macOS says **"Osso.app" Not Opened**, and that Apple could not verify it is free of malware. That is because this copy isn't notarized by Apple, which takes a paid membership. It doesn't mean that anything was found. If you got it from somewhere you trust, such as the [releases page](https://github.com/ThatOrJohn/osso/releases/latest):

1. Press **Done**, not **Move to Trash**.
2. Open **System Settings**, then **Privacy & Security**, and scroll down to **Security**.
3. Beside the message about Osso, press **Open Anyway**. If it isn't there, try to open Osso again, press **Done**, and look again: it goes away after about an hour.
4. Press **Open Anyway** once more, and enter your password or use Touch ID.

After that it opens normally. Each new version you download asks once more.

## From source

New to music software? Start with the tutorial, which takes you from an empty window to a short song:

```sh
blood run --release app.learn.main
```

In the app, press **Learn** instead, then choose **Make your first song**.

Otherwise:

```sh
blood run --release app.main                  # opens song.osso, or the demo if there isn't one
blood run --release app.main -- my.osso     # opens or creates my.osso
blood run --release app.bounce.main -- my.osso out.wav    # renders a WAV without a window
blood run --release app.bounce.main -- my.osso out.mid    # writes the notes as a MIDI file
blood run --release app.probe.main            # silent check for MIDI input, recording, automation and audio dropouts (it never opens the microphone); add "-- full" for 32 busy tracks, "-- full 16" for sixteen, or "-- clips" for slowed audio clips too
blood run --release app.mic.main              # opens the microphone for ten seconds and reports how late you hear yourself
```

## Quick Help

Click **Help ?** to expand Quick Help below the rack. Click **Hide help** to restore the usual editor hints. **?** toggles the panel from the keyboard. Point at controls in the top bar, track list, editors, Live grid, mixer and rack to see what they do. Try hovering over a knob to learn what to listen for. Use **Tab** and **Shift-Tab** to read about the next or previous focusable control without activating it. Point at another control to see its hint, then move into empty space to return to the keyboard hint.

If you can't hear anything, open **Help ? → No sound?**. Select a track to check its playback. The panel stays open as you change tracks or fix a problem. **Clear solo** turns off all active solos in one undoable step. **Unmute** affects only the selected track. For a level at zero, open **Show Mixer** and raise the indicated fader slowly.

Choose **Check input** to check the Mac’s default input and microphone permission without starting the microphone. After changing devices or permissions, choose **Recheck**. Use **Playback** to return to track checks or **Done** to return to Quick Help.

Click empty space to clear focus and select a track with **Cmd-Up** or **Cmd-Down** to check for common playback problems, including mute, solo, missing clips, empty patterns and a level at zero. Help leaves the song and playback alone. Notices take priority over hints.

When a lesson covers what you are pointing at, Quick Help shows **Show me how**. Keep the pointer there, or reach the control with **Tab**, and press **Cmd-L** to open the lesson. It has its own practice song, and Osso asks about unsaved changes first. To come back, press **Home**, then **Open song**.

**Keyboard adjustments**

Tab or Shift-Tab to a rack knob, mixer fader or send. Up and Right raise it by five percentage points. Down and Left lower it. Hold Option for one point at a time. On the selected track, Enter selects the automation lane without changing the value. With Assign active, the arrows adjust modulation depth. **Cmd-K** teaches the knob to [a MIDI controller](#knobs-on-a-midi-controller). Each press can be undone with Cmd-Z. While you record a knob with **W**, presses less than half a second apart make one move and undo together. **Escape** leaves the knob, so that the arrows go back to your notes.

**Notes from the keyboard**

On the **Notes** page, press an arrow key with no notes selected to show a cursor, a white outline in the grid. The arrows move it by one grid line, or one row. **Enter** writes a note there, or erases the one it is on. **Option-Left** and **Option-Right** change the note's length, and **Option-Up** and **Option-Down** its velocity. To move a note, press **Shift-Enter** to select it and use the arrows, then **Escape** to go back to the cursor. A second **Escape** hides it. The same keys write drum hits, which have no length to change.

**Arrange from the keyboard**

On the **Arrange** page, press an arrow key to show a cursor, a white outline around one bar of the selected track. **Left** and **Right** move it by a bar, and **Up** and **Down** to another track. Press **1–8** to choose the track's pattern, then **Enter** to place it in that bar. **Enter** on the same pattern clears it, and **Delete** clears whichever pattern is there. **Cmd-Z** undoes one press at a time. **Escape** hides the cursor. VoiceOver reads the track, bar and contents, then only what changed.

Try it: build a drum part by pressing **Enter**, then **Right**, four times. On an audio track the cursor only reads out where there is audio. To move or trim a clip, go to the Audio page.

**Audio clips from the keyboard**

Select an audio track and press **Cmd-2** for the Audio page. **Down** selects the first clip on show, then the next one, and **Up** goes back. **Left** and **Right** move the selected clip by one grid line. **Option-Left** and **Option-Right** move its end, and **Shift-Left** and **Shift-Right** its start, to the next grid line. Trimming hides part of the recording and never deletes it, so you can bring it back the same way. **Delete** takes the clip away, and **Escape** deselects it. Press **Grid** for smaller or bigger steps. **Cmd-Z** undoes one press at a time. VoiceOver reads the clip's name and where it starts and ends, then only what changed.

Try it: import any WAV file with **I**. Press **Shift-Right** once, then play from the start of the clip. The recording begins one grid line later, and the rest of it is still in time.

**Automate from the keyboard**

On the **Automate** page, press an arrow key with no points selected to show a cursor, a white square on the curve. **Left** and **Right** follow the curve by one grid line. **Up** and **Down** set a height for a new point, one percent or one BPM at a time, or ten with **Shift**. **Enter** puts a point there. On a point, **Enter** moves it to the height you set, or erases it if you set none. **Delete** erases it too. **Option-Left** and **Option-Right** jump from point to point, which also finds recorded points between grid lines. To move a point along the song, press **Shift-Enter** to select it and use the arrows, then **Escape** to go back to the cursor. A second **Escape** hides it. VoiceOver reads the bar, beat and value, then only what changed.

Try it: fade out the end of the demo. Press **Master** at the bottom of the track list, then **Automate**. The top left of the page says **Master, Level**. If the arrows turn a knob, press **Escape** first. Press **Right** until you reach bar 13, then **Enter**. Go on to bar 17, hold **Down** until the value is 0, and press **Enter**. Play from bar 13 in **Song** to hear the music fade.

### VoiceOver in the rack and mixer

Use Tab or VoiceOver navigation to find a control. Osso exposes knobs, faders and sends as buttons. Press **VO-Space** to focus one and hear its current setting and adjustment keys. Use the arrow keys to change it, holding Option for finer steps. If Quick Nav is using the arrows, turn it off first. **Cmd-Z** undoes the last step.

The description includes the channel, the control and its value. Pan gives a direction or center. With Assign active, you hear modulation depth, including whether it is positive or negative. After each key press, you hear only what changed, such as the new value. Move away and back to hear the full description again. While a song plays, a knob with automation says that it is following its lane. In the note grid, that is the pitch or drum, or the beat, and whether there is a note. Beats are in decimals, so 2.5 is halfway between beats 2 and 3. Mute, solo, output routing and the master limiter report their current settings. Press **VO-Space** on one of these buttons to change it.

## Starter songs and sounds

**Home → Starter songs** has four short songs to begin from: **Night Drive**, **Rainy Window**, **First Light** and **Warehouse**. Choose one and name your copy. It is a song like any other, so change the notes, the sounds, the tempo or the order. Choosing it again gives you a fresh copy.

Osso also comes with 24 sounds, four for each instrument from Drums to Pluck. To try them:

1. Press **Add track**. To change the sound of a track that you have, press the instrument's name on its card instead.
2. Press an instrument, such as **Strings**. This adds the track, and the row below shows its sounds.
3. Press a sound. You hear a note of it, or the change in the music if the song is playing.
4. Press another to compare, or another instrument to swap it. The track keeps its notes. **Undo** goes back one choice at a time.
5. Press **Close** to keep the last one.

What you have now is lit. **Plain** is the instrument with its starting settings and no effects. If you have saved presets, **Saved presets** shows them.

**Space Lead** comes with a macro, a knob that turns several others. Press **Macros** on the line above the rack, then drag **Macro 1** up from 0 while the lead plays. It moves further away, with more echoes in a bigger room.

## Learn

**Learn** on the Home screen lists the lessons. Start anywhere. Press **1** through **9** to open a lesson from the keyboard, or **0** for the tenth. Later ones open with their button.

- **Make your first song** takes 20 steps, with no instrument needed.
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

Each lesson has its own practice song in `Music/Osso`, so switching lessons never changes your other songs. Press **Save** before you leave: a lesson resumes at the last step backed by saved work. A finished lesson starts again from the first step, with your song as you left it.

To begin a lesson again with a new practice song, press **Start over** below **Resume** or **Review**. Osso asks first, then moves the old song to the Trash. To keep it, take it out of the Trash and give it another name.

### Compare two sounds

Click **A** or **B** in the lesson strip to start a listening example. Switch back and forth without restarting the loop. The highlighted button shows what you hear. Both settings are examples. **My mix** restores your own setting while playback continues. Stopping, editing or leaving the step also restores it.

- In **Record audio** after a take, or in **Mixing** on Strings, compare dry sound with reverb.
- In **Beats & Rhythm**, compare light and heavy master compression. From the Swing step onward, compare straight and swung sixteenths.
- In **EQ, Compression & Buses**, compare flat strings with an EQ cut, then light and heavy compression on the drums.
- In **Sound Design**, compare bright and dark filter settings on Strings.

Automatic step changes pause during the comparison. The buttons stay hidden during recording and when an automation lane controls the setting.

### Make your first song

It explains each step in a strip across the window, and outlines what to press in yellow. It notices when you have done a step and moves on, and says so if you stray. You write a beat, a bass line and a tune, lay them along the timeline, add an echo, mix a little, and save. No keyboard or music knowledge is needed, but headphones help.

From source, the song is saved as `first-song.osso` in the folder you ran it from. If you stop early, press **Save** first. Then run the same command to carry on where you left off, or add another name, such as `-- second.osso`, to start again. To send the song to people, see [Sending a song to someone](#sending-a-song-to-someone).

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

A song's folder only opens in Osso. A WAV file plays anywhere, so make one of those to send:

1. Press **Home**, then **Export WAV**. Cmd-E does the same.
2. Choose a name and a place. Leave **Loudness** at **Keep mix level** or select a target from -36 to -6 LUFS, then press **Export**. The music stops while the file is made. That can take from seconds to a few minutes, depending on the song and the Mac, and **Cancel** gives up without leaving a file.
3. Find the file in Finder and press Space to hear it.

The file holds the timeline from bar 1 to the last bar with something in it, and two more seconds for echoes to fade. It has whatever you would hear with **Song**, so check that no track is muted or soloed by mistake. The metronome is left out. If Osso says that the timeline is empty, your patterns aren't laid out along it yet: drag along a track on the **Arrange** page. Exporting doesn't save the song.

From source, `app.bounce.main` makes the same file without a window. It can also bring the file to a loudness, measured in LUFS:

```sh
blood run --release app.bounce.main -- --lufs -14 my.osso out.wav
```

Why? A song that is quieter or louder than others is awkward in a playlist, and services that stream music ask for a certain loudness: often -14, or -16. European broadcast uses -23. A number nearer 0 is louder, and it can be from -36 to -6. To fit under -1 dBTP, a little below the loudest a file can hold, the loudest moments may be turned down. Osso says so when it does that, and when a song can't get as loud as you asked. Listen to the file, because a lot of turning down takes the punch out of drums. In the app the target applies after the master Audio Unit. It only affects this export. Stems always keep their relative levels.

## Working on a song

**Tracks.** Right-click a row or use the Track menu. Cmd-R renames, Cmd-D duplicates, and Cmd-[ or Cmd-] moves a row. Cmd-Up and Cmd-Down select tracks. A duplicate has independent notes, automation, regions and effects. Audio files are shared. Expand the window for more space in Arrange, Notes and Mixer. Screen readers receive selection and status announcements.

**Sections.** A section is a run of bars on every track at once, such as a verse. Turn one loop into a whole song by repeating it, then changing each copy. Drag across the bar numbers to choose one. It is shaded through every track as you drag, and its bars are named below the timeline, so check both before you let go. It loops when you press Play, and these buttons take the place of the pattern buttons:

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

**Arrange.** The Arrange menu can also set the loop from the cue, with **Set Loop Start at Cue** and **Loop Through Cue**. Clear Loop returns to normal playback. To mark a section, click a bar and choose **Name Marker at Cue**. Yellow ticks identify markers. Jump between them from Arrange, or click a marked bar to see its name. Cmd-= and Cmd-minus zoom around the cue. Use Previous Page and Next Page to move through the song, or Cmd-0 to fit it. Markers are saved. When zoomed in, scroll sideways to see other bars. Loop and zoom are temporary and don't shorten exports.

**Mix.** A bus is a channel that several tracks go through together, so that one effect or fader works on all of them. In the Mixer, press **To Master** on a track to send it to Bus A, press again for Bus B, and once more for the master. Click **Bus A** to open its rack: it takes effects, presets, modulators and automation like a track. Its Level goes from 0 to 150, and 100 changes nothing. A track's own Reverb and Delay sends leave before the bus's effects. Mix → Bus A Level sets an exact number.

Bell EQ sweeps from 30 Hz to about 17.6 kHz. Gain is flat at 50, with 15 dB of cut or boost at either end. Higher Q narrows the band. Stack cards for multiple bands.

**Phaser** sweeps two notches up and down through the sound. Press **Phaser** under **INSERT FX** in the rack. Rate sets the speed, Depth how far the notches travel, and Mix how deep they cut. It is easiest to hear on Strings.

**Limiter.** Press **Limiter off** on the master to turn it on. It turns the song down just before a peak that would be too loud, and lets it back up after, so you can raise the master's Level without crackling. Nothing comes out above -1 dBFS, just under the loudest a file can hold. While it is on, you hear everything 5 ms later. Recordings and exports make up for that. A master Audio Unit comes after the limiter, and can go over it again.

**Stems.** Stems are the parts of a song as separate files, for mixing somewhere else. Choose File → Export Stems and select a parent folder. Each track gets a numbered stereo WAV in a new Stems folder, with its effects, fader, pan and bus level. A bus with effects gets one file in place of its tracks, because its effects work on all of them at once. **Delay and Reverb** holds what the shared sends make. Laid on top of each other, the files add up to the song as it goes into the master. They share the full timeline and two-second tail, and ignore mute and solo. Master processing is left out. Cancelling leaves completed files in place.

**Tracks before their buses.** If someone else is going to mix the song, they may want every track by itself, even those that share a bus with effects. Choose File → Export Tracks Before Buses. Every track gets its own file in a new Tracks folder, with its effects, fader and pan, but without the effects, level and pan of its bus. **Delay and Reverb** comes along as in the stems. When your buses change the sound, these files don't add up to your mix. Use Export Stems for files that do.

**MIDI files.** A MIDI file holds the notes of a song but not its sound, so you can carry on with them in another music program and give them instruments there. Choose File → Export MIDI. The file has a track for each instrument, with its notes as they fall along the timeline, how hard each is played, and swing. The tempo, its changes and your markers go along too. Drums are laid out like General MIDI, on channel 10. Muted tracks are included. Audio tracks, effects, pans and automation have no place in such a file. Slides are left out as well, and Osso says how many there were. Import isn't there yet.

**Many tracks.** Osso shows 16 tracks at a time. With more than that, scroll over the track list, the timeline, the Live pads or the Mixer to see the others. The top of the track list says which are on show, such as 5–20/24. Cmd-Up and Cmd-Down go through all of them. Every track you add gives your Mac more to do, and **Engine** at the bottom right says how much. Sound breaks up near 100%.

**Audio Units.** Mix → Master Audio Unit loads one compatible in-process stereo AUv2 effect at 48 kHz. Choose only trusted plug-ins. Type part of an effect’s name to narrow the menu. Select an effect and click **Add Favorite** to remember it on this Mac. **Favorites only** filters the menu, and **Remove Favorite** clears a favorite. These choices survive Cancel. Click **Configure** to edit the effect. Tab to a slider and use the arrow keys to adjust it. Hold Option for finer changes on continuous sliders. Press **0** to restore the plug-in’s default for that slider. VoiceOver reads the value and unit. Apply sends the changes to playback and export. Cancel discards them. This first version supports up to 48 writable parameters, with no latency compensation, instrument hosting or AUv3 support. The insert applies to playback and WAV export, in the window and from the command line. Press Cmd-S to save the effect, its settings and whether it is bypassed with the song. Choose the same effect again to go on from its current settings. Undo doesn't cover the insert. If a song's effect isn't installed on this Mac, Osso says so, plays the song without it, and keeps its settings in the song until you remove or replace it. The signed app may reject third-party units under macOS library validation.

**Recovery.** Completed edits are snapshotted about every 30 seconds while dirty. Active takes and gestures wait until finished. Reopen the song after a crash to load the snapshot as unsaved work. Save to keep it or close without saving to discard it. Explicit Save still writes the main song. Saving upgrades older songs to format 17, which Osso 0.19.0 and earlier can't open, so keep a copy for older versions.

## What works

- Up to 32 tracks. Each holds one instrument (drums, bass, strings, lead, bells, pluck or sampler), or audio clips, and up to twelve effects (filter, drive, chorus, echo, reverb, squeeze, crush, duck, Bell EQ or phaser). The master and both buses take twelve effects too.
- Effects in a chain, or split into as many as four branches that play side by side, each with its own level.
- Groups of effects that move, leave and are saved as one.
- Macros: each group has four knobs that can each turn several of its knobs at once, either way.
- Presets of an effect, a group, or a track's instrument with all its effects, which any song can use.
- Eight patterns per track, each 1, 2, 4 or 8 bars long. A note can have any pitch, start, length and velocity, and its own place between left and right.
- Slides: a note can glide to another pitch while it sounds, and a chord to another chord.
- A piano roll to draw, select, move, stretch, copy and quantize notes, with a velocity lane. It shades the song's scale but doesn't hold you to it.
- Recording from a MIDI keyboard into the current pattern, with a bar of count-in. It loops and adds to what is there, keeps your timing and dynamics unless you ask it to quantize, and undoes in one step.
- A 256-bar timeline of patterns, over eight minutes at 120 BPM, which zooms out as the song grows. What is playing lights up. A long pattern plays through the bars you lay it over, then repeats. **Song** plays it; **Pattern** loops each track's current pattern instead.
- Four modulators (LFOs, random, kick follower). Press **Assign**, then drag any knob to set how far it moves.
- Three more modulators inside every instrument and effect, which move only its own knobs and go where it goes. They can also follow the notes: falling from each one, or picking somewhere new for each.
- Automation for any knob, with a lane along the song. Record it by moving the knob while the song plays, or draw it. Select several points to move, copy or erase them together. Bounces include it.
- Tempo changes along the song: jumps, or gradual speeding up and slowing down. Notes, clips, echoes, modulators and the metronome all follow.
- Audio tracks: import WAV files, or record from a microphone or interface over the song, with a bar of count-in. Clips move, trim, split, copy and fade, and each has its own gain. A clip can also follow the song's tempo at its own pitch. None of that changes the recording itself.
- A sampler that plays any WAV file across the keyboard. Middle C is its original pitch. Its card shows the waveform, with where Start and End are.
- **Slice**, on the sampler's card, cuts a drum loop of up to a minute at its hits. Each slice gets a key, from C2 up, and a pattern plays them in order at the song's tempo. Move, copy or erase its notes to make a new beat. **Fewer** and **More** change how many slices there are, and **Loop fills** how many bars the loop takes. Under the notes is the whole loop with its slices numbered. Click one to hear it. Drag a line to move it, Shift-click to add one, and Control-click a line to remove it. Notes you have moved around keep playing the same sounds. From the keyboard, Tab to the waveform: Left and Right go from slice to slice, Option-Left and Option-Right move the line by 10 ms, or 1 ms with Shift, Enter cuts the slice in half, and Delete joins it to the one before. The button beside it switches to velocity and pan.
- Any MIDI keyboard plays the selected track, with velocity and sustain pedal, at any pitch. Plug one in whenever you like. On drums, every octave plays the kit, laid out like General MIDI.
- **Learn**: the knobs and sliders of a MIDI controller can move any knob in the song, and what they do can be recorded as automation.
- A metronome (**Click**), which exports leave out.
- Arrange shows the notes inside each pattern when the rows are tall enough. Choose a pattern below the timeline, then drag across bars to place it.
- Mixer puts every channel and the master side by side. On narrow channels, drag up or down on the stacked Reverb and Delay values to adjust sends. Space and Damp work the same way on the master. Drag a fader to set its level or click a channel name to see its rack. Click an effect in Insert FX to append it, or use Add effect to browse presets.
- Two buses that tracks can share effects and a fader on, a limiter on the master, and stems that add up to the mix.
- Mute, solo, shared reverb and delay, kick-driven pumping, glue compression, stereo width.
- Undo and redo for every edit, and songs from earlier versions still open.
- Closing the window or quitting with unsaved work asks whether to save it first.
- Export a song as a 24-bit WAV file, or its notes as a MIDI file.
- A song is a folder, `NAME.osso`, with its sounds inside, so copying the folder to another Mac copies everything. Opening an older `NAME.json` and saving makes `NAME.osso` beside it, and leaves the old file alone. Older `NAME.marrow` and `NAME.daw` songs still open, and save where they are.

| Key | Does |
|---|---|
| Cmd-1, Cmd-2, Cmd-3, Cmd-4, Cmd-5 | Switch to Arrange, Notes (Audio for recordings), Automate, Mixer or Live |
| Cmd-N | Start a new song |
| Cmd-T | Choose an instrument or preset for a new track |
| Cmd-Delete | Delete the selected track. Cmd-Z restores it |
| Cmd-O | Open a song |
| Cmd-E | Export the song as a WAV file |
| Space | Play or stop |
| R | Record into the selected track, or stop |
| I | Import a WAV file into the selected audio or sampler track |
| Arrows, Enter, Delete in Arrange | Move the bar cursor, place or clear the pattern there, or clear the bar |
| Arrows, Enter in Live | Move between scenes, pads and stops, then activate the focused control |
| 1-8 | Launch a scene in Live, or choose the selected track's pattern elsewhere |
| A S D F G H J K L ; | Play the selected track |
| W | Record knobs as you move them, or stop doing so |
| C | Turn the metronome on or off |
| Cmd-K | Teach the knob you reached with Tab to a MIDI controller. Anywhere else, list what controllers have learned |
| Cmd-Z, Shift-Cmd-Z, Cmd-S | Undo, redo, save |
| Shift-Cmd-S | Save as a new song, and carry on in it |

**File → Save As** is for trying something without risking the song you have. It copies the song and its sounds under a new name, and you carry on in the copy. The first song stays as you last saved it, without the changes you made since. It never replaces a song that is already there.

To delete a whole track, click its name and then **Delete** beside **Add track**. In the Mixer, select a channel and click **Delete track** on its instrument card. Master stays in every song. Delete without Cmd still edits the selection in the editor.

In the piano roll:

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

A slide makes no sound of its own. It bends a note that is still playing to its pitch, starting where the slide starts and arriving where it ends. To hear one, choose any instrument but drums:

1. Draw a long note, such as a whole bar.
2. Draw a shorter one on another row, somewhere under or over the first. It is selected once drawn, so press **B**. It turns into a wedge.
3. Press **Pattern**, then Space. The long note glides to the wedge's row and stays there until it ends.

If nothing bends, the first note was already over when the slide began: make it longer. With several notes playing, a slide takes the nearest one. To move a whole chord, draw one slide for each of its notes, all starting together. Keys you are holding on a keyboard don't slide, and neither do drums.

The line above the rack is the way the selected track's sound goes. `>` leads on to the next effect, and `+` is between branches that play side by side. Press a name there to bring its card on show, or **Add effect** to put one at the end.

| On an effect's card, press | To |
|---|---|
| Its name | Put another effect there, or remove it |
| **Split** | Play it beside the sound without it. The effect becomes branch A, and branch B is **Dry**: nothing in it yet |
| **Join** | Add it to the end of the last branch of the split before it |
| **Mod** | See the modulators inside it, or go back to the song's. It is green when they move something |
| Its letter | Move it to the next branch, and after D back to the main chain |
| **<** | Swap it with the one before it |

Why split? An effect in a chain changes everything that goes through it. In a branch, the original can carry on underneath. To hear it on the demo:

1. Press **Bass** in the track list, then **Add effect**, then **Crush**. Turn its **Mix** all the way up, and press Space. The bass turns harsh, and loses some of its weight.
2. Press **Split** on the Crush card. The clean bass is back, with the harsh one beside it.
3. Turn the two **Level** knobs to balance them. At 50 a branch is as loud as what came in. A split starts both at 35, which is half each, so that the whole stays about as loud.
4. Press **Dry** and choose **Chorus**. Now both branches change the sound, without either hearing the other.

If you hear no difference, make sure that the song is somewhere the bass plays, such as bars 3 to 8.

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

**Duck** turns a track down while something else sounds, which makes room for it. It can follow every kick in the song, or any one track. To hear it, on the demo:

1. Press **Strings** in the track list. Its rack has a **Duck** card.
2. Drag **Key** up a little, until it reads **Drums**. Duck now listens to the whole drum track, not only its kicks.
3. Drag **Amount** to 100, and **Sense** to 80 or so. Higher Sense reacts to quieter sound.
4. Click bar 5 on the ruler and press Space. The strings dip at each drum hit and swell back. If they don't, check that Drums isn't muted: a track you can't hear doesn't duck anything.
5. Drag Key down to **Kicks** to hear how it was.

A preset doesn't remember which track Key was on, because another song has other tracks.

A modulator moves a knob for you, over and over. The song's four can move any knob. The three behind **Mod** belong to one device, and are the only ones that can follow its track's notes:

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

The bars under the roll show how hard each note plays. Press **Velocity** beside them to see **Pan** instead, which is where each note sits between your left and right ear. Up is right, down is left, and the line is the middle. On drums, the middle is each drum's usual place in the kit. A slide's own velocity and pan do nothing.

On an audio track, the Notes page becomes the Audio page. Recording and importing both start at the green mark on the ruler.

| Do this | To |
|---|---|
| Drag a clip, or press Left or Right | Move it |
| Up, Down | Select the clip before or after |
| Drag its left or right end | Trim it |
| Shift-Left, Shift-Right | Trim its start by a grid line |
| Option-Left, Option-Right | Trim its end by a grid line |
| Drag a square at its top | Fade it in or out |
| Shift-click | Split it |
| Option-drag | Copy it |
| Control-click, or Delete | Erase it |
| Drag **Gain**, or Tab to it and use the arrow keys | Make the selected clip louder or quieter |
| Press **Follow tempo** | Have the selected clip speed up and slow down with the song, or stop |

### Audio that follows the tempo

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

**How far can it go?** Between about three quarters and one and a half times the original speed, drums and single voices should sound good. Chords and full mixes sound rough sooner. In a recording longer than a minute, slowed drum hits can sound doubled, because Osso looks for hits only in shorter ones. Up to eight clips that follow can sound at once on a track. The first time you change the tempo, the window can pause for a moment while Osso finds the hits.

**The input.** The Audio page names the microphone that macOS has chosen, so you can see that it's the right one before you record. To use another, choose it in **System Settings**, **Sound**. Osso warns you if the microphone or the output is on Bluetooth. A Bluetooth microphone often sounds poor, and Bluetooth headphones play late, which makes it hard to stay on the beat. Wired headphones and a built-in or USB microphone avoid both.

The meter moves while you record or while **Hear input** is on. The rest of the time the microphone is off. To set your level, put on headphones, turn on **Hear input** and play or sing as loudly as you will in the take. If the meter turns red, turn down the gain on the microphone or in **System Settings**. A recording that was too loud stays distorted, whatever you do afterwards.

**Hear input** plays the microphone through your headphones while an audio track is selected, whether you are recording or not. At the right is how late you hear yourself, in milliseconds: about 10 feels immediate, 20 starts to feel off, and Bluetooth headphones add far too much to sing with. It is dry, without the track's effects, and doesn't change what is recorded. If your microphone or interface has direct monitoring of its own, use one or the other, or you hear yourself twice. Wear headphones, or the microphone picks up the beat. The app won't play the input through the Mac's own speakers, a screen or AirPlay, because it would howl, but it can't tell when other outputs are speakers. The first time, macOS asks to let Osso use the microphone. If you run Osso from source, it asks for the app you started it from, such as Terminal.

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

To set the tempo, drag the **BPM** number at the top up or down, or press **-** and **+** beside it for one beat per minute at a time. The tempo has a lane too: press the number to see it, between 40 and 240. BPM turns green once the lane has points, and the number then shows the tempo where the song is.

- To speed up or slow down gradually, click a point where the change starts and another where it ends.
- To change at once, click a point at bar 1 first, to hold the tempo the song has now. Then shift-drag a level line over the bars that should differ. The tempo jumps at both ends of it.

Press a track's name to go back to its knobs. Audio clips speed up and slow down with the tempo if they [follow it](#audio-that-follows-the-tempo). Others keep their original speed, and drift from the beat when the tempo changes. Live scenes follow the tempo lane. Ordinary Pattern playback keeps the tempo you set by dragging the number.

A copy takes the place of whatever was in the stretch it lands on. Lanes play in **Song** and on launched Live pads. Moving a knob without recording it overrides its lane until you let go.

## Docs

- [Roadmap](docs/ROADMAP.md): what's next, and what's undecided
- [Architecture](docs/ARCHITECTURE.md): how it fits together, the rules that keep audio safe, and how to add a device

## Checks

```sh
blood check
blood test engine --release   # optimized, because these render a lot of audio
blood test device app --release
blood run app.shot.main -- DIR   # saves pictures of the window; add "app", "lesson", "help", "section", "starters", "big", "wide", "notice" or "midi" for a subset
blood run app.coverage.main   # lists each feature with its help and lesson, gaps first
```

On a new clone, run `blood pkg fetch` first. GitHub checks the release scripts on Linux first. Documentation-only changes skip the macOS job. Local builds with uncommitted edits go under `build/preview/` and cannot pass release verification.

## Publishing a release

1. In `tools/Info.plist`, increase `CFBundleShortVersionString` (for example, `0.5.0`) and increment `CFBundleVersion` (the build number).
2. Optionally add `docs/releases/0.5.0.md` with highlights for musicians. Use the new version as the filename. GitHub adds the merged pull requests since the last release automatically.
3. Read the Quick Help and lessons for each feature that changed. `blood run app.coverage.main` shows where they are.
4. Open a pull request. The **Checks** run builds a downloadable **osso-zip** artifact for review. Merge when ready to publish.

After checks pass on the push to `main`, the **release** job verifies the ZIP against the merged commit, tags it (for example, `v0.5.0`), and publishes it as the latest GitHub release with opening instructions and a SHA-256 checksum. The app is signed locally on the runner and isn't notarized. A direct push to `main` with a version bump also publishes. Changing only the build number does nothing.

If a run fails, inspect the **Checks** log and any existing tag or draft before retrying the original run. The job skips versions already covered by the latest release and refuses to reuse an existing tag.

### When macOS runners are backed up

On a clean Apple Silicon Mac checkout of the exact version-bump commit on GitHub main, run `python3 tools/local_release.py` to run the checks and verify the ZIP locally. Use `python3 tools/local_release.py --publish` to run that same process and publish with the signed-in GitHub CLI. This also runs the silent full audio probe. Both paths require the version and build to have increased from the first parent. The local command rechecks the remote head after building and uses the same tag and ZIP checks as Actions. If Actions publishes first, the local command skips the existing release. No persistent self-hosted runner is required.

## License

Osso is free software: you can use, change and share it under the [GNU General Public License](LICENSE), version 3 or, if you prefer, any later version. It comes with no warranty.

Copyright (C) 2026 John Walley

The license covers the program. Songs and recordings you make with it are yours.
