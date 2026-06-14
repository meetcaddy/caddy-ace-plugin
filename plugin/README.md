# Caddy ACE plugin (`caddy-ace`)

The **ACE-only** Claude Code plugin, installed **on top of** retail Caddy for an ACE engagement. It is
NOT shipped to retail customers (that is why `doctor` lives here and the read-only `verify` stays in the
retail plugin: zero shared trigger phrases).

## What's in it

- **`skills/`** — the 8 ACE Foundation commands: `ace-pull`, `ace-gate`, `doctor`, `ace-uninstall`,
  `secrets-handoff`, `schema-capture` (authored here, canonical), plus `ace-start` and `ace-log`
  (resynced from the canonical engine; the gate's check-3 requires these to resolve).
- **`template/`** — the **scrubbed Foundation skeleton** `/caddy:ace-pull` lays down on the champion's
  machine: the empty/stubbed 5 ACE files (CLIENT/RULES/PLAYBOOK/SCORECARD/JOURNAL — clean templates, NOT
  Caddy's client-zero dogfood), `DATA-HANDLING.md`, the engine hooks under `.caddy/engine/hooks/`, the
  `CLAUDE.snippet.md` read-protocol, and `.claude/settings.json` (ACE_DIR + the SessionStart/Stop hooks
  incl. the telemetry beacon).

## How it's built (regenerable, single-source)

The engine-sourced parts (`ace-start`/`ace-log`, the hooks, `DATA-HANDLING.md`, the snippet) are
**generated** from the canonical engine at `workflows/caddy-ace/ace-framework/engine/` via
`scripts/admin/build-ace-plugin.sh` — same generated-mirror discipline as the retail plugin mirror. The
clean 5-file templates + the 6 ACE skills + this manifest are canonical here. Re-run the build script
whenever the engine hooks or `ace-start`/`ace-log` change so this plugin does not drift from the engine.

> **Caution — the default `ENGINE_DIR` is stale until caddy-ace PR #1 merges.** The build script's default
> `ENGINE_DIR` points at the **main** `caddy-ace` checkout, which still carries the pre-F3 (un-hardened)
> `ace-guard.sh` and lacks `ace-beacon.sh`/`ace-emit.sh`. Re-running with the default before that merge would
> regress the committed hardened `ace-guard.sh`, re-opening the EMAIL-PII-guard regex-injection hole. The
> script blocks this (a fail-fast existence preflight plus an explicit F3 downgrade guard), but until PR #1
> merges, point `ENGINE_DIR` at the hardened **ace-foundation** engine checkout.

## Install model

The ACE client installs retail Caddy first (the prereq `/caddy:ace-pull` checks), then this plugin. The
Foundation gate (`/caddy:ace-gate`) proves the whole install end to end before any build-out.
