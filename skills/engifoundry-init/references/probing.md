# Init Probe Contract

Read this reference in full before handling any Configurator
`agent-action-required` action. The Configurator remains the question and state
authority. Probe work is silent under the Relay Protocol, and every result is
returned through Configurator `resolve`; never edit Configurator state or
project configuration directly.

## Contents

- [Probe Layers](#probe-layers)
- [User-scoped Selection Catalog](#user-scoped-selection-catalog)
- [User-scoped Capability Cache](#user-scoped-capability-cache)
- [Custom CLI Resolution](#custom-cli-resolution)
- [Agent Input Capability Probes](#agent-input-capability-probes)
- [Safety and Result Discipline](#safety-and-result-discipline)

## Probe Layers

Init uses two distinct probe layers:

1. **Existence and version.** Every candidate selection must pass a bounded
   `<command> --version` invocation during the current Init interaction. This
   probe is mandatory even when a matching user-scoped capability record
   exists. Command absence, timeout, non-zero exit, or an empty invalid result
   makes cached conclusions ineligible.
2. **Invocation and input capabilities.** A bounded isolated invocation verifies
   the selected model and strongest usable input contract. A current confirmed
   conclusion may be reused from the user-scoped cache only after the mandatory
   existence/version probe succeeds and every cache identity field matches.

The cache is an optimization, never availability authority. Project-owned
`executors.json` remains the complete runtime configuration, and runtime Gates
still decide current authentication, model, and invocation availability.

## User-scoped Selection Catalog

Configurator maintains a role-independent catalog of successfully resolved
custom CLI and model selections. It uses the same platform application-data
root as the capability cache, under `selections/v1`. Catalog records contain
only the canonical Executor ID, display label, executable command, last
resolved path and version, model selection, pre-capability text usage, and the
original user description. They never contain credentials, probe input, or raw
output.

Merge catalog selections into both `executor.choice` and `reviewer.choice`
after currently installed known CLIs and before the final Custom branch. Keep
the current-flow inherited custom Reviewer option as a cache-failure fallback.
Deduplicate selections by Executor ID, model, and pre-probe usage; the catalog
is role-independent, while capability conclusions remain role-specific.

Before listing a catalog selection, structurally validate its record, resolve
its single executable command, and run the same bounded `command --version`
existence probe used for known CLIs. Omit unavailable, malformed, or unreadable
records. Show the current discovered version. A current path or version that
differs from the catalog's last observation may still be listed, but it cannot
match the role capability cache and therefore requires the full isolated probe
after selection.

Persist or refresh a catalog selection only after custom CLI availability and
that role's capability stage have concluded. Catalog failure never fails Init
or removes the current interaction's inherited custom Reviewer option. Old
capability records without catalog metadata remain usable for exact capability
cache hits but are not reconstructed or guessed into catalog choices. During a
configuration modification, Configurator may seed a missing catalog record from
the project-owned baseline only when that role contains complete catalog
metadata and its preserved usage is still a `{prompt}` text envelope. Run the
mandatory current `<command> --version` probe before seeding. Never derive
labels or commands from legacy capability records, and never invent a text
fallback for a baseline whose persisted usage has already become structured
`{task}` input.

## User-scoped Capability Cache

Configurator owns cache lookup, validation, and persistence. The Agent neither
reads nor writes cache records itself. Defaults use the conventional local
application-data directory:

- Windows: `%LOCALAPPDATA%\EngiFoundry\probes\v1`
- macOS: `~/Library/Application Support/EngiFoundry/probes/v1`
- Linux: `${XDG_DATA_HOME:-$HOME/.local/share}/engifoundry/probes/v1`

An explicitly supplied `ENGIFOUNDRY_USER_DATA_DIR` overrides only the
application-data root for controlled hosts and tests. Cache files are private
to the current user, written atomically, and safely ignored when absent,
partial, malformed, or unreadable. Cache failure never fails Init.

Cache identity requires exact equality for all of:

- probe contract version;
- selected role, `executor` or `reviewer`;
- canonical Executor ID;
- resolved executable path;
- normalized current `--version` result;
- model mode and pinned model ID, when any;
- the pre-probe invocation usage template.

Only a `confirmed` input-capability conclusion is persisted. Never persist an
`unconfirmed` conclusion, conservative fallback, command failure,
authentication failure, unavailable model, Prompt, raw output, credential, or
transient process state. A cache hit supplies the same verified usage and
capability fields as a fresh conclusion, then Configurator copies them into the
current project's final configuration. A miss continues to the full probe
without a new user question.

Changing the executable path, version, role, model, usage template, or probe
contract version causes a miss. Increment the probe contract version whenever
the meaning or verification procedure of a cached field changes.

## Custom CLI Resolution

For `resolve-and-probe-cli`, treat `userDescription` only as descriptive input;
never execute it as a command. Determine the intended CLI, its canonical stable
identifier, executable command, and non-interactive invocation from installed
CLI help and actual behavior. If the description pins a model, determine and
verify the model's canonical ID as well.

Run `<command> --version`, then a bounded non-interactive probe using the
resolved invocation and requested model. Self-identification, a model catalog,
command presence alone, or an untested invocation is insufficient. A confirmed
result must provide Configurator `resolve` with:

- `resolution-status=confirmed`;
- canonical Executor ID and label;
- executable command, never the user's sentence;
- verified invocation template using `{prompt}` and, when the CLI supports an
  explicit working-directory argument, `{workspace}`;
- canonical model ID when one was requested.

If any required fact or actual availability cannot be confirmed, send
`resolution-status=unconfirmed` plus the factual reason. The script returns to
the parent choice and tells the user the custom CLI or model could not be
confirmed. Configurator independently repeats the mandatory existence/version
probe before accepting a confirmed resolution or consulting the cache.

## Agent Input Capability Probes

For both `probe-executor-input-capabilities` and
`probe-reviewer-input-capabilities`, inspect the selected CLI's installed help
and run a bounded isolated invocation. Determine the strongest verified input
contract without confusing formatted model compliance with native transport
support. Native structured support requires a real CLI or API input mode; JSON
embedded in an ordinary prompt is `text-envelope`. Prefer a separate
system/instruction role channel when verified.

Return `resolution-status=confirmed` with all of:

- `input-mode=structured-json|text-envelope`;
- `input-transport=argument|stdin`;
- `role-channel=system|prompt`;
- `schema-enforced=true|false`;
- `output-mode=json|stream-json|text`;
- an updated `usage` template when the strongest mode differs from the selected
  template. Structured usage contains `{task}`; text usage contains `{prompt}`.
  Both may contain `{workspace}`.

Probe the selected role only and complete the Executor probe before asking for
the Reviewer, then complete the Reviewer probe before the workflow questions.
A structured-mode failure does not fail Init when the verified text invocation
remains usable; return the verified text capability instead. If capability
details cannot be confirmed after that role's invocation itself was already
verified, return `resolution-status=unconfirmed`; Configurator records the
conservative text-envelope fallback, does not cache it, and continues without
another user question.

## Safety and Result Discipline

Use an isolated temporary working directory, bounded execution, non-interactive
input, and the exact selected model. Do not persist probe prompts or output.
Validate every cached or fresh field against the same Configurator enums and
usage placeholders before it can enter project configuration. A cache hit must
not alter question ordering, add user-visible output, select a different CLI or
model, or weaken the runtime Executor-unavailable Gate.
