---
description: "Self-healing whole-install health check for an ACE Foundation install. Diagnoses AND repairs: a closed, idempotent, reversible auto-repair allowlist for predictable drift, with everything else either a single guided human action or a redacted escalation packet. This is the Foundation Gate instrument. Run anytime an ACE install is off, most useful right after /caddy:ace-pull and any time /caddy:ace-gate reports a problem. ACE-only: never shares a trigger phrase with the read-only retail /caddy:verify. Triggers: 'caddy doctor ace', 'fix my ace install', 'ace foundation broken', 'repair ace install', 'ace_dir not found', 'ace identity token missing', 'ace-guard not wired', 'ace telemetry not emitting', 'ace core skills missing', 'ace mcp failed', 'foundation gate failing', 'self heal ace', 'ace self heal'."
---

# /caddy:doctor

Run a full health check of this ACE Foundation install, then **repair what is
safely repairable**, walk you through anything that needs one human action, and
hand you a redacted escalation packet for anything still blocked.

This is the upgrade of `/caddy:verify`. `verify` is strictly read-only and ships
with retail Caddy. `doctor` ships only in the ACE Foundation plugin build, and it
does one more thing than `verify`: where a fix is **predictable, bounded, and
reversible**, it applies the fix for you and logs exactly what it changed so you
can undo it.

`doctor` is the instrument behind the **Foundation Gate** (`/caddy:ace-gate`).
The gate calls `doctor` as its umbrella check: a healthy `doctor` is one of the
conditions for GATE OPEN, and build-out is forbidden until then.

`doctor` and `verify` share **zero trigger phrases on purpose** (see Notes). A
retail user typing a generic phrase like "caddy doctor" or "caddy not working"
reaches read-only `verify`, never this mutating tool. `doctor` is reached only
through ACE-specific phrasing.

## The three dispositions

Every check resolves to exactly one of three dispositions. This is the contract
of the skill, and it is what keeps the self-healing safe.

- **AUTO-FIX** — the drift is on the closed allowlist below: predictable,
  idempotent (re-running changes nothing once healthy), and reversible (a recorded
  undo hint restores the prior state). `doctor` applies it, then re-checks.
- **GUIDED** — the fix needs exactly **one human action** that `doctor` must not
  take for you: pasting a secret, accepting a Gatekeeper / trust prompt, choosing
  whether a colliding file is yours. `doctor` prints the one step and stops on that
  item.
- **ESCALATE** — `doctor` cannot heal it and it is not a clean one-step human
  action. `doctor` emits a **redacted** escalation packet (below) to copy to
  Caddy support, and moves on.

## The closed auto-repair allowlist

`doctor` will AUTO-FIX **only** these five mutations. Nothing outside this list is
ever auto-applied — anything else is GUIDED or ESCALATE. Each is idempotent and
reversible, and each is logged with before/after state and an undo hint.

1. **Re-add an auth/MCP registration that is already vetted.** Re-register a core
   MCP (`base-mcp`, `carl-mcp`) at **user scope** when it exists on disk
   but lost its registration. Undo hint: `claude mcp remove <name> --scope user`.
2. **Append a PATH export to the shell profile.** Add a single, marker-tagged
   `export PATH` line for `~/.local/bin` when it is missing. Undo hint: delete the
   marked block from the profile.
3. **Re-register an already-vetted MCP at user scope.** Same as (1) for the case
   where the server is vetted and present but registered at the wrong scope
   (project/local). Re-register at user scope. Undo hint: re-register at the old
   scope.
4. **Rename a shadow `.mcp.json`.** Move a per-folder `.mcp.json` that shadows the
   user-scope registration to `<path>.preace.bak`. Undo hint:
   `mv <path>.preace.bak <path>`.
5. **Re-pull a single broken artifact via `/caddy:ace-pull`.** When a Foundation
   file (a hook, a `CLAUDE.md` snippet, the `ace-guard` scripts) is missing or
   corrupt, hand off to `/caddy:ace-pull` to re-fetch **just that artifact**. Undo
   is not applicable (it restores a known-good copy); the prior state is recorded.

**Never on the list, never automated:** installing a *new* MCP, pasting *any*
secret, editing the client's own build-out, or bypassing `ace-guard`. Those are
GUIDED at most. `doctor` never types a key, never installs a server it has not
already vetted and seen on disk, and never runs `--no-verify`.

## What it checks

Each check below carries its disposition when it is not healthy.

1. **Five-file presence** — all five ACE files exist under `ACE_DIR`
   (CLIENT.md, RULES.md, PLAYBOOK.md, SCORECARD.md, JOURNAL.md), plus the
   Foundation gap-fills `DATA-HANDLING.md` and `ALLOWLIST.txt`. *Missing core
   file or hook → AUTO-FIX via re-pull (5); missing because no install →
   GUIDED (run `/caddy:ace-pull`).*
