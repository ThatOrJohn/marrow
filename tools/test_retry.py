"""Exercise the Mac runner retries without calling GitHub."""
import unittest
from unittest.mock import patch

import retry

WAITED = [{"name": "plan", "conclusion": "success", "steps": [1]},
          {"name": "checks", "conclusion": "cancelled", "steps": []},
          {"name": "release", "conclusion": "skipped", "steps": []}]
PASSED = [{"name": "checks", "conclusion": "success", "steps": [1]}]


def attempt(number, conclusion="failure", status="completed", event="push"):
    return {"run_attempt": number, "conclusion": conclusion, "status": status, "event": event,
            "head_branch": "topic", "head_sha": "abc", "head_repository": {"full_name": "example/osso"}}


class RetryTests(unittest.TestCase):
    def test_only_a_missing_mac_is_retried(self):
        self.assertTrue(retry.no_mac(attempt(1), WAITED))
        self.assertFalse(retry.no_mac(attempt(1, "cancelled"), WAITED))
        self.assertFalse(retry.no_mac(attempt(1, "success"), PASSED))
        for change in [{"conclusion": "failure", "steps": [1]}, {"steps": [1]}, {"name": "release"}]:
            self.assertFalse(retry.no_mac(attempt(1), [WAITED[0], {**WAITED[1], **change}]))
        self.assertFalse(retry.no_mac(attempt(1), WAITED + [{"name": "plan", "conclusion": "failure", "steps": [1]}]))

    def reruns(self, *answers):
        with patch("retry.api", side_effect=answers), patch("retry.time.sleep"), \
                patch("retry.subprocess.run") as run:
            retry.retry("example/osso", 5)
        return run.call_count

    def test_follows_a_run_until_it_gets_a_mac(self):
        waited = {"jobs": WAITED}
        self.assertEqual(self.reruns(
            attempt(1), waited, attempt(1), attempt(2, None, "queued"), attempt(2), waited,
            attempt(3, "success"), {"jobs": PASSED}), 2)
        self.assertEqual(self.reruns(attempt(retry.ATTEMPTS), waited), 0)

    def test_leaves_a_branch_that_moved(self):
        run, waited = attempt(1, event="pull_request"), {"jobs": WAITED}
        for refs in [[], [{"ref": "refs/heads/topic", "object": {"sha": "newer"}}],
                     [{"ref": "refs/heads/topic-2", "object": {"sha": "abc"}}]]:
            self.assertEqual(self.reruns(run, waited, refs), 0)
        refs = [{"ref": "refs/heads/topic", "object": {"sha": "abc"}}]
        self.assertEqual(self.reruns(run, waited, refs, attempt(2, "success"), {"jobs": PASSED}), 1)


if __name__ == "__main__":
    unittest.main()
