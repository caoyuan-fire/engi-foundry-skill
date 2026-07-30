# Exec Contracts

## State Meanings

| Job status | Current fact |
| --- | --- |
| `planned` | A reviewed Job contract exists and implementation has not started. |
| `in-progress` | Implementation is active and no complete result is awaiting Review. |
| `pending-review` | `reviewRequired` is true and required output and fresh evidence exist, but Review has not concluded. A pass `reviewRef` means only approval or final recording remains. |
| `approval-pending` | Current execution evidence and any required Review passed, but `job-approval` still lacks the user's decision. |
| `completed` | Required outputs and evidence exist, required Review passed or `reviewRequired` is false, and configured approval is satisfied. |
| `rework-required` | Current blocking Review, Deliver rejection, or user evidence shows a correctable failure to satisfy the current authorized contract. Verify never schedules Job rework. |
| `blocked` | An objective condition prevents execution or Review, or safe resolution requires a user-authorized contract, design, scope, or authority change. |

| Package execution status | Current fact |
| --- | --- |
| `not-started` | No Job implementation has begun. |
| `in-progress` | At least one Job is active or awaiting Review or approval. |
| `jobs-completed` | Every Job currently satisfies `completed`; Package Verify has not established delivery acceptance. |
| `rework-required` | Current evidence requires correction within the authorized contract before all Jobs can again be complete. |
| `blocked` | An objective execution condition remains unresolved or safe continuation requires a user-authorized contract decision. |

There is no separate reopen state. Dependency alone never changes an upstream completed Job. Newer evidence may change one only when a blocking finding cites that Job's own violated contract, invalidated evidence, causal fact, and why downstream correction is insufficient; older records remain preserved.

## Result Location

Write exactly one result per Job:

```text
<artifact-root>/records/<phase-id>/<package-id>/<job-id>.json
```

Write it atomically only when the Job reaches `completed` or factual `blocked`. JSON controls status; this result is concise execution evidence, never a progress log.

## Normal Result

```json
{
  "schemaVersion": 1,
  "phaseId": "PHASE-001",
  "packageId": "PAK-001",
  "jobId": "JOB-001",
  "reviewRequired": true,
  "executorId": "codex-cli",
  "result": {
    "status": "completed",
    "summary": "Implemented the bounded Job scope."
  },
  "approval": "user-approved",
  "changedAreas": ["src", "tests"],
  "outputs": ["build/report.json"],
  "reviewRef": ".engifoundry/artifacts/reviews/PHASE-001/PAK-001/JOB-001/REVIEW-001.json"
}
```

Rules:

- `result.status` is `completed` or `blocked`.
- Keep `result.summary` to one factual sentence.
- Include `approval: user-approved` only when `automationMode` is `job-approval`.
- `changedAreas` contains paths or external objects, not a prose diff.
- `outputs` contains durable result references that cannot be inferred from the workspace diff.
- Omit `changedAreas` or `outputs` when empty.
- A completed result requires `reviewRef` to a pass record only when `reviewRequired` is true.
- A Job with `reviewRequired: false` completes from required outputs and execution evidence without an independent Review record.
- Do not duplicate Review content.

## Exceptions

Add `exceptions` only when something exceptional occurred:

```json
{
  "exceptions": [
    {
      "type": "executor-fallback",
      "fact": "codex-cli exited before returning a result.",
      "executorId": "codex-cli"
    },
    {
      "type": "contract-deviation",
      "fact": "The required target was unavailable.",
      "evidenceRef": ".engifoundry/artifacts/verification/target-unavailable.json"
    }
  ]
}
```

Allowed exception types are `executor-unavailable`, `executor-fallback`, `contract-deviation`, `check-non-runnable`, `user-rejected`, and `blocked`.

Each exception states an objective fact. Add `executorId` or `evidenceRef` only when relevant. Never use exceptions as a progress log.

Each fact in `job.config.json.reworkFacts` must appear as a `user-rejected` exception in the completed Job result.

Each `reworkFacts` entry has this shape:

```json
{
  "kind": "implementation",
  "fact": "The reviewed step still requires an unwanted manual action."
}
```

Kind is `implementation` or `contract`. Store the user's actionable fact, not conversation text or a proposed solution.