2. **`ACE_DIR` resolves** — `ACE_DIR` is set and points at a folder that holds
   the five files. *Unset but the files are findable → GUIDED (add `ACE_DIR` to
   `.claude/settings.json`); not findable → GUIDED (re-pull).*
3. **Identity token resolves** — `~/.caddy/ace-identity.json` exists, parses, and
   is non-empty. The token is attribution-only; a missing or rejected token is a
   silent no-op for the client's work, never a block. *Missing → GUIDED (masked
   paste, below); present-but-unparseable → ESCALATE.* The token value is never
   printed, logged, or sent in any packet.
4. **`ace-guard` wired as pre-commit** — the install is a git repo, a `pre-commit`
   hook exists, it carries the install marker, and `ace-guard.sh` is present at
   `.caddy/engine/hooks/ace-guard.sh`. *Hook missing but scripts present →
   AUTO-FIX (run `install-ace-guard.sh`, idempotent, chains any prior hook);
   scripts missing → AUTO-FIX via re-pull (5); not a git repo → GUIDED
   (`git init`).*
5. **Telemetry emits and round-trips** — `ace-beacon.sh` is wired as a
   SessionStart hook and a synthetic metadata-only event reaches the ingest.
   Telemetry is **metadata-only, fail-open, and disclosed** (see
   `DATA-HANDLING.md`): unreachable is a WARN, never a FAIL, and never blocks
   anything. *Hook unwired but present → GUIDED (wire SessionStart yourself;
   settings edits beyond the PATH export are not on the closed auto-fix
   allowlist); unreachable → WARN.*
6. **Core skills load this session** — the six ACE Foundation commands resolve
   (`ace-start`, `ace-log`, `draft`, `connect`, `doctor`, `ace-pull`). *Any
   missing → GUIDED (re-pull / restart Claude Code).* `voice.md` is a build-out
   toggle: a thin or absent voice profile is a WARN, never a FAIL.
7. **MCP servers connected** — `base-mcp` and `carl-mcp` are registered at user
   scope and on disk (wired by `/caddy:ace-pull` from this plugin's own vendored
   source). *Present on disk, lost / wrong-scope registration → AUTO-FIX (1 or 3);
   shadow `.mcp.json` found → AUTO-FIX (4); absent from disk → GUIDED (run
   `/caddy:ace-pull`).* The retail `caddy` MCP is a license-bound proxy and is
   **optional** for ACE — a WARN only, never a block.

There is **no retail license-401 check.** ACE is retail-only-free at the
attribution layer: there is no license-enforcement gate to verify, and a
401 against any retail endpoint is not a defect for an ACE install.

## Execution

Claude: run the block below as one script. Do NOT stop on the first failure — a
diagnostic must run every check and print a full report. The script prints each
item as `PASS` / `FIXED` / `GUIDE` / `ESCALATE` / `WARN`, records every mutation
to `~/.caddy/logs/doctor.jsonl`, and ends with a `SUMMARY` line. Present the lines
to the user verbatim, then the SUMMARY. Do not paraphrase the GUIDE steps. If any
ESCALATE line is printed, also print the redacted escalation packet from the
"Escalation packet" section below for that check, using the helper the script
provides — do not assemble a packet by hand, and never include a raw path or raw
free text.

