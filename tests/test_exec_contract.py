import json
import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SKILL = ROOT / "skills" / "engifoundry-exec" / "SKILL.md"
CONTRACT = ROOT / "skills" / "engifoundry-exec" / "references" / "contracts.md"
TASK_TEMPLATE = ROOT / "skills" / "engifoundry-exec" / "references" / "executor-task.template.json"
EXECUTOR_SCHEMA = ROOT / "skills" / "engifoundry-init" / "references" / "templates" / "executors.schema.json"


class ExecContractTests(unittest.TestCase):
    def test_execution_selection_is_model_driven_and_non_recursive(self):
        content = SKILL.read_text()
        for value in (
            "## Execution Selection",
            "already the Executor Worker",
            "skips Executor selection and invocation",
            "Compare only the active model with the configured Executor model",
            "CLI identity and `executorId` do not decide execution ownership",
            "same canonical model as the active model",
            "directly executes eligible Jobs in the current session",
            "without invoking an Executor Worker",
            "When the pinned models differ, invoke the configured Executor",
            "A `cli-default` selection makes no model identity promise",
            "terminal routing fact",
            "must not compare or infer its model identity",
            "Natural-language model self-identification is not trusted evidence",
            "trusted transport metadata",
        ):
            self.assertIn(value, content)

        self.assertNotIn("A Worker receiving the task verifies a pinned model match", content)
        self.assertNotIn("executor-model-mismatch", content)

        self.assertLess(
            content.index("already the Executor Worker"),
            content.index("The controlling Agent reads `./engifoundry.config.json`"),
        )

    def test_only_controller_transport_evidence_can_reject_pinned_model(self):
        skill = SKILL.read_text()
        contract = CONTRACT.read_text()
        schema = EXECUTOR_SCHEMA.read_text()
        for value in (
            "CLI explicitly rejects the configured model",
            "trusted transport metadata identifies a different canonical model",
            "Never activate the Gate from the Worker's self-description",
        ):
            self.assertIn(value, skill + schema)
        self.assertIn("model selection is already settled by the controlling session", contract)
        self.assertIn("does not report model mismatch from self-identification", contract)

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
        self.assertIn("user, or Deliver finding that requires Job correction in `reworkFacts`", skill)
        self.assertIn("| `approval-pending` |", contract)
        self.assertIn("`user-rejected` exception", contract)

    def test_rework_facts_preserve_source_and_evidence_semantics(self):
        skill = SKILL.read_text()
        contract = CONTRACT.read_text()
        for value in ('"source": "self-test"', '"contractRefs"', '"evidenceRefs"'):
            self.assertIn(value, contract)
        for source in ("`self-test`", "`review`", "`user`", "`delivery`"):
            self.assertIn(source, contract)
        self.assertIn("every actionable self-test, Review, user, or Deliver finding", skill)
        self.assertIn("Only a `reworkFacts` entry whose `source` is `user`", contract)
        self.assertIn("are not mislabeled or duplicated as user rejection", contract)
        self.assertIn("legacy entry without `source`", contract)

    def test_exec_continues_from_recorded_facts(self):
        content = SKILL.read_text()
        self.assertIn("`jobs-completed` is the fact that lets the Agent read Verify", content)
        self.assertNotIn("loaded for this turn", content)

    def test_upstream_rework_is_discouraged_without_an_absolute_ban(self):
        skill = SKILL.read_text()
        contract = CONTRACT.read_text()
        self.assertIn("reopening a completed upstream Job is discouraged", skill)
        self.assertIn("Dependency or a non-blocking finding alone does not justify reopening", skill)
        self.assertIn("appropriate correction boundary", skill)
        self.assertIn("minimum affected work", skill)
        self.assertIn("no separate reopen state", contract)

    def test_review_is_dynamic_and_uses_pak_chain_continuity(self):
        skill = SKILL.read_text()
        contract = CONTRACT.read_text()
        self.assertIn("`reviewRequired`", skill)
        self.assertIn("current PAK Review chain", skill)
        self.assertIn("first PAK Review or a contract-defined reset starts clean", skill)
        self.assertIn("Planning, Job, and rework Reviews continue the same Reviewer session", skill)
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
        self.assertIn("when external invocation is required", content)
        self.assertIn("same-model path never reaches this Gate", content)

    def test_executor_protocol_locks_worker_identity_and_zero_delegation(self):
        skill = SKILL.read_text()
        contract = CONTRACT.read_text()
        template = TASK_TEMPLATE.read_text()
        envelope = json.loads(template)
        for value in (
            "engifoundry.executor-task/v1",
            "executor-worker",
            "ENGIFOUNDRY_EXECUTOR_TASK_V1",
            "structured-json",
            "text-envelope",
        ):
            self.assertIn(value, skill + contract + template)
        self.assertTrue(envelope["controllerOwned"])
        self.assertEqual(envelope["delegationDepth"], 1)
        self.assertEqual(envelope["childAgentBudget"], 0)
        self.assertFalse(envelope["rules"]["agentInvocation"])
        self.assertIn("executor-role-violation", skill)
        self.assertIn("Never repair the prompt ad hoc", skill)

    def test_executor_task_embeds_complete_handback_schema(self):
        contract = CONTRACT.read_text()
        envelope = json.loads(TASK_TEMPLATE.read_text())
        schema = envelope["handback"]["schema"]
        self.assertEqual(
            set(envelope),
            {
                "protocol", "role", "controllerOwned", "delegationDepth",
                "childAgentBudget", "jobRef", "jobNarrativeRef", "rules", "handback",
            },
        )
        self.assertEqual(schema["type"], "object")
        self.assertFalse(schema["additionalProperties"])
        self.assertEqual(set(schema["required"]), set(schema["properties"]))
        for field in (
            "protocol", "role", "jobId", "result", "changedAreas", "outputs",
            "delegated", "controlActions", "exceptions",
        ):
            self.assertIn(field, schema["properties"])
        self.assertEqual(schema["properties"]["protocol"]["const"], "engifoundry.executor-handback/v1")
        self.assertEqual(schema["properties"]["role"]["const"], "executor-worker")
        self.assertFalse(schema["properties"]["delegated"]["const"])
        self.assertEqual(schema["properties"]["controlActions"]["maxItems"], 0)
        self.assertIn("copy the complete template object", contract)
        self.assertIn("Replace only `jobRef` and `jobNarrativeRef`", contract)
        self.assertIn("self-contained", contract)
        self.assertIn("format-only reference is invalid", SKILL.read_text())
        self.assertIn("executor-task.template.json", SKILL.read_text())

    def test_executor_consumer_is_tolerant_of_nonsemantic_output_noise(self):
        skill = SKILL.read_text()
        contract = CONTRACT.read_text()
        for value in (
            "strict production and tolerant consumption",
            "surrounding prose, Markdown fences, and transport metadata",
            "projects it onto schema-defined fields",
            "Unknown fields are discarded",
            "exactly one semantically valid candidate",
            "must not retry merely because",
            "multiple semantically valid candidates",
            "missing required fields",
            "Hard identity or recursion evidence overrides tolerance",
        ):
            self.assertIn(value, skill + contract)
        self.assertIn("writes only the normalized recognized fields", contract)

    def test_exec_reads_complete_executor_contract_and_obeys_gate(self):
        content = SKILL.read_text()
        self.assertIn("complete Executor and Workflow config files", content)
        self.assertIn("read that complete schema", content)
        self.assertIn("Do not extract only `executor`", content)
        self.assertIn("When external invocation is required, use only the single configured `executor`", content)
        self.assertIn("Evaluate `gate.executorUnavailable`", content)
        self.assertIn("ask whether the current controlling session may take over", content)
        self.assertIn("execution failure", content)
        self.assertIn("A Review blocking finding is not `gate.executorUnavailable`", content)


if __name__ == "__main__":
    unittest.main()
