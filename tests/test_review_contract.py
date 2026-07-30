import json
import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SKILL = ROOT / "skills" / "engifoundry-review" / "SKILL.md"
CONTRACT = ROOT / "skills" / "engifoundry-review" / "references" / "contracts.md"


class ReviewContractTests(unittest.TestCase):
    def test_direct_review_is_optional_and_requirement_first(self):
        content = SKILL.read_text()
        self.assertIn("## Direct Review Profile", content)
        self.assertIn("Review is optional", content)
        self.assertIn("first priority is whether the requested result is satisfied", content)
        self.assertIn("absence never blocks direct closure", content)
        self.assertIn("Verify remains mandatory", content)

    def test_review_requires_clean_context(self):
        content = SKILL.read_text()
        self.assertIn("genuinely fresh context", content)
        self.assertIn("did not perform the reviewed work", content)
        self.assertIn("same model as the producer is acceptable", content)

    def test_reviewer_protocol_locks_worker_identity_and_zero_delegation(self):
        skill = SKILL.read_text()
        contract = CONTRACT.read_text()
        for value in (
            "engifoundry.reviewer-task/v1",
            "reviewer-worker",
            '"controllerOwned": true',
            '"delegationDepth": 1',
            '"childAgentBudget": 0',
            "ENGIFOUNDRY_REVIEWER_TASK_V1",
            "structured-json",
            "text-envelope",
            "engifoundry.reviewer-handback/v1",
        ):
            self.assertIn(value, skill + contract)
        self.assertIn('"delegated": false', contract)
        self.assertIn('"controlActions": []', contract)
        self.assertIn("reviewer-role-violation", skill)
        self.assertIn("must not arrange another Review", skill)
        self.assertIn("controlling Agent writes the canonical Review record", skill)

    def test_reviewer_task_embeds_complete_handback_schema(self):
        contract = CONTRACT.read_text()
        task_protocol = contract.split("## Reviewer Task Protocol", 1)[1].split("## Reviewer Handback", 1)[0]
        envelope = json.loads(task_protocol.split("```json", 1)[1].split("```", 1)[0])
        schema = envelope["handback"]["schema"]
        self.assertEqual(schema["type"], "object")
        self.assertFalse(schema["additionalProperties"])
        self.assertTrue(set(schema["required"]).issubset(schema["properties"]))
        self.assertIn('"schema": {', task_protocol)
        self.assertIn('"additionalProperties": false', task_protocol)
        for field in (
            "protocol", "role", "subject", "result", "evidenceRefs", "findings",
            "delegated", "controlActions", "exceptions",
        ):
            self.assertIn(f'"{field}"', task_protocol)
        self.assertIn('"required": [', task_protocol)
        self.assertIn('"const": "engifoundry.reviewer-handback/v1"', task_protocol)
        self.assertIn('"const": "reviewer-worker"', task_protocol)
        self.assertIn('"const": false', task_protocol)
        self.assertIn('"maxItems": 0', task_protocol)
        self.assertIn("self-contained", task_protocol)
        self.assertIn("format-only reference is invalid", SKILL.read_text())

    def test_reviewer_selection_uses_complete_project_config(self):
        content = SKILL.read_text()
        self.assertIn("## Reviewer Selection", content)
        self.assertIn("complete project-owned Executor configuration", content)
        self.assertIn("complete schema referenced by its `schemaRef`", content)
        self.assertIn("Use the configured `reviewer`", content)
        self.assertIn("inspect the complete primary subject and evidence", content)
        self.assertIn("never replace it with a host-native subagent", content)

    def test_reviewer_fallback_does_not_enable_conclusion_shopping(self):
        content = SKILL.read_text()
        self.assertIn("Objective unavailability before a conclusion", content)
        self.assertIn("`pass` and `rework-required` are conclusions", content)
        self.assertIn("never repeat Review to seek a preferred result", content)
        self.assertIn("A new Review requires a changed subject", content)

    def test_review_is_rules_without_program_interface(self):
        self.assertFalse((SKILL.parent / "scripts").exists())
        content = SKILL.read_text()
        self.assertNotIn("apply-review", content)
        self.assertNotIn("permission", content.lower())

    def test_review_supports_all_engifoundry_subjects(self):
        content = SKILL.read_text()
        for value in ("Planning", "Job", "Other durable output"):
            self.assertIn(value, content)
        for result in ("`pass`", "`rework-required`", "`blocked`"):
            self.assertIn(result, content)

    def test_blocked_has_a_factual_floor(self):
        skill = SKILL.read_text()
        contract = CONTRACT.read_text()
        self.assertIn("no safe correction can satisfy the current authorized contract", skill)
        self.assertIn("exact user decision required", skill)
        self.assertIn("even when its correction is not yet known", skill)
        self.assertIn("repeated failed attempts alone", skill)
        self.assertIn("why no safe correction fits the current authorized contract", contract)
        self.assertIn("For Review unavailability", contract)

    def test_only_blocking_findings_require_rework(self):
        skill = SKILL.read_text()
        contract = CONTRACT.read_text()
        self.assertIn("at least one unresolved blocking finding", skill)
        self.assertIn('"blocking": true', contract)
        self.assertIn('"blocking": false', contract)
        self.assertIn("non-blocking quality findings", skill)
        self.assertIn("contractRefs", contract)
        self.assertIn("`blocking: true` does not itself mean `blocked`", skill)

    def test_quality_review_stays_inside_the_operating_boundary(self):
        skill = SKILL.read_text()
        contract = CONTRACT.read_text()
        self.assertIn("Review pursues higher quality", skill)
        self.assertIn("configured lint", skill)
        self.assertIn("bounded quality refinements", skill)
        self.assertIn("reachable under the recorded operating assumptions", skill)
        self.assertIn("generic possibility is insufficient", skill)
        self.assertIn("assumptions outside the recorded boundary cannot block", skill)
        self.assertIn("contract acceptance and required baseline checks are satisfied", skill)
        self.assertIn("never justify `rework-required` or another Review on their own", skill)
        self.assertIn("identifies the recorded operating assumption", contract)

    def test_contract_satisfaction_controls_convergence(self):
        skill = SKILL.read_text()
        contract = CONTRACT.read_text()
        self.assertIn("observed reality can still be reconciled", skill)
        self.assertIn("stable, evidenced correction path immediately", skill)
        self.assertIn("keep investigating or debugging when one is not yet known", skill)
        self.assertIn("Conclude `pass` as soon as the blocking threshold is clear", skill)
        self.assertIn("no Review count or identifier limits correction", skill)
        self.assertIn("actual relevant change and fresh evidence", skill)
        self.assertIn("objective evidence that the contract cannot be reconciled", skill)
        self.assertIn("introduced by the correction", skill)
        self.assertIn("new evidence of a blocking contract breach", skill)
        self.assertIn("Identifiers record order only", contract)
        self.assertNotIn("two automatic rework rounds", skill + contract)
        self.assertNotIn("second correction Review", skill + contract)
        self.assertNotIn("automatic correction-round evidence", skill + contract)

    def test_attempts_are_immutable_and_minimal(self):
        content = CONTRACT.read_text()
        self.assertIn("Every attempt is immutable", content)
        self.assertIn('"kind": "subject"', content)
        self.assertIn("Finding kind is `subject` or `contract`", content)
        for forbidden in ("prompts", "reasoning", "raw streams", "long logs"):
            self.assertIn(forbidden, content)

    def test_review_defines_applicable_state_meanings(self):
        content = CONTRACT.read_text()
        self.assertIn("## State Meanings", content)
        self.assertIn("`planning.status: ready`", content)
        self.assertIn("Job `pending-review` with the pass `reviewRef`", content)
        self.assertNotIn("State Effects", content)


if __name__ == "__main__":
    unittest.main()
