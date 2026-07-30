---
name: engifoundry-audit
description: Classify new EngiFoundry work for a minimal direct PAK, a fully planned Package PAK, or a factual block. Use when deciding the required orchestration depth.
---

# EngiFoundry Audit

Use this classification only after complete Initialization. Read the configured Workflow file and inspect only the new task facts needed for classification. Unconfigured direct fallback bypasses Audit because it has no project preference or heavyweight execution authority.

## Boundary

The Agent applies these rules only to classify new work as `direct`, `package`, or `blocked`. Classification does not execute, plan, split Jobs, edit files, ask for approval, or write durable records. Work already bound to a PAK or Job does not need another Audit classification.

Keep only concise observed facts sufficient to support the classification. Do not introduce recommendations or proposed implementation.

## Decision

Classify as `package` regardless of preference when the user explicitly requests full Package or Job orchestration, the work requires Executor delegation or durable cross-session or human handoff, or direct action cannot reliably control material security, data, release, migration, destructive, or delivery risk. Executor use is a heavyweight-path signal; a `direct` task is always executed by the controlling Agent. A possible need for bounded independent Review does not by itself make a task `package`.

Multiple operations do not by themselves justify `package`. Locating, editing, and testing are ordinary steps inside one atomic goal. Treat work as meaningfully decomposable when most proposed Jobs have an independent outcome, independent acceptance, independent Review value, and a dependency or handoff worth recording.

Otherwise apply `actionPreference`. Prefer the lightest classification that can still close the task without scope drift and with conclusive final verification:

- `package-first`: prefer `package` when meaningful decomposition exists; keep atomic work `direct` even when it has several execution steps.
- `balanced`: use `package` for multiple independently acceptable units, material dependency risk, delegation, or handoff; otherwise use `direct`.
- `direct-first`: use `direct` unless full orchestration has demonstrable decomposition, Review, risk-control, delegation, or handoff value.

Ordinary implementation uncertainty inside one atomic goal does not produce `package`. Unresolved scope, independent-deliverable, dependency, handoff, or material-risk ambiguity produces `package`, not `blocked`. Use `blocked` only when an objective inaccessible or invalid required input prevents classification and no available fact supports either actionable result. State the exact input and observed failure.

Both actionable results read Orch. `direct` creates one minimal PAK and Job requirement contract before the controlling Agent acts; `package` creates the complete planned contracts. Classification itself still writes nothing.