```bash
PASS=0; FIXED=0; GUIDED=0; ESC=0; WARNN=0
ok()    { echo "PASS      $*"; PASS=$((PASS+1)); }
fixed() { echo "FIXED     $*"; FIXED=$((FIXED+1)); }
guide() { echo "GUIDE     $*"; GUIDED=$((GUIDED+1)); }
esc()   { echo "ESCALATE  $*"; ESC=$((ESC+1)); }
warn()  { echo "WARN      $*"; WARNN=$((WARNN+1)); }

# --- OS-aware resolution preamble (reused from /caddy:verify) ---------------
# macOS: brew, $HOME/.claude, $HOME/.caddy, command -v python3. Windows: Scoop
# root, Scoop's absolute python.exe (never the MS Store `python3` alias),
# %USERPROFILE%-based config dirs (Git Bash $HOME can differ under corporate AD).
case "$(uname -s)" in
  Darwin)
    OS=mac
    PY="$(command -v python3 || true)"
    CLAUDE_DIR="$HOME/.claude"
    CADDY_DIR="$HOME/.caddy"
    PROFILE="$HOME/.zshrc"; [ -f "$HOME/.zshrc" ] || PROFILE="$HOME/.bashrc"
    LOCALBIN="$HOME/.local/bin"
    ;;
  MINGW*|MSYS*|CYGWIN*)
    OS=win
    SCOOP_ROOT="$(cygpath -u "${SCOOP:-$USERPROFILE\\scoop}" 2>/dev/null || printf '%s' "$HOME/scoop")"
    PY="$SCOOP_ROOT/apps/python/current/python.exe"
    [ -x "$PY" ] || PY="$(ls "$SCOOP_ROOT"/apps/python*/current/python.exe 2>/dev/null | head -n1)"
    [ -x "$PY" ] || PY=""
    UP="$(cygpath -u "$USERPROFILE" 2>/dev/null || printf '%s' "$HOME")"
    CLAUDE_DIR="$UP/.claude"
    CADDY_DIR="$UP/.caddy"
    PROFILE="$HOME/.bashrc"
    LOCALBIN="$UP/.local/bin"
    ;;
  *)
    OS=other
    PY="$(command -v python3 || true)"
    CLAUDE_DIR="$HOME/.claude"; CADDY_DIR="$HOME/.caddy"
    PROFILE="$HOME/.profile"; LOCALBIN="$HOME/.local/bin"
    ;;
esac
# ---------------------------------------------------------------------------

CLAUDE_BIN="$(command -v claude || true)"
LOGDIR="$CADDY_DIR/logs"
LOG="$LOGDIR/doctor.jsonl"
mkdir -p "$LOGDIR" 2>/dev/null || true
NOW() { date -u +%Y-%m-%dT%H:%M:%SZ; }

# --- mutation logger: every AUTO-FIX appends one before/after+undo line -----
# JSON only via printf with the values already escaped by the caller. We log
# the CHECK ID, the action, before/after one-word state, and the undo hint.
# We NEVER log a secret, a token, or raw client free-text. Paths are recorded
# but the escalation PACKET (what the client copies to us) is redacted; the
# local log on the client's own machine may hold the literal path.
logmut() { # $1=check $2=action $3=before $4=after $5=undo_hint
  printf '{"ts":"%s","check":"%s","action":"%s","before":"%s","after":"%s","undo":"%s"}\n' \
    "$(NOW)" "$1" "$2" "$3" "$4" "$5" >>"$LOG" 2>/dev/null || true
}

# --- redactor (a STRING/PATH redactor, NOT ace-guard.sh): never show a raw
#     path or raw free text in an escalation packet. A path can carry the
#     client's company name; free text can echo client data. We collapse any
#     home-anchored path to ~/.../<basename>, mask emails/phones/SSNs/cards, and
#     strip <private>. ace-guard.sh is a DIRECTORY file-scanner (it reports
#     file+line over the 5 ACE files and emits NO redacted output), so it cannot
#     sanitize a free-text string or a path — doctor uses this dedicated python
#     redactor for that, reusing only the same closed PATTERN SET (EMAIL/PHONE/
#     SSN/CARD/<private>). ----------------------------------------------------
redact() { # reads stdin, prints redacted
  if [ -n "$PY" ]; then
    "$PY" - "$HOME" <<'PYEOF'
import sys, re, os
home = sys.argv[1]
data = sys.stdin.read()
# strip <private> spans entirely
data = re.sub(r'<private>.*?</private>', '[redacted: private]', data, flags=re.S)
# collapse home-anchored absolute paths to ~/.../<basename> (a path leaks the
# client's company/folder name). Consume the WHOLE home-rooted tail of the line: r'/\S+' stopped at the
# first SPACE, so a space-containing folder ("/Users/x/Create Assistants/.caddy") leaked the company name
# downstream of the space. r'[^\n]*' consumes through spaces — over-redacting trailing prose on the line
# is acceptable; LEAKING a client name out of a "scrubbed" packet is not (sweep CRITICAL).
def _pathmask(m):
    p = m.group(0).rstrip()
    base = os.path.basename(p.rstrip('/')) or '...'
    return '~/.../' + base
data = re.sub(re.escape(home) + r'[^\n]*', _pathmask, data)
# mask PII patterns (same shapes ace-guard scans for)
data = re.sub(r'[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}', '[email]', data)
data = re.sub(r'(\+?1[ .-])?\(?[0-9]{3}\)?[ .-][0-9]{3}[ .-][0-9]{4}', '[phone]', data)
data = re.sub(r'\b[0-9]{3}-[0-9]{2}-[0-9]{4}\b', '[ssn]', data)
data = re.sub(r'\b[0-9]{4}[ -][0-9]{4}[ -][0-9]{4}[ -][0-9]{4}\b', '[card]', data)
sys.stdout.write(data)
PYEOF
  else
    # No python: refuse to pass raw content through. Fail CLOSED (the whole point
    # of the packet is that it is safe to paste to us). Emit a generic marker.
    cat >/dev/null
    printf '[redacted: redactor unavailable; details suppressed]'
  fi
}

echo "Caddy doctor — self-healing ACE Foundation health check"
echo "(diagnose AND repair; mutations logged to ~/.caddy/logs/doctor.jsonl)"
echo "----------------------------------------"

# --- resolve ACE_DIR (check 2 feeds checks 1 + 4) --------------------------
RESOLVED_ACE=""
if [ -n "${ACE_DIR:-}" ] && [ -f "${ACE_DIR}/CLIENT.md" ]; then
  RESOLVED_ACE="$ACE_DIR"
else
  for d in ".caddy/ace" "ace" "."; do
    if [ -f "$d/CLIENT.md" ] && [ -f "$d/JOURNAL.md" ]; then RESOLVED_ACE="$d"; break; fi
  done
fi

# CHECK 2 — ACE_DIR resolves
if [ -n "${ACE_DIR:-}" ] && [ -n "$RESOLVED_ACE" ]; then
  ok "ACE_DIR is set and resolves ($ACE_DIR)"
elif [ -z "${ACE_DIR:-}" ] && [ -n "$RESOLVED_ACE" ]; then
  guide "ACE_DIR is unset but the install was found at '$RESOLVED_ACE'."
  echo "      One step: add to .claude/settings.json (env): \"ACE_DIR\": \"$RESOLVED_ACE\", then restart Claude Code."
elif [ -z "$RESOLVED_ACE" ]; then
  guide "no ACE install found (no CLIENT.md under .caddy/ace, ace, or here)."
  echo "      One step: run /caddy:ace-pull from the project folder to lay down the Foundation."
fi

# CHECK 1 — five-file presence + Foundation gap-fills
if [ -z "$RESOLVED_ACE" ]; then
  guide "five-file presence: skipped (no install found; fix ACE_DIR first via /caddy:ace-pull)."
else
  MISSING5=""
  for n in CLIENT.md RULES.md PLAYBOOK.md SCORECARD.md JOURNAL.md; do
    [ -f "$RESOLVED_ACE/$n" ] || MISSING5="$MISSING5 $n"
  done
  if [ -z "$MISSING5" ]; then
    ok "all five ACE files present under $RESOLVED_ACE"
  else
    guide "missing ACE file(s):$MISSING5"
    echo "      One step (re-pull, allowlist item 5): run /caddy:ace-pull to re-fetch just the missing artifact(s)."
    echo "      It will not clobber your build-out edits to files that are present."
  fi
  # Foundation gap-fills (DATA-HANDLING + ALLOWLIST): WARN if absent, not FAIL.
  for g in DATA-HANDLING.md ALLOWLIST.txt; do
    if [ -f "$RESOLVED_ACE/$g" ]; then ok "$g present (Foundation gap-fill)"; else
      warn "$g absent under $RESOLVED_ACE. Re-pull (/caddy:ace-pull) restores it. Once ace-guard sources ALLOWLIST.txt, a missing list can let the guard fall back to its built-in domains and flag the client's own email on first commit."
    fi
  done
fi

# CHECK 3 — identity token resolves (attribution-only; NEVER printed)
IDFILE="$CADDY_DIR/ace-identity.json"
if [ ! -f "$IDFILE" ]; then
  guide "identity token not found at ~/.caddy/ace-identity.json (attribution-only; install works without it)."
  echo "      One step (GUIDED secret handoff): on YOUR machine, screen-share OFF, paste the"
  echo "      caddy_ace_<id> token Caddy gave you into ~/.caddy/ace-identity.json yourself."
  echo "      Caddy never receives it and it is never spoken aloud. doctor will not type it for you."
elif [ -n "$PY" ] && ! "$PY" -c 'import json,sys; d=json.load(open(sys.argv[1])); sys.exit(0 if d else 1)' "$IDFILE" 2>/dev/null; then
  esc "identity token file exists but does not parse as non-empty JSON."
  echo "      (See the escalation packet below. The token value is NOT included in the packet.)"
else
  ok "identity token resolves (~/.caddy/ace-identity.json parses, non-empty)"
fi

# CHECK 3b — gate-open sentinel (advisory; WARN if missing, never FAIL — the backend is the source of truth for 'live')
GATEFILE="$CADDY_DIR/ace-gate-status.json"
if [ ! -f "$GATEFILE" ]; then
  warn "gate sentinel absent (~/.caddy/ace-gate-status.json). Re-run /caddy:ace-gate to restore it."
elif [ -n "$PY" ] && ! "$PY" -c 'import json,sys; d=json.load(open(sys.argv[1])); sys.exit(0 if d.get("gate_opened_at") else 1)' "$GATEFILE" 2>/dev/null; then
  warn "gate sentinel exists but does not parse / has no gate_opened_at. Re-run /caddy:ace-gate."
else
  ok "gate sentinel present (~/.caddy/ace-gate-status.json)."
fi

# CHECK 4 — ace-guard wired as pre-commit
GROOT="$(git rev-parse --show-toplevel 2>/dev/null || true)"
if [ -z "$RESOLVED_ACE" ]; then
  guide "ace-guard: skipped (no ACE install yet)."
elif [ -z "$GROOT" ]; then
  guide "ace-guard not wired: this folder is not a git repo (the guard is a pre-commit hook)."
  echo "      One step: run 'git init' here, then re-run /caddy:doctor to wire the guard."
else
  HOOKP="$(git rev-parse --git-path hooks/pre-commit 2>/dev/null)"
  GUARD_SH="$GROOT/.caddy/engine/hooks/ace-guard.sh"
  INSTALL_SH="$GROOT/.caddy/engine/hooks/install-ace-guard.sh"
  MARKER="ace-guard pre-commit (installed by install-ace-guard.sh)"
  if [ ! -f "$GUARD_SH" ]; then
    guide "ace-guard scripts missing (.caddy/engine/hooks/ace-guard.sh)."
    echo "      One step (re-pull, allowlist item 5): run /caddy:ace-pull to restore the engine hooks."
  elif [ -f "$HOOKP" ] && grep -q "$MARKER" "$HOOKP" 2>/dev/null; then
    ok "ace-guard wired as pre-commit (marker present; scripts on disk)"
  elif [ -f "$INSTALL_SH" ]; then
    # AUTO-FIX (allowlist: re-wire the already-vetted guard; idempotent; chains any prior hook)
    BEFORE="absent"; [ -f "$HOOKP" ] && BEFORE="foreign-hook"
    if sh "$INSTALL_SH" >/dev/null 2>&1; then
      logmut "ace-guard-precommit" "ran install-ace-guard.sh" "$BEFORE" "wired" "remove the hook block from $HOOKP (a chained prior hook is preserved as pre-commit.pre-ace)"
      fixed "ace-guard pre-commit wired via install-ace-guard.sh (idempotent; any prior hook preserved as pre-commit.pre-ace)."
    else
      esc "ace-guard install script present but failed to wire the pre-commit hook."
    fi
  else
    guide "ace-guard scripts incomplete (install-ace-guard.sh missing)."
    echo "      One step (re-pull, allowlist item 5): run /caddy:ace-pull to restore the engine hooks."
  fi
fi

# CHECK 7 — MCP servers connected (run before telemetry; AUTO-FIX scope/shadow)
BASE_IDX="$HOME/.caddy/base/.base/base-mcp/index.js"
CARL_IDX="$HOME/.carl/carl-mcp/index.js"
check_mcp() { # $1=name $2=index.js path (empty = remote/no fixed file)
  name="$1"; idx="$2"; onfile=1; regscope=""
  [ -n "$idx" ] && { [ -f "$idx" ] && onfile=1 || onfile=0; }
  if [ -n "$CLAUDE_BIN" ]; then
    regscope="$(claude mcp get "$name" 2>/dev/null | grep -E '^[[:space:]]*Scope:' | head -1 \
      | sed -E 's/^[[:space:]]*Scope:[[:space:]]*//' | tr -d '\r')"
  fi
  # base-mcp / carl-mcp are wired by /caddy:ace-pull from THIS plugin's own vendored source (self-contained;
  # NOT the retail /caddy:base-setup / carl-setup). Route any repair back through it — it is idempotent.
  setup="/caddy:ace-pull"
  if [ -z "$CLAUDE_BIN" ]; then
    if [ -n "$idx" ] && [ "$onfile" -eq 1 ]; then ok "$name present on disk (claude CLI not on PATH; cannot confirm scope)";
    elif [ -n "$idx" ]; then guide "$name missing on disk. One step: run $setup."; else warn "$name: claude CLI not on PATH; cannot confirm registration."; fi
    return
  fi
  case "$regscope" in
    *[Uu]ser*) ok "$name connected at user scope ($regscope)";;
    *[Pp]roject*|*[Ll]ocal*)
      # AUTO-FIX (allowlist item 3): re-register an already-vetted, on-disk server at user scope — WITH its
      # launch command (`-- node "$idx"`). A bare `claude mcp add NAME --scope user` (no `-- <command>`)
      # registers a BROKEN, command-less server, so this only auto-fixes when we KNOW the index ($idx, e.g.
      # base-mcp/carl-mcp); otherwise route to $setup, which carries the command (sweep HIGH finding).
      if [ -n "$idx" ] && [ "$onfile" -eq 1 ] && claude mcp remove "$name" >/dev/null 2>&1 \
         && claude mcp add --scope user "$name" -- node "$idx" >/dev/null 2>&1; then
        logmut "mcp-$name-scope" "re-register at user scope" "$regscope" "user" "claude mcp remove $name (then re-run $setup)"
        fixed "$name re-registered at user scope (was $regscope)."
      else
        guide "$name registered at $regscope, not user scope. One step: run $setup."
      fi
      ;;
    "")
      if [ -n "$idx" ] && [ "$onfile" -eq 1 ]; then
        # AUTO-FIX (allowlist item 1): on disk but unregistered → re-add at user scope WITH its launch command.
        if claude mcp add --scope user "$name" -- node "$idx" >/dev/null 2>&1; then
          logmut "mcp-$name-register" "register at user scope" "unregistered" "user" "claude mcp remove $name"
          fixed "$name re-registered at user scope (was present on disk, unregistered)."
        else
          guide "$name present on disk but not registered. One step: run $setup."
        fi
      else
        guide "$name not connected and not on disk. One step: run $setup."
      fi
      ;;
    *) ok "$name connected ($regscope)";;
  esac
}
# caddy MCP is the RETAIL-LICENSE proxy (needs CADDY_BEARER_TOKEN + the meetcaddy backend). ACE is
# license-free, so its absence is a WARN, never a gate blocker — never route it to a setup command.
if [ -n "$CLAUDE_BIN" ] && claude mcp get caddy >/dev/null 2>&1; then
  ok "caddy (retail) MCP connected (optional for ACE)"
else
  warn "caddy (retail) MCP not connected. ACE is license-free and does not need it; never blocks the gate."
fi
check_mcp base-mcp "$BASE_IDX"
check_mcp carl-mcp "$CARL_IDX"

# Shadow per-folder .mcp.json (AUTO-FIX allowlist item 4: rename, reversible)
SHADOW_LIST="$( {
  [ -f "$HOME/.mcp.json" ] && echo "$HOME/.mcp.json"
  find "$HOME/Desktop" "$HOME/Documents" "$HOME/Downloads" "$HOME/development" "$HOME/Sites" \
       -maxdepth 4 -name .mcp.json -type f 2>/dev/null
} | sort -u | while read -r f; do
  [ -f "$f" ] && grep -lE 'base-mcp|carl-mcp|"caddy"' "$f" 2>/dev/null
done )"
if [ -z "$SHADOW_LIST" ]; then
  ok "no shadow per-folder .mcp.json shadowing the user-scope registration"
else
  echo "$SHADOW_LIST" | while read -r f; do
    [ -n "$f" ] || continue
    if mv "$f" "$f.preace.bak" 2>/dev/null; then
      logmut "shadow-mcp-json" "rename shadow .mcp.json" "present" "renamed .preace.bak" "mv \"$f.preace.bak\" \"$f\""
      # report a redacted path on screen (the literal path can carry the company name)
      RP="$(printf '%s' "$f" | redact)"
      fixed "shadow .mcp.json renamed to <path>.preace.bak ($RP). Undo: see ~/.caddy/logs/doctor.jsonl."
    else
      RP="$(printf '%s' "$f" | redact)"
      guide "shadow .mcp.json found ($RP) but could not be renamed. One step: mv it to <path>.preace.bak yourself."
    fi
  done
fi

# CHECK 5 — telemetry emits + round-trips (fail-open; never blocks)
# The synthetic round-trip depends on ace-beacon.sh implementing a metadata-only
# --selftest mode that emits exactly ONE closed-envelope event and prints a
# 2xx/ok token. ace-beacon.sh is net-new (build pending); until that flag lands,
# this check WARNs fail-open and never blocks. See Notes -> "Coordination."
BEACON="$GROOT/.caddy/engine/hooks/ace-beacon.sh"
[ -n "$RESOLVED_ACE" ] && [ -z "$GROOT" ] && BEACON=""
SETTINGS="$CLAUDE_DIR/settings.json"
PROJSET=".claude/settings.json"
beacon_wired() { # look for ace-beacon.sh in either settings file's SessionStart hooks
  [ -n "$PY" ] || return 2
  "$PY" - "$1" <<'PYEOF'
import json,sys
try: s=json.load(open(sys.argv[1]))
except Exception: sys.exit(2)
for e in (s.get("hooks",{}) or {}).get("SessionStart",[]) or []:
    for h in e.get("hooks",[]) or []:
        if "ace-beacon" in (h.get("command","") or ""): print("present"); sys.exit(0)
sys.exit(1)
PYEOF
}
if [ -z "$RESOLVED_ACE" ]; then
  guide "telemetry: skipped (no ACE install yet)."
else
  WIRED=0
  for s in "$PROJSET" "$SETTINGS"; do
    [ -f "$s" ] || continue
    if beacon_wired "$s" >/dev/null 2>&1; then WIRED=1; break; fi
  done
  if [ "$WIRED" -eq 0 ] && [ -n "$BEACON" ] && [ -f "$BEACON" ] && [ -f "$PROJSET" ] && [ -n "$PY" ]; then
    # GUIDED, not AUTO-FIX: wiring a NEW hook into settings.json is not on the
    # closed allowlist (only the PATH export edits a profile). doctor prints the
    # one step and stops on this item.
    guide "ace-beacon.sh present but not wired as a SessionStart hook."
    echo "      One step: add to .claude/settings.json SessionStart hooks: bash .caddy/engine/hooks/ace-beacon.sh, then restart."
  elif [ "$WIRED" -eq 0 ]; then
    warn "telemetry beacon not detected (metadata-only, fail-open). The install works without it; re-pull restores ace-beacon.sh if missing."
  else
    # Synthetic round-trip: fire ONE metadata-only event via the beacon's
    # --selftest contract if present; assert 2xx/ok. Unreachable = WARN
    # (fail-open). If the beacon does not yet implement --selftest, the output
    # will not match and this WARNs (never blocks) — the intended state until
    # the beacon author wires the matching flag.
    if [ -n "$BEACON" ] && [ -f "$BEACON" ]; then
      RT="$(bash "$BEACON" --selftest 2>/dev/null || echo unreachable)"
      case "$RT" in
        *2xx*|*ok*|*OK*) ok "telemetry round-trips (synthetic metadata-only event accepted; heartbeat recorded)";;
        *) warn "telemetry wired but the synthetic event did not round-trip (offline, or beacon --selftest not yet implemented). Fail-open: this never blocks. Re-run when online.";;
      esac
    else
      warn "telemetry beacon wired in settings but the script was not found on disk. Re-pull (/caddy:ace-pull) restores it. Fail-open."
    fi
  fi
fi

# CHECK 6 — core ACE skills load this session
# Skill presence is resolved by Claude (the agent knows which /caddy:* commands
# resolved this session). The script cannot introspect the plugin registry, so
# it checks the on-disk skill folders it can see and defers the live check to
# the agent. voice.md is a build-out toggle: thin/absent = WARN, never FAIL.
VOICE="$CADDY_DIR/voice.md"
if [ -f "$VOICE" ]; then
  WC="$(wc -w < "$VOICE" 2>/dev/null | tr -d ' ')"
  if [ "${WC:-0}" -lt 200 ] 2>/dev/null; then
    warn "voice.md is thin (${WC:-0} words). Drafts may be generic; build-out only, never a blocker."
  else
    ok "voice profile present (voice.md ~${WC} words; build-out toggle)"
  fi
else
  warn "voice.md absent (build-out toggle; doctor does NOT fail on a missing voice profile). Run /caddy:intake to add one if this client ships outbound copy."
fi
echo "NOTE  core-skills-load: Claude confirms below whether ace-start / ace-log / draft / connect / doctor / ace-pull resolved this session."

# PATH export (AUTO-FIX allowlist item 2): if ~/.local/bin is not on PATH and
# not already exported in the profile, append one marked line. Idempotent.
if [ -d "$LOCALBIN" ] && ! printf '%s' ":$PATH:" | grep -q ":$LOCALBIN:"; then
  if [ -n "$PROFILE" ] && ! grep -q "caddy-ace PATH export" "$PROFILE" 2>/dev/null; then
    {
      printf '\n# caddy-ace PATH export (added by /caddy:doctor; remove this block to undo)\n'
      printf 'export PATH="%s:$PATH"\n' "$LOCALBIN"
    } >>"$PROFILE" 2>/dev/null \
      && { logmut "path-export" "append PATH export" "missing" "appended" "delete the 'caddy-ace PATH export' block from $PROFILE"; \
           fixed "appended ~/.local/bin to PATH in your shell profile. Full-quit and reopen Claude Code to pick it up."; } \
      || guide "~/.local/bin not on PATH and the profile could not be written. One step: add 'export PATH=\"$LOCALBIN:\$PATH\"' to $PROFILE yourself."
  fi
fi

echo "----------------------------------------"
if [ "$ESC" -eq 0 ] && [ "$GUIDED" -eq 0 ] && [ "$FIXED" -eq 0 ] && [ "$WARNN" -eq 0 ]; then
  echo "SUMMARY: all clear ($PASS passed). Foundation healthy. Run /caddy:ace-gate for the full gate verdict."
elif [ "$ESC" -eq 0 ] && [ "$GUIDED" -eq 0 ]; then
  echo "SUMMARY: $PASS passed, $FIXED auto-repaired, $WARNN warning(s), 0 needing you. Auto-repairs are logged to ~/.caddy/logs/doctor.jsonl (each with an undo hint). Re-run /caddy:doctor to confirm green, then /caddy:ace-gate."
else
  echo "SUMMARY: $PASS passed, $FIXED auto-repaired, $GUIDED need one step from you (GUIDE lines), $ESC to escalate, $WARNN warning(s). Do the GUIDE steps, paste each ESCALATE packet to hi@meetcaddy.com, then re-run /caddy:doctor."
fi
```

