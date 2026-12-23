#!/usr/bin/env python3
"""文書とスキルのつながりを点検する。標準ライブラリだけで動く。

使い方: python3 scripts/check_docs.py [リポジトリの場所]

見る物: 相対リンクと見出しへのリンク、スキルの frontmatter、
.claude/skills の symlink、AGENTS.md のスキル一覧、evals の形、
スキルが docs/ やスキルの外のファイルを参照していないこと。
文書どうしの数字の食い違いは見つけられない。
"""

import json
import re
import sys
from pathlib import Path
from urllib.parse import unquote

LINK = re.compile(r"\[([^\]]*)\]\(([^)\s]+)\)")
HEADING = re.compile(r"^#{1,6}\s+(.+?)\s*#*$")
MAX_DESCRIPTION = 1024


def prose_lines(text):
    """コードブロックの外の行だけを、行番号と一緒に返す。"""
    fenced = False
    for number, line in enumerate(text.splitlines(), 1):
        if line.lstrip().startswith("```"):
            fenced = not fenced
        elif not fenced:
            yield number, line


def anchors(text):
    """GitHub と同じ作り方で、見出しのアンカーを集める。"""
    seen, result = {}, set()
    for _, line in prose_lines(text):
        match = HEADING.match(line)
        if not match:
            continue
        title = LINK.sub(r"\1", match.group(1))
        slug = re.sub(r"[^\w\- ]", "", title.lower()).replace(" ", "-")
        count = seen.get(slug, 0)
        seen[slug] = count + 1
        result.add(f"{slug}-{count}" if count else slug)
    return result


def markdown_files(root):
    files = [root / "AGENTS.md", root / "README.md"]
    files += sorted((root / "docs").rglob("*.md"))
    files += sorted((root / ".agents" / "skills").rglob("*.md"))
    return [path for path in files if path.is_file()]


def check_links(root):
    for path in markdown_files(root):
        for number, line in prose_lines(path.read_text(encoding="utf-8")):
            for _, target in LINK.findall(line):
                if re.match(r"[a-z][a-z0-9+.-]*:", target, re.I):
                    continue
                name, _, fragment = unquote(target).partition("#")
                where = f"{path.relative_to(root)}:{number}"
                linked = path.parent / name if name else path
                if not linked.exists():
                    yield f"{where}: リンク先が無い: {target}"
                elif fragment and linked.suffix == ".md":
                    if fragment not in anchors(linked.read_text(encoding="utf-8")):
                        yield f"{where}: 見出しが無い: {target}"


def check_independence(root):
    """スキルは次のゲームにそのままコピーするので、このゲームの文書に頼らせない。"""
    source = (root / ".agents" / "skills").resolve()
    for path in sorted(source.rglob("*.md")):
        for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
            where = f"{path.relative_to(root)}:{number}"
            if "docs/" in line:
                yield f"{where}: スキルは docs/ を参照しない"
                continue
            for _, target in LINK.findall(line):
                name = unquote(target).partition("#")[0]
                if re.match(r"[a-z][a-z0-9+.-]*:", target, re.I) or not name:
                    continue
                if not (path.parent / name).resolve().is_relative_to(source):
                    yield f"{where}: スキルの外へのリンク: {target}"


def frontmatter(text):
    """1 行ずつの `key: value` だけを読む。閉じていなければ None。"""
    lines = text.splitlines()
    if not lines or lines[0] != "---" or "---" not in lines[1:]:
        return None
    fields = {}
    for line in lines[1 : lines.index("---", 1)]:
        key, separator, value = line.partition(":")
        if not separator or key != key.strip() or key in fields:
            return None
        fields[key] = value.strip()
    return fields


def check_skills(root):
    source = root / ".agents" / "skills"
    links = root / ".claude" / "skills"
    names = {path.name for path in source.iterdir() if path.is_dir()} if source.is_dir() else set()
    guide = root / "AGENTS.md"
    guide_text = guide.read_text(encoding="utf-8") if guide.is_file() else ""

    for name in sorted(names):
        label = f".agents/skills/{name}"
        skill = source / name / "SKILL.md"
        if not skill.is_file():
            yield f"{label}: SKILL.md が無い"
            continue
        yield from check_frontmatter(skill, name, label)
        if f"]({label}/SKILL.md)" not in guide_text:
            yield f"AGENTS.md: スキルの表に {name} が無い"
        link = links / name
        if not link.is_symlink() or link.resolve() != (source / name).resolve():
            yield f".claude/skills/{name}: {label} への symlink が無い"
        yield from check_evals(source / name / "evals" / "evals.json", name, label)

    if links.is_dir():
        for path in sorted(links.iterdir()):
            if not path.name.startswith(".") and path.name not in names:
                yield f".claude/skills/{path.name}: 元のスキルが無い"


def check_frontmatter(skill, name, label):
    fields = frontmatter(skill.read_text(encoding="utf-8"))
    if fields is None or set(fields) != {"name", "description"}:
        yield f"{label}: frontmatter は 1 行ずつの name と description だけにする"
        return
    description = fields["description"]
    if fields["name"] != name:
        yield f"{label}: name がフォルダ名と違う: {fields['name']}"
    if not description or len(description) > MAX_DESCRIPTION:
        yield f"{label}: description は 1〜{MAX_DESCRIPTION} 文字にする"
    if ": " in description:
        yield f"{label}: description に「: 」があると YAML として読めない"


def check_evals(path, name, label):
    if not path.is_file():
        yield f"{label}: evals/evals.json が無い"
        return
    try:
        cases = json.loads(path.read_text(encoding="utf-8"))
        valid = bool(cases) and all(
            case["skills"] == [name] and case["query"] and case["expected_behavior"]
            for case in cases
        )
    except (ValueError, KeyError, TypeError):
        valid = False
    if not valid:
        yield f"{label}: evals.json の形が違う（skills、query、expected_behavior）"


def check(root):
    return [*check_links(root), *check_independence(root), *check_skills(root)]


def main(arguments):
    root = Path(arguments[0]) if arguments else Path(__file__).resolve().parent.parent
    problems = check(root.resolve())
    for problem in problems:
        print(problem, file=sys.stderr)
    print(f"{len(problems)} 件の問題" if problems else "文書とスキルのつながりに問題なし")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
