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

    def test_unconfigured_actionable_work_loads_direct_fallback(self):
        content = ENTRY.read_text()
        self.assertIn("actionable engineering work without initialization intent", content)
        self.assertIn("load `engifoundry-router/SKILL.md` in unconfigured direct fallback mode", content)
        self.assertIn("never a prerequisite", content)
        self.assertIn("Merely discussing or asking about EngiFoundry is not actionable", content)


if __name__ == "__main__":
    unittest.main()
