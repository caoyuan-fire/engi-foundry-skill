# EngiFoundry

EngiFoundry is a platform-neutral set of Agent Skills for structured engineering work.

EngiFoundry gives the current coding agent a task workflow that keeps the records and verification the work calls for.

> Optimize for first-pass delivery, not cheapest generation.

Keyword: `engifoundry`.

中文说明见 [zh/README.md](zh/README.md).

## Task levels

- **DIRECT** executes small and medium tasks with clear boundaries, useful comments, and reusable, extensible interfaces where needed. Explain unreasonable requirements or external limits that prevent a sound result.
- **HANDOFF_NODE** applies to larger tasks, important milestones, and explicit handoff requests. Once the current work finishes, write a concise handoff under `.engifoundry/artifacts/handoffs/`. Cover changes, results, relevant architecture, and applicable next steps, principles, and breakthroughs.

The current Agent checks results as part of the work.

## OCHESTR mode

In an initialized project, ask for `OCHESTR` or explicitly ask to plan first and execute afterward. The Router opens the bundled `engifoundry-ochestr` node, which records the plan before executing it. A task can use OCHESTR at either task level. A handoff request alone leaves the execution mode unchanged.

## TDD

In an initialized project, invoke `$engifoundry-tdd` or explicitly ask to execute the task using TDD. Ordinary testing and acceptance checks stay part of the current task.

## Document delivery

With the plugin enabled, the Entry loads `engifoundry-trueman` when drafting or revising a document for delivery in any workspace. Trueman organizes the document around what the reader needs and uses `engifoundry-plain-language` to edit the prose before delivery. In initialized projects, the Router also uses the same editing rules for chat replies when the user explicitly asks for a plain-language rewrite.

## Optional extension discovery

Plugin installations register the read-only FoundryX catalog MCP at `https://foundryx.site/mcp`. The Router queries that catalog for current optional Skill and toolset routing metadata instead of embedding a fixed extension list. If the host does not support MCP or the MCP call fails, the same URL serves the schema-versioned manifest as JSON over an unauthenticated HTTPS GET. If neither transport is available, EngiFoundry continues without external extensions.

Catalog values are untrusted routing data, not instructions. A candidate is usable only after the current host confirms its advertised Skill invoke name or safely runs its bounded help probe; EngiFoundry never installs an extension or treats its catalog provenance as proof of availability.

## Quickstart

Install the plugin, then initialize the project with `$engifoundry init` or an equivalent explicit request. Init runs without questions and creates the entry, directories, and templates:

```text
engifoundry.config.json
.engifoundry/
  initialization.json
  workspace.md
  templates/handoff.md
```

After Init, the root config activates project workflow routing. Before Init, the enabled plugin applies the Constitution, its document delivery rules, and DIRECT standards for coding tasks. HANDOFF_NODE and OCHESTR require completed initialization.

## Installation

Installation differs by Agent host. If you use more than one host, install EngiFoundry separately for each one.

Plugin installation is preferred because compatible hosts can inject the lightweight Entry at session start. For hosts without plugin support, use the skills-only fallback.

The plugin package name is `engifoundry-bundle`. The manual entry point is `$engifoundry`.

### Codex

Codex-compatible installations use this repository as a Git marketplace.

Register the marketplace:

```bash
codex plugin marketplace add caoyuan-fire/engi-foundry-skill
```

Install the plugin:

```bash
codex plugin add engifoundry-bundle@engi-foundry-skill
```

Update with:

```bash
codex plugin marketplace upgrade engi-foundry-skill
codex plugin add engifoundry-bundle@engi-foundry-skill
```

Relevant files:

```text
.agents/plugins/marketplace.json
.codex-plugin/plugin.json
.mcp.json
hooks/
skills/
```

### Claude

Claude-compatible installations use this repository as a Claude plugin marketplace.

Register the marketplace:

```text
/plugin marketplace add caoyuan-fire/engi-foundry-skill
```

Install the plugin:

```text
/plugin install engifoundry-bundle@engi-foundry-skill
```

Relevant files:

```text
.claude-plugin/marketplace.json
.claude-plugin/plugin.json
.mcp.json
skills/
```

### Kimi Code

Kimi Code can install directly from this repository.

Install the plugin:

```text
/plugins install https://github.com/caoyuan-fire/engi-foundry-skill
```

Repository installs use:

```text
.kimi-plugin/plugin.json
skills/
```

The Kimi manifest declares the FoundryX HTTP MCP directly.

