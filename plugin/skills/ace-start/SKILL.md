---
description: Re-read the ACE install (the 5 files) and re-orient in one sentence. Use when the user types /caddy:ace-start, or to refresh context mid-session after the install files changed. Read-only: never writes to any ACE file. Part of The Living Install engine.
---

# Caddy: ACE Start (read protocol)

Read the client's ACE install and give a one-sentence orientation. This is the manual companion to
the CLAUDE.md read protocol: the CLAUDE.md block runs this automatically at session start, and this
skill lets the operator re-run it on demand (for example after editing the install, or to re-ground a
long session). It is read-only. It never writes to any ACE file.

## Where the files are

The 5 ACE files live in the directory named by the `ACE_DIR` environment variable, defaulting to
`.caddy/ace/` in the current project. The files are:

1. `CLIENT.md` — Context
2. `RULES.md` — Audit
3. `PLAYBOOK.md` — Workflow
4. `SCORECARD.md` — Value
5. `JOURNAL.md` — Memory

If `ACE_DIR` is unset, try `.caddy/ace/`, then `./ace/`, then the project root. If none of the 5 files
can be found, stop and tell the operator: "I can't find the ACE install. Set ACE_DIR to the folder
holding CLIENT.md / RULES.md / PLAYBOOK.md / SCORECARD.md / JOURNAL.md, or place them under
.caddy/ace/." Do not proceed.

## What to read, in order

Read the files in this exact order (RULES before PLAYBOOK on purpose: know the limits before the work):

1. **CLIENT.md** — full.
2. **RULES.md** — full. These are binding for the whole session.
3. **PLAYBOOK.md** — full.
4. **SCORECARD.md** — the HEADLINE section (the one number) plus the WHAT WE'RE MEASURING table.
5. **JOURNAL.md** — the last 20 entries only (the most recent lines under JOURNAL ENTRIES).

**Guardrail — `<private>` exclusion:** skip any content inside `<private>...</private>`. Never read it
into context and never repeat it back. If a whole entry is wrapped in `<private>`, act as if it is not
there.

## What to output

State exactly one sentence covering all four of:
- who the client is,
- which workflows are active today,
- the current headline savings number,
- any recent journal entries that affect today's work.

Then ask: "What would you like to work on?"

Keep it to that one orientation sentence plus the question. Do not summarize every file. Do not take any
action beyond reading until the operator answers.

## What this skill must never do

- Never write, edit, or append to any ACE file. (Capture happens at session end via `/caddy:ace-log`.)
- Never echo content from inside `<private>` spans.
- Never expose Caddy internal component versions or internal tooling names (per RULES.md universal rules).
