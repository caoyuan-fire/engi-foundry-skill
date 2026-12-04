import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
ENTRY = ROOT / "skills" / "engifoundry" / "SKILL.md"


class EntryContractTests(unittest.TestCase):
    def test_configured_project_always_loads_router(self):
        content = ENTRY.read_text()
        self.assertIn("If it exists, read `engifoundry-router/SKILL.md`", content)

    def test_unconfigured_initialization_requires_explicit_intent(self):
        content = ENTRY.read_text()
        self.assertIn("initialize, scaffold, onboard, connect, migrate, or upgrade", content)
        self.assertIn("load `engifoundry-init/SKILL.md`", content)
        self.assertIn("Initialization language without an explicit EngiFoundry identifier", content)

    def test_hosts_that_load_only_entry_can_find_the_bundled_constitution(self):
        self.assertIn("references/constitution.md", ENTRY.read_text())
        self.assertTrue((ENTRY.parent / "references/constitution.md").is_file())
        self.assertIn("follow", ENTRY.read_text().lower())

    def test_uninitialized_coding_uses_direct_without_router_or_explicit_invocation(self):
        content = ENTRY.read_text()
        self.assertIn("apply the Constitution's uninitialized-workspace rule", content)
        self.assertIn("Coding work also uses the DIRECT standards", content)
        self.assertIn("even without an explicit EngiFoundry request", content)
        self.assertIn("without loading the Router or recording an EngiFoundry task", content)
        self.assertNotIn("unconfigured fallback mode", content)

    def test_fourth_constitution_rule_scopes_handoff_and_direct(self):
        constitution = (ENTRY.parent / "references/constitution.md").read_text()
        rule = next(line for line in constitution.splitlines() if line.startswith("4. "))
        self.assertIn("未完成 EngiFoundry Init", rule)
        self.assertNotIn("只遵守本宪法", rule)
        self.assertIn("始终不启用 **HANDOFF_NODE**", rule)
        self.assertIn("Coding 工程任务自动附加下文的 [**DIRECT** 规则](#direct)", rule)


if __name__ == "__main__":
    unittest.main()