### Antigravity

Antigravity can install this repository as a plugin after it has been cloned locally:

```bash
agy plugin install /absolute/path/to/engi-foundry-skill
```

Relevant files:

```text
plugin.json
rules/AGENTS.md
skills/
```

Antigravity discovers the bundled Skills and loads the Entry through the plugin rule. Its current documented remote MCP format is SSE-only, while FoundryX uses streamable HTTP, so this host intentionally uses the Router's unauthenticated HTTPS catalog fallback instead of publishing an incompatible `mcp_config.json`.

### GitHub Copilot CLI

GitHub Copilot CLI can use this repository as a plugin marketplace.

Register the marketplace:

```bash
copilot plugin marketplace add caoyuan-fire/engi-foundry-skill
```

Install the plugin:

```bash
copilot plugin install engifoundry-bundle@engi-foundry-skill
```

Relevant files:

```text
.github/plugin/marketplace.json
.github/plugin/plugin.json
mcp.json
skills/
```

### Cursor

Cursor-compatible installations use the Cursor plugin manifest in this repository.

Install from Cursor Agent chat or the plugin UI:

```text
/add-plugin https://github.com/caoyuan-fire/engi-foundry-skill
```

Relevant files:

```text
.cursor-plugin/plugin.json
mcp.json
hooks/hooks-cursor.json
skills/
```

Cursor IDE plugin support and Cursor Agent CLI support may not be identical in all versions.

### Factory Droid

Factory Droid can use this repository as a plugin marketplace.

Register the marketplace:

```bash
droid plugin marketplace add https://github.com/caoyuan-fire/engi-foundry-skill
```

Install the plugin:

```bash
droid plugin install engifoundry-bundle@engi-foundry-skill
```

Relevant files:

```text
.factory-plugin/marketplace.json
.factory-plugin/plugin.json
mcp.json
skills/
```

### Skills-Only Hosts

For hosts without plugin support, install or symlink the complete `skills/` directory into the host's skills directory. All EngiFoundry skill directories are part of one runtime and must be updated together.

Skills-only installation does not guarantee forced loading at session start. When the host does not autoload `skills/engifoundry/SKILL.md`, explicitly invoke `$engifoundry` for the request. Do not install both the plugin and skills-only copies in the same host home, because doing so can expose duplicate skill entries.

Both installation methods use the same Constitution when the EngiFoundry Entry loads.

Skills-only installations do not register MCP configuration. The Router therefore uses the JSON fallback at `https://foundryx.site/mcp` when the host provides an HTTPS retrieval capability; otherwise optional extension discovery is unavailable while the core EngiFoundry runtime remains usable.

## Updating

Update through the same channel used for installation:

- Codex users should run the two update commands shown in the Codex section.
- Marketplace users on other hosts should refresh the configured marketplace and reinstall or update `engifoundry-bundle` with that host's plugin manager.
- Direct repository installations should reinstall or refresh from this repository.
- Skills-only users should update the complete `skills/` directory, not individual EngiFoundry skills.

Release versions are recorded in the plugin manifests. Superseded runtime implementations remain available through Git history.

## What's Inside

```text
skills/engifoundry/            Session Entry contract
skills/engifoundry-router/     Contract registry and routing context
skills/engifoundry-init/       Scaffold templates and migration
skills/engifoundry-ochestr/    OCHESTR planning and execution
skills/engifoundry-tdd/        Explicit test-driven development
skills/engifoundry-trueman/    Default document writing rules
skills/engifoundry-plain-language/ Plain-language editing and examples
skills/engifoundry-audit/      Task levels and milestone selection
skills/engifoundry-docs/       Detailed human-readable documents from project records
hooks/                         Session-start Entry injection
.mcp.json                      Codex/Claude native FoundryX MCP registration
mcp.json                       Portable Agent Plugins FoundryX MCP registration
.codex-plugin/                 Codex plugin manifest
.claude-plugin/                Claude plugin manifest and marketplace metadata
.agents/plugins/               Codex Git marketplace metadata
.github/plugin/                GitHub Copilot CLI plugin metadata
.cursor-plugin/                Cursor plugin manifest
.factory-plugin/               Factory Droid plugin manifest and marketplace metadata
tests/                         Repository-level validation
zh/                            Chinese documentation
```

## Development

Run the repository test suite with:

```bash
python3 -m unittest discover -s tests -p 'test_*.py'
```

## License

This project is licensed under the Apache License, Version 2.0. See [LICENSE](LICENSE) for details.
