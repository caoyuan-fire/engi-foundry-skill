# EngiFoundry Migration

Use this only after an explicit EngiFoundry migration or upgrade request. Normal Entry and Init behavior must not scan for legacy files.

## Legacy Signals

The previous default layout used:

```text
<project-root>/.engifoundry.config.json
<project-root>/.engifoundry/
<project-root>/.engifoundry-packages/
```

Read the exact legacy root config when present. Its `artifactRoot` and `packageRoot` may name different relative paths. Reject absolute, escaping, unreadable, or ambiguous roots rather than guessing.

Inventory the resolved roots, all non-control content, and these control files before changing anything:

- `.engifoundry.config.json`
- `execution.config.json`
- `directory.config.json`
- `phase.index.json`
- `phase.config.json`
- `package.config.json`
- `job.config.json`

Other JSON files are historical content unless project facts prove they are control files. Do not rewrite them.

## Re-init Decision

Use full Init interaction when Executor, Reviewer, or Workflow preferences cannot be mapped confidently, legacy roots or hierarchy are inconsistent, a partial current scaffold conflicts with the legacy layout, or required configuration facts are missing. Schema-version-1 `executorOrder` contains no configured Reviewer and therefore requires the complete current four-question flow; do not invent a Reviewer or treat a former fallback entry as one. Do not ask the user to choose merely because migration exists; decide from inspected facts.

When every current preference is recoverable without guessing, probe both recovered role selections using the same Executor and Reviewer input-capability procedure as normal Init, then rebuild `executors.json` and `workflows.json` from those facts and validate them against the current templates and referenced Executor schema. Capability uncertainty uses the conservative text-envelope fallback and does not invent native structured support. Never mark initialization complete from an assumption.

Full re-init changes only how current preferences are established. It does not permit loss or rewriting of legacy outputs.

## Inheritance Priority

Migration carries usable work forward into the active current structure whenever the destination and references can be established from inspected facts without changing historical content. Archival is a fallback, not the default. Use `.engifoundry/artifacts/legacy/` only for legacy control evidence or content that cannot be inherited reliably because its destination is ambiguous, its hierarchy is invalid, or its target conflicts. Convenience alone is not a reason to archive inheritable content.

## Migration

1. Preserve recoverable sources outside their current paths until the new scaffold and rebuilt files pass validation. Never overwrite or merge a conflicting target.
2. Create the current scaffold with the normal Init resources.
3. Move legacy non-control artifact content unchanged into its matching active directory under `.engifoundry/artifacts/`, preserving relative paths and rebuilding active references to the inherited locations. This keeps non-control content unchanged. Only unresolved or conflicting subtrees go under `.engifoundry/artifacts/legacy/artifact-root/` with their source paths preserved.
4. Preserve legacy control JSON unchanged under `.engifoundry/artifacts/legacy/control/`, preserving whether it came from the project, artifact root, or package root.
5. When the package hierarchy can be reconstructed confidently, inherit historical Phase, PAK, Job, Markdown, and control records unchanged under `.engifoundry/packages/` with migration provenance. In a migrated historical `package.config.json`, `executionMode` may remain absent; preserve, do not Review, and do not question that record, and must not infer `direct` or `package` from structure. Otherwise keep the unresolved legacy package root under `.engifoundry/artifacts/legacy/package-root/` and leave current packages empty.
6. Rebuild current scaffold control such as `phase.index.json` and any new current `phase.config.json`, `package.config.json`, or `job.config.json` needed for navigability without rewriting inherited historical records. When migration adds `executionMode` to a historical PAK, write `executionMode: migration`, never `package`. Preserve an existing explicit mode. Retain the old control JSON as migration evidence.
7. Remove the legacy root entry only after the new scaffold, preferences, active package hierarchy, and retained legacy content are verified. Keep preserved source JSON as migration evidence.

Directory migration moves content; it does not edit, reformat, reinterpret, summarize, Review, or challenge historical outputs. Migration PAKs are read-only history and never enter current runtime routing. Continued work creates a new current PAK that may reference them.

## Validation

Run scaffold `check` and require `initialization.json` to be `complete`. Validate current PAKs against their declared mode. For migrated historical PAKs, validate provenance and preservation only; do not apply the current Orch semantic check. Confirm every inheritable artifact is present, every archived item has a factual reason, the legacy root entry is gone, and every retained source path has a destination before discarding temporary preservation data.

If validation fails, keep the preserved sources and report the exact incomplete or conflicting paths. Do not describe a partial migration as complete.
