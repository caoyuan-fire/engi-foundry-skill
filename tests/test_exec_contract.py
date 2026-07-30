import json
import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SKILL = ROOT / "skills" / "engifoundry-exec" / "SKILL.md"
CONTRACT = ROOT / "skills" / "engifoundry-exec" / "references" / "contracts.md"


class ExecContractTests(unittest.TestCase):
    def test_executor_is_heavyweight_package_only(self):
        content = SKILL.read_text()
        self.assertIn("heavyweight `package` PAK", content)
        self.assertIn("direct` PAK is light work performed by the controlling Agent", content)
        self.assertIn("never enters Exec or uses the configured Executor", content)

    def test_skill_preserves_four_engineering_disciplines(self):
        content = SKILL.read_text()
        for rule in ("TDD", "Systematic debugging", "Review", "Verification before completion"):
            self.assertIn(rule, content)

    def test_result_contract_is_concise_and_separates_evidence(self):
        content = CONTRACT.read_text()
        for field in (
            '"executorId"',
            '"result"',
            '"changedAreas"',
            '"outputs"',
            '"reviewRef"',
            '"exceptions"',
        ):
            self.assertIn(field, content)
        for legacy_file in ("record.md", "verification.md", "review.md", "checkpoint.md", "handoff.md"):
            self.assertNotIn(legacy_file, content)

    def test_exceptions_are_conditional_and_fact_based(self):
        content = CONTRACT.read_text()
        self.assertIn("Add `exceptions` only when something exceptional occurred", content)
        self.assertIn("Each exception states an objective fact", content)

    def test_exec_cannot_complete_package_delivery(self):
        content = SKILL.read_text()
        self.assertIn("does not perform final Package verification or delivery while applying Exec", content)

    def test_job_approval_is_durable_and_rejectable(self):
        skill = SKILL.read_text()
        contract = CONTRACT.read_text()
        self.assertIn("`approval-pending`: current execution evidence and any required Review passed", skill)
        self.assertIn("User approval supplies the missing completion fact", skill)
        self.assertIn("recorded in `reworkFacts`", skill)
        self.assertIn("| `approval-pending` |", contract)
        self.assertIn("`user-rejected` exception", contract)

    def test_exec_continues_from_recorded_facts(self):
        content = SKILL.read_text()
        self.assertIn("`jobs-completed` is the fact that lets the Agent read Verify", content)
        self.assertNotIn("loaded for this turn", content)

    def test_rework_has_a_hard_upstream_invalidation_floor(self):
        skill = SKILL.read_text()
        contract = CONTRACT.read_text()
        self.assertIn("dependency alone never invalidates", skill)
        self.assertIn("violated its own contract", skill)
        self.assertIn("causal evidence", skill)
        self.assertIn("no separate reopen state", contract)

    def test_review_is_dynamic_but_clean_context_stays_required(self):
        skill = SKILL.read_text()
        contract = CONTRACT.read_text()
        self.assertIn("`reviewRequired`", skill)
        self.assertIn("genuinely fresh Reviewer", skill)
        self.assertIn('"reviewRequired": true', contract)
        self.assertIn("A Job with `reviewRequired: false`", contract)

    def test_rework_continuation_is_contract_driven(self):
        skill = SKILL.read_text()
        contract = CONTRACT.read_text()
        self.assertIn("governed by contract satisfaction", skill)
        self.assertIn("observed reality can still be reconciled", skill)
        self.assertIn("Follow a stable, evidenced correction path immediately", skill)
        self.assertIn("otherwise continue systematic debugging", skill)
        self.assertIn("objective evidence meets the `blocked` threshold", skill)
        self.assertIn("contract-required user or external fact is unavailable", skill)
        self.assertIn("bounded changes within allowed areas", skill)
        self.assertIn("has runnable verification", skill)
        self.assertIn("reason to investigate, not to interrupt", skill)
        self.assertIn("safe resolution requires a user-authorized contract", skill)
        self.assertIn("Repeated failed corrections alone do not establish", skill)
        self.assertIn("safe resolution requires a user-authorized contract", contract)
        self.assertNotIn("Under `full-auto`", skill)
        self.assertNotIn("two automatic rework rounds", skill + contract)

    def test_executor_has_minimum_invocation_and_liveness_rules(self):
        content = SKILL.read_text()
        self.assertIn("verified invocation", content)
        self.assertIn("Run bounded work from the project root", content)
        self.assertIn("running or quiet process is not unavailable", content)

    def test_executor_protocol_locks_worker_identity_and_zero_delegation(self):
        skill = SKILL.read_text()
        contract = CONTRACT.read_text()
        for value in (
            "engifoundry.executor-task/v1",
            "executor-worker",
            '"controllerOwned": true',
            '"delegationDepth": 1',
            '"childAgentBudget": 0',
            "ENGIFOUNDRY_EXECUTOR_TASK_V1",
            "structured-json",
            "text-envelope",
        ):
            self.assertIn(value, skill + contract)
        self.assertIn('"delegated": false', contract)
        self.assertIn('"controlActions": []', contract)
        self.assertIn("executor-role-violation", skill)
        self.assertIn("Never repair the prompt ad hoc", skill)

    def test_executor_task_embeds_complete_handback_schema(self):
        contract = CONTRACT.read_text()
        task_protocol = contract.split("## Executor Task Protocol", 1)[1].split("## Executor Handback", 1)[0]
        envelope = json.loads(task_protocol.split("```json", 1)[1].split("```", 1)[0])
        schema = envelope["handback"]["schema"]
        self.assertEqual(schema["type"], "object")
        self.assertFalse(schema["additionalProperties"])
        self.assertEqual(set(schema["required"]), set(schema["properties"]))
        self.assertIn('"schema": {', task_protocol)
        self.assertIn('"additionalProperties": false', task_protocol)
        for field in (
            "protocol", "role", "jobId", "result", "changedAreas", "outputs",
            "delegated", "controlActions", "exceptions",
        ):
            self.assertIn(f'"{field}"', task_protocol)
        self.assertIn('"required": [', task_protocol)
        self.assertIn('"const": "engifoundry.executor-handback/v1"', task_protocol)
        self.assertIn('"const": "executor-worker"', task_protocol)
        self.assertIn('"const": false', task_protocol)
        self.assertIn('"maxItems": 0', task_protocol)
        self.assertIn("self-contained", task_protocol)
        self.assertIn("format-only reference is invalid", SKILL.read_text())

    def test_exec_reads_complete_executor_contract_and_obeys_gate(self):
        content = SKILL.read_text()
        self.assertIn("complete Executor and Workflow config files", content)
        self.assertIn("read that complete schema", content)
        self.assertIn("Do not extract only `executor`", content)
        self.assertIn("Use only the single configured `executor`", content)
        self.assertIn("Evaluate `gate.executorUnavailable`", content)
        self.assertIn("ask whether the current controlling session may take over", content)
        self.assertIn("execution failure", content)
        self.assertIn("A Review blocking finding is not `gate.executorUnavailable`", content)


if __name__ == "__main__":
    unittest.main()
