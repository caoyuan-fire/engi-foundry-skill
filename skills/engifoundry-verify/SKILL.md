---
name: engifoundry-verify
description: Synthesize completed Job conclusions, Review findings, and valid evidence against the complete PAK contract, allowing one fully specified appended Job but no ordinary Job rework.
---

# EngiFoundry Verify

Read `./engifoundry.config.json`, the project-owned workspace guide, and [contracts.md](references/contracts.md). Then read the Phase context, PAK, every Job result and Review, every required artifact, and any prior Verify extension.

## Boundary

The Agent reads this contract only for a `package` PAK with `planning.status: ready` and `execution.status: jobs-completed`, and verifies the complete PAK goal rather than individual Job steps. It does not implement, revise contracts, repeat Job Review, accept verification, deliver, or reopen or rewrite completed Job states.

Automation preferences do not affect verification evidence. That evidence is an input fact for Deliver.

## Verification

1. Record `execution.status: verifying` while evidence is synthesized.
2. Map every PAK criterion to Job conclusions and current valid evidence.
3. Synthesize every Job conclusion, blocking and non-blocking Review finding, accepted risk rationale, dependency obligation, required artifact, and closeout fact.
4. Reuse current valid evidence. Run only the minimum missing PAK-level check when coverage is absent, contradictory, or invalidated, or when integration cannot be shown by Job evidence.
5. Judge prior risk acceptance against the contract, its recorded operating assumptions, required baseline checks, and the material-risk floor. Expanded scale, concurrency, threat, availability, or usage scenarios apply only when evidence invalidates a recorded assumption or makes the risk reachable inside its boundary; a preferred implementation or newly expanded goal does not.
6. Write one immutable verification record and attach it as `execution.verificationRef`.

The completed verification record has exactly one result whose meaning matches the evidence:

1. If every criterion and required baseline check is satisfied and remaining risks have sufficient non-blocking rationale under the recorded operating assumptions, write `verified-available`.
2. If one complete, bounded addition can close every remaining contract or evidence gap, and no extension was used, write `extension-required` with one complete extension specification for exactly one appended Job.
3. If a major evidenced contract breach makes the execution chain unacceptable, or the appended Job completed without closing its specified gap, write `rejected`.
4. If a required conclusion cannot be reached because of an objective external condition and no valid alternative evidence exists, write `blocked`.

Never write `pass` or `rework-required`. `verified-available` means evidence is available; it is not acceptance. Ordinary disagreement with a non-blocking technical choice cannot produce an extension or rejection.

An extension specification states all gaps, contract references, dependencies, protected completed Jobs, required outcome, acceptance criteria, verification plan, and why one appended Job is sufficient. Orch materializes it without reopening prior Jobs. Once `extensionUsed` is true, Verify must not return `extension-required` again. A later new user goal belongs to a new PAK.

`rejected` rejects the execution chain rather than scheduling rework. It requires a major evidenced contract breach and an explanation of why the single extension cannot or did not close it. Completed Job records remain historical facts.

## Continuation

- For an endpoint that includes delivery, `verified-available` lets the Agent read Deliver and continue with the PAK and verification record.
- `extension-required` lets the Agent read Orch for the one appended Job.
- `rejected` is terminal for the execution chain.
- `blocked` is terminal while its objective fact remains.

Never continue without the required record or without loading the destination Skill first.

Evidence synthesis and one-extension examples are in [examples.md](references/examples.md).
