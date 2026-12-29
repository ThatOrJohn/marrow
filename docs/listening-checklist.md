# Listening checklist

Tests check that every sound plays and stays in range. They can't tell whether it is good, so someone has to listen. This takes about 30 minutes, and you don't need to know music software.

## Set up

1. Put on headphones and set a comfortable volume. Leave it there, so that you can compare loudness.
2. Open Osso and press **Demo** on Home. If you have saved changes to the demo before, use a fresh copy: from source, run `blood run --release app.main -- listening-test.osso`, which starts from the demo when that song doesn't exist.
3. Write down the Osso version, or the commit if you built it.

Don't save. Changes you make here are only for listening.

For each check, write **Keep**, **Adjust** or **Replace**, with a few words on what you heard. "Too harsh on high notes" is more use than "bad".

## Phaser

A phaser cuts two narrow gaps in the sound and moves them up and down. You hear a slow, hollow swirl.

1. Press **Strings** in the track list, then its **S**, so that you hear it alone.
2. Drag across bar numbers 5 to 8 and press Space. Those bars loop.
3. Press **Phaser** under **INSERT FX**.

| Do this | You should hear | It's a problem if |
| --- | --- | --- |
| Leave the knobs as they are | A slow swirl through the chords, moving between your ears | You can't hear any change |
| Turn **Mix** to 0, then back to 100 | The plain strings, then the swirl again. About as loud either way | The volume jumps, or it clicks |
| Turn **Rate** to 0, then to 100 | A very slow drift, then a fast warble | It crackles or buzzes |
| Put **Rate** back near 25 and turn **Depth** to 0, then to 100 | The swirl stops moving, then sweeps widely | It gets much louder, or whistles |

Press **S** again and listen with the other tracks. Is the default setting one you'd leave on? If not, say which knob you'd change.

## Starter sounds

Osso comes with 24 sounds. Each should be worth choosing over the others for its instrument.

1. Loop the bars in the table below by dragging across their numbers, and press Space.
2. Press the track's name in the track list. Then press the instrument's name on its card, at the left of the rack.
3. Press each sound in turn. The choice stays open while the music plays.
4. Listen to each with the other tracks, then alone with **S**. Turn **S** off and press **Close** before the next instrument.

The descriptions say what each sound was set up to be. If you hear something else, write that down.

| Track and bars | Sound | Aim | Verdict |
| --- | --- | --- | --- |
| **Drums**, 5 to 8 | Club Kit | Firm and punchy | |
| | Deep Kit | Lower, softer and darker | |
| | Dusty Kit | Gritty, like an old sampler | |
| | Big Room Kit | Large, with an echoing room | |
| **Bass**, 5 to 8 | Round Bass | Smooth and full | |
| | Rubber Bass | Bouncy, with a "wow" at the start of notes | |
| | Gritty Bass | Rough and distorted | |
| | Deep Sub | Very low and plain. Small speakers may barely play it | |
| **Strings**, 5 to 8 | Warm Pad | Soft, and slow to fade | |
| | Wide Strings | Brighter, and spread between your ears | |
| | Slow Haze | Blurry, fading in and out slowly | |
| | Short Stabs | Short and quick to start | |
| **Lead**, 5 to 8 | Soft Lead | Gentle and rounded | |
| | Bright Lead | Clear, and easy to pick out | |
| | Space Lead | Distant, with echoes | |
| | Space Lead, with **Macro 1** all the way up (press **Macros** above the rack) | Further away, with more echoes. The tune is still clear, and about as loud | |
| | Buzzy Lead | Sharp and buzzing | |
| **Bells**, 9 to 12 | Glass Bells | Clear, ringing on | |
| | Electric Keys | Mellow, like an electric piano | |
| | Music Box | Small and light | |
| | Dark Chimes | Long and shadowy | |
| **Pluck**, 9 to 12 | Nylon Pluck | Like a soft guitar string | |
| | Bright Harp | Clear, ringing on | |
| | Muted Pluck | Short and damped | |
| | Echo Pluck | Repeats after each note | |

Ask of each one:

- Does it fit the aim?
- Is it about as loud as the other three?
- Can you still hear the other tracks?
- Does it click, crackle, or hurt on any note?
- Could you tell it from the other three with your eyes closed?

## Finish

Press **Stop** and quit without saving. For each **Adjust** or **Replace**, open an issue or tell whoever is preparing the release:

- the sound's name, and whether the problem was alone, with the other tracks, or both
- which bars, and what you were listening on
- what you heard, and what you expected
