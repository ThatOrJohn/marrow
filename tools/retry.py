"""Rerun a Checks run while GitHub has no free Mac for it. Real failures are never rerun."""
import json
import os
import subprocess
import time

ATTEMPTS = 6
WAIT = 60


def api(path):
    return json.loads(subprocess.check_output(["gh", "api", path]))


def no_mac(run, jobs):
    """Whether this attempt failed only because its Mac job never started."""
    failed = [job for job in jobs if job["conclusion"] not in ("success", "skipped")]
    # A run that a person or a newer push stopped is "cancelled" as a whole, and stays stopped.
    return run["conclusion"] == "failure" and bool(failed) and all(
        job["name"] == "checks" and job["conclusion"] == "cancelled" and not job["steps"]
        for job in failed)


def current(run):
    """Whether a pull request's branch still ends at the commit that was checked."""
    if run["event"] != "pull_request":
        return True
    source = run["head_repository"]
    if not source:
        return False
    refs = api(f"repos/{source['full_name']}/git/matching-refs/heads/{run['head_branch']}")
    return any(ref["ref"] == f"refs/heads/{run['head_branch']}"
               and ref["object"]["sha"] == run["head_sha"] for ref in refs)


def retry(repo, number):
    path = f"repos/{repo}/actions/runs/{number}"
    run = api(path)
    while True:
        attempt = run["run_attempt"]
        jobs = api(f"{path}/attempts/{attempt}/jobs?per_page=100")["jobs"]
        if not no_mac(run, jobs):
            print(f"Attempt {attempt} ended as {run['conclusion']}. Nothing to retry.")
            return
        if attempt >= ATTEMPTS:
            print(f"No Mac was free in {attempt} attempts. Giving up.")
            return
        if not current(run):
            print("The branch has moved on or is gone. Not retrying.")
            return
        print(f"No Mac was free for attempt {attempt}. Trying again.", flush=True)
        subprocess.run(["gh", "run", "rerun", str(number), "--failed", "--repo", repo], check=True)
        # Just after a rerun, GitHub can still describe the attempt before it.
        while run["run_attempt"] <= attempt or run["status"] != "completed":
            time.sleep(WAIT)
            run = api(path)


if __name__ == "__main__":
    retry(os.environ["GITHUB_REPOSITORY"], int(os.environ["RUN_ID"]))
