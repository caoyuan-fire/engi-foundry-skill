---
name: engifoundry-router
description: Declare EngiFoundry Node Skill contracts, their project-state signals, records, responsibilities, and possible navigation destinations so the Agent can assemble the contracts needed for a request.
---

# EngiFoundry Router

## Entry

When `./engifoundry.config.json` exists, this Router must be loaded before runtime contract selection on every user turn. It remains in session context, and the Agent may reread it whenever useful. After a stage operation completes, the Agent may reread this Router against current records before selecting more contracts.

With a root configuration, read the configured Initialization record before applying runtime contracts. An Init interaction already active in the current conversation continues under the Init Lock. When initialization is `complete`, every new actionable engineering request uses the state signals below whether or not the user names EngiFoundry; Audit, not explicit invocation, selects `direct` or `package`.

When the root configuration is absent, Entry loads this Router only for an explicit request to use EngiFoundry for actionable engineering work. When a root configuration exists but initialization is not `complete`, an equivalent explicit request may also use the fallback below; a request to continue or complete initialization reads Init instead. In either incomplete case, a request that does not explicitly ask to use EngiFoundry proceeds normally and is not captured by the incomplete runtime.

## Unconfigured Direct Fallback

For an explicit actionable EngiFoundry request without complete Initialization, do not require or silently perform Init. The Agent may concisely suggest initialization for project preferences, Package planning, Executor delegation, or configured automation, then continues the current request without waiting for that choice.

Use controlling-Agent `direct` regardless of task complexity because unconfigured work has no authorized heavyweight preferences or Executor contract. Do not read missing configuration, run Audit, create a `package` PAK, invoke Exec or Deliver, or infer project preferences. Read Orch only for its unconfigured direct record contract, create the minimal PAK and `JOB-001` under the default `.engifoundry/packages/`, then implement under Group Rules. Preserve the basic discipline explicitly: use test-first development for behavior changes when feasible, debug from reproduced evidence, select task-appropriate Test evidence, and close through mandatory Verify under the default `.engifoundry/artifacts/verification/`. Creating these sparse task records is not project initialization and must not create `engifoundry.config.json` or preference files. A later explicit Init preserves and adopts these records.

## Executor Worker Mode

An input carrying protocol `engifoundry.executor-task/v1` is a delegated Executor task, not a controlling-session request. Treat its declared `role: executor-worker`, `controllerOwned: true`, `delegationDepth: 1`, and `childAgentBudget: 0` as a hard identity boundary. Execute only its referenced Job contract and return one object conforming to the complete handback schema embedded in the task; never guess the format or search for another schema. Runtime contract selection, project-state routing, Executor, Reviewer, subagent, or Agent CLI invocation, control-record changes, and controlling-Agent behavior are forbidden in this mode. This rule applies whether the envelope arrives through native structured input, a system/instruction channel, or the canonical plain-text wrapper.

## Reviewer Worker Mode

An input carrying protocol `engifoundry.reviewer-task/v1` is a delegated Review task, not a request to arrange Review or act as the controlling session. Treat its declared `role: reviewer-worker`, `controllerOwned: true`, `delegationDepth: 1`, and `childAgentBudget: 0` as a hard identity boundary. Inspect only the referenced subject and evidence, apply `engifoundry-review`, and return one object conforming to the complete handback schema embedded in the task; never guess the format or search for another schema. Runtime contract selection, project-state routing, implementation or repair, Executor, another Review, subagent or Agent CLI invocation, control-record writes, and controlling-Agent behavior are forbidden in this mode. This rule applies whether the envelope arrives through native structured input, a system/instruction channel, or the canonical plain-text wrapper.

## Node Contracts

