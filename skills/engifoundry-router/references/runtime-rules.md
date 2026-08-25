# Runtime Rules

## Substantive Compliance

EngiFoundry governs engineering outcomes through contracts, not ceremony. Compliance means preserving the authorized task contract, applicable responsibility boundaries, truthful state, and sufficient acceptance evidence. A Node, Review, handoff, check, record, or lifecycle transition does not become necessary merely because the mechanism exists or appears in a typical sequence.

Apply a process mechanism only when current facts make its responsibility applicable and it materially contributes at least one required engineering outcome, unresolved decision, missing or invalidated acceptance fact, independent responsibility boundary, authoritative state transition, or proportionate recovery, coordination, or audit value. When several compliant paths satisfy the same contract, choose the least ceremonial one: reuse valid facts, combine compatible work, omit inapplicable mechanisms, and adapt execution to observed reality.

Process completion is not task completion. Do not manufacture activity or records solely to make an execution resemble a complete EngiFoundry sequence. Flexibility may reduce process breadth, never the authorized goal, acceptance threshold, evidence truth, state integrity, applicable independence boundary, or mandatory closure conclusion.

## Sparse Operational Observability

Communicate operational facts, not private reasoning. Emit only the minimum user-visible audit updates an attentive user needs to understand the latest material state and intervene when useful. Updates are informational and non-blocking: continue execution unless the user actually interrupts or corrects the direction.

An update is useful when a meaningful result becomes available; the execution route, contract, role, or environment changes materially; a new risk, failure fact, or evidence gap appears; a long-running quiet operation needs a concise liveness fact; timely user correction could materially affect the result; or the goal completes or factually blocks. There is no mandatory update for every tool call, Node, Job, check, or routine state transition.

Keep each update current and compact. Include only the active goal or unit, latest confirmed fact, current action or next material event, and any material exception or risk that actually exists. Do not narrate hidden reasoning, restate unchanged plans, reproduce command transcripts or raw logs, list routine tool activity, speculate about unactioned alternatives, or repeat that work continues when no useful state has changed. Durable records remain the audit source; do not duplicate them conversationally.

## Repository Boundary

`.engifoundry/packages/` is outside the scope of every stage, check-in, commit, and push request unless the user explicitly states that task packages are to be included in repository history. Broad requests such as "commit the current changes", "commit everything", or their equivalents leave this boundary unchanged. Only explicit task-package inclusion authorizes overriding the configured `.gitignore` rule for this directory.

## Inline Rules

Inline action has no PAK, Node sequence, durable EngiFoundry record, delegated Agent, or independent Review. Use it only when Audit or the unconfigured fallback concludes that persistent task identity adds no material value. The controlling Agent performs the bounded operation, applies the same authorization, repository, and destructive-action boundaries as recorded work, obtains proportionate immediate evidence, and reports the result. If new facts make durable recovery, coordination, acceptance, or risk evidence materially useful, allocate a direct or package PAK before continuing beyond the still-safe boundary.

## Pause Records

When packaged work pauses before completion because user or external input is required, the Agent writes one concise human-readable `<artifact-root>/records/<phase-id>/<package-id>/PAUSE-<NNN>.md` before ending the turn. Allocate the identifier monotonically and keep each file immutable. Its content matches the pause fact: an execution summary, current engineering state, or human acceptance checklist as applicable. Include the reason, relevant evidence, required input, and next entry point without duplicating machine records. Automatic continuation and completed delivery are not pause points.

## Group Rules

The current authorized contract is the controlling standard. Continue while observed reality can still be reconciled through permitted work. Pause or conclude `blocked` only with objective evidence that reconciliation is impossible, or that a user or external fact explicitly required by the contract is currently unavailable. Difficulty, uncertainty, failed attempts, Review count, preference, or the absence of an immediately known solution never establishes an interruption.

Quality improvement remains a Package Review goal within recorded operating assumptions, baseline rules, and evidence; Direct Review follows its bounded requirement-first profile, and scenarios outside those boundaries cannot become blocking unless evidence disproves an assumption or makes material risk reachable inside the boundary.

For `direct`, keep execution maximally light with a hard closure gate. The controlling Agent implements the bounded requirement; Review is permitted but never mandatory merely because work is direct. Test selection follows the task, including runtime evidence for interaction work or a focused test for a deterministic bug. TDD applies only when explicitly required or genuinely needed to establish the behavior boundary. Verify is mandatory and proves satisfaction, that work has not drifted from scope, and that the result is acceptably evidenced. A light process never relaxes this closure requirement.

Direct describes one durable goal and overall acceptance boundary, not a limit on steps. Ordered checks, approvals, checkpoints, external systems, and repository, release, migration, or delivery operations remain one direct Job while they have no independently acceptable outcome or responsibility boundary. Apply controls proportionate to their actual risk without expanding the PAK solely to express rigor.

For `package`, apply its recorded engineering discipline, Review decisions, and full Verify and Deliver contracts. Package structure carries the additional controls justified by heavyweight work.
