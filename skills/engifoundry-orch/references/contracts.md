# Orch Contracts

## Layout

```text
<package-root>/
|-- phase.index.json
`-- PHASE-001/
    |-- phase.config.json
    `-- PAK-001/
        |-- package.config.json
        |-- summary.md                    # package mode only
        `-- jobs/
            `-- JOB-001/
                |-- job.md
                `-- job.config.json       # package mode only
```

Roadmaps at package root or Phase level remain optional and exist only when meaningful planning facts require them.

For the unconfigured fallback direct path, `<package-root>` is `.engifoundry/packages/`. Only the direct layout is valid. Inline creates no layout. The sparse records do not constitute project initialization and Init may later adopt them into the completed scaffold without changing their identifiers or contents.

## Level Responsibilities

| Level | Semantic | Responsibility | Quality Gate |
| --- | --- | --- | --- |
| `PHASE-*` | Engineering period, stage, or milestone | Groups goals scheduled for one meaningful period. | Phase status and roadmap alignment. |
| `PAK-*` | One managed task goal | Records durable execution identity when it has material value; direct is minimal and package is fully planned. | Explicit `executionMode`; direct requires final Verify, while only package uses Planning Review and Deliver. |
| `JOB-*` | One bounded action | Direct has one concise requirement contract; package records dependencies, scope, acceptance, and outputs. | Package Job uses explicit `reviewRequired`; direct Review is optional and selected by the controlling Agent. |

## Identifiers

- Main Phase: `PHASE-001`
- Extension Phase: `PHASE-001-EX01`
- PAK within one Phase: `PAK-001`
- Job within one PAK: `JOB-001`

Allocate from the highest existing identifier plus one regardless of status. Never reuse identifiers.

## Execution Mode

Every current PAK requires `executionMode: direct|package|migration`. The declaration alone selects its contract; structure never selects mode.

- `direct` is a current minimal execution record.
- `package` is a current fully planned execution contract.
- `migration` is preserved historical content and receives no runtime Review, challenge, or routing.
- A missing mode is accepted only with confirmed migration provenance and remains unchanged.
- Migration preserves an existing explicit mode; if migration adds the field to an old record, it writes `migration`.

## Phase Contracts

`phase.index.json` records ordered Phase identity and current status. `phase.config.json` records Phase identity, kind, optional base Phase, status, optional roadmap, and allocated PAK identifiers. Phase status is `available`, `blocked`, `closed`, or `invalidated`.

## State Meanings

Direct and package state meanings are defined with their mode-specific contracts below. Migration records retain historical meanings without current reinterpretation.

## Direct PAK

```json
{
  "schemaVersion": 3,
  "phaseId": "PHASE-001",
  "packageId": "PAK-001",
  "executionMode": "direct",
  "execution": {"status": "in-progress", "verificationRef": null},
  "jobs": [
    {
      "jobId": "JOB-001",
      "status": "in-progress",
      "goalRef": "jobs/JOB-001/job.md",
      "evidenceRefs": []
    }
  ]
}
```

Direct execution status is `in-progress`, `verifying`, `completed`, or factual `blocked`. It has exactly one `job.md` containing the authorized requirement and overall acceptance boundary, plus any ordered actions, checkpoints, approvals, and proportionate controls needed for that atomic goal. The Job becomes `completed` when implementation output and task-appropriate evidence exist; execution becomes `verifying` until the mandatory Verify record concludes `verified`. Only then may execution become `completed`. A `rework-required` Verify conclusion returns execution to `in-progress` for bounded controlling-Agent correction. Missing package-only fields are valid and never trigger Planning Review, Exec delegation, Package extensions, or Deliver. Optional Review and mandatory Verify records are referenced as evidence rather than expanding the direct control structure.

A provenance-confirmed schema-version-2 direct record already completed before this closure contract remains historical and may lack `verificationRef`. Do not reinterpret or reopen it. Before continuing any incomplete older direct record, minimally add `execution.verificationRef: null` and apply the current mandatory Verify gate.

## Package PAK

```json
{
  "schemaVersion": 2,
  "phaseId": "PHASE-001",
  "packageId": "PAK-001",
  "executionMode": "package",
  "title": "Task goal",
  "planning": {"status": "draft", "reviewRef": null},
  "execution": {
    "status": "not-started",
    "verificationRef": null,
    "deliveryRef": null,
    "extensionRef": null,
    "extensionJobId": null
  },
  "jobs": [{"jobId": "JOB-001", "dependsOn": []}],
  "acceptanceCriteria": [],
  "requiredArtifacts": [],
  "closeoutRequirements": []
}
```

Planning status meanings:

| Status | Current fact |
| --- | --- |
| `draft` | Planning content is incomplete and not executable. |
| `pending-review` | Complete planning exists without a current valid PAK-chain conclusion. |
| `ready` | Job contracts and dependency obligations are consistent and current Planning Review passed. |
| `rework-required` | A current blocking planning finding is correctable without changing the user's authorized goal, design, scope, or authority. |
| `blocked` | An objective fact prevents usable planning or safe planning requires a user-authorized goal, design, scope, or authority change. |
| `discarded` | The PAK is intentionally not executable and its identifier remains allocated. |

`planning.reviewRef` points to the latest Planning Review. Non-blocking findings do not prevent `ready`. Execution begins as `not-started`; later meanings belong to Exec, Verify, and Deliver.

## Package Job

```json
{
  "schemaVersion": 2,
  "phaseId": "PHASE-001",
  "packageId": "PAK-001",
  "jobId": "JOB-001",
  "status": "planned",
  "reviewRef": null,
  "reviewRequired": false,
  "reworkFacts": [],
  "type": "delegable",
  "dependsOn": [],
  "extensionRef": null,
  "allowedAreas": [],
  "forbiddenAreas": [],
  "stopConditions": [],
  "acceptanceCriteria": [],
  "reviewRequirements": [],
  "requiredOutputs": []
}
```

Job type is `delegable`, `primary-control-only`, `review-only`, or `blocked`. `reviewRequired` is authoritative. When false, `reviewRequirements` is empty; when true, it records contract-specific Review duties. Execution may change false to true only for triggers in Exec. Contracts contain task facts, not Executor or model policy.

## Human Files

`summary.md` explains why independent orchestration is useful, then the package background, goal, scope, non-goals, current and target state, Job overview, dependency and compatibility duties, risks, acceptance, and closeout. The rationale names the independent outcomes or responsibility boundary rather than citing step count, file count, risk, or publication activity alone. `job.md` explains one bounded outcome and its needed context. Markdown never overrides JSON control fields.

## Review Facts

Planning Review simulates the complete Job sequence, interfaces, compatibility duties, shared areas, and evidence coverage. A Reviewer Worker returns `pass`, correctable `rework-required`, or factual `blocked` in a validated handback from the PAK Review chain; the controlling Agent writes the canonical Review record. The chain starts clean for the PAK and normally continues across Planning, Job, and rework Review. Only evidenced contract violations affect planning or Job completion; non-blocking findings remain evidence for Verify. Review count and identifiers never determine continuation.

## Verification Extension

A package records at most one Verify extension. Orch appends exactly one next monotonic Job with `extensionRef`, records it as `execution.extensionRef` and `execution.extensionJobId`, and preserves completed Jobs. Review covers only the appended contract and dependency effect. A non-null extension reference forbids another append.