| Contract | Responsibility | Project-owned inputs | Recorded result facts | Possible next contracts |
| --- | --- | --- | --- | --- |
| `engifoundry-init` | Create, migrate, or modify the EngiFoundry scaffold and preferences. | Current or legacy scaffold, Initialization, Executor, and Workflow configs. | `complete` or `cancelled`. | Any runtime contract selected by the Agent after completion. |
| `engifoundry-orch` | Create a minimal direct PAK or create and revise complete Package contracts. | Phase index, Roadmaps, PAK and Job contracts. | Recorded `direct`, `ready`, one appended Job, explicit draft, `discarded`, or factual `blocked`. | Minimal PAK direct action; `engifoundry-exec` for a ready Package PAK. |
| `engifoundry-exec` | Use the configured Executor to execute and Review ordered heavyweight Package Job steps. | PAK and Job contracts, Executor and Workflow configs, Job results and Reviews. | `jobs-completed` or factual `blocked`. | `engifoundry-verify`; after user authorization, `engifoundry-orch` for a required contract revision. |
| `engifoundry-verify` | Apply the mandatory closure gate: accept a direct requirement contract, or synthesize Package evidence against the complete PAK contract. | Direct requirement and execution evidence, or Package acceptance criteria, artifacts, Job results, and Reviews. | Direct `verified`, `rework-required`, or factual `blocked`; Package `verified-available`, one `extension-required`, `rejected`, or factual `blocked`. | Direct completion or controlling-Agent correction; `engifoundry-deliver`; `engifoundry-orch` for the single appended Job; terminal rejection or block. |
| `engifoundry-deliver` | Apply automation preferences to available verification and close delivery. | Verify evidence and Workflow config. | Delivery complete, approval pause, rejection, or factual `blocked`. | `engifoundry-exec` for rejected acceptance requiring implementation rework; `engifoundry-orch` when rejection changes the contract; terminal. |

## State Signals

| Recorded signal | Candidate contract |
| --- | --- |
| Initialization is incomplete and the user asks to continue it, or preferences are being changed. | `engifoundry-init` |
| Entry selects unconfigured direct fallback for an explicit actionable request. | Minimal PAK direct action, then `engifoundry-verify`; never Audit or Package orchestration. |
| A new actionable request has no PAK. | `engifoundry-orch` for Audit and PAK allocation. |
| A PAK declares `executionMode: direct` and its Job is incomplete. | Minimal PAK direct action under Group Rules. |
| A direct Job has implementation output and current evidence but no successful verification. | `engifoundry-verify` for mandatory closure. |
| Direct verification records `rework-required`. | Controlling-Agent bounded correction, then `engifoundry-verify` again. |
| Direct verification records `verified`. | Mark direct execution `completed`; terminal. |
| No applicable ready PAK exists, or an authorized contract revision is needed. | `engifoundry-orch` |
| A ready PAK has incomplete or rework Jobs. | `engifoundry-exec` |
| A Job is `approval-pending`. | `engifoundry-exec` |
| Execution or Review is blocked because safe continuation requires a contract, design, scope, or authority decision. | Pause for the user decision; `engifoundry-orch` after authorization. |
| PAK execution is `jobs-completed`. | `engifoundry-verify` |
| Current verification is `extension-required`. | `engifoundry-orch` for its one appended Job. |
| Current verification is `rejected`. | Terminal for that execution chain. |
| Current verification evidence is `verified-available`. | `engifoundry-deliver` |
| Delivery is `acceptance-pending`. | `engifoundry-deliver` |
| Delivery acceptance is rejected for implementation reasons. | `engifoundry-exec` |
| Delivery acceptance changes the contract. | `engifoundry-orch` |

## Typical Sequence

```text
Orch, Exec, Verify, Deliver
```

This is the usual contract order for an end-to-end packaged goal, not control logic. State signals and destinations are declarations, not routing commands.

The Agent should use the user's requested endpoint, current records, the typical sequence, and possible destinations to select a reasonably complete contract set for end-to-end completion rather than only the smallest immediate contract. Completed stages need not be selected again unless they are relevant rework destinations. An explicitly stage-bounded request remains bounded to that stage.

The Agent selects, combines, and rereads the Skill contracts needed to complete the user's request from project configuration, records, and conversation intent.

## PAK Mode

