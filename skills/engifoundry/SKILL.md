---
name: engifoundry
description: "Load at session start. Apply document delivery rules in every workspace. Check only ./engifoundry.config.json at the project root to route project workflows."
---

# EngiFoundry Entry

Inject this entry once at the start of every session. Apply its rules to every user turn.

Use the Constitution already supplied by the host. If the host loaded only this Skill, read the [bundled Constitution](references/constitution.md) in full.

## Document Delivery

In every workspace, load [engifoundry-trueman](../engifoundry-trueman/SKILL.md) by default before drafting or revising a document intended for delivery to people. This includes articles, reports, specifications, guides, and handoff notes. A document delivered as a chat message follows the same rule. Ordinary chat replies and temporary work notes follow the Constitution.

## Project Workflows

1. At session start, check exactly `<project-root>/engifoundry.config.json` once. Do not search for it.
2. If it exists, read `engifoundry-router/SKILL.md` in full before responding to the user.
3. If it does not exist, apply the Constitution's uninitialized-workspace rule. Coding work also uses the DIRECT standards stated there, even without an explicit EngiFoundry request. Continue the authorized task without loading the Router or recording an EngiFoundry task.
4. In an uninitialized workspace, load `engifoundry-init/SKILL.md` only for an explicit request to initialize, scaffold, onboard, connect, migrate, or upgrade the project for EngiFoundry.
5. After Init completes, check exactly `<project-root>/engifoundry.config.json` once again. If it now exists, immediately read `engifoundry-router/SKILL.md` in full. Do not require a new session.

Reading only Router metadata or a summary is forbidden. The Router governs project workflows after it is loaded. Document delivery follows the Entry in every workspace.

Initialization intent is semantic. Initialization language without an explicit EngiFoundry identifier must never start Init.

Never scan for configuration. Never recognize any other filename, location, or project signal. Do not validate configuration content or project records; Init and Node skills own those rules.

Use this entry only to select the applicable rules above.
