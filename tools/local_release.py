"""Run the release gate on an Apple Silicon Mac without waiting for a hosted Mac."""
import argparse
import platform
import plistlib
import subprocess
import tempfile
from pathlib import Path

import release


def git(*args):
    return subprocess.check_output(["git", *args], text=True).strip()


def check_head():
    if git("status", "--porcelain"):
        raise ValueError("Commit or stash local changes before building a release")
    sha = git("rev-parse", "HEAD")
    remote = git("ls-remote", "https://github.com/ThatOrJohn/osso.git", "refs/heads/main")
    if not remote or remote.split()[0] != sha:
        raise ValueError("Only the current GitHub main commit can be released")
    return sha


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--publish", action="store_true", help="Publish after verification")
    args = parser.parse_args()
    if platform.system() != "Darwin" or platform.machine() != "arm64":
        parser.error("Run on Apple Silicon")
    sha = check_head()
    version = release.info()["CFBundleShortVersionString"]
    release.number(version)
    old = plistlib.loads(subprocess.check_output(["git", "show", "HEAD^:tools/Info.plist"]))
    if release.bump(old, release.info()) != version:
        parser.error("HEAD must be a release version bump")
    with tempfile.TemporaryDirectory() as shots:
        for command in (["python3", "tools/test_release.py"], ["blood", "pkg", "fetch"],
                        ["blood", "check"], ["blood", "test", "engine", "--release"],
                        ["blood", "test", "device", "app", "--release"],
                        ["tools/shots.sh", shots],
                        ["blood", "run", "--release", "app.probe.main", "--", "full"],
                        ["clang", "-fobjc-arc", "tools/test_native.m", "-framework", "AudioToolbox",
                         "-framework", "AppKit", "-o", f"{shots}/test_native"],
                        [f"{shots}/test_native"],
                        ["clang", "-fobjc-arc", "tools/test_window.m", "-framework", "AppKit", "-framework",
                         "AVFoundation", "-framework", "UniformTypeIdentifiers", "-o", f"{shots}/test_window"],
                        [f"{shots}/test_window"], ["tools/make_app.sh"]):
            subprocess.run(command, check=True)
    if check_head() != sha:
        raise ValueError("main moved during checks")
    path = Path(f"build/Osso-{version}.zip")
    print(path, release.verify(path, release.info(), release.tree(sha)))
    if args.publish:
        release.publish_checked(version, sha, "ThatOrJohn/osso")


if __name__ == "__main__":
    main()
