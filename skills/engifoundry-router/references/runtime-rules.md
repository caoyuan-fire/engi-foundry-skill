# Runtime Rules

## Execution

The current Agent carries out the authorized work. Both task levels use the [Constitution's DIRECT standards](../../engifoundry/references/constitution.md#direct), including its defect repair sequence.

## Acceptance Before Delivery

Apply the [Constitution's L1–L3 acceptance rules](../../engifoundry/references/constitution.md) within the current task. Choose the task level and execution mode independently of acceptance.

## HANDOFF_NODE

When the requested task or milestone finishes, write one Markdown note under `.engifoundry/artifacts/handoffs/`. Create the directory when needed. Use the project template at `.engifoundry/templates/handoff.md` when present, otherwise use the [bundled template](../../engifoundry-init/references/templates/handoff.md). Name the file `YYYY-MM-DD-<task-slug>.md` and add a numeric suffix if the name is taken. Preserve earlier notes. A later session can use the latest relevant note as a starting point.

Write enough for the next person to continue. Include stage changes, outcomes and their evidence, and the architecture or boundaries relevant to the work. Include follow-up plans, principles that need explanation, and hard problems solved when applicable. Point to the files and decisions that matter. Omit empty sections and routine logs. If a real milestone has been reached but the overall goal is incomplete, describe the completed portion, remaining work, and any blocker accurately. Include the note's path when reporting the result.

## Progress

Report meaningful changes, results, risks, or blockers concisely. Keep working through routine steps within authorization. When work resumes later, use the current records and relevant handoff without replaying completed work.
