import os
import shutil
import signal
import subprocess
import tempfile
import time
import unittest
from pathlib import Path

HEAVY = Path(__file__).resolve().parent.parent / "heavy.sh"


@unittest.skipUnless(shutil.which("lockf"), "lockf is macOS only")
class HeavyTest(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.root = Path(directory.name).resolve()
        self.lock = self.root / "a lock"

    def start(self, *command, **variables):
        environment = {**os.environ, "HEAVY_LOCK_FILE": str(self.lock), **variables}
        return subprocess.Popen(
            [str(HEAVY), *command],
            env=environment,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            text=True,
        )

    def run_heavy(self, *command, **variables):
        process = self.start(*command, **variables)
        output, error = process.communicate(timeout=20)
        return process.returncode, output, error

    def hold(self):
        """Start a command that holds the lock, and return once it is running."""
        ready = self.root / "ready"
        process = self.start("sh", "-c", 'touch "$0"; exec sleep 20', str(ready))
        self.addCleanup(process.communicate)
        self.addCleanup(process.kill)
        deadline = time.monotonic() + 10
        while not ready.exists():
            self.assertLess(time.monotonic(), deadline, "the holder did not start")
            time.sleep(0.02)
        return process

    def test_no_command_is_refused(self):
        code, _, error = self.run_heavy()
        self.assertEqual(code, 64)
        self.assertIn("usage:", error)

    def test_waiting_gives_up_without_running_the_command(self):
        self.hold()
        code, output, error = self.run_heavy("echo", "ran", HEAVY_WAIT_SECONDS="1")
        self.assertEqual((code, output), (75, ""))
        self.assertIn("another build or test is running", error)
        self.assertIn("lsof", error)

    def test_waiting_command_runs_after_the_first_one_ends(self):
        holder = self.hold()
        waiting = self.start("echo", "ran")
        with self.assertRaises(subprocess.TimeoutExpired):
            waiting.wait(timeout=0.5)
        holder.terminate()
        output, _ = waiting.communicate(timeout=10)
        self.assertEqual((waiting.returncode, output), (0, "ran\n"))

    def test_killed_command_leaves_no_lock(self):
        for number in (signal.SIGTERM, signal.SIGKILL):
            with self.subTest(signal=number):
                holder = self.hold()
                holder.send_signal(number)
                holder.wait(timeout=10)
                code, output, error = self.run_heavy("echo", "ran", HEAVY_WAIT_SECONDS="1")
                self.assertEqual((code, output, error), (0, "ran\n", ""))
                (self.root / "ready").unlink()

    def test_exit_code_and_arguments_pass_through(self):
        code, output, _ = self.run_heavy("sh", "-c", 'echo "$1"; exit 7', "sh", "two words")
        self.assertEqual((code, output), (7, "two words\n"))

    def test_unusable_lock_file_still_runs_the_command(self):
        missing = str(self.root / "missing" / "lock")
        code, output, error = self.run_heavy("echo", "ran", HEAVY_LOCK_FILE=missing)
        self.assertEqual((code, output), (0, "ran\n"))
        self.assertIn("cannot open the lock file", error)


if __name__ == "__main__":
    unittest.main()