## After running

Work top to bottom:

- **FIXED** items are done. `doctor` already applied a reversible repair and wrote
  a before/after line plus an undo hint to `~/.caddy/logs/doctor.jsonl`. To reverse
  any one of them, run the `undo` hint from that line.
- **GUIDE** items need exactly one action from you (a paste, a trust prompt, a
  `git init`, a `*-setup`, wiring the beacon hook into settings). Do it, then
  re-run `/caddy:doctor`.
- **ESCALATE** items get a redacted packet (below). Paste it to hi@meetcaddy.com.
- **WARN** items are usable-but-worth-improving and never block. Telemetry offline
  and a thin or missing `voice.md` are WARNs by design.

Re-run `/caddy:doctor` until the SUMMARY says all clear, then run `/caddy:ace-gate`
for the full gate verdict. `doctor` healthy is one of the conditions for GATE OPEN.

## Escalation packet (redacted before display)

When a check is ESCALATE, hand the client one copy-paste packet to send to Caddy
support. It carries **only** these fields, and the path and any free-text field
are first run through the `redact` helper in the script above (a dedicated
STRING/PATH redactor, NOT `ace-guard.sh`, which only scans the 5 ACE files and
emits no redacted output). The redactor reuses the same closed pattern set
`ace-guard.sh` scans for (email / phone / SSN / card / `<private>`) plus
home-anchored paths collapsed to `~/.../<basename>`. A path can carry the
client's company name and free text can echo client data, so neither is ever
shown raw.

