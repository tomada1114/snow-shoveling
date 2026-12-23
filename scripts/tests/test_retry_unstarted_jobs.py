import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

from retry_unstarted_jobs import MAX_ATTEMPTS, RetryError, watch  # noqa: E402

RUN = "repos/someone/game/actions/runs/7"
NOT_ACQUIRED = "The job was not acquired by Runner of type hosted even after multiple attempts"
SUPERSEDED = "Canceling since a higher priority waiting request for CI-refs/pull/3/merge exists"
PASSED = {"conclusion": "success", "runner_id": 5}
FAILED = {"conclusion": "failure", "runner_id": 5}
UNSTARTED = {"conclusion": "cancelled", "runner_id": 0, "message": NOT_ACQUIRED}


class FakeGitHub:
    """attempts[n] は n+1 回目の実行の job。走らせ直すと、次の要素へ進む。"""

    def __init__(self, attempts, event="push", newest_run=7):
        self.attempts = attempts
        self.event = event
        self.newest_run = newest_run
        self.current = 1
        self.pending_polls = 0
        self.reruns = 0

    def __call__(self, path, method="GET"):
        if method == "POST":
            assert path == f"{RUN}/rerun-failed-jobs", path
            self.reruns += 1
            self.pending_polls = 2
            return None
        if path == RUN:
            return self.run()
        if path.startswith(f"{RUN}/attempts/"):
            number = int(path.removeprefix(f"{RUN}/attempts/").split("/")[0])
            jobs = self.attempts[number - 1]
            return {
                "jobs": [
                    {"id": number * 100 + index, "name": f"job {index}", **job}
                    for index, job in enumerate(jobs)
                ]
            }
        if path.startswith("repos/someone/game/check-runs/"):
            job_id = int(path.split("/")[4])
            message = self.attempts[job_id // 100 - 1][job_id % 100].get("message")
            return [{"message": message}] if message else []
        if path.startswith("repos/someone/game/actions/workflows/9/runs?"):
            assert "branch=fix%2Fa%26b" in path, path
            return {"workflow_runs": [{"id": self.newest_run}]}
        raise AssertionError(f"unexpected call: {path}")

    def run(self):
        # 走らせ直した直後の GitHub は、しばらく前の回の「終わった」状態を返す。
        status = "completed"
        if self.pending_polls:
            self.pending_polls -= 1
            if self.pending_polls == 0:
                self.current += 1
                status = "in_progress"
        return {
            "id": 7,
            "status": status,
            "run_attempt": self.current,
            "event": self.event,
            "workflow_id": 9,
            "head_branch": "fix/a&b",
        }


class RetryUnstartedJobsTest(unittest.TestCase):
    def watch(self, github, dry_run=False):
        return list(watch("someone/game", 7, github, sleep=lambda _: None, dry_run=dry_run))

    def test_failed_check_is_never_rerun(self):
        github = FakeGitHub([[PASSED, FAILED]])
        self.watch(github)
        self.assertEqual(github.reruns, 0)

    def test_failed_check_beside_an_unstarted_job_is_never_rerun(self):
        github = FakeGitHub([[UNSTARTED, FAILED]])
        self.watch(github)
        self.assertEqual(github.reruns, 0)

    def test_run_cancelled_by_a_newer_push_is_not_rerun(self):
        job = {**UNSTARTED, "message": SUPERSEDED}
        github = FakeGitHub([[job]])
        self.watch(github)
        self.assertEqual(github.reruns, 0)

    def test_job_cancelled_while_running_is_not_rerun(self):
        github = FakeGitHub([[{**UNSTARTED, "runner_id": 5}]])
        self.watch(github)
        self.assertEqual(github.reruns, 0)

    def test_passed_run_is_left_alone(self):
        github = FakeGitHub([[PASSED, {"conclusion": "skipped", "runner_id": 0}]])
        self.watch(github)
        self.assertEqual(github.reruns, 0)

    def test_unstarted_job_is_rerun_until_it_gets_a_runner(self):
        github = FakeGitHub([[PASSED, UNSTARTED], [PASSED, UNSTARTED], [PASSED, PASSED]])
        self.watch(github)
        self.assertEqual(github.reruns, 2)

    def test_check_that_fails_after_a_rerun_is_not_rerun_again(self):
        github = FakeGitHub([[UNSTARTED], [FAILED]])
        self.watch(github)
        self.assertEqual(github.reruns, 1)

    def test_gives_up_after_the_last_attempt_and_says_what_to_do(self):
        github = FakeGitHub([[UNSTARTED]] * MAX_ATTEMPTS)
        with self.assertRaises(RetryError) as caught:
            self.watch(github)
        self.assertEqual(github.reruns, MAX_ATTEMPTS - 1)
        self.assertIn("gh run rerun 7 --failed", str(caught.exception))

    def test_old_pull_request_run_does_not_cancel_the_newer_one(self):
        github = FakeGitHub([[UNSTARTED]], event="pull_request", newest_run=8)
        self.watch(github)
        self.assertEqual(github.reruns, 0)

    def test_newest_pull_request_run_is_rerun(self):
        github = FakeGitHub([[UNSTARTED], [PASSED]], event="pull_request")
        self.watch(github)
        self.assertEqual(github.reruns, 1)

    def test_dry_run_only_reports(self):
        github = FakeGitHub([[UNSTARTED]])
        lines = self.watch(github, dry_run=True)
        self.assertEqual(github.reruns, 0)
        self.assertIn("job 0", lines[-1])


if __name__ == "__main__":
    unittest.main()
