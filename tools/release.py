"""Detect Osso version bumps and publish the exact ZIP that passed the checks."""
import hashlib
import json
import os
from pathlib import Path
import plistlib
import re
import subprocess
import sys
import zipfile


def number(version):
    if not re.fullmatch(r"(?:0|[1-9][0-9]*)(?:\.(?:0|[1-9][0-9]*)){2}", version):
        raise ValueError(f"Expected a three-part version, got {version!r}")
    return tuple(map(int, version.split(".")))


def bump(old, new):
    key = "CFBundleShortVersionString"
    if old[key] == new[key]:
        return None
    if number(new[key]) <= number(old[key]):
        raise ValueError("The release version must increase")
    if int(new["CFBundleVersion"]) <= int(old["CFBundleVersion"]):
        raise ValueError("Increase CFBundleVersion with the release version")
    return new[key]


def info():
    return plistlib.loads(Path("tools/Info.plist").read_bytes())


def check():
    before = os.environ["BEFORE"]
    old = subprocess.check_output(["git", "show", f"{before}:tools/Info.plist"])
    version = bump(plistlib.loads(old), info())
    if version:
        with open(os.environ["GITHUB_OUTPUT"], "a") as output:
            print(f"version={version}", file=output)


def tree(commit="HEAD"):
    """The hash of a commit's files. A merge has the same one as its pull request if nothing else changed."""
    return subprocess.check_output(["git", "rev-parse", f"{commit}^{{tree}}"], text=True).strip()


def checked_run(repo, files, version):
    """A pull request's run that passed on exactly these files and still has its ZIP, or None."""
    def api(path):
        return json.loads(subprocess.check_output(["gh", "api", f"repos/{repo}/actions/{path}"]))

    for marker in api(f"artifacts?name=checked-{files}&per_page=100")["artifacts"]:
        if marker["expired"]:
            continue
        run = api(f"runs/{marker['workflow_run']['id']}")
        # A fork can upload any marker it likes, so only this repository's own branches count.
        if ((run["head_repository"] or {}).get("full_name") != repo or run["event"] != "pull_request"
                or run["path"] != ".github/workflows/checks.yml" or run["conclusion"] != "success"):
            continue
        kept = api(f"runs/{run['id']}/artifacts?per_page=100")["artifacts"]
        if not version or any(a["name"] == "osso-zip" and not a["expired"] for a in kept):
            return run["id"]
    return None


def reuse():
    try:
        run = checked_run(os.environ["GITHUB_REPOSITORY"], tree(), os.environ["VERSION"])
    except (subprocess.CalledProcessError, KeyError, ValueError) as error:
        print(f"Couldn't look for an earlier run, so the checks will run again: {error!r}")
        return
    print(f"These files passed in run {run}" if run else "These files haven't been checked yet")
    if run:
        with open(os.environ["GITHUB_OUTPUT"], "a") as output:
            print(f"run={run}", file=output)


def verify(path, expected, files):
    with zipfile.ZipFile(path) as archive:
        bundled = plistlib.loads(archive.read("Osso.app/Contents/Info.plist"))
        source = archive.read("Osso.app/Contents/Resources/Licenses/Source.txt")
        if bundled != expected or not source.rstrip().endswith(b" at tree " + files.encode()):
            raise ValueError("The ZIP does not match the checked version and files")
        if archive.testzip() is not None:
            raise ValueError("Corrupt release ZIP")
    return hashlib.sha256(path.read_bytes()).hexdigest()


def notes(version, digest):
    custom = Path(f"docs/releases/{version}.md")
    intro = custom.read_text().strip() + "\n\n" if custom.exists() else ""
    return intro + f"""For Apple Silicon Macs running macOS 15 or later.

Download **Osso-{version}.zip** below and unzip it. This build isn't notarized by Apple.
If macOS blocks it, follow the [first-launch instructions](https://github.com/ThatOrJohn/osso/blob/v{version}/README.md#opening-it-the-first-time).

Osso is free software under the GPL, version 3 or later.

SHA-256 of the ZIP: `{digest}`

"""


def publish():
    if os.environ["GITHUB_EVENT_NAME"] != "push" or os.environ["GITHUB_REF"] != "refs/heads/main":
        raise ValueError("Only a push to main can publish a release")
    version = os.environ["VERSION"]
    sha = os.environ["GITHUB_SHA"]
    repo = os.environ["GITHUB_REPOSITORY"]
    publish_checked(version, sha, repo)


def publish_checked(version, sha, repo):
    expected = info()
    if version != expected["CFBundleShortVersionString"]:
        raise ValueError("Release version does not match Info.plist")
    tag = f"v{version}"
    latest = json.loads(subprocess.check_output(["gh", "api", f"repos/{repo}/releases/latest"]))
    previous = latest["tag_name"]
    if number(version) <= number(previous.removeprefix("v")):
        print(f"Skipping {tag} because {previous} is already published")
        return

    # Never allow gh to reuse a tag pointing at an unrelated commit.
    refs = json.loads(subprocess.check_output(["gh", "api", f"repos/{repo}/git/matching-refs/tags/{tag}"]))
    if any(ref["ref"] == f"refs/tags/{tag}" for ref in refs):
        raise ValueError(f"{tag} already exists. Inspect it before retrying.")
    path = Path(f"build/Osso-{version}.zip")
    digest = verify(path, expected, tree(sha))
    subprocess.run([
        "gh", "release", "create", tag, str(path), "--repo", repo, "--target", sha,
        "--title", f"Osso {version}", "--latest", "--generate-notes",
        "--notes-start-tag", previous, "--notes", notes(version, digest),
    ], check=True)


if __name__ == "__main__":
    {"check": check, "reuse": reuse, "publish": publish}[sys.argv[1]]()
