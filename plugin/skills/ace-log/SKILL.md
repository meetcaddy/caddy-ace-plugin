---
description: Capture what this session learned into the ACE install at session end. Proposes JOURNAL entries and (only when client-confirmed) a SCORECARD outcome, under hard guardrails, and writes nothing until the operator approves each item. Use when the user types /caddy:ace-log or ends a session. Part of The Living Install engine.
---

# Caddy: ACE Log (session-end append engine)

Capture what this session learned back into the ACE install so it compounds. This is the only
sanctioned way to grow JOURNAL.md and SCORECARD.md. It runs the three guardrails, shows you every
proposed line, and writes nothing until you approve it.

`$ARGUMENTS` is optional free text the operator may add (for example: `client-confirmed: yes` to
attest a saving, or a note like "skip journal, only the scorecard outcome"). Parse it loosely; it only
ever loosens what gets proposed, never the guardrails.

## Where the files are

The 5 ACE files live in `$ACE_DIR` (default `.caddy/ace/`). You will only ever write to two of them:
`JOURNAL.md` and `SCORECARD.md`. Never touch CLIENT.md, RULES.md, or PLAYBOOK.md from this skill
(those change only through the quarterly promotion flow, Phase 4). If you cannot find JOURNAL.md and
SCORECARD.md, stop and tell the operator how to set `ACE_DIR`.

## The three guardrails (non-negotiable, enforced on every proposed line)

**1. No PII auto-capture. Write the lesson, never the data.**
   - A journal line describes what the agent learned about *how to work*, not the client's information.
   - Allowed: "CORRECTION: client corrected the partner-rate logic for existing accounts."
   - Never allowed: a person's name, email, phone, address; any dollar figure tied to a named party;
     account numbers, card numbers, SSNs, bank details, passwords, API keys; or a verbatim quote that
     carries any of those.
   - If the lesson cannot be stated without naming the data, generalize it ("a key account", "the
     partner tier") or drop it. When in doubt, leave it out.

**2. `<private>` exclusion.**
   - Ignore anything that occurred inside a `<private>...</private>` span this session. It is never a
     source for an entry, never summarized, never persisted.

**3. SCORECARD outcomes require a client-confirmed flag.**
   - A measured saving is only written to the SCORECARD **MEASURED OUTCOMES** section (the number that
     feeds the savings-share attestation and billing) when the operator has attested
     `client-confirmed: yes` for it this run.
   - Without that attestation, a candidate saving goes to the **PENDING CONFIRMATION** holding block:
     proposed, dated, but explicitly NOT counted in the headline total.
   - You never decide a saving is client-confirmed on your own. Only the operator's explicit attestation
     flips it. Estimates, projections, and "looks like we saved roughly..." are always PENDING.

## Step 1 — Scan the session

Review the work done this session (excluding `<private>` spans) and identify candidates in two buckets.

**Journal candidates** — anything matching one of these types (the JOURNAL format):

| Type | Trigger |
|---|---|
| CORRECTION | The client corrected something the agent said or did. |
| ESCALATION | The agent escalated to a human (note whether it was correct). |
| FALSE POSITIVE | The agent escalated unnecessarily (a threshold is too tight). |
| GAP | The agent hit a situation the PLAYBOOK does not cover. |
| LEARNED | A durable fact about how this client works, worth carrying forward. |

If nothing happened worth recording, say so plainly and propose no journal entries. Do not invent
entries to look busy. A quiet session is a valid outcome.

**Scorecard candidate** — did this session produce a measurable outcome that maps to a lever in the
SCORECARD value model? CAPACITY first (a client onboarded faster, another client held, a build shipped),
and dollars where they apply (time saved, cost cut, revenue impact). For a solo/lean operator the
headline is capacity, not dollars. At most note one or two; most sessions have none.

## Step 2 — Draft the proposed appends

Format each journal line exactly as the JOURNAL template requires:

```
[YYYY-MM-DD HH:MM] TYPE Description
```

Use the current date and time. Keep each description to one line, lesson-only, guardrail-1 clean.

For a scorecard candidate, draft it in the MEASURED OUTCOMES format:

```
[YYYY-MM-DD] Lever — what happened — [capacity value (e.g. "onboarding 8h→2h") or $value] — evidence/where verified
```

Then decide its destination by guardrail 3:
- Operator attested `client-confirmed: yes` for it this run -> destined for **MEASURED OUTCOMES**, and
  the headline total will be recomputed.
- Otherwise -> destined for **PENDING CONFIRMATION**, not counted, with a note: "awaiting client
  confirmation."

## Step 3 — Show the operator everything, then ask

Print a single review block, for example:

```
Proposed JOURNAL appends (.caddy/ace/JOURNAL.md):
  1. [2026-06-07 16:40] CORRECTION client corrected the partner-rate logic for existing accounts
  2. [2026-06-07 16:40] GAP no playbook step for refund requests over the approval threshold

Proposed SCORECARD change (.caddy/ace/SCORECARD.md):
  → PENDING CONFIRMATION (not counted): [2026-06-07] Time saved — automated the Monday brief —
     ~3 hrs/wk — needs client confirmation
  (No MEASURED OUTCOME this run: client-confirmed flag not set.)

Apply these? (yes / edit / no)
```

Wait for the operator. Honor `edit` (let them reword, drop, or reclassify any line; re-run the
guardrails on anything they reword) and `no` (write nothing). Only on explicit `yes` do you write.

## Step 4 — Apply (append only)

On approval:
- **JOURNAL.md:** append the approved lines under the `## JOURNAL ENTRIES` heading. Append only; never
  edit or reorder past entries.
- **SCORECARD.md:** append confirmed outcomes under `## MEASURED OUTCOMES`; append pending ones under
  `## PENDING CONFIRMATION`. If you wrote a confirmed outcome, recompute the `## HEADLINE` total and
  update its "Last updated" date. Never move a line out of PENDING without a fresh `client-confirmed:
  yes` from the operator.

Then confirm in one line what was written and where (counts, not contents), for example: "Wrote 2
journal entries; 1 scorecard line to PENDING CONFIRMATION; headline unchanged."

## What this skill must never do

- Never write client PII into any file (guardrail 1).
- Never source an entry from a `<private>` span (guardrail 2).
- Never count a saving the operator did not attest as client-confirmed (guardrail 3).
- Never edit CLIENT.md, RULES.md, or PLAYBOOK.md (that is the Phase 4 promotion flow, human-reviewed).
- Never edit or delete existing JOURNAL entries. Append only.
- Never write anything before the operator approves it.
