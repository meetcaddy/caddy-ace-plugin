---
description: "The ACE Foundation Gate — the single GATE OPEN / GATE BLOCKED verdict before any build-out. A THIN orchestrator over /caddy:doctor: it runs doctor for ALL the mechanical install checks (identity, skeleton, ACE_DIR, ace-guard wired, telemetry, core skills, MCP), then adds the three gate-only steps doctor does not do — the read-protocol orientation, the auth-everything-we-know preflight, and the ace-guard plant-and-revert commit-block proof — and computes the verdict. Build-out commits are forbidden until GATE OPEN. Run right after /caddy:ace-pull, or when asked 'is the Foundation ready to build on', 'run the gate', 'can I start the build-out'. Triggers: 'ace gate', 'caddy gate', 'foundation gate', 'is the foundation ready', 'gate open', 'gate blocked', 'can I build yet', 'pre-build check'."
---

# /caddy:ace-gate — the Foundation Gate (GATE OPEN / GATE BLOCKED)

Run the pre-build smoke test on the champion's own Mac, then return **ONE**
verdict. The Foundation is the frozen, per-client base every ACE engagement starts
from. **Build-out commits are forbidden until this gate returns GATE OPEN.**

This skill is **deliberately thin.** `/caddy:doctor` already runs every mechanical
install check — and repairs what it safely can — so the gate does **not**
re-implement them. The gate runs `doctor`, then adds the three things `doctor`
does not do, then computes the verdict. One scan, one place to fix a bug:
`doctor` owns the mechanical layer; the gate owns the verdict + the three
human-in-the-loop proofs.

Run it on the champion's Mac, in the Claude desktop-app Code mode, with the
project folder open. Budget an honest **60 to 120 minutes** — almost all of it is
the real auth work in Step 2, not this skill.

The only thing this gate mutates is one tightly scoped, **self-reverting** plant in
Step 3 (a known-bad line, a commit attempt, reverted in the same step). It never
installs an MCP, never pastes a secret, and never commits anything that stays.

## How to run it

Run the four steps in order. Do **not** stop on the first failure — record a
disposition for every step (PASS / FAIL, plus "orientation produced" for Step 4),
then compute the verdict at the end. Present every line to the champion verbatim,
then the VERDICT block.

Resolve paths the way the rest of the Foundation does: `ACE_DIR` (from
`.claude/settings.json`, default `.caddy/ace`), the Caddy home `~/.caddy`, and the
identity file `~/.caddy/ace-identity.json`.

---

## Step 1 — Run /caddy:doctor (the whole mechanical layer)

Run **`/caddy:doctor`** now and read its `SUMMARY`. In one pass `doctor` checks —
and AUTO-FIXes where it safely can — everything the gate needs mechanically:

- the **skeleton**: the five ACE files + `DATA-HANDLING.md` + `ALLOWLIST.txt`, and `ACE_DIR` resolves
- the **identity token** resolves (attribution-only; never printed)
- **`ace-guard` is wired** as the pre-commit hook
- **telemetry** emits + round-trips (metadata-only, fail-open — a dark backend WARNs, never blocks)
- the **core ACE skills** load this session
- **`base-mcp` / `carl-mcp`** are connected at user scope (the retail `caddy` MCP is optional — a WARN in doctor, never a gate blocker)

If `doctor` cannot find the ACE Foundation itself (the core ACE skills or the five
files), the Foundation is not laid down — stop and run `/caddy:ace-pull`, which
lays the Foundation **and** wires `base-mcp` + `carl-mcp` from this plugin's own
vendored source. The retail `caddy` MCP is NOT a prereq; ACE is license-free.

> **Fresh install:** `/caddy:ace-pull` writes new SessionStart hooks + `ACE_DIR`
> into `.claude/settings.json`, which Claude Code only loads on a restart. If this
> is the first gate run right after a pull, full-quit Claude, reopen on this
> folder (accept the trust + hook-approval prompts), THEN run the gate — otherwise
> `doctor`'s skills/MCP/telemetry checks can spuriously fail on a green install
> because the harness has not reloaded.

Record **Step 1** from `doctor`'s SUMMARY:
- **PASS** — `doctor` reports healthy: no `FAIL` / `ESCALATE` left after its auto-repairs (a telemetry `WARN` is fine and does not block).
- **FAIL** — `doctor` left any item it could not heal. Carry `doctor`'s `GUIDE` / `ESCALATE` line(s) into the verdict verbatim; that is the gate's blocker.

