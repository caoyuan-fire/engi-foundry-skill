---
name: engifoundry-tdd
description: Apply test-driven development to a task only when the user invokes this skill or explicitly asks to execute the work using TDD. Requires completed EngiFoundry Init.
---

# EngiFoundry TDD

Use this Node only when the user explicitly references it for execution, such as `$engifoundry-tdd`, or clearly asks to carry out the current task using TDD. Use the project's `engifoundry.config.json` and its referenced initialization record to confirm Init is complete if Router has not already confirmed it. Without completed Init, follow the Constitution's uninitialized-workspace rule.

## Implement behavior changes

1. Identify the smallest observable behavior that should change. Write or reuse a focused test before changing the implementation. Run it against the current implementation and confirm it fails for the expected reason.
2. Make the smallest implementation change that satisfies the behavior. Rerun the focused test and the relevant existing checks.
3. Refactor when it improves the changed code. Keep the behavior fixed and rerun the affected checks.

If a failing test cannot be run or cannot represent the behavior, record the specific limitation and use other suitable evidence within the authorized scope. Report what the evidence actually shows, including any step that could not be completed.

Apply this sequence to the implementation steps of an explicitly requested OCHESTR plan. Checks and acceptance remain part of the current task.
