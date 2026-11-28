# OCHESTR Plan Records

## Layout

```text
<package-root>/
  PHASE-001/
    phase.config.json
    PAK-001/
      package.config.json
      summary.md
      jobs/
        JOB-001/
          job.config.json
          job.md
```

A Phase groups related plans. A PAK represents one goal. Each Job directory is one step with an outcome that can be checked. The directories identify which Jobs belong to the plan, and each Job's configuration records its dependencies. Allocate identifiers in order and retain them when resuming. Historical records can be consulted for evidence when useful.

## Plan

`summary.md` gives the goal, starting point, scope, expected outputs, and how the plan will proceed. `package.config.json` records the identities, execution mode, current status, and overall acceptance.

```json
{
  "schemaVersion": 3,
  "phaseId": "PHASE-001",
  "packageId": "PAK-001",
  "executionMode": "OCHESTR",
  "title": "Add a compatibility adapter",
  "planning": {"status": "ready"},
  "execution": {"status": "not-started"},
  "acceptanceCriteria": ["Both supported client versions work with the adapter."],
  "requiredArtifacts": []
}
```

Planning is `draft` until the scope, dependencies, and acceptance are sufficiently clear, then `ready`. Execution begins at `not-started`, becomes `in-progress` when work begins, and ends at `completed` when the overall acceptance criteria hold. Use `blocked` for an actual unresolved constraint and record it in the affected step or summary.

## Step

`job.md` covers the concrete outcome and check. Add a concise implementation result, explained blockers when present, and references to any evidence that matters when handing off or resuming. Keep file boundaries, dependencies, and acceptance in `job.config.json`:

```json
{
  "schemaVersion": 3,
  "phaseId": "PHASE-001",
  "packageId": "PAK-001",
  "jobId": "JOB-001",
  "status": "planned",
  "dependsOn": [],
  "allowedAreas": ["src/adapter", "tests/adapter"],
  "forbiddenAreas": [],
  "stopConditions": [],
  "acceptanceCriteria": ["The compatibility cases pass."],
  "requiredOutputs": [],
  "evidenceRefs": []
}
```

Step status reflects the current facts: `planned`, `in-progress`, `completed`, or `blocked`. Required outputs and artifacts may be empty when evidence in the work itself suffices. Check completed steps against their acceptance criteria before starting dependent steps.
