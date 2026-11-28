---
name: engifoundry-docs
description: Create a detailed human-readable document from EngiFoundry project records when the user explicitly requests documentation, a report, guide, specification, detailed summary, or handoff document.
---

# EngiFoundry Docs

## Scope

Use this supporting Skill only for an explicit request for a detailed document. Use Router Runtime Rules for HANDOFF_NODE notes.

Follow the Router's [document delivery rules](../engifoundry-router/SKILL.md#document-delivery) when writing the document.

Read `./engifoundry.config.json`, the project-owned workspace guide, the user's requested subject, and only the primary records and artifacts needed for that subject. Derive the audience, language, depth, file type, and destination from the request and project conventions. When unspecified, use the user's language, Markdown, and the closest matching project-owned documentation or artifact location.

## Fidelity

- State project facts from current primary records and cite their paths where useful.
- Distinguish observed facts, accepted decisions, risks, open questions, and recommendations.
- Give the judgment, inference, or range the primary records support. Put any conflict or open fact that would change the reader's decision next to the affected conclusion.
- Preserve exact code, commands, configuration, identifiers, and status terms when precision matters.
- Summarize source JSON and evidence; do not dump records, raw logs, prompts, or reasoning.

Use a format that fits the user's request and the document's purpose. Put any risk note called for by the Constitution beside the affected conclusion or action and describe the concrete consequence.

## Completion

Apply the Constitution's acceptance level within the current task. When the task calls for these checks, confirm the document answers the explicit request, reflects the applicable records, uses the requested format, and has usable links and references. Report the output path and any unresolved issue that affects use.
