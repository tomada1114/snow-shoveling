#!/usr/bin/env python3
"""ランナーを得られずに打ち切られた CI の job だけを、走らせ直す。標準ライブラリと gh だけで動く。

使い方: python3 scripts/retry_unstarted_jobs.py OWNER/NAME RUN_ID [--dry-run]

GitHub は、空いた Mac を 15 分以内に割り当てられないと、job を始める前に打ち切る。
その回で通らなかった job が全部これだったときだけ走らせ直し、終わるまで見て、
まだ割り当てられなければ繰り返す。1 つでも検査が落ちていたら何もしないので、
本当の失敗や、たまに落ちるテストを隠さない。

--dry-run は、走らせ直すかどうかを言うだけで、GitHub に書き込まない。
.github/workflows/retry-unstarted-jobs.yml が CI の終わりに呼ぶ。

終了コード: 0 は走らせ直しが要らなくなった、1 は最後の回まで割り当てられなかったか
gh の失敗、2 は使い方の誤り。
"""

import argparse
import json
import subprocess
import sys
import time
from urllib.parse import quote

MAX_ATTEMPTS = 5
POLL_SECONDS = 30
READ_TRIES = 3
OK = {"success", "skipped", "neutral"}
# GitHub が、割り当てられなかった job に付ける注釈の一部。新しい push に
# 止められた job も「始まる前の cancelled」になるので、この文で見分ける。
NOT_ACQUIRED = "was not acquired by Runner"


class RetryError(Exception):
    """読んだ人が次にすることまで書いた失敗。"""


def call_gh(path, method="GET"):
    # 長く見ている間の一時的な通信の失敗で止まらないよう、読み取りだけは繰り返す。
    tries = READ_TRIES if method == "GET" else 1
    for remaining in reversed(range(tries)):
        result = subprocess.run(
            ["gh", "api", "--method", method, path], capture_output=True, text=True
        )
        if result.returncode == 0:
            return json.loads(result.stdout) if result.stdout.strip() else None
        if remaining:
            time.sleep(5)
    raise RetryError(
        f"失敗: gh api --method {method} {path}\n{result.stderr.strip()}\n"
        "権限（actions: write、checks: read）と、run の番号を確かめる"
    )


def never_started(repository, job, api):
    if job["conclusion"] != "cancelled" or job["runner_id"]:
        return False
    annotations = api(f"repos/{repository}/check-runs/{job['id']}/annotations")
    return any(NOT_ACQUIRED in annotation["message"] for annotation in annotations)


def unstarted_jobs(repository, run_id, attempt, api):
    """走らせ直してよい job の名前。検査の失敗が混ざっていれば空。"""
    path = f"repos/{repository}/actions/runs/{run_id}/attempts/{attempt}/jobs?per_page=100"
    not_ok = [job for job in api(path)["jobs"] if job["conclusion"] not in OK]
    if all(never_started(repository, job, api) for job in not_ok):
        return [job["name"] for job in not_ok]
    return []


def superseded(repository, run, api):
    """同じ pull request に新しい run があるか。古い方を走らせ直すと、新しい方を止めてしまう。"""
    if run["event"] != "pull_request":
        return False
    newest = api(
        f"repos/{repository}/actions/workflows/{run['workflow_id']}/runs"
        f"?event=pull_request&branch={quote(run['head_branch'], safe='')}&per_page=1"
    )["workflow_runs"]
    return bool(newest) and newest[0]["id"] != run["id"]


def finished_run(repository, run_id, after, api, sleep):
    """after 回目より後の回が終わるまで待つ。"""
    while True:
        run = api(f"repos/{repository}/actions/runs/{run_id}")
        if run["run_attempt"] > after and run["status"] == "completed":
            return run
        sleep(POLL_SECONDS)


def watch(repository, run_id, api, sleep=time.sleep, dry_run=False):
    """走らせ直しが要らなくなるまで見て、したことを 1 行ずつ返す。"""
    attempt = 0
    while True:
        run = finished_run(repository, run_id, attempt, api, sleep)
        attempt = run["run_attempt"]
        names = unstarted_jobs(repository, run_id, attempt, api)
        if not names:
            yield f"{attempt} 回目: ランナー待ちだけで止まった run ではない。何もしない"
            return
        waiting = ", ".join(names)
        if superseded(repository, run, api):
            yield f"{attempt} 回目: {waiting} は始まっていないが、新しい run がある。何もしない"
            return
        if dry_run:
            yield f"{attempt} 回目: {waiting} は始まっていない。走らせ直す対象"
            return
        if attempt >= MAX_ATTEMPTS:
            raise RetryError(
                f"{attempt} 回とも、GitHub がランナーを割り当てなかった: {waiting}\n"
                f"コードの失敗ではない。時間を置いて `gh run rerun {run_id} --failed` を実行する"
            )
        yield f"{attempt} 回目: {waiting} は始まっていない。走らせ直す"
        api(f"repos/{repository}/actions/runs/{run_id}/rerun-failed-jobs", method="POST")


def main():
    parser = argparse.ArgumentParser(description="ランナーを得られなかった job だけを走らせ直す")
    parser.add_argument("repository", help="OWNER/NAME")
    parser.add_argument("run_id", type=int)
    parser.add_argument("--dry-run", action="store_true", help="GitHub に書き込まない")
    arguments = parser.parse_args()
    try:
        for line in watch(
            arguments.repository, arguments.run_id, call_gh, dry_run=arguments.dry_run
        ):
            print(line, flush=True)
    except RetryError as error:
        print(error, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
