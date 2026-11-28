import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
AUDIT = ROOT / "skills" / "engifoundry-audit" / "SKILL.md"
CONSTITUTION = ROOT / "skills/engifoundry/references/constitution.md"


class AuditContractTests(unittest.TestCase):
    def test_two_levels_with_handoff_for_large_important_or_requested_work(self):
        rules = AUDIT.read_text()
        self.assertEqual(
            [line.split("**")[1] for line in rules.splitlines() if line.startswith("- **")],
            ["DIRECT", "HANDOFF_NODE"],
        )
        self.assertIn("small and medium tasks", rules)
        self.assertIn("larger tasks, important milestones, or an explicit request for a handoff", rules)
        self.assertIn("only after the project completes Init", rules)

    def test_direct_quality_and_limits(self):
        rules = CONSTITUTION.read_text().split("## DIRECT", 1)[1]
        self.assertIn("改动边界清晰", rules)
        self.assertIn("用注释说明不易看出的意图和限制", rules)
        self.assertIn("现有实现直接复用，按实际需要考虑扩展", rules)
        self.assertIn("遇到不合理的要求或外部限制", rules)
        self.assertIn("有可靠且符合授权范围的做法就采用", rules)


if __name__ == "__main__":
    unittest.main()
