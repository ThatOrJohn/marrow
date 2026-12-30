# Osso 0.20.0 compared with commercial DAWs

**Recommendation — make takes easy to combine.** Osso 0.17.0 closed the gap that came first here: a song can now have 256 bars and 32 tracks. At 120 BPM in 4/4 that is 8:32, and at 140 BPM it is 7:18, so a four-minute song fits with room to spare. The same release added MIDI file export, and Live capture that leaves the start of the song alone. Osso 0.18.0 finished the handoff by exporting each track before its bus, and made drum loops playable by slicing them in the Sampler. Osso 0.19.0 made controllers playable, with MIDI Learn and four macros on every group of effects. Osso 0.20.0 made recorded audio follow the song's tempo at its own pitch.

This ranking assumes the primary user is a Mac musician learning to make beats, perform variations and finish a song. It measures what interrupts that workflow. It does not measure demand, sound quality, reliability or development time. The baseline is a review of commit `af3f09f` (0.16.0), brought up to date for the changes in the [0.17.0](releases/0.17.0.md), [0.18.0](releases/0.18.0.md), [0.19.0](releases/0.19.0.md) and [0.20.0 release notes](releases/0.20.0.md), with the [user guide](../README.md), [project model](../engine/project.blood) and [roadmap](ROADMAP.md). Commercial capabilities come from vendor documentation linked below. No listening test or hands-on competitor benchmark was performed.

## Where Osso already works well

