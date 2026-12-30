"""Exercise the release gates without writing to GitHub."""
import json
import os
from pathlib import Path
import plistlib
import subprocess
import tempfile
import unittest
from unittest.mock import patch
import zipfile

import release
import local_release


def bundle(version, build):
    return {"CFBundleShortVersionString": version, "CFBundleVersion": str(build)}


class ReleaseTests(unittest.TestCase):
    @patch("local_release.git")
    def test_local_requires_clean_exact_github_main(self, git):
        git.side_effect = [" M app/main.blood"]
        with self.assertRaises(ValueError):
            local_release.check_head()
        git.side_effect = ["", "older", "latest refs/heads/main"]
        with self.assertRaises(ValueError):
            local_release.check_head()
        git.side_effect = ["", "latest", "latest refs/heads/main"]
        self.assertEqual(local_release.check_head(), "latest")

    def test_version_gate(self):
        old = bundle("0.9.0", 9)
        self.assertIsNone(release.bump(old, old))
        self.assertIsNone(release.bump(old, bundle("0.9.0", 10)))
        self.assertEqual(release.bump(old, bundle("0.10.0", 10)), "0.10.0")
        for invalid in [bundle("0.8.0", 10), bundle("0.10.0", 9), bundle("1.0", 10)]:
            with self.assertRaises(ValueError):
                release.bump(old, invalid)

    def test_zip_must_match_source(self):
        expected = bundle("0.4.0", 4)
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "Osso-0.4.0.zip"
            with zipfile.ZipFile(path, "w") as archive:
                archive.writestr("Osso.app/Contents/Info.plist", plistlib.dumps(expected))
                archive.writestr("Osso.app/Contents/Resources/Licenses/Source.txt", "built at tree abc\n")
            self.assertEqual(len(release.verify(path, expected, "abc")), 64)
            with self.assertRaises(ValueError):
                release.verify(path, expected, "def")
            with self.assertRaises(ValueError):
                release.verify(path, bundle("0.4.0", 5), "abc")

    @patch.dict(os.environ, GITHUB_EVENT_NAME="push", GITHUB_REF="refs/heads/main",
                GITHUB_SHA="abc", GITHUB_REPOSITORY="example/osso", VERSION="0.4.0")
    @patch("release.info", return_value=bundle("0.4.0", 4))
    @patch("release.tree", return_value="files")
    @patch("release.verify", return_value="checksum")
    @patch("release.subprocess.check_output")
    @patch("release.subprocess.run")
    def test_publish(self, run, api, verify, tree, info):
        with patch.dict(os.environ, GITHUB_EVENT_NAME="pull_request"):
            with self.assertRaises(ValueError):
                release.publish()
        api.assert_not_called()
        for existing in ["v0.4.0", "v0.5.0"]:
            api.return_value = json.dumps({"tag_name": existing})
            release.publish()
        prior = '{"tag_name":"v0.3.0"}'
        api.side_effect = [prior, '[{"ref":"refs/tags/v0.4.0"}]']
        with self.assertRaises(ValueError):
            release.publish()
        run.assert_not_called()
        api.side_effect = [prior, "[]"]
        release.publish()
        run.assert_called_once()
        self.assertEqual(verify.call_args.args[2], "files")
        args = run.call_args.args[0]
        self.assertEqual(args[:5], ["gh", "release", "create", "v0.4.0", "build/Osso-0.4.0.zip"])
        self.assertEqual(args[args.index("--target") + 1], "abc")
        self.assertIn("--generate-notes", args)
        self.assertIn("checksum", args[args.index("--notes") + 1])

    def test_reuses_only_our_own_passing_run(self):
        good = {"id": 7, "head_repository": {"full_name": "example/osso"}, "event": "pull_request",
                "path": ".github/workflows/checks.yml", "conclusion": "success"}
        marker = {"artifacts": [{"expired": False, "workflow_run": {"id": 7}}]}
        kept = {"artifacts": [{"name": "osso-zip", "expired": False}]}

        def found(run=good, marker=marker, kept=kept, version="0.4.0"):
            with patch("release.subprocess.check_output", side_effect=map(json.dumps, [marker, run, kept])):
                return release.checked_run("example/osso", "files", version)

        self.assertEqual(found(), 7)
        for change in [{"head_repository": {"full_name": "stranger/osso"}}, {"head_repository": None},
                       {"event": "push"}, {"path": ".github/workflows/other.yml"},
                       {"conclusion": "failure"}, {"conclusion": None}]:
            self.assertIsNone(found(run={**good, **change}))
        self.assertIsNone(found(marker={"artifacts": []}))
        self.assertIsNone(found(marker={"artifacts": [{"expired": True, "workflow_run": {"id": 7}}]}))
        gone = {"artifacts": [{"name": "osso-zip", "expired": True}]}
        self.assertIsNone(found(kept=gone))
        self.assertEqual(found(kept=gone, version=""), 7)

    @patch.dict(os.environ, GITHUB_REPOSITORY="example/osso", VERSION="0.4.0")
    @patch("release.tree", return_value="files")
    def test_reuse_falls_back_to_checking(self, tree):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "output"
            path.touch()
            with patch.dict(os.environ, GITHUB_OUTPUT=str(path)):
                with patch("release.checked_run", side_effect=subprocess.CalledProcessError(1, "gh")):
                    release.reuse()
                with patch("release.checked_run", return_value=None):
                    release.reuse()
                self.assertEqual(path.read_text(), "")
                with patch("release.checked_run", return_value=7):
                    release.reuse()
                self.assertEqual(path.read_text(), "run=7\n")


if __name__ == "__main__":
    unittest.main()
