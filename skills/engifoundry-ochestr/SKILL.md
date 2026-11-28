---
name: engifoundry-ochestr
description: In an initialized EngiFoundry project, record and execute a plan when the user explicitly asks for OCHESTR or for planning followed by execution.
---

# EngiFoundry OCHESTR

Use this Node only after the project completes Init and Router establishes explicit OCHESTR intent. The current Agent plans then executes within the authorized scope. Read [the plan contract](references/contracts.md) and Router [Runtime Rules](../engifoundry-router/references/runtime-rules.md). When asked to resume a specific OCHESTR plan, read its scope and current status before acting.

## Plan

1. Use `.engifoundry/packages/`. The Node creates its directory and files when it records the first plan. Use a Phase to group related plans, defaulting to `PHASE-001`.
2. Before implementing, record the goal, scope, steps, expected results, dependencies, and checks needed to complete the plan. Combine steps that are clearer together. Confirm each dependency refers to an existing Job and that the steps can run in dependency order. Set `planning.status: ready` after checking that the plan is actionable and in scope.
3. A plan-only request ends with the plan. Otherwise proceed to execution within the authorized scope. If facts require a revision, preserve completed steps and evidence, and change only the affected part of the plan. Seek authorization for a material scope or authority change.

## Execute

Start implementation only with `planning.status: ready`. Follow the recorded dependencies, starting from the current step statuses. Check actual outputs as each step is carried out. Record a short result and the evidence supporting each completed step. Keep unresolved failures and blockers visible. Resume from the recorded state when the blocker is resolved.

Check the overall goal against the accumulated evidence and the checks required by the plan. Write a handoff when the task level is HANDOFF_NODE. Apply the [task's acceptance level](../engifoundry-router/references/runtime-rules.md#acceptance-before-delivery) before carrying out the requested delivery actions under the normal authorization boundaries.

## Plan Files

The package root holds OCHESTR plans. Keep them out of broad stage, commit, or push operations unless the user explicitly includes them. The allocation scripts install the Node's Git ignore template in that directory when it has no ignore file. Plan and step Markdown templates live under [references/templates](references/templates).

## Commands

- macOS/Linux: `sh <ochestr-skill-root>/scripts/orch.sh create-phase|create-ochestr|check --project-root <project-root> [options]`
- Windows: `powershell -ExecutionPolicy Bypass -File <ochestr-skill-root>/scripts/orch.ps1 -Action create-phase|create-ochestr|check -ProjectRoot <project-root> [options]`

Pass the target project explicitly. The helpers allocate and check the record structure. The Agent fills in the plan and decides when it is ready.

Use `create-phase` when the project needs its first Phase. Pass the Phase ID, number of steps, and title to `create-ochestr` with `--phase-id`, `--job-count`, and `--title`, or `-PhaseId`, `-JobCount`, and `-Title` on Windows. After filling the plan, run `check` with its Phase and package IDs before marking it ready.
