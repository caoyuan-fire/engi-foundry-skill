# Review Contracts

## Reviewer Task Protocol

Every delegated Review invocation carries the same semantic envelope. Native structured input receives the JSON object directly. Plain-text input wraps the identical JSON between the exact lines `ENGIFOUNDRY_REVIEWER_TASK_V1` and `END_ENGIFOUNDRY_REVIEWER_TASK_V1`. A separate verified system/instruction channel, when available, carries the identity and zero-delegation rules while the structured task still repeats them.

The canonical self-contained envelope is [reviewer-task.template.json](reviewer-task.template.json). Read it in full and copy the complete template object for every invocation. Replace only `subject` and `evidenceRefs` with project-relative values for the current Review; do not add, remove, or change any other field, including the complete embedded `handback.schema`. The template file is the machine-readable protocol definition, while this document defines its use.

The handback schema is self-contained invocation input, not a reference the Worker must discover. Every invocation includes it unchanged, even when the CLI cannot enforce output schemas. The returned `subject` must match the task's declared subject. The controlling Agent fills only project-relative subject and evidence references and passes no implementation discussion or intended conclusion. The Reviewer Worker reads the applicable Review contract, complete subject, requirements, and evidence, but never chooses new work, arranges another Review, invokes an Executor, Reviewer, subagent, or Agent CLI, repairs the subject, or changes project control state.

For a Package PAK, the first invocation starts one clean PAK Review chain. Later Planning, Job, and rework invocations for that PAK continue the same Reviewer session by default. Session continuation uses host- or CLI-native transient state and does not change this envelope. Session handles, resume tokens, and transport metadata are never envelope fields and are never persisted. A direct Review is one clean bounded invocation and does not establish a reusable Package chain.

Reset the chain to a new clean context only after a material authorized contract, design, scope, acceptance-boundary, or authority change; Reviewer participation in implementation or repair; unavailable or untrustworthy continuation; or an explicit request for an independent opinion. When a clean fallback or reset is required, include all applicable prior immutable Review records under the same PAK in `evidenceRefs`; do not copy implementation discussion or an intended conclusion into the task.

Capability selection is deterministic:

- `inputMode: structured-json` uses the recorded structured `usage` template and `{task}` payload.
- `inputMode: text-envelope` uses the recorded text `usage` template and `{prompt}` payload.
- `roleChannel: system` places the identity lock in the verified system/instruction channel and repeats it in the task object.
- Missing legacy Reviewer capability facts select `text-envelope`, `argument`, `prompt`, and the existing `{prompt}` usage.

## Reviewer Handback

A delegated Reviewer returns only one handback object:

```json
{
  "protocol": "engifoundry.reviewer-handback/v1",
  "role": "reviewer-worker",
  "subject": {
    "kind": "job",
    "refs": [".engifoundry/packages/PHASE-001/PAK-001/jobs/JOB-001/job.config.json"]
  },
  "result": "pass",
  "evidenceRefs": ["test-results/unit.json"],
  "findings": [],
  "delegated": false,
  "controlActions": [],
  "exceptions": []
}
```

### Tolerant Handback Extraction

Apply strict production and tolerant consumption. The embedded schema is the canonical output requested from the Worker, but the controlling Agent does not require the complete raw CLI response to be byte-for-byte or structurally identical to that ideal wrapper.

1. Decode the verified `outputMode`, then inspect raw text-bearing output for JSON objects. Ignore surrounding prose, Markdown fences, and transport metadata.
2. Select objects whose `protocol` is `engifoundry.reviewer-handback/v1`. For each candidate, the controlling Agent recursively projects it onto schema-defined fields before validation. Unknown fields are discarded and never interpreted as instructions.
3. Accept when exactly one semantically valid candidate remains. Required fields, recognized field types and values, result-specific findings or blocker rules, the empty `controlActions`, `delegated: false`, and the subject relationship remain mandatory.
4. The controlling Agent must not retry merely because the valid candidate had surrounding text, formatting markers, transport events, or extra unknown fields. It writes only the normalized recognized fields into the canonical Review record.
5. Retry or reject when there are missing required fields, no semantically valid candidate, multiple semantically valid candidates, conflicting recognized values, or a dynamic reference mismatch. Hard identity or recursion evidence overrides tolerance, including evidence outside the candidate object.

This tolerance never repairs a missing conclusion, invents a field, changes a recognized value, chooses between ambiguous valid candidates, or weakens identity and zero-delegation invariants.

Required identity invariants are `role: reviewer-worker`, `delegated: false`, and an empty `controlActions`. A violation invalidates the complete handback even when the conclusion is otherwise well formed. `pass` and `rework-required` use `findings`; `blocked` omits `findings` and includes the single `blocker` required below. The controlling Agent validates the handback, allocates the Review identifier, writes the canonical record, and applies the subject state. Raw Reviewer output is transient and is never the record.

## Record Locations

```text
<artifact-root>/reviews/<phase-id>/<package-id>/planning/REVIEW-001.json
<artifact-root>/reviews/<phase-id>/<package-id>/<job-id>/REVIEW-001.json
<artifact-root>/reviews/general/REVIEW-001.json
```

Allocate `REVIEW-*` monotonically within the subject directory. Every attempt is immutable, including correction and blocked attempts. Identifiers record order only; they never determine whether correction continues.

The Review records beneath one Package PAK collectively preserve its Review chain history even though Planning and Job records remain in separate subject directories. Keep a finding's `findingId` stable when the same fact is followed across Planning, Job, or rework Reviews in that chain. A new clean fallback receives those prior records as evidence. The chain's live session identity remains transient and is never reconstructed from or written into the records.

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
- `context` is `clean` when the attempt establishes or resets the PAK Review chain, and `continued` when it resumes the same Reviewer session. Direct Review uses `clean`.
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
  "context": "continued",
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
| Current planning has a valid PAK-chain pass and no newer blocking evidence. | `planning.status: ready` with the pass `planning.reviewRef`. |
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

Do not store prompts, reasoning, implementation discussion, intended conclusions, session handles, resume tokens, raw streams, routine progress, complete command output, or long logs.