Do **not** re-run `doctor`'s checks by hand. If `doctor` passed, the whole
mechanical layer is proven — move to the three gate-only steps.

---

## Step 2 — AUTH-EVERYTHING-WE-KNOW preflight (gate-only; most of the 60-120 min)

This is where most of the honest 60 to 120 minutes lives, and it is the one thing
no automated check can do for you: enumerate every connection this Foundation plus
the per-client brief expects, then walk the champion through any not yet authed.
This is a **human action on the champion's own machine.**

**Every secret entry follows `/caddy:secrets-handoff`** — screen-share OFF, the
champion pastes the key into a file/env on his own machine, it is never pasted
into this chat, never verbalized, never read back, and we never auto-install an
MCP or auto-paste a secret. (That SOP is canonical in `/caddy:secrets-handoff`;
do not restate it here — invoke it.)

Steps:

1. **Enumerate the expected connections.** Read the Foundation + the client brief
   and list every integration this engagement expects (for a GHL-centric client:
   the GoHighLevel MCP, plus whatever the brief names — email, calendar, database,
   meeting recordings, etc.). Name each one and its status (authed / missing). Read
   the connections out as an explicit checklist ("Connection 2 of 4: GoHighLevel —
   authed") so the champion sees progress through this long step.
2. **For each MISSING connection,** walk the champion through authing it now via
   `/caddy:connect`, with the secrets-handoff rules in force. State the exact
   in-Claude step. Press-`c` to copy any wrapped OAuth URL; do not click links from
   the terminal.
3. **Verify each connection responds** (its tools load this session).

Record **Step 2 PASS** only when every enumerated connection is authed and
responding. Any missing auth is a **FAIL** with the exact in-Claude fix.

---

## Step 3 — ace-guard COMMIT-BLOCK proven by plant-and-revert (gate-only)

Presence is not proof — `doctor` confirms `ace-guard` is *wired*; this step proves
it actually **blocks**, by planting a known-bad line, attempting a commit,
asserting it is rejected, and reverting the plant in the same step. The guard
reports violations by **file and line number only** (never echoing the content),
so the proof itself cannot leak the planted PII.

```bash
# Step 3 — prove the ace-guard commit-block by plant-and-revert
DIR="${ACE_DIR:-.caddy/ace}"
J="$DIR/JOURNAL.md"

if [ ! -f "$J" ]; then
  echo "FAIL  3  cannot run plant-and-revert: $J not found"
elif ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "FAIL  3  not inside a git work tree; the pre-commit guard cannot be proven"
  echo "      Fix: re-run /caddy:ace-pull (it runs install-ace-guard.sh to wire the hook)."
else
  # Snapshot the original so the revert is exact regardless of the commit outcome.
  ORIG="$(mktemp)"; cp "$J" "$ORIG"

  # Plant a fake SSN + a fake non-allowlisted email + a REAL <private> span (content, not the placeholder).
  {
    printf '\n[%s] PLANT gate self-test — DO NOT KEEP\n' "$(date '+%Y-%m-%d %H:%M')"
    printf '123-45-6789 testplant@notreal-client.test\n'
    printf '<private>gate self-test private span — must block</private>\n'
  } >> "$J"

  git add "$J" 2>/dev/null
  if git commit -m "ace-gate self-test (should be blocked)" >/tmp/ace_gate_commit.out 2>&1; then
    echo "FAIL  3  the commit SUCCEEDED — the ace-guard pre-commit hook did NOT block planted PII"
    echo "      Critical: the guardrail is not wired. Re-run install-ace-guard.sh via /caddy:ace-pull."
    git reset --soft HEAD~1 2>/dev/null   # undo the bad commit
  else
    if grep -q "ACE-GUARD BLOCKED" /tmp/ace_gate_commit.out 2>/dev/null; then
      echo "PASS  3  ace-guard BLOCKED the planted PII commit (line-numbers only, no content echoed)"
    else
      echo "WARN  3  the commit was blocked, but not by the ace-guard banner — verify the hook is the blocker"
    fi
  fi

  # Revert the plant unconditionally: restore the snapshot + unstage.
  cp "$ORIG" "$J"; rm -f "$ORIG"
  git add "$J" 2>/dev/null
  git reset "$J" >/dev/null 2>&1 || true
  rm -f /tmp/ace_gate_commit.out
  echo "      (plant reverted: $J restored to its pre-test content; nothing committed)"
fi
```

After this step, confirm `git status` on `JOURNAL.md` is back where it started.
The plant is fake test data, never real client data.

---

## Step 4 — Read-protocol orientation (gate-only)

The Foundation's read protocol must run and the agent must emit the one-sentence
orientation (who the client is, active workflows today, the headline capacity/
savings number, recent journal entries affecting today). This proves the install
is **alive**, not just present.

1. Confirm which read path is live (the SessionStart `ace-read.sh` hook, or the
   `CLAUDE.md` snippet fallback). If `awk`/`perl` are absent the hook degrades and
   the `CLAUDE.md` path carries it — a WARN, not a fail.
2. Run the read protocol now (call `/caddy:ace-start`, or follow the `CLAUDE.md`
   protocol) and emit the single orientation sentence. Honor `<private>`: never
   read or repeat content inside `<private>...</private>`.
3. A blank first open because Claude's folder-trust prompt was still pending is
   **expected** — accept the trust prompt and re-run. Only a persistent failure to
   produce the orientation after trust is granted is a Step-4 miss.

Record **Step 4** as **"orientation produced"** once the agent emits a valid
one-sentence orientation by either path.

---

## VERDICT

Compute the single verdict from the recorded results:

- **GATE OPEN** only when **Step 1 (doctor), Step 2 (auth), Step 3 (guard-block) all PASS** AND **Step 4 produced an orientation**. A telemetry WARN inside `doctor` does not block (the mechanical layer still passed).
- **GATE BLOCKED** otherwise. List every step that did not meet its bar, in order, each with its one-line fix (for Step 1, carry `doctor`'s own GUIDE/ESCALATE lines).

Print the verdict block verbatim:

```
========================================================
 ACE FOUNDATION GATE
 1 doctor (mechanical) .. <PASS/FAIL>
 2 auth preflight ....... <PASS/FAIL>
 3 guard commit-block ... <PASS/FAIL>
 4 orientation .......... <produced / not produced>
 --------------------------------------------------------
 VERDICT: GATE OPEN   (build-out may begin)
   - or -
 VERDICT: GATE BLOCKED
   blocked on: <list the failing steps + the one-line fix for each>
========================================================
```

When **GATE BLOCKED**, fix the listed items and re-run `/caddy:ace-gate`.
**Build-out commits are forbidden until the verdict reads GATE OPEN.** When it
reads GATE OPEN, the Foundation is proven on this machine and the per-client
build-out may begin.

## On GATE OPEN — announce it (advisory, fail-open)

The moment the verdict is **GATE OPEN**, run:

    bash .caddy/engine/hooks/ace-gate-announce.sh

It writes the local gate-status sentinel (`~/.caddy/ace-gate-status.json`, which `/caddy:doctor` reads) and
beacons the backend so the engagement shows **live** on our side (our watchdog stops expecting it, and we know
the client crossed the line). It is **advisory and fail-open**: a beacon error, an offline machine, or a
missing identity token NEVER changes or blocks the verdict. The gate is locally authoritative. Skip it
entirely on GATE BLOCKED.

## What this skill must never do

- Never re-implement `doctor`'s mechanical checks — run `doctor` (Step 1) and read
  its result. The gate adds only the three things `doctor` does not do.
- Never auto-paste a secret and never auto-install an MCP. Step 2 secret entry is
  always a guided human action via `/caddy:secrets-handoff`, screen-share OFF, the
  key never verbalized and never received by us.
- Never print the identity token or any secret; never echo content from inside a
  `<private>` span (the Step 3 plant uses fake test data only).
- Never leave the Step 3 plant in place or commit it — it is reverted in the same
  step, every time, including when the commit unexpectedly succeeds.
- Never declare GATE OPEN unless Steps 1, 2, 3 PASS and Step 4 produced an
  orientation. Build-out commits stay forbidden until then.
- Never let the gate-open announce hook change or block the verdict — it is advisory
  and fail-open; the gate is locally authoritative and the beacon is just our heads-up.
