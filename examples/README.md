# Examples

- **DIRECT**: Correct an isolated input validation bug and run the focused regression check.
- **HANDOFF_NODE**: In an initialized workspace, finish a dependency migration and write a handoff with the affected interfaces, verification, and remaining rollout steps.
- **OCHESTR**: In an initialized workspace, the user says “先编排后执行”. Record the order of the migration steps and then execute the plan. If the migration also qualifies as HANDOFF_NODE, write its handoff at the end.