## Executor Task Protocol

Every delegated invocation carries the same semantic envelope. Native structured input receives the JSON object directly. Plain-text input wraps the identical JSON between the exact lines `ENGIFOUNDRY_EXECUTOR_TASK_V1` and `END_ENGIFOUNDRY_EXECUTOR_TASK_V1`. A separate verified system/instruction channel, when available, carries the identity and zero-delegation rules while the structured task still repeats them.

```json
{
  "protocol": "engifoundry.executor-task/v1",
  "role": "executor-worker",
  "controllerOwned": true,
  "delegationDepth": 1,
  "childAgentBudget": 0,
  "jobRef": ".engifoundry/packages/PHASE-001/PAK-001/jobs/JOB-001/job.config.json",
  "jobNarrativeRef": ".engifoundry/packages/PHASE-001/PAK-001/jobs/JOB-001/job.md",
  "rules": {
    "orchestration": false,
    "agentInvocation": false,
    "controlRecordWrites": false
  },
  "handback": {
    "format": "engifoundry.executor-handback/v1",
    "schema": {
      "$schema": "https://json-schema.org/draft/2020-12/schema",
      "type": "object",
      "additionalProperties": false,
      "required": [
        "protocol", "role", "jobId", "result", "changedAreas", "outputs",
        "delegated", "controlActions", "exceptions"
      ],
      "properties": {
        "protocol": {"const": "engifoundry.executor-handback/v1"},
        "role": {"const": "executor-worker"},
        "jobId": {"type": "string", "pattern": "^JOB-[0-9]+$"},
        "result": {"enum": ["implemented", "not-implemented", "blocked"]},
        "changedAreas": {"type": "array", "items": {"type": "string"}},
        "outputs": {"type": "array", "items": {"type": "string"}},
        "delegated": {"const": false},
        "controlActions": {"type": "array", "maxItems": 0},
        "exceptions": {
          "type": "array",
          "items": {
            "type": "object",
            "additionalProperties": false,
            "required": ["fact"],
            "properties": {
              "type": {"type": "string"},
              "fact": {"type": "string"},
              "evidenceRef": {"type": "string"},
              "executorId": {"type": "string"}
            }
          }
        }
      }
    }
  }
}
```

The handback schema is self-contained invocation input, not a reference the Worker must discover. Every invocation includes it unchanged, even when the CLI cannot enforce output schemas. The returned `jobId` must identify the Job declared by `jobRef`. The controlling session fills only project-relative contract references and passes no orchestration prompt. The worker may use ordinary engineering tools required by the Job, but never another Agent CLI, Executor, Reviewer, or subagent. The worker does not read project state to choose work, change PAK or Job control JSON, arrange Review, Verify, or Deliver, or continue beyond the referenced Job.

Capability selection is deterministic:

- `inputMode: structured-json` uses the recorded structured `usage` template and `{task}` payload.
- `inputMode: text-envelope` uses the recorded text `usage` template and `{prompt}` payload.
- `roleChannel: system` places the identity lock in the verified system/instruction channel and repeats it in the task object.
- Missing legacy capability facts select `text-envelope`, `argument`, `prompt`, and the existing `{prompt}` usage.

## Executor Handback

A delegated Executor returns only one handback object:

```json
{
  "protocol": "engifoundry.executor-handback/v1",
  "role": "executor-worker",
  "jobId": "JOB-001",
  "result": "implemented",
  "changedAreas": [],
  "outputs": [],
  "delegated": false,
  "controlActions": [],
  "exceptions": []
}
```

Required identity invariants are `role: executor-worker`, `delegated: false`, and an empty `controlActions`. A violation invalidates the complete handback even when code was changed successfully. The controlling session inspects actual changes and evidence before deciding bounded retry or correction.

`implemented` claims the bounded Job work was completed. `not-implemented` reports an incomplete or failed attempt that remains an execution result rather than Executor unavailability. `blocked` reports an objective stop condition for independent controlling-session validation; it never authorizes the Worker to change control state.

A valid delegated Executor handback contains only:

- Job id and result;
- changed areas;
- durable output or evidence paths;
- exceptions or control needed.

The control session writes the canonical result. Raw Executor output is transient and is never the record.
