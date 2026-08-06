import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SKILL = ROOT / "skills" / "engifoundry-audit" / "SKILL.md"
ORCH = ROOT / "skills" / "engifoundry-orch" / "SKILL.md"
ROUTER = ROOT / "skills" / "engifoundry-router" / "SKILL.md"


class AuditContractTests(unittest.TestCase):
    def test_audit_requires_complete_configuration(self):
        content = SKILL.read_text()
        self.assertIn("only after complete Initialization", content)
        self.assertIn("Unconfigured fallback uses the equivalent Router boundary", content)

    def test_audit_is_classification_only(self):
        content = SKILL.read_text()
        self.assertIn("only to classify new work", content)
        self.assertIn("does not execute, plan, split Jobs, edit files", content)
        self.assertIn("write durable records", content)

    def test_audit_has_four_small_results(self):
        content = SKILL.read_text()
        self.assertIn("as `inline`, `direct`, `package`, or `blocked`", content)
        self.assertNotIn("Return only", content)
        self.assertNotIn('"status"', content)
        self.assertIn("Ordinary uncertainty, difficulty, duration, or failed attempts", content)
        self.assertIn("inaccessible objective or invalid required input", content)

    def test_project_relevance_limits_the_classification_domain(self):
        content = SKILL.read_text()
        self.assertIn("## Project Relevance", content)
        self.assertIn("applicability boundary for every classification", content)
        self.assertIn("current working directory", content)
        self.assertIn("do not establish relevance by themselves", content)
        self.assertIn("targets another project or has no material relationship", content)
        self.assertIn("outside this classification domain", content)
        self.assertIn("all inapplicable", content)
        self.assertIn("explicit user request", content)
        self.assertIn("overrides this boundary", content)
        self.assertIn("precedence over persistence value, execution topology, and configured preferences", content)
        self.assertNotIn("return `bypass`", content.lower())

    def test_inline_is_selected_by_persistence_value_without_records(self):
        content = SKILL.read_text()
        self.assertIn("PAK has material persistence value", content)
        self.assertIn("requirement, recovery, coordination, or acceptance record", content)
        self.assertIn("Existing PAK, commit, issue, or release identity", content)
        self.assertIn("Inline is a judgment, not a checklist", content)
        self.assertIn("without Orch or durable EngiFoundry records", content)

    def test_package_facts_override_preferences(self):
        content = SKILL.read_text()
        for fact in (
            "explicitly requests full Package",
            "Executor delegation",
            "independently acceptable outcomes",
            "separate responsibility or approval",
            "cross-session or human handoff",
        ):
            self.assertIn(fact, content)
        for preference in ("package-first", "balanced", "direct-first"):
            self.assertIn(f"`{preference}`", content)

    def test_multi_step_is_not_itself_a_package_reason(self):
        content = SKILL.read_text()
        self.assertIn("one goal, one controlling execution unit, and one overall acceptance boundary", content)
        self.assertIn("many ordered steps", content)
        self.assertIn("independent outcome, acceptance, and Review value", content)

    def test_risk_strengthens_controls_without_forcing_topology(self):
        content = SKILL.read_text()
        self.assertIn("Risk strengthens safeguards and evidence", content)
        self.assertIn("release, migration, destructive, and delivery risk", content)
        self.assertIn("require `package` only when a single direct execution unit cannot reliably contain them", content)
        for operation in ("commit", "push", "tag", "publish", "release", "rollback"):
            self.assertIn(operation, content)

    def test_atomic_publication_can_remain_direct(self):
        content = SKILL.read_text()
        self.assertIn("repository and publication operations", content)
        self.assertIn("Their number, risk, or sequencing does not make them independent Jobs", content)

    def test_direct_still_creates_a_pak_record(self):
        content = SKILL.read_text()
        self.assertIn("minimal PAK", content)
        self.assertNotIn("without Package artifacts", content)

    def test_direct_is_a_declared_non_node_destination(self):
        audit = SKILL.read_text()
        orch = ORCH.read_text()
        router = ROUTER.read_text()
        self.assertIn("before controlling-Agent action", audit)
        self.assertIn("controlling Agent executes direct work", audit)
        self.assertIn("A possible Review, stronger evidence, or recovery checkpoint", audit)
        self.assertIn("implements it under Router Group Rules", orch)
        self.assertIn("closes it through Verify", orch)
        self.assertIn("Minimal PAK direct action", router)
        self.assertIn("declared non-Node destination", router)


if __name__ == "__main__":
    unittest.main()
