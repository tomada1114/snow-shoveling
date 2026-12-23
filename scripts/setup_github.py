#!/usr/bin/env python3
"""GitHub 側の設定を、このリポジトリのファイルに合わせる。標準ライブラリと gh だけで動く。

使い方: python3 scripts/setup_github.py

送る先は、このリポジトリの origin。何度走らせても同じ結果になる。変える物:
  - 設定: マージしたブランチを消す、使わない Wiki を閉じる、依存の警告と修正、脆弱性の非公開の報告
  - ラベル: .github/labels.json の物を作るか直す。書いていないラベルは消さない
  - main の保護: .github/rulesets/main.json

保護を入れると main へ直接 push できなくなる。必須にした CI の job が、main で一度
通ってから走らせる。管理者の gh で手で走らせる物で、CI や hook からは呼ばない。

終了コード: 0 は成功、1 はファイルの誤りか gh の失敗、2 は使い方の誤り。
"""

import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SECURITY_FEATURES = (
    "vulnerability-alerts",
    "automated-security-fixes",
    "private-vulnerability-reporting",
)


class SetupError(Exception):
    """読んだ人が次にすることまで書いた失敗。"""


def run_gh(arguments, body=None):
    text = None if body is None else json.dumps(body)
    try:
        result = subprocess.run(
            ["gh", *arguments], input=text, capture_output=True, text=True, cwd=ROOT
        )
    except FileNotFoundError:
        raise SetupError("gh が見つからない。GitHub CLI を入れて `gh auth login` を実行する")
    if result.returncode != 0:
        raise SetupError(
            f"失敗: gh {' '.join(arguments)}\n{result.stderr.strip()}\n"
            "管理者のアカウントかを `gh auth status` で確かめて、もう一度走らせる"
        )
    return result.stdout


def read_json(path):
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError) as error:
        raise SetupError(f"{path}: JSON として読めない: {error}")


def label_problems(labels):
    if not isinstance(labels, list) or not labels:
        return ["ラベルが 1 つも無い"]
    problems = []
    for number, label in enumerate(labels, 1):
        label = label if isinstance(label, dict) else {}
        if not label.get("name"):
            problems.append(f"{number} 番目: name が無い")
        if not re.fullmatch(r"[0-9a-f]{6}", str(label.get("color", ""))):
            problems.append(f"{number} 番目: color は # なしの小文字 16 進 6 桁にする")
        if not 0 < len(label.get("description", "")) <= 100:
            problems.append(f"{number} 番目: description は 1〜100 文字にする")
    return problems


def setup(root, gh=run_gh):
    """ファイルを全部確かめてから、GitHub に送る。したことを 1 行ずつ返す。"""
    labels_file = root / ".github" / "labels.json"
    labels = read_json(labels_file)
    ruleset = read_json(root / ".github" / "rulesets" / "main.json")
    problems = label_problems(labels)
    if problems:
        raise SetupError("\n".join(f"{labels_file}: {problem}" for problem in problems))

    repo = gh(["repo", "view", "--json", "nameWithOwner", "--jq", ".nameWithOwner"]).strip()
    api = f"repos/{repo}"

    def send(method, path, body=None):
        extra = [] if body is None else ["--input", "-"]
        gh(["api", "--method", method, path, *extra], body)

    send("PATCH", api, {"delete_branch_on_merge": True, "has_wiki": False})
    for feature in SECURITY_FEATURES:
        send("PUT", f"{api}/{feature}")
    yield f"{repo}: 設定をそろえた"

    for label in labels:
        gh([
            "label", "create", label["name"], "--repo", repo, "--force",
            "--color", label["color"], "--description", label["description"],
        ])
    yield f"{repo}: ラベル {len(labels)} 個をそろえた"

    query = f'.[] | select(.name == "{ruleset["name"]}") | .id'
    found = gh(["api", f"{api}/rulesets?includes_parents=false&per_page=100", "--jq", query])
    if found.split():
        send("PUT", f"{api}/rulesets/{found.split()[0]}", ruleset)
    else:
        send("POST", f"{api}/rulesets", ruleset)
    yield f"{repo}: {ruleset['name']} の保護をそろえた"


def main():
    if len(sys.argv) > 1:
        print(f"知らない引数: {' '.join(sys.argv[1:])}", file=sys.stderr)
        print("使い方: python3 scripts/setup_github.py", file=sys.stderr)
        return 2
    try:
        for line in setup(ROOT):
            print(line)
    except SetupError as error:
        print(f"setup_github: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
