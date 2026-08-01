import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SKILL = ROOT / "skills" / "engifoundry-verify" / "SKILL.md"
CONTRACT = ROOT / "skills" / "engifoundry-verify" / "references" / "contracts.md"


class VerifyNodeContractTests(unittest.TestCase):
    def test_verify_supports_unconfigured_direct_defaults(self):
        content = SKILL.read_text()
        self.assertIn("Router-authorized unconfigured fallback direct path", content)
        self.assertIn("default `.engifoundry/packages/`", content)
        self.assertIn("`.engifoundry/artifacts/verification/`", content)
        self.assertIn("do not require configuration", content)

    def test_verify_supports_direct_closure_and_package_goal(self):
        content = SKILL.read_text()
        self.assertIn("mandatory final requirement-contract acceptance gate", content)
        self.assertIn("Qualified", content)
        self.assertIn("No drift", content)
        self.assertIn("Acceptable", content)
        self.assertIn("verifies the complete PAK goal rather than individual Job steps", content)
        self.assertIn("execution.status: jobs-completed", content)

    def test_result_semantics_are_mode_specific(self):
        skill = SKILL.read_text()
        contract = CONTRACT.read_text()
        self.assertIn("For Package verification, never write `pass`", skill)
        self.assertIn("`verified`: every requirement is satisfied", skill)
        self.assertIn("this is final acceptance", skill)
        self.assertIn("verified-available", contract)
        self.assertNotIn('"result": "pass"', contract)
        self.assertIn("This is not approval or delivery", contract)

    def test_direct_test_and_review_are_evidence_choices(self):
        content = SKILL.read_text()
        self.assertIn("Test is evidence, not a mandatory ritual", content)
        self.assertIn("real runtime, emulator, device", content)
        self.assertIn("focused unit or regression test", content)
        self.assertIn("optional direct Review", content)
        self.assertIn("Review absence is never a gap", content)

    def test_record_is_immutable_and_minimal(self):
        content = CONTRACT.read_text()
        self.assertIn("Never overwrite or renumber an earlier attempt", content)
        self.assertIn("Omit `findings` and `extension` for `verified-available`", content)
        for forbidden in ("raw streams", "routine progress", "approval decisions"):
            self.assertIn(forbidden, content)

    def test_continuation_is_fact_driven(self):
        content = SKILL.read_text()
        self.assertIn("`verified-available` lets the Agent read Deliver", content)
        self.assertIn("`extension-required` lets the Agent read Orch", content)
        self.assertIn("`rejected` is terminal", content)
        self.assertIn("`blocked` is terminal", content)

    def test_verify_synthesizes_instead_of_repeating_review(self):
        content = SKILL.read_text()
        self.assertIn("Synthesize every Job conclusion", content)
        self.assertIn("repeat Job Review", content)

    def test_verify_preserves_the_recorded_operating_boundary(self):
        content = SKILL.read_text()
        self.assertIn("recorded operating assumptions", content)
        self.assertIn("required baseline checks", content)
        self.assertIn("Expanded scale, concurrency, threat, availability, or usage scenarios", content)
        self.assertIn("evidence invalidates a recorded assumption", content)
        self.assertIn("Reuse current valid evidence", content)
        self.assertIn("minimum missing PAK-level check", content)

    def test_extension_is_exactly_once_and_one_job(self):
        skill = SKILL.read_text()
        contract = CONTRACT.read_text()
        self.assertIn("exactly one appended Job", skill)
        self.assertIn("must not return `extension-required` again", skill)
        self.assertIn('"extensionUsed": true', contract)
        self.assertIn("one complete extension specification", contract)

    def test_verify_does_not_rework_completed_jobs(self):
        content = SKILL.read_text()
        self.assertIn("does not implement, revise contracts, repeat Job Review", content)
        self.assertIn("or reopen or rewrite completed Job states", content)
        self.assertIn("rejects the execution chain", content)


if __name__ == "__main__":
    unittest.main()
