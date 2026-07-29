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

## Executor Handback

A delegated Executor returns only:

- Job id and result;
- changed areas;
- durable output or evidence paths;
- exceptions or control needed.

The control session writes the canonical result. Raw Executor output is transient and is never the record.
