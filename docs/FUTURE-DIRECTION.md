# Future direction for Osso

A proposal for the [roadmap](ROADMAP.md). The order below is a starting point for playtesting, with no release dates attached.

**Help someone who has never made music finish a song, then make another one without instructions.** Keep Osso small enough to try on a whim. A player should be able to complete every introductory path offline on a Mac, without an account, plug-ins, downloads or extra gear. Offer a generated example when a lesson uses a recording the player may not have.

Try two milestones with new players. Can they make a beat they like in ten minutes? Can they arrange, save and play an exported song outside Osso in thirty? Time spent exploring is fine. Watch for time lost figuring out what to do next.

## Next

### Bring in an idea from a phone

A songwriter hums a tune into Voice Memos, sends it to the Mac and wants to put drums under it. [Voice Memos exports M4A by default](https://support.apple.com/en-ca/guide/iphone/iph831c37815/27/ios/27). Osso currently accepts WAV. A file converter is an awkward first music lesson.

- **[Core]** Start with AAC audio in M4A files. Decode locally through macOS, away from the audio callback. Use the same import path for audio tracks and the sampler. Preserve the source and keep the song playable after the original moves.
- **[Starter]** Explain failures in plain language. Distinguish an unreadable file, unsupported encoding and the existing duration limit. Keep the song unchanged on failure.
- **[Core]** Follow with Finder drag and drop, then MP3, AIFF, FLAC, standalone AAC and lossless M4A as real examples warrant. Track supported encodings separately from filename extensions.

**Done when** a player can use a default iPhone memo as a clip and a sampler sound, move the source, reopen the song and export it. Check mono and stereo, 44.1 and 48 kHz, the first and last audible sounds, pitch and duration. Test a corrupt file and an unsupported M4A encoding too.

### Finish a first song and share it

- **[Starter]** Connect [Make your first song, Beats & Rhythm, Arrangement and Mixing](GUIDE.md#learn) with a short route through the relevant steps. Keep the same song throughout. Let the player pick the sounds, change the rhythm and decide how it ends.
- **[Starter]** End with the existing WAV export. Show the saved file in Finder and invite the player to listen away from the editor.
- **[Core]** Add a smaller AAC/M4A copy for sharing. Keep WAV for full-quality audio, stems for mixing elsewhere and MIDI for moving notes.

**Done when** a new player exports a song with two contrasting sections, plays it outside Osso, then returns to change one thing and exports again without help. Test the smaller copy on a phone.

### Try one project before building a catalog

**[Starter] Make a lo-fi beat.** Start with the loop Osso generates for Slice a Loop. Let the player move a slice, compare straight and swung drums, add a bass note and remove the drums for a short break. Finish with a question such as “How would you make the drums coming back feel bigger?” Accept more than one musical answer.

**Done when** the player can explain one choice by playing both versions, then repeat the technique in a different song with the prompts closed.

## Later, guided by what players try

### Let players choose what to make

Keep the current lessons individually accessible. Offer these projects as routes through them, adding short exercises where a skill is missing. Each row ends with something the player can listen to or share.

| Project | Reuse today | Add or teach next |
| --- | --- | --- |
| I have no idea yet | Four starter songs | Hear short previews, mute a part and replace it with your own |
| Make a trap beat | Beats & Rhythm, slides, piano roll | Tune an 808 bass to the song, vary hi-hat rolls and arrange a verse and hook |
| Make a dance track | Shape a Build, Automation, Duck | Hear how the kick makes room for itself, then design a build and drop |
| Make ambient music | Sound Design, Macros, modulators | Turn one sustained sound into a changing texture with slow movement |
| Write a piano piece | Scale shading, note editing | Build chords, hum a melody above them and compare two endings |
| Score a game | Patterns, Arrangement, stems | Make a seamless loop and a second intensity layer that stays in sync |
| Make retro arcade music | Built-in instruments and patterns | Write a melody, bass and percussion with a limited set of sounds |
| Sing or rap over a beat | Record audio, Combine Takes, Mixing | Set input level, record doubles, choose the best phrases and balance the voice |
| Make music from kitchen sounds | Sampler, Slice a Loop | Turn a mug tap into notes, a cupboard into drums and running water into ambience |
| Perform a song | Live Performance, scene capture | Improvise transitions, listen to the captured arrangement and revise it |

**Done when** each added path works from a fresh install, has a keyboard-accessible route and leaves an ordinary editable song. A player can resume after quitting without losing their choices.

### Teach listening and independent decisions

- **[Starter] Take it apart.** Solo parts of a starter song. Ask which part carries the pulse, then mute it and listen again.
- **[Starter] Explain this sound.** Begin with a plain instrument. Reveal one change at a time and let the player recreate a preset by ear.
- **[Starter] What changed?** Extend existing listening comparisons to effects. Match perceived level where practical so louder doesn't always win.
- **[Starter] Why does my mix sound muddy?** Supply a deliberately crowded mix. Let the player fix it with level, arrangement or EQ and compare the result with the original.
- **[Core] Theory in your song.** Use the player's notes to illustrate intervals, scales and chords. Audition alternatives before making an undoable edit.
- **[Starter] Make another one.** Give a creative constraint such as four notes or one recorded sound. Remove step-by-step prompts and leave Quick Help available.

**Done when** the player can identify a change by ear and apply it to a new project. Completing a checklist alone doesn't demonstrate that skill.

### Add tools when a project exposes a gap

| If players get stuck here | Try first | Consider later |
| --- | --- | --- |
| Finding a sound | Preview kits and presets in time with the song | Sample organization and custom kits |
| Reworking a recording | Reverse a sample and record a track back into the sampler | Tempo detection, tape wobble and noise |
| Writing notes | Audition chords and show where the bass fits | Arpeggiation and chord suggestions |
| Recording a voice | Input level guidance, lyrics and vocal presets | Punch-in, de-essing, pitch feedback and processed monitoring |
| Understanding a mix | Level-matched reference playback and a spectrum view | More detailed loudness and mix analysis |
| Moving beyond the Mac | Optional MIDI Learn lesson using a knob and a macro | Relative controls, scene triggers and feedback |
| Bringing in specialist sounds | Document stems and MIDI handoff | Per-track Audio Units, amp simulation and orchestral workflows |

Keep the existing roadmap's reliability work. Revisit specialist integrations when players repeatedly leave Osso to finish a specific task.

## Keep the download small

Prefer editable patterns, synth patches, effect settings and generated practice audio. A generated loop lets players inspect and change every hit. Use optional personal recordings for variety. Avoid a mandatory sample library.

**[Starter]** Record compressed download size, installed size, cold launch time and idle memory for each release. Establish a baseline on the same Mac and macOS version. Include the measurement method and investigate regressions before setting budgets.

**Done when** two releases can be compared under the same conditions and all introductory examples work with networking disabled.

## Decide what moves into the roadmap

Extend the [Learn playtest](learn-playtest.md) with two tasks. Ask someone to turn a phone recording into music, then ask someone starting with no files to make a song they would send a friend. Give no instructions beyond the goal.

Record the first hesitation, help needed, first trip to another app, successful export and one edit repeated unaided. On a return visit, ask them to start a different song. Prioritize the earliest recurring obstacle. If players can finish but can't start again, improve the teaching before adding another instrument.
