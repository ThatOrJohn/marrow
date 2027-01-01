# Osso

A music workstation for Apple Silicon Macs, written in [Blood](https://github.com/anomalyco/blood). It is inspired by Reason's rack, Logic's mixing and arranging, FL Studio's patterns and Bitwig's modulation, and isn't connected with any of them.

**[Download the app](https://github.com/ThatOrJohn/osso/releases/latest)**, then see [how to open it the first time](#opening-it-the-first-time), because macOS stops it once.

![The Arrange page: tracks and their patterns along a timeline, above the rack of the selected track](docs/images/arrange.png)

## Opening it the first time

The first time, macOS says **"Osso.app" Not Opened**, and that Apple could not verify it is free of malware. That is because this copy isn't notarized by Apple, which takes a paid membership. It doesn't mean that anything was found. If you got it from somewhere you trust, such as the [releases page](https://github.com/ThatOrJohn/osso/releases/latest):

1. Press **Done**, not **Move to Trash**.
2. Open **System Settings**, then **Privacy & Security**, and scroll down to **Security**.
3. Beside the message about Osso, press **Open Anyway**. If it isn't there, try to open Osso again, press **Done**, and look again: it goes away after about an hour.
4. Press **Open Anyway** once more, and enter your password or use Touch ID.

After that it opens normally. Each new version you download asks once more.

## Start here

- **New to music software?** Press **Learn**, then **Make your first song**. It takes you from an empty window to a file of your first short song in 21 steps, with no instrument or music knowledge needed. Then **A song of your own** gives you goals in place of steps, with a hint whenever you want one, and **Lo-Fi Beat** and **Bosso Nova** each give you a groove to change. Thirteen more lessons follow.
- **Want something to change?** **Home → Starter songs** has four short songs to make your own.
- **Know your way around already?** Open the demo, and press **?** to have Quick Help explain whatever you point at.
- **Can't hear anything?** Open **Help ? → No sound?**.

The [guide](docs/GUIDE.md) covers everything else, with steps to try.

## What it does

- **Write.** Up to 32 tracks of [patterns](docs/GUIDE.md#tracks-and-patterns), with a [piano roll](docs/GUIDE.md#notes), slides, recording from a MIDI keyboard, and songs [from MIDI files](docs/GUIDE.md#starting-from-a-midi-file).
- **Sounds.** Drums, five pitched instruments, a [sampler](docs/GUIDE.md#the-sampler) that slices drum loops, and 24 starter sounds.
- **Shape.** Up to twelve effects in a [rack](docs/GUIDE.md#the-rack) that can split into branches, with modulators, macros, presets and MIDI Learn.
- **Record.** [Audio tracks](docs/GUIDE.md#audio-tracks) for microphones, and for sound files and voice memos that you drop in from Finder. [Combine the best phrases](docs/GUIDE.md#combining-takes) of several takes, and have recordings follow the song's tempo at their own pitch.
- **Arrange.** A 256-bar timeline with [section edits](docs/GUIDE.md#sections), and [automation](docs/GUIDE.md#automation) for any knob and the tempo.
- **Perform.** A [Live grid](docs/GUIDE.md#playing-a-set-in-live) that launches patterns, audio and scenes, and captures them to the timeline.
- **Finish.** A [mixer](docs/GUIDE.md#mixing) with two buses and a limiter, and [export](docs/GUIDE.md#sending-a-song-to-someone) to WAV, a smaller M4A, stems or MIDI.
- **Work without a mouse.** Most editing works from the [keyboard, and with VoiceOver](docs/KEYBOARD.md).

Not there yet: time signatures other than 4/4, and plug-ins beyond one Audio Unit effect on the master. The [roadmap](docs/ROADMAP.md) says what's next.

## Docs

For players:

- [Guide](docs/GUIDE.md): how to do things, by task
- [Keyboard and VoiceOver](docs/KEYBOARD.md): shortcuts, and editing without a mouse
- [Release notes](https://github.com/ThatOrJohn/osso/releases): what changed in each version

For developers and testers:

- [Contributing](docs/CONTRIBUTING.md): running from source, checks and publishing
- [Architecture](docs/ARCHITECTURE.md): how it fits together, the rules that keep audio safe, and how to add a device
- [Roadmap](docs/ROADMAP.md): what's next, and what's undecided
- [Compared with commercial DAWs](docs/COMMERCIAL-GAPS.md): where Osso falls short, and in what order to fix it
- [Learn playtest](docs/learn-playtest.md) and [listening checklist](docs/listening-checklist.md): what to check with people and by ear

## License

Osso is free software: you can use, change and share it under the [GNU General Public License](LICENSE), version 3 or, if you prefer, any later version. It comes with no warranty.

Copyright (C) 2026-2027 John Walley

The license covers the program. Songs and recordings you make with it are yours.
