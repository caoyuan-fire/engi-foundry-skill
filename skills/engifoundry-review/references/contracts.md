# Review Contracts

## Reviewer Task Protocol

Every delegated Review invocation carries the same semantic envelope. Native structured input receives the JSON object directly. Plain-text input wraps the identical JSON between the exact lines `ENGIFOUNDRY_REVIEWER_TASK_V1` and `END_ENGIFOUNDRY_REVIEWER_TASK_V1`. A separate verified system/instruction channel, when available, carries the identity and zero-delegation rules while the structured task still repeats them.

```json
{
  "protocol": "engifoundry.reviewer-task/v1",
  "role": "reviewer-worker",
  "controllerOwned": true,
  "delegationDepth": 1,
  "childAgentBudget": 0,
  "subject": {
    "kind": "job",
    "refs": [".engifoundry/packages/PHASE-001/PAK-001/jobs/JOB-001/job.config.json"]
  },
  "evidenceRefs": ["test-results/unit.json"],
  "rules": {
    "orchestration": false,
    "implementation": false,
    "agentInvocation": false,
    "controlRecordWrites": false
  },
  "handback": {
    "format": "engifoundry.reviewer-handback/v1",
    "schema": {
      "$schema": "https://json-schema.org/draft/2020-12/schema",
      "type": "object",
      "additionalProperties": false,
      "required": [
        "protocol", "role", "subject", "result", "evidenceRefs",
        "delegated", "controlActions", "exceptions"
      ],
      "properties": {
        "protocol": {"const": "engifoundry.reviewer-handback/v1"},
        "role": {"const": "reviewer-worker"},
        "subject": {
          "type": "object",
          "additionalProperties": false,
          "required": ["kind", "refs"],
          "properties": {
            "kind": {"enum": ["planning", "job", "artifact"]},
            "refs": {"type": "array", "minItems": 1, "items": {"type": "string"}}
          }
        },
        "result": {"enum": ["pass", "rework-required", "blocked"]},
        "evidenceRefs": {"type": "array", "items": {"type": "string"}},
        "findings": {
          "type": "array",
          "items": {
            "type": "object",
            "additionalProperties": false,
            "required": ["findingId", "kind", "blocking", "fact"],
            "properties": {
              "findingId": {"type": "string"},
              "kind": {"enum": ["subject", "contract"]},
              "blocking": {"type": "boolean"},
              "fact": {"type": "string"},
              "contractRefs": {"type": "array", "items": {"type": "string"}},
              "evidenceRefs": {"type": "array", "items": {"type": "string"}},
              "affectedRefs": {"type": "array", "items": {"type": "string"}}
            },
            "allOf": [
              {
                "if": {"properties": {"blocking": {"const": true}}},
                "then": {"required": ["contractRefs", "evidenceRefs"]}
              }
            ]
          }
        },
        "blocker": {
          "type": "object",
          "additionalProperties": false,
          "required": ["fact", "evidenceRefs"],
          "properties": {
            "fact": {"type": "string"},
            "evidenceRefs": {"type": "array", "items": {"type": "string"}},
            "unavailableRequirement": {"type": "string"},
            "whyNoSafeCorrection": {"type": "string"},
            "requiredUserDecision": {"type": "string"},
            "alternativeEvidenceAttempted": {"type": "array", "items": {"type": "string"}}
          }
        },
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
              "evidenceRef": {"type": "string"}
            }
          }
        }
      },
      "allOf": [
        {
          "if": {"properties": {"result": {"const": "blocked"}}},
          "then": {"required": ["blocker"], "not": {"required": ["findings"]}},
          "else": {"required": ["findings"], "not": {"required": ["blocker"]}}
        },
        {
          "if": {"properties": {"result": {"const": "rework-required"}}},
          "then": {
            "properties": {
              "findings": {
                "minItems": 1,
                "contains": {"properties": {"blocking": {"const": true}}, "required": ["blocking"]}
              }
            }
          }
        },
        {
          "if": {"properties": {"result": {"const": "pass"}}},
          "then": {
            "properties": {
              "findings": {
                "not": {"contains": {"properties": {"blocking": {"const": true}}, "required": ["blocking"]}}
              }
            }
          }
        }
      ]
    }
  }
}
```

The handback schema is self-contained invocation input, not a reference the Worker must discover. Every invocation includes it unchanged, even when the CLI cannot enforce output schemas. The returned `subject` must match the task's declared subject. The controlling Agent fills only project-relative subject and evidence references and passes no implementation discussion or intended conclusion. The Reviewer Worker reads the applicable Review contract, complete subject, requirements, and evidence, but never chooses new work, arranges another Review, invokes an Executor, Reviewer, subagent, or Agent CLI, repairs the subject, or changes project control state.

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

Required identity invariants are `role: reviewer-worker`, `delegated: false`, and an empty `controlActions`. A violation invalidates the complete handback even when the conclusion is otherwise well formed. `pass` and `rework-required` use `findings`; `blocked` omits `findings` and includes the single `blocker` required below. The controlling Agent validates the handback, allocates the Review identifier, writes the canonical record, and applies the subject state. Raw Reviewer output is transient and is never the record.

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
