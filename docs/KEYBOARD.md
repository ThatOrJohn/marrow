# Keyboard and VoiceOver

Most of Osso can be played and edited without a mouse. The [guide](GUIDE.md) explains what each feature is for.

## Shortcuts

| Key | Does |
|---|---|
| Cmd-1, Cmd-2, Cmd-3, Cmd-4, Cmd-5 | Switch to Arrange, Notes (Audio for recordings), Automate, Mixer or Live |
| Cmd-N | Start a new song |
| Cmd-T | Choose an instrument or preset for a new track |
| Cmd-Delete | Delete the selected track. Cmd-Z restores it |
| Cmd-O | Open a song |
| Cmd-E | Export the song as a WAV or M4A file |
| Space | Play or stop |
| R | Record into the selected track, or stop |
| I | Import a WAV or M4A file into the selected audio or sampler track |
| Arrows, Enter, Delete in Arrange | Move the bar cursor, place or clear the pattern there, or clear the bar |
| Arrows, Enter in Live | Move between scenes, pads and stops, then activate the focused control |
| 1-8 | Launch a scene in Live, or choose the selected track's pattern elsewhere |
| A S D F G H J K L ; | Play the selected track |
| W | Record knobs as you move them, or stop doing so |
| C | Turn the metronome on or off |
| Cmd-K | Teach the knob you reached with Tab to a MIDI controller. Anywhere else, list what controllers have learned |
| Cmd-Z, Shift-Cmd-Z, Cmd-S | Undo, redo, save |
| Shift-Cmd-S | Save as a new song, and carry on in it |

Selecting, copying and moving have more keys on the [Notes](GUIDE.md#notes), [Audio](GUIDE.md#audio-tracks) and [Automate](GUIDE.md#automation) pages.

## Knobs, faders and sends

Tab or Shift-Tab to a rack knob, mixer fader or send. Up and Right raise it by five percentage points. Down and Left lower it. Hold Option for one point at a time. On the selected track, Enter selects the automation lane without changing the value. With Assign active, the arrows adjust modulation depth. **Cmd-K** teaches the knob to [a MIDI controller](GUIDE.md#knobs-on-a-midi-controller). Each press can be undone with Cmd-Z. While you record a knob with **W**, presses less than half a second apart make one move and undo together. **Escape** leaves the knob, so that the arrows go back to your notes.

## Notes

On the **Notes** page, press an arrow key with no notes selected to show a cursor, a white outline in the grid. The arrows move it by one grid line, or one row. **Enter** writes a note there, or erases the one it is on. **Option-Left** and **Option-Right** change the note's length, and **Option-Up** and **Option-Down** its velocity. To move a note, press **Shift-Enter** to select it and use the arrows, then **Escape** to go back to the cursor. A second **Escape** hides it. The same keys write drum hits, which have no length to change.

## Arrange

On the **Arrange** page, press an arrow key to show a cursor, a white outline around one bar of the selected track. **Left** and **Right** move it by a bar, and **Up** and **Down** to another track. Press **1–8** to choose the track's pattern, then **Enter** to place it in that bar. **Enter** on the same pattern clears it, and **Delete** clears whichever pattern is there. **Cmd-Z** undoes one press at a time. **Escape** hides the cursor. VoiceOver reads the track, bar and contents, then only what changed.

**To choose a section**, move the cursor to its first bar and choose **Set Loop Start at Cue** in the Arrange menu. Then move to its last bar and choose **Loop Through Cue**. **Control-F2** takes you to the menu bar, or **Fn-Control-F2** on some keyboards. The section loops when you press Space, and an audio track [records a take](GUIDE.md#combining-takes) each time round. **Escape** clears it.

Try it: build a drum part by pressing **Enter**, then **Right**, four times. On an audio track the cursor only reads out where there is audio. To move or trim a clip, go to the Audio page.

## Audio clips

Select an audio track and press **Cmd-2** for the Audio page. **Down** selects the first clip on show, then the next one, and **Up** goes back. **Left** and **Right** move the selected clip by one grid line. **Option-Left** and **Option-Right** move its end, and **Shift-Left** and **Shift-Right** its start, to the next grid line. Trimming hides part of the recording and never deletes it, so you can bring it back the same way. **Delete** takes the clip away, and **Escape** deselects it. **Cmd-C** copies it and **Cmd-V** pastes the copy after it, a whole number of beats on. Press **Grid** for smaller or bigger steps. **Cmd-Z** undoes one press at a time. VoiceOver reads the clip's name and where it starts and ends, then only what changed.

Try it: import any WAV or M4A file with **I**. Press **Shift-Right** once, then play from the start of the clip. The recording begins one grid line later, and the rest of it is still in time.

**To split a clip**, select it and press **Enter**. A line appears where the song is, or in the middle of the clip. **Left** and **Right** move it by a grid line, **Enter** cuts there, and **Escape** puts it away. The part after the cut is then selected.

**To fade it**, Tab to **Fade in** or **Fade out**. The arrows change the fade by 0.05 seconds, or 0.01 with **Option**. **Gain** beside the clip's name works the same way. **Escape** goes back to the clips.

**To hear another take**, press **Option-Up** or **Option-Down**. It takes the place of the selected clip, from one end to the other, so cut on both sides of a phrase first. VoiceOver says which take you hear, such as "Take 3 of 5", and where it starts and ends. The guide has [the steps](GUIDE.md#combining-takes).

## Automate

On the **Automate** page, press an arrow key with no points selected to show a cursor, a white square on the curve. **Left** and **Right** follow the curve by one grid line. **Up** and **Down** set a height for a new point, one percent or one BPM at a time, or ten with **Shift**. **Enter** puts a point there. On a point, **Enter** moves it to the height you set, or erases it if you set none. **Delete** erases it too. **Option-Left** and **Option-Right** jump from point to point, which also finds recorded points between grid lines. To move a point along the song, press **Shift-Enter** to select it and use the arrows, then **Escape** to go back to the cursor. A second **Escape** hides it. VoiceOver reads the bar, beat and value, then only what changed.

Try it: fade out the end of the demo. Press **Master** at the bottom of the track list, then **Automate**. The top left of the page says **Master, Level**. If the arrows turn a knob, press **Escape** first. Press **Right** until you reach bar 13, then **Enter**. Go on to bar 17, hold **Down** until the value is 0, and press **Enter**. Play from bar 13 in **Song** to hear the music fade.

## Live

The arrow keys and Enter launch scenes and pads. See [Playing a set in Live](GUIDE.md#playing-a-set-in-live).

## VoiceOver in the rack and mixer

Use Tab or VoiceOver navigation to find a control. Osso exposes knobs, faders and sends as buttons. Press **VO-Space** to focus one and hear its current setting and adjustment keys. Use the arrow keys to change it, holding Option for finer steps. If Quick Nav is using the arrows, turn it off first. **Cmd-Z** undoes the last step.

The description includes the channel, the control and its value. Pan gives a direction or center. With Assign active, you hear modulation depth, including whether it is positive or negative. After each key press, you hear only what changed, such as the new value. In the note grid, that is the pitch or drum, or the beat, and whether there is a note. Beats are in decimals, so 2.5 is halfway between beats 2 and 3. Move away and back to hear the full description again. While a song plays, a knob with automation says that it is following its lane. Mute, solo, output routing and the master limiter report their current settings. Press **VO-Space** on one of these buttons to change it.