Every current PAK declares `executionMode` as `direct`, `package`, or `migration`; mode is never inferred from record structure. A missing mode is valid only for a provenance-confirmed migrated legacy record. `direct` uses its minimal PAK record without Package planning, Exec, or Deliver, but always closes through Verify. `package` uses recorded state signals. Migration PAKs are historical, preserved without runtime Review, challenge, or routing.

## Repository Boundary

`.engifoundry/packages/` is outside the scope of every stage, check-in, commit, and push request unless the user explicitly states that task packages are to be included in repository history. Broad requests such as "commit the current changes", "commit everything", or their equivalents leave this boundary unchanged. Only explicit task-package inclusion authorizes overriding the configured `.gitignore` rule for this directory.

## Pause Records

When packaged work pauses before completion because user or external input is required, the Agent writes one concise human-readable `<artifact-root>/records/<phase-id>/<package-id>/PAUSE-<NNN>.md` before ending the turn. Allocate the identifier monotonically and keep each file immutable. Its content matches the pause fact: an execution summary, current engineering state, or human acceptance checklist as applicable. Include the reason, relevant evidence, required input, and next entry point without duplicating machine records. Automatic continuation and completed delivery are not pause points.

## Group Rules

The current authorized contract is the controlling standard. Continue whenever observed reality can still be reconciled with it through permitted work. A pause or `blocked` conclusion requires objective evidence that reconciliation is impossible within the current contract, or that a user or external fact explicitly required by the contract is currently unavailable. Difficulty, uncertainty, failed attempts, Review count, implementation preference, or the absence of an immediately known solution never establishes an interruption.

Quality improvement remains a Package Review goal within the contract's recorded operating assumptions, project baseline rules, and observed evidence. Direct Review follows its bounded requirement-first profile. Scale, concurrency, threat, availability, or usage scenarios outside those boundaries cannot become blocking unless evidence shows that a recorded assumption is false or a material risk is reachable inside the declared boundary.

For `direct`, keep execution maximally light while enforcing a hard closure gate. The controlling Agent implements the bounded requirement itself and decides whether any Test or fresh-context Review is useful. Review is permitted but never mandatory merely because the task is direct. Test selection follows the task: for example, behavior or UI work may require real runtime or device evidence, while a deterministic path bug may be best proved by a focused unit test. TDD applies only when the task explicitly requires it or test-first work is genuinely necessary to establish the behavior boundary. Before delivery, Verify is mandatory and must prove that the requirement is satisfied, the implementation has not drifted from authorized scope, and the result is acceptably evidenced. A light process never relaxes this closure requirement.

For `package`, apply its recorded engineering discipline, Review decisions, and full Verify and Deliver contracts. Package structure carries the additional controls justified by heavyweight work.

## Supporting Skills

`engifoundry-audit`, `engifoundry-review`, and `engifoundry-docs` are reusable EngiFoundry rules rather than Nodes. Docs applies only when the user explicitly requests a detailed human-readable document from project records. Runtime contracts state when supporting rules apply and how the Agent continues from recorded facts. Minimal PAK direct action is a declared non-Node destination after Orch records it; its mandatory final Verify remains a Node closure gate.

## External Skill Routes

External Skills are optional integrations, not Nodes or supporting rules in this bundle.

| External Skill | Match intent | Outcome |
| --- | --- | --- |
| `engi-design` | An explicit `$engifoundry` product visual-design request to create, resume, review, revise, extend, or finalize a design; for example, `$engifoundry 帮我设计一个运营后台`. | Accepted project-root `DESIGN.md`, with intermediate state owned by the external contract under `.engifoundry/design/`. |

1. Consider only external Skills discoverable in the current host's available Skills list.
2. Match explicit user intent, then read and apply only the selected external Skill contract.
3. Omit an unavailable route silently, without mentioning the missing Skill, suggesting installation, or creating a blocker. Continue selecting from the available EngiFoundry contracts using the remaining request intent and project facts.
4. Resolve multiple matching external routes from the requested outcome and boundaries; ask only when a material ambiguity remains.
5. Keep external routes outside the Node sequence, State Signals, supporting-rule membership, and Package records unless the request independently includes packaged engineering work.
