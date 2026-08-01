# Verify Contracts

## Direct State Meanings

| Direct execution status | Current fact |
| --- | --- |
| `in-progress` | The controlling Agent is implementing or correcting the concise requirement. |
| `verifying` | Implementation output exists and mandatory closure is being evaluated. |
| `completed` | The latest attached direct Verify record is `verified`; the requirement is finally accepted. |
| `blocked` | An objective unavailable requirement prevents implementation or acceptance. |

Every direct conclusion attaches an immutable record as `execution.verificationRef`. `rework-required` returns execution to `in-progress`; it is a Verify result rather than a durable execution status.

## Package State Meanings

| Package execution status | Current fact |
| --- | --- |
| `jobs-completed` | Every current Job is complete; PAK-level synthesis has no newer conclusion. |
| `verifying` | The Agent is mapping current Job conclusions and evidence to the PAK contract. |
| `verified-available` | Every criterion is satisfied and remaining risk rationale is sufficient. This is not approval or delivery. |
| `extension-required` | One complete specification requires exactly one appended Job; no earlier extension was used. |
| `rejected` | A major evidenced contract breach makes the execution chain unacceptable, or its single extension failed to close the specified gap. |
| `blocked` | An objective unavailable requirement prevents a conclusion and no valid alternative evidence exists. |

Every concluded state attaches an immutable record as `execution.verificationRef`. Verify does not rewrite completed Job states.

## Record Location

```text
<artifact-root>/verification/<phase-id>/<package-id>/VERIFY-001.json
```

For the unconfigured fallback direct path, `<artifact-root>` is `.engifoundry/artifacts/`. A later Init preserves these verification records.

Allocate `VERIFY-*` monotonically. Never overwrite or renumber an earlier attempt.

## Direct Verified Record

```json
{
  "schemaVersion": 1,
  "phaseId": "PHASE-001",
  "packageId": "PAK-001",
  "verificationId": "VERIFY-001",
  "executionMode": "direct",
  "result": "verified",
  "criteria": [
    {
      "criterion": "The requested path bug is fixed without unrelated changes.",
      "status": "satisfied",
      "evidenceRefs": ["JOB-001:output", "check:CHECK-001"]
    }
  ],
  "closure": {
    "qualified": true,
    "noDrift": true,
    "acceptable": true
  },
  "checks": [
    {
      "checkId": "CHECK-001",
      "name": "focused-path-regression",
      "method": "Run the focused unit test for the corrected path boundary.",
      "status": "succeeded"
    }
  ]
}
```

Omit `checks` when existing fresh evidence already proves the criterion. An actual optional Review may appear in `evidenceRefs`; its absence needs no explanation. A direct `rework-required` record identifies only the unsatisfied criterion, evidence, and bounded correction needed. A direct `blocked` record identifies the objective unavailable fact and attempted alternative evidence.

## Package Common Record

Every result records each PAK criterion exactly once, current evidence references, Review risk dispositions relevant to the goal, and only checks added by Verify itself. A check records a reproducible command or concise method. Evidence references point to durable outputs rather than copied logs.

## Available Evidence

```json
{
  "schemaVersion": 1,
  "phaseId": "PHASE-001",
  "packageId": "PAK-001",
  "verificationId": "VERIFY-001",
  "result": "verified-available",
  "criteria": [
    {
      "criterion": "The complete target workflow works as specified.",
      "status": "satisfied",
      "evidenceRefs": ["JOB-002:result", "check:CHECK-001"]
    }
  ],
  "riskDispositions": [
    {
      "findingRef": "JOB-002/REVIEW-001/F-002",
      "status": "sufficient",
      "reason": "The behavior is outside the recorded compatibility boundary."
    }
  ],
  "checks": [
    {
      "checkId": "CHECK-001",
      "name": "pak-integration",
      "command": "npm test -- integration",
      "status": "succeeded"
    }
  ]
}
```

Omit `checks` when current Job evidence already proves every criterion. Omit `findings` and `extension` for `verified-available`.

## One Extension

`extension-required` contains one complete extension specification:

```json
{
  "schemaVersion": 1,
  "phaseId": "PHASE-001",
  "packageId": "PAK-001",
  "verificationId": "VERIFY-001",
  "result": "extension-required",
  "extensionUsed": true,
  "criteria": [],
  "riskDispositions": [],
  "extension": {
    "extensionId": "EXT-001",
    "goal": "Close all remaining compatibility evidence gaps.",
    "contractRefs": ["PAK:AC-003"],
    "basisRefs": ["JOB-005/REVIEW-001/F-003"],
    "fact": "Legacy compatibility is not demonstrated.",
    "dependencies": ["JOB-003", "JOB-005"],
    "protectedJobs": ["JOB-001", "JOB-002", "JOB-003", "JOB-004", "JOB-005"],
    "requiredOutcome": "Demonstrate the recorded compatibility boundary.",
    "acceptanceCriteria": ["Version 1 and version 2 fixtures pass."],
    "verificationPlan": ["Run the compatibility integration check."],
    "sufficiencyArgument": "This is the only uncovered PAK criterion and the requested evidence closes it."
  }
}
```

Rules:

- The specification aggregates every known contract and evidence gap.
- It requires exactly one appended Job and protects every unchanged completed Job.
- `extensionUsed: true` is recorded with the first extension conclusion and remains true.
- A PAK with any prior extension record cannot produce another `extension-required` result.
- Orch records the appended Job's `extensionRef` to this extension.

## Rejected Chain

`rejected` contains one `rejection` with the major contract breach, evidence, contract references, and why the single extension cannot or did not close it. It is terminal for the PAK execution chain and does not schedule Job rework.

## Blocked

`blocked` contains one `blocker` with the objective fact, unavailable requirement, and alternative evidence attempted.

## Forbidden Content

Do not store prompts, reasoning, raw streams, routine progress, complete command output, duplicated Job Reviews, approval decisions, implementation preferences, or delivery conclusions.