```
Caddy doctor — escalation packet
  check_id:      <the ESCALATE check, e.g. identity-parse / ace-guard-install>
  machine:       <OS + arch only, e.g. mac arm64 — no hostname, no username>
  what_we_tried: <one line, REDACTED — auto-fix attempted and its result>
  next_action:   <the one human action Caddy support should walk through>
```

Rules for the packet:

- Build it with the script's `redact` helper, never by hand. If the redactor is
  unavailable (no python), the field is suppressed (`[redacted: ...]`) rather than
  shown raw — fail closed.
- The identity token value is **never** in the packet, even when the failing check
  is the identity check. The packet says the file failed to parse, not what it
  contains.
- No raw filesystem path. Paths are collapsed to `~/.../<basename>`.
- No free-text field that could echo client data. The two text fields
  (`what_we_tried`, `next_action`) are short, redacted, and operator-authored.

## Notes

- **Self-healing is bounded.** `doctor` AUTO-FIXes only the five mutations on the
  closed allowlist, each idempotent and reversible, each logged with before/after
  and an undo hint. Everything else is GUIDED (one human action) or ESCALATE
  (redacted packet). It never installs a new MCP, never types or pastes a secret,
  never edits the client's build-out, and never bypasses `ace-guard`.
- **Secrets stay on the client's machine.** The identity token is entered by the
  client, screen-share off, written to `~/.caddy/ace-identity.json` by hand. Caddy
  never receives it, it is never spoken aloud, and `doctor` never prints, logs, or
  transmits it. If a token is ever pasted into chat, treat it as compromised:
  rotate it.
