"""Exercise the release gates without writing to GitHub."""
import json
import os
from pathlib import Path
import plistlib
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
            path = Path(directory) / "Marrow-0.4.0.zip"
            with zipfile.ZipFile(path, "w") as archive:
                archive.writestr("Marrow.app/Contents/Info.plist", plistlib.dumps(expected))
                archive.writestr("Marrow.app/Contents/Resources/Licenses/Source.txt", "built at abc\n")
            self.assertEqual(len(release.verify(path, expected, "abc")), 64)
            with self.assertRaises(ValueError):
                release.verify(path, expected, "def")
            with self.assertRaises(ValueError):
                release.verify(path, bundle("0.4.0", 5), "abc")

    @patch.dict(os.environ, GITHUB_EVENT_NAME="push", GITHUB_REF="refs/heads/main",
                GITHUB_SHA="abc", GITHUB_REPOSITORY="example/marrow", VERSION="0.4.0")
    @patch("release.info", return_value=bundle("0.4.0", 4))
    @patch("release.verify", return_value="checksum")
    @patch("release.subprocess.check_output")
    @patch("release.subprocess.run")
    def test_publish(self, run, api, verify, info):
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
        args = run.call_args.args[0]
        self.assertEqual(args[:5], ["gh", "release", "create", "v0.4.0", "build/Marrow-0.4.0.zip"])
        self.assertEqual(args[args.index("--target") + 1], "abc")
        self.assertIn("--generate-notes", args)
        self.assertIn("checksum", args[args.index("--notes") + 1])


if __name__ == "__main__":
    unittest.main()
