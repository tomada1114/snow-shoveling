import json
import re
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

from setup_github import SetupError, label_problems, setup  # noqa: E402

REPOSITORY = Path(__file__).resolve().parents[2]
LABEL = {"name": "on hold", "color": "cccccc", "description": "Parked."}


class SetupGitHubTest(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.root = Path(directory.name)
        (self.root / ".github/rulesets").mkdir(parents=True)
        self.write("labels.json", [LABEL])
        self.write("rulesets/main.json", {"name": "main"})
        self.calls = []
        self.existing_ruleset = ""

    def write(self, name, value):
        (self.root / ".github" / name).write_text(json.dumps(value), encoding="utf-8")

    def gh(self, arguments, body=None):
        self.calls.append(arguments)
        if arguments[0] == "repo":
            return "someone/game\n"
        return self.existing_ruleset if "--jq" in arguments else ""

    def sent(self):
        return [(a[2], a[3]) for a in self.calls if a[:2] == ["api", "--method"]]

    def assert_refused(self, expected):
        with self.assertRaises(SetupError) as caught:
            list(setup(self.root, self.gh))
        self.assertIn(expected, str(caught.exception))
        self.assertEqual(self.calls, [], "誤りがあるときは GitHub に何も送らない")

    def test_bad_color_is_refused_before_any_call(self):
        self.write("labels.json", [LABEL, {**LABEL, "color": "#CCC"}])
        self.assert_refused("2 番目: color")

    def test_empty_label_list_is_refused(self):
        self.write("labels.json", [])
        self.assert_refused("ラベルが 1 つも無い")

    def test_broken_json_is_refused(self):
        (self.root / ".github/labels.json").write_text("[", encoding="utf-8")
        self.assert_refused("JSON として読めない")

    def test_missing_ruleset_is_refused(self):
        (self.root / ".github/rulesets/main.json").unlink()
        self.assert_refused("main.json")

    def test_creates_the_ruleset_when_there_is_none(self):
        list(setup(self.root, self.gh))
        self.assertIn(("POST", "repos/someone/game/rulesets"), self.sent())

    def test_updates_the_ruleset_when_it_exists(self):
        self.existing_ruleset = "42\n"
        list(setup(self.root, self.gh))
        self.assertIn(("PUT", "repos/someone/game/rulesets/42"), self.sent())
        self.assertNotIn(("POST", "repos/someone/game/rulesets"), self.sent())

    def test_label_name_with_a_space_stays_one_argument(self):
        list(setup(self.root, self.gh))
        labels = [a for a in self.calls if a[:2] == ["label", "create"]]
        self.assertEqual([a[2] for a in labels], ["on hold"])


class RepositoryFilesTest(unittest.TestCase):
    """.github/ のファイルどうしの食い違いを見つける。"""

    def read(self, name):
        return (REPOSITORY / ".github" / name).read_text(encoding="utf-8")

    def test_committed_labels_are_valid(self):
        self.assertEqual(label_problems(json.loads(self.read("labels.json"))), [])

    def test_required_checks_are_job_names_in_ci(self):
        # 無い job を必須にすると、どの pull request もマージできなくなる。
        rules = json.loads(self.read("rulesets/main.json"))["rules"]
        required = {
            check["context"]
            for rule in rules
            if rule["type"] == "required_status_checks"
            for check in rule["parameters"]["required_status_checks"]
        }
        jobs = set(re.findall(r"^    name: (.+)$", self.read("workflows/ci.yml"), re.M))
        self.assertTrue(required)
        self.assertEqual(required - jobs, set())

    def test_issue_forms_use_committed_labels(self):
        known = {label["name"] for label in json.loads(self.read("labels.json"))}
        forms = sorted((REPOSITORY / ".github/ISSUE_TEMPLATE").glob("*.yml"))
        self.assertTrue(forms)
        for form in forms:
            found = re.findall(r"^labels: \[(.+)\]$", form.read_text(encoding="utf-8"), re.M)
            self.assertEqual(len(found), 1, form.name)
            self.assertLessEqual(set(found[0].split(", ")), known, form.name)


if __name__ == "__main__":
    unittest.main()
