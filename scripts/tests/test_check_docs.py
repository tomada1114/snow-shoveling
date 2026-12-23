import json
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

from check_docs import check  # noqa: E402

SKILL = "---\nname: scooping\ndescription: Scoop snow.\n---\n\n# Scoop\n"


class CheckDocsTest(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.root = Path(directory.name).resolve()
        self.write("AGENTS.md", "[scooping](.agents/skills/scooping/SKILL.md)\n")
        self.write("docs/design.md", "# 設計\n\n## 雪は 2 種類【案】\n")
        self.write(".agents/skills/scooping/SKILL.md", SKILL)
        case = {"skills": ["scooping"], "query": "q", "expected_behavior": ["b"]}
        self.write(".agents/skills/scooping/evals/evals.json", json.dumps([case]))
        (self.root / ".claude/skills").mkdir(parents=True)
        self.link = self.root / ".claude/skills/scooping"
        self.link.symlink_to("../../.agents/skills/scooping")

    def write(self, name, text):
        path = self.root / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding="utf-8")

    def assert_problem(self, expected):
        problems = check(self.root)
        self.assertEqual(len(problems), 1, problems)
        self.assertIn(expected, problems[0])

    def test_consistent_repository_has_no_problem(self):
        self.write("docs/a.md", "[x](design.md#雪は-2-種類案) [y](https://example.com/z)\n")
        self.assertEqual(check(self.root), [])

    def test_missing_file(self):
        self.write("docs/a.md", "[x](gone.md)\n")
        self.assert_problem("docs/a.md:1: リンク先が無い")

    def test_missing_heading(self):
        self.write("docs/a.md", "[x](design.md#雪は-3-種類案)\n")
        self.assert_problem("見出しが無い")

    def test_code_block_is_ignored(self):
        self.write("docs/a.md", "```\n[x](gone.md)\n```\n")
        self.assertEqual(check(self.root), [])

    def test_missing_symlink(self):
        self.link.unlink()
        self.assert_problem("symlink が無い")

    def test_leftover_symlink(self):
        (self.root / ".claude/skills/old").symlink_to("../../.agents/skills/old")
        self.assert_problem("元のスキルが無い")

    def test_skill_missing_from_guide(self):
        self.write("AGENTS.md", "# 案内\n")
        self.assert_problem("スキルの表に scooping が無い")

    def test_name_must_match_folder(self):
        self.write(".agents/skills/scooping/SKILL.md", SKILL.replace("name: scooping", "name: pulling"))
        self.assert_problem("name がフォルダ名と違う")

    def test_unexpected_frontmatter_key(self):
        self.write(".agents/skills/scooping/SKILL.md", SKILL.replace("name:", "model: x\nname:"))
        self.assert_problem("frontmatter")

    def test_skill_must_not_mention_the_games_documents(self):
        self.write(".agents/skills/scooping/SKILL.md", SKILL + "Read `docs/design.md` first.\n")
        self.assert_problem("スキルは docs/ を参照しない")

    def test_skill_links_stay_among_skills(self):
        self.write(".agents/skills/scooping/SKILL.md", SKILL + "[x](../../../AGENTS.md)\n")
        self.assert_problem("スキルの外へのリンク")

    def test_skill_may_link_to_its_own_reference(self):
        self.write(".agents/skills/scooping/references/more.md", "# More\n")
        self.write(".agents/skills/scooping/SKILL.md", SKILL + "[x](references/more.md)\n")
        self.assertEqual(check(self.root), [])

    def test_broken_evals(self):
        self.write(".agents/skills/scooping/evals/evals.json", "[]")
        self.assert_problem("evals.json の形が違う")


if __name__ == "__main__":
    unittest.main()
