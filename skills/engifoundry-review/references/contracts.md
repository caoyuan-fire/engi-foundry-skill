# Review Contracts

## Record Locations

```text
<artifact-root>/reviews/<phase-id>/<package-id>/planning/REVIEW-001.json
<artifact-root>/reviews/<phase-id>/<package-id>/<job-id>/REVIEW-001.json
<artifact-root>/reviews/general/REVIEW-001.json
```

Allocate `REVIEW-*` monotonically within the subject directory. Every attempt is immutable, including correction and blocked attempts. Identifiers record order only; they never determine whether correction continues.

## Record Shape

A concluded Review contains:

```json
{
  "schemaVersion": 1,
  "reviewId": "REVIEW-001",
  "context": "clean",
  "subject": {
    "kind": "job",
    "refs": [".engifoundry/packages/PHASE-001/PAK-001/jobs/JOB-001/job.config.json"]
  },
  "result": "rework-required",
  "evidenceRefs": ["test-results/unit.json"],
  "findings": [
    {
      "findingId": "F-001",
      "kind": "subject",
      "blocking": true,
      "fact": "The changed behavior violates the recorded acceptance criterion.",
      "contractRefs": ["JOB-001:AC-001"],
      "evidenceRefs": ["test-results/unit.json"],
      "affectedRefs": ["src/example.ts"]
    }
  ]
}
```

Rules:

- Subject kind is `planning`, `job`, or `artifact`.
- Finding kind is `subject` or `contract`.
- `findingId` is stable across correction attempts for the same fact.
- `blocking: true` requires `contractRefs` and evidence of a blocking condition defined by Review. A material-risk finding also identifies the recorded operating assumption and evidence that the risk is reachable within it, or evidence that the assumption is false.
- `blocking: false` records a factual advisory and may omit `contractRefs` when it does not affect a requirement.
- `rework-required` contains at least one unresolved blocking finding that is correctable within the current authorized contract.
- `pass` means contract acceptance and required baseline checks are satisfied with no unresolved reachable material risk; it may retain non-blocking quality findings.
- State facts follow blocking findings; non-blocking findings never create `rework-required`.

A pass with a retained advisory therefore uses the same result:

```json
{
  "schemaVersion": 1,
  "reviewId": "REVIEW-002",
  "context": "clean",
  "subject": {"kind": "job", "refs": ["JOB-001/job.config.json"]},
  "result": "pass",
  "evidenceRefs": ["test-results/unit.json"],
  "findings": [
    {
      "findingId": "F-002",
      "kind": "subject",
      "blocking": false,
      "fact": "A local helper name could be clearer.",
      "evidenceRefs": ["src/example.ts"],
      "affectedRefs": ["src/example.ts"]
    }
  ]
}
```

## Blocked

For `blocked`, omit `findings` and add one `blocker`. Record the objective fact and evidence, the unavailable Review requirement or unsafe contract conflict, why no safe correction fits the current authorized contract, and the exact user decision required when contract, design, scope, or authority must change. For Review unavailability, record the alternative evidence attempted.

## State Meanings

| Subject fact | Recorded state |
| --- | --- |
| Current planning has a clean-context pass and no newer blocking evidence. | `planning.status: ready` with the pass `planning.reviewRef`. |
| Current planning has an unresolved blocking finding correctable within its authorized contract. | `planning.status: rework-required` with its Review reference. |
| Safe planning requires a user-authorized contract, design, scope, or authority change. | `planning.status: blocked` with blocker evidence. |
| Job output requires Review and awaits a conclusion. | Job `pending-review` without a current pass record. |
| Required Job Review passed but approval or final recording remains. | Job `pending-review` with the pass `reviewRef`. |
| Current Job has an unresolved blocking finding correctable within its authorized contract. | Job `rework-required` with its Review reference. |
| Safe Job correction requires a user-authorized contract, design, scope, or authority change. | Job `blocked` with blocker evidence. |
| Review itself cannot conclude because of an objective unavailable requirement. | The subject is `blocked` with blocker evidence. |
| A durable subject has no EngiFoundry control state. | Only the immutable Review record is required. |

The subject state and `reviewRef` describe the same current blocking evidence before the Reviewer finishes.

## Forbidden Content

Do not store prompts, reasoning, implementation discussion, intended conclusions, raw streams, routine progress, complete command output, or long logs.
