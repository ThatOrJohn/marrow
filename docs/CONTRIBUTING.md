# Contributing

To choose something to work on, see [Picking something to work on](ROADMAP.md#picking-something-to-work-on) in the roadmap. The [architecture notes](ARCHITECTURE.md) explain how Osso fits together. Before sending code, please open an [issue](https://github.com/ThatOrJohn/osso/issues), because [how code from other people will be licensed](ROADMAP.md#decisions) isn't decided yet.

## Running from source

Install [Blood 0.0.29](https://github.com/anomalyco/blood/releases/tag/v0.0.29) on an Apple Silicon Mac, then run `blood pkg fetch` once in this folder.

```sh
blood run --release app.main                  # opens song.osso, or the demo if there isn't one
blood run --release app.main -- my.osso     # opens or creates my.osso
blood run --release app.bounce.main -- my.osso out.wav    # renders a WAV without a window
blood run --release app.bounce.main -- my.osso out.m4a    # the same as a smaller M4A file
blood run --release app.bounce.main -- my.osso out.mid    # writes the notes as a MIDI file
blood run --release app.probe.main            # silent check for MIDI input, recording, automation and audio dropouts (it never opens the microphone); add "-- full" for 32 busy tracks, "-- full 16" for sixteen, or "-- clips" for slowed audio clips too
blood run --release app.mic.main              # opens the microphone for ten seconds and reports how late you hear yourself
```

The tutorial has a command of its own:

```sh
blood run --release app.learn.main
```

The song is saved as `first-song.osso` in the folder you ran it from. If you stop early, press **Save** first. Then run the same command to carry on where you left off, or add another name, such as `-- second.osso`, to start again. To send the song to people, see [Sending a song to someone](GUIDE.md#sending-a-song-to-someone).

`app.bounce.main` can also bring a WAV or M4A file to a [loudness](GUIDE.md#loudness), from -36 to -6 LUFS:

```sh
blood run --release app.bounce.main -- --lufs -14 my.osso out.wav
```

## Building the app

```sh
tools/make_app.sh    # makes build/Osso.app, and a zip of it to share; needs Xcode's command line tools
open build/Osso.app
```

## Checks

```sh
blood check
blood test engine --release   # optimized, because these render a lot of audio
blood test device app --release
blood run app.shot.main -- DIR   # saves pictures of the window; add "app", "lesson", "help", "section", "starters", "big", "wide", "notice", "midi", "takes", "learn" or "own" for a subset
tools/shots.sh DIR             # draws the app and the tutorials at once, as GitHub does
blood run app.coverage.main   # lists each feature with its help and lesson, gaps first
```

On a new clone, run `blood pkg fetch` first. GitHub checks the release scripts on Linux first. Documentation-only changes skip the macOS job. Local builds with uncommitted edits go under `build/preview/` and cannot pass release verification.

## Publishing a release

1. In `tools/Info.plist`, increase `CFBundleShortVersionString` (for example, `0.5.0`) and increment `CFBundleVersion` (the build number).
2. Optionally add `docs/releases/0.5.0.md` with highlights for musicians. Use the new version as the filename. GitHub adds the merged pull requests since the last release automatically.
3. Read the Quick Help and lessons for each feature that changed. `blood run app.coverage.main` shows where they are.
4. Open a pull request. The **Checks** run builds a downloadable **osso-zip** artifact for review. Merge when ready to publish.

If `main` then has exactly the files that passed in the pull request, the push doesn't need another Mac: the **release** job takes the ZIP from the pull request's run. Otherwise, or if the pull request came from a fork, the checks run again first. The **release** job verifies that the ZIP was built from the merged files, tags it (for example, `v0.5.0`), and publishes it as the latest GitHub release with opening instructions and a SHA-256 checksum. The app is signed locally on the runner and isn't notarized. A direct push to `main` with a version bump also publishes. Changing only the build number does nothing.

If a run fails, inspect the **Checks** log and any existing tag or draft before retrying the original run. The job skips versions already covered by the latest release and refuses to reuse an existing tag.

### When macOS runners are backed up

GitHub drops a job that has waited 15 minutes for a Mac. The **Retry without a Mac** workflow then asks again, up to six attempts in all. It never retries checks that started and failed. To stop it, cancel the **Checks** run.

On a clean Apple Silicon Mac checkout of the exact version-bump commit on GitHub main, run `python3 tools/local_release.py` to run the checks and verify the ZIP locally. Use `python3 tools/local_release.py --publish` to run that same process and publish with the signed-in GitHub CLI. This also runs the silent full audio probe. Both paths require the version and build to have increased from the first parent. The local command rechecks the remote head after building and uses the same tag and ZIP checks as Actions. If Actions publishes first, the local command skips the existing release. No persistent self-hosted runner is required.
