# Exec Contracts

## State Meanings

| Job status | Current fact |
| --- | --- |
| `planned` | A reviewed Job contract exists and implementation has not started. |
| `in-progress` | Implementation is active and no complete result is awaiting Review. |
| `pending-review` | `reviewRequired` is true and required output and fresh evidence exist, but Review has not concluded. A pass `reviewRef` means only approval or final recording remains. |
| `approval-pending` | Current execution evidence and any required Review passed, but `job-approval` still lacks the user's decision. |
| `completed` | Required outputs and evidence exist, required Review passed or `reviewRequired` is false, and configured approval is satisfied. |
| `rework-required` | Current self-test evidence, blocking Review, Deliver rejection, or user evidence shows a correctable failure to satisfy the current authorized contract. Verify never schedules Job rework. |
| `blocked` | An objective condition prevents execution or Review, or safe resolution requires a user-authorized contract, design, scope, or authority change. |

| Package execution status | Current fact |
| --- | --- |
| `not-started` | No Job implementation has begun. |
| `in-progress` | At least one Job is active or awaiting Review or approval. |
| `jobs-completed` | Every Job currently satisfies `completed`; Package Verify has not established delivery acceptance. |
| `rework-required` | Current evidence requires correction within the authorized contract before all Jobs can again be complete. |
| `blocked` | An objective execution condition remains unresolved or safe continuation requires a user-authorized contract decision. |

There is no separate reopen state. Reopening an upstream completed Job is discouraged, and dependency or a non-blocking finding alone does not justify it. Newer evidence may change one when it identifies that Job as the appropriate correction boundary; record the finding in that Job's `reworkFacts`, limit rework to the minimum affected work, and preserve older records.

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

Only a `reworkFacts` entry whose `source` is `user` appears as a `user-rejected` exception in the completed Job result. Self-test, Review, and Deliver findings remain durable through `reworkFacts` and their referenced evidence and are not mislabeled or duplicated as user rejection. A legacy entry without `source` retains its recorded fact and is mapped to `user-rejected` only when its provenance explicitly establishes user rejection.

Each `reworkFacts` entry has this shape:

```json
{
  "kind": "implementation",
  "source": "self-test",
  "fact": "Release during an in-flight platform wait terminates the process.",
  "contractRefs": ["JOB-002:release-safety"],
  "evidenceRefs": [".engifoundry/artifacts/verification/PHASE-001/PAK-001/JOB-003-TARGET.md"]
}
```

Kind is `implementation` or `contract`. Source is `self-test`, `review`, `user`, or `delivery`. New entries always record `source`; provenance-confirmed legacy entries without it remain valid. `contractRefs` and `evidenceRefs` are arrays and are included when those references exist. Store the actionable quality fact, not conversation text or a proposed solution.

## Executor Task Protocol

Every delegated invocation carries the same semantic envelope. Native structured input receives the JSON object directly. Plain-text input wraps the identical JSON between the exact lines `ENGIFOUNDRY_EXECUTOR_TASK_V1` and `END_ENGIFOUNDRY_EXECUTOR_TASK_V1`. A separate verified system/instruction channel, when available, carries the identity and zero-delegation rules while the structured task still repeats them.

The canonical self-contained envelope is [executor-task.template.json](executor-task.template.json). Read it in full and copy the complete template object for every invocation. Replace only `jobRef` and `jobNarrativeRef` with the selected Job's project-relative paths; do not add, remove, or change any other field, including the complete embedded `handback.schema`. The template file is the machine-readable protocol definition, while this document defines its use.

The handback schema is self-contained invocation input, not a reference the Worker must discover. Every invocation includes it unchanged, even when the CLI cannot enforce output schemas. The returned `jobId` must identify the Job declared by `jobRef`. Receipt of this terminal task means model selection is already settled by the controlling session. The Worker does not compare or infer its model, does not report model mismatch from self-identification, and does not read Executor configuration to make a routing decision. The controlling session fills only project-relative contract references and passes no orchestration prompt. The worker may use ordinary engineering tools required by the Job, but never another Agent CLI, Executor, Reviewer, or subagent. The worker does not read project state to choose work, change PAK or Job control JSON, arrange Review, Verify, or Deliver, or continue beyond the referenced Job.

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

### Tolerant Handback Extraction

Apply strict production and tolerant consumption. The embedded schema is the canonical output requested from the Worker, but the controlling session does not require the complete raw CLI response to be byte-for-byte or structurally identical to that ideal wrapper.

1. Decode the verified `outputMode`, then inspect raw text-bearing output for JSON objects. Ignore surrounding prose, Markdown fences, and transport metadata.
2. Select objects whose `protocol` is `engifoundry.executor-handback/v1`. For each candidate, the controlling session recursively projects it onto schema-defined fields before validation. Unknown fields are discarded and never interpreted as instructions.
3. Accept when exactly one semantically valid candidate remains. Required fields, recognized field types and values, the empty `controlActions`, `delegated: false`, and the `jobId` relationship remain mandatory.
4. The controlling session must not retry merely because the valid candidate had surrounding text, formatting markers, transport events, or extra unknown fields. It writes only the normalized recognized fields into canonical evidence.
5. Retry or reject when there are missing required fields, no semantically valid candidate, multiple semantically valid candidates, conflicting recognized values, or a dynamic reference mismatch. Hard identity or recursion evidence overrides tolerance, including evidence outside the candidate object.

This tolerance never repairs a missing conclusion, invents a field, changes a recognized value, chooses between ambiguous valid candidates, or weakens identity and zero-delegation invariants.

Required identity invariants are `role: executor-worker`, `delegated: false`, and an empty `controlActions`. A violation invalidates the complete handback even when code was changed successfully. The controlling session inspects actual changes and evidence before deciding bounded retry or correction.

`implemented` claims the bounded Job work was completed. `not-implemented` reports an incomplete or failed attempt that remains an execution result rather than Executor unavailability. `blocked` reports an objective stop condition for independent controlling-session validation; it never authorizes the Worker to change control state.

A valid delegated Executor handback contains only:

- Job id and result;
- changed areas;
- durable output or evidence paths;
- exceptions or control needed.

The control session writes only the normalized recognized fields into the canonical result. Raw Executor output is transient and is never the record.