- **From loop to arrangement.** Keyboard players can record a pattern, launch scenes, capture audio and automation into editable lanes, and undo a pass in one step. Moving a section also moves its tempo changes and markers.
- **Sound design with built-in devices.** A track can hold twelve effects, four parallel branches per split and reusable groups. Four song modulators and three per device give the player useful movement before adding plug-ins.
- **Finishing and sharing.** Osso has recovery snapshots, portable song folders, 24-bit WAV export with optional loudness targeting and stems designed to sum to the pre-master mix. The command-line bounce also makes repeatable comparisons possible.
- **Learning.** Practice songs, contextual help, playback diagnostics and keyboard editing give Osso a coherent teaching workflow. Preserve it as features grow. Screen reader support alone is not unique. [Live Intro includes it too](https://help.ableton.com/hc/en-us/articles/206407024-Live-Intro-Features).

## What changes a buying decision

The four design references come from Osso's roadmap. Ableton Live Intro adds an entry-level comparison. Capabilities of higher editions are identified separately.

| Alternative | What a player can do there | Where the same session runs into trouble in Osso |
|---|---|---|
| [Ableton Live Intro](https://www.ableton.com/en/live/compare-editions/) | Work with 16 tracks and 16 scenes. [Comping and Capture MIDI](https://help.ableton.com/hc/en-us/articles/206407024-Live-Intro-Features) are included. Standard and Suite remove the track and scene caps. | Osso has 32 tracks, but eight scenes. Audio pads still reference timeline sections, all within the first 64 bars. Since 0.17.0 a capture can go after the song, which leaves those pads alone. Capture records a planned pass and cannot retrieve an unrecorded keyboard idea. |
| [Logic Pro for Mac](https://www.apple.com/logic-pro/) | Assemble a vocal from several takes with Quick Swipe Comping, adjust timing with Flex Time and [compensate for plug-in delay](https://support.apple.com/en-us/guide/logicpro/lgcpe11997ba/mac). | Osso can record, monitor dry, trim, split, fade and adjust gain. Choosing the best phrases takes manual edits. Since 0.20.0 recordings can follow the song's tempo at their own pitch, but single beats inside a clip can't be moved. |
| [FL Studio](https://www.image-line.com/fl-studio-learning-content/fl-studio-online-manual/html/plugins/Slicex.htm) | Detect beats, play individual slices from the piano roll and [export MIDI](https://www.image-line.com/fl-studio-learning/fl-studio-online-manual/html/fformats_save_export.htm). | Osso has slides, per-note pan and velocity, and a pitched WAV sampler. Since 0.18.0 the Sampler finds the hits in a drum loop and gives each a key, but slices have no effects of their own and are not stretched. Since 0.17.0 it exports Standard MIDI Files, without slides, but cannot import them. |
| [Reason Combinator](https://www.reasonstudios.com/devices/combinator) | Build a reusable patch with a custom panel that controls several internal parameters. | Since 0.19.0 an Osso group has four macros, which turn any of its effects' knobs either way and are saved in its presets. They can't be named, there is no custom panel, and they reach neither the instrument nor effects outside the group. |
| [Bitwig Studio](https://www.bitwig.com/userguide/latest/the_unified_modulation_system/) | Give overlapping notes independent modulation on supported devices and [map hardware controls](https://www.bitwig.com/userguide/latest/midi_controllers/). | Osso's “Per note” picks a new value at each onset for the whole track. A new note can change a held note. Since 0.19.0 a hardware knob can learn to move any knob in the song, one to one. Mappings belong to a song and aren't shared between songs, and knobs that send steps instead of positions aren't supported. |

## Gaps that cut across products

**Existing plug-in collections.** Osso recalls one in-process stereo AUv2 master effect at 48 kHz, with generic controls and missing-effect fallback. It cannot host a third-party instrument or insert an effect on a track. There is no plug-in delay compensation or crash isolation. For producers who start every project with a favorite synth, this is the first blocker. Compare [Bitwig's hosting modes](https://www.bitwig.com/userguide/latest/vst_plug-in_handling_and_options/). Decide isolation and timing before multiplying insert slots.

**Mixing and handoff.** Two buses, shared reverb and delay, sidechain ducking and a limiter cover a small mix. A third independent subgroup or a bus feeding another bus requires a workaround. When a bus has effects, its processed stem replaces its member tracks. That preserves the bus sound but prevents a collaborator from adjusting those tracks separately. Since 0.18.0 a second export has every track before its bus, and Osso says which set sums to the mix.

**Access and installation.** The download targets Apple Silicon Macs and requires a manual macOS security exception. Evaluate notarization separately from platform expansion. Since 0.18.0 audio clips can be chosen, moved and trimmed from the keyboard. Splitting, fading and copying them still need a mouse. The [roadmap](ROADMAP.md) also distinguishes implemented announcements from workflows verified with VoiceOver users. Test those before claiming end-to-end accessibility.

## Suggested order and acceptance tests

| Order | Deliverable | How to tell it works |
|---|---|---|
| Done in 0.17.0 | Extend arrangement length to 256 bars. Let Live capture write to an unused destination. | Capture a second performance after bar 64 without changing the source pads. Move a section across bar 64, undo, reopen and bounce. Check markers, tempo, audio and automation. Compare old projects with their original renders. |
| Done in 0.17.0 | Add MIDI file export. | Open an export in another DAW. Check note timing, velocity and tempo. Document how slides, pan and unsupported devices translate. |
| Done in 0.18.0 | Add individual pre-bus audio export. | Open the files in another DAW and check that they start together. Keep the existing stem sum test. |
| Done in 0.18.0 | Add beat slicing, as in the [architecture notes](ARCHITECTURE.md#slices). | Map a drum loop to notes, rearrange it, change the tempo, save, reopen and bounce. Verify keyboard-only operation too. |
| Done in 0.19.0 | Add MIDI Learn and group macros. | Assign a controller to a macro moving two parameters in opposite directions, save and reopen. Verify keyboard-only operation too. |
| Done in 0.20.0 | Add [audio that follows the tempo](ARCHITECTURE.md#clips-that-follow-the-tempo). | Change tempo across a loop while preserving pitch and downbeat alignment. |
| 1 | Add take comping. | Build a vocal from three passes, undo a phrase choice and recover every original take. |
| 2 | Expand plug-in hosting and routing if established producers are the target. | Reopen an AU instrument and delayed track effect, verify alignment against a dry track in playback and export, then simulate a failed plug-in without losing the session. |

The longer timeline kept some bounds. An automation lane still holds 1,024 points however long the song is, and a song holds 512 audio clips, so dense automation runs out sooner in a long song. With 32 heavily loaded tracks, an M1 peaked at 75% engine load without dropouts, which leaves little room for a higher track limit. Treat variable meter as a separate timing change. Even a longer 4/4 timeline will not represent a 3/4 song correctly.

**What would change the order?** Watch new players finish and share a song without coaching, using the [existing playtest](learn-playtest.md) as a starting point. Record the first task they abandon or complete in another app. If experienced producers cannot start without an AU instrument, move hosting first. For live performers, prioritize independent scene sources, and launching scenes from a controller. Keep new synths, per-voice modulation and agent integration behind those observed blockers.
