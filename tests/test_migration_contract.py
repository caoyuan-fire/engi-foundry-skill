import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
ENTRY = ROOT / "skills" / "engifoundry" / "SKILL.md"
INIT = ROOT / "skills" / "engifoundry-init" / "SKILL.md"
MIGRATION = INIT.parent / "references" / "migration.md"


class MigrationContractTests(unittest.TestCase):
    def test_migration_requires_explicit_intent(self):
        self.assertIn("migrate, or upgrade", ENTRY.read_text())
        self.assertIn("explicit migration or upgrade request", INIT.read_text())
        self.assertIn("only for an explicit request to migrate or upgrade", MIGRATION.read_text())

    def test_migration_uses_core_scaffold_and_preserves_existing_records(self):
        rules = MIGRATION.read_text()
        self.assertIn("The current entry is `engifoundry.config.json`", rules)
        self.assertIn("Leave surplus legacy fields and directories alone", rules)
        self.assertIn("Keep existing task records and artifacts where they are", rules)
        self.assertIn("Run scaffold `check`", rules)
        self.assertNotIn("packageRoot", rules)


if __name__ == "__main__":
    unittest.main()
