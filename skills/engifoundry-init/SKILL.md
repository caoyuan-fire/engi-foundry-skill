---
name: engifoundry-init
description: Create the EngiFoundry root configuration and core templates without an interactive setup.
---

# EngiFoundry Init

Use Init for an explicit EngiFoundry initialization request. Run it without questions. Create `engifoundry.config.json` and `.engifoundry/` with the workspace guide, initialization record, and main handoff template. The workflows that produce records create their own directories when needed.

Resolve the bundled script relative to this Skill and pass the target project root explicitly. Run `init`, then `check`. Existing project files outside these targets stay in place. Report conflicts at a core path with its location.

For an explicit migration or upgrade request, read [migration.md](references/migration.md).

## Commands

- macOS/Linux: `sh scripts/init.sh init|check --project-root <project-root>`
- Windows: `powershell -ExecutionPolicy Bypass -File scripts/init.ps1 -Command init|check -ProjectRoot <project-root>`