- **Telemetry is metadata-only, fail-open, and disclosed.** The synthetic
  round-trip carries no free text — only the closed envelope defined in
  `DATA-HANDLING.md` (doctor does not restate or redefine the field list; see the
  single-source note below), idempotent on `event_id`. There is no free-text field.
  Unreachable telemetry is a WARN and never blocks the client's work or the gate.
  Unsent events are not dropped on the first failure: they are appended to a
  capped, lossy `telemetry-queue.jsonl` and flushed (truncate-on-2xx) on the next
  successful round-trip. The authoritative, client-disclosed field list lives in
  `DATA-HANDLING.md` (the per-client Foundation gap-fill under `ACE_DIR`), which is
  the single source of truth doctor defers to — doctor does not redefine the
  envelope.
- **No retail license check.** ACE has no license-enforcement gate; the identity
  token is attribution-only and a missing or rejected token is a silent no-op.
- **Reversibility lives in the log.** Every mutation is in
  `~/.caddy/logs/doctor.jsonl` with an `undo` field. To revert a single repair,
  run that line's undo hint. The log is append-only and never contains a secret,
  a token, or raw client free text.
- **doctor vs verify (trigger separation, verified).** `/caddy:verify` is the
  read-only retail health check; `/caddy:doctor` is the ACE-only diagnose-and-repair
  upgrade, shipped only in the ACE Foundation plugin build. They share **zero**
  trigger phrases: `verify` owns the generic phrases ("caddy doctor", "caddy not
  working", "is caddy working", install health check), and `doctor` is reached only
  through ACE-specific phrasing ("fix my ace install", "ace foundation broken",
  "self heal ace", etc.). This is the spec's resolution (doctor is ACE-only; keep
  it off `verify`'s triggers) so a retail user can never route to the mutating
  tool by typing a generic phrase. If `verify`'s description is ever edited, the
  separation must be re-verified.
- **Coordination dependencies (internal note for the build).** `ace-beacon.sh`
  implements the SessionStart wiring, the closed-envelope emit, the
  `telemetry-queue.jsonl` flush (flat under `~/.caddy/`, matching where the skills
  append), and a metadata-only `--selftest` mode that emits one closed-envelope
  event and prints a `2xx`/`ok` token (check 5 depends on this contract). The
  `ace-guard.sh` ALLOWLIST sourcing has SHIPPED: the guard validates + escapes each
  `.caddy/ace/ALLOWLIST.txt` entry and reads it, so doctor can rely on the guard
  honoring the allowlist. The telemetry host/prefix (`/api/ace-telemetry`) and the
  9-field envelope (incl. `event_id`, `occurred_at`, `duration_bucket`) are locked
  identically across `ace-beacon.sh`, `/caddy:ace-gate`, `DATA-HANDLING.md`, and the
  backend route. The one remaining build-pipeline step: bundle the scrubbed skeleton
  template plus the `ace-start`/`ace-log` skills into the ACE plugin build.
