---
description: "Cleanly remove the Caddy ACE WIRING from this machine and project, step by step, with an explicit confirm before each destructive action. Un-wires the ace-guard pre-commit (restoring any chained pre-existing hook), removes the ace-beacon + ace-read + ace-log-reminder hook entries from .claude/settings.json, de-registers the ACE MCP servers, and deletes the per-client identity token (~/.caddy/ace-identity.json). Leaves all of the client's build-out files and ACE content in place: this removes the Caddy plumbing, not their work. Removing the machine-wide CARL safety wiring is OFFERED LAST and only with a separate explicit confirm. Triggers: '/caddy:ace-uninstall', 'uninstall ace', 'remove ace', 'unwire ace', 'tear down the ace install', 'remove the ace guard', 'de-register ace mcp', 'clean exit ace', 'end the engagement', 'offboard ace'."
---

# /caddy:ace-uninstall

Cleanly remove the **Caddy ACE wiring** from this machine and this project.

This is the matching teardown for `/caddy:ace-pull`. It un-wires the plumbing
the install put in place (the pre-commit guard, the session hooks, the ACE MCP
registrations, the identity token) and, only if you separately confirm it,
the machine-wide CARL safety wiring.

It does **not** delete the client's work. The five ACE files, the build-out
under the project, and any content the engagement produced all stay exactly
where they are. What gets removed is the Caddy machinery around that content,
not the content. If you re-run `/caddy:ace-pull` later, everything wires back.

## What this removes (and what it deliberately does not)

Removed (each gated by its own confirm):

1. **The ace-guard pre-commit hook** in this git repo. If the install preserved
   a pre-existing hook as `pre-commit.pre-ace`, it is restored to `pre-commit`
   so the client's prior hook (e.g. a secret-scan baseline) keeps working. If
   there was no prior hook, `pre-commit` is removed entirely.
2. **The ACE hook entries** in this project's `.claude/settings.json`: the
   `ace-beacon.sh` and `ace-read.sh` SessionStart entries and the
   `ace-log-reminder.sh` Stop entry, plus the `ACE_DIR` env key the install set.
   Other entries in that file (the client's own hooks, the machine-wide CARL
   hook, anything else) are left untouched.
3. **The ACE MCP registrations** scoped to this project. Shared retail MCPs
   (`base-mcp`, `carl-mcp`, `caddy`) that load machine-wide at user scope are
   **not** touched here. They belong to the retail Caddy install, not the ACE
   engagement.
4. **The per-client identity token** at `~/.caddy/ace-identity.json`. This is
   attribution-only (it never gated anything). Deleting it silences the
   metadata-only telemetry beacon. A drained, completed `telemetry-queue.jsonl`
   is removed alongside it; a queue with unflushed events is reported, not
   silently deleted.

NOT removed (left in place, on purpose):

- The five ACE files (`CLIENT.md`, `RULES.md`, `PLAYBOOK.md`, `SCORECARD.md`,
  `JOURNAL.md`) and `DATA-HANDLING.md` / `ALLOWLIST.txt` under `ACE_DIR`.
- Any per-client build-out the engagement produced.
- The retail Caddy install (frameworks, `base-mcp`, `carl-mcp`, the license
  bearer token). Removing ACE does not remove retail Caddy.
- The machine-wide CARL **safety** wiring. That is offered as a separate,
  clearly-labeled final step (Step 6) and only runs on its own explicit
  confirm, because it affects every project on the machine, not just this one.

## Before anything: confirm scope, then go step by step

Claude: this skill makes destructive changes. Follow these rules exactly.

- **Run the read-only survey block first (Step 0).** It changes nothing; it
  reports what is wired so the operator sees the blast radius before any
  deletion.
- **Confirm before each destructive step.** Print what that step will do, the
  exact paths it will touch, then ask for an explicit yes. Do not chain
  destructive steps together. A "no" or silence skips that step and moves on;
  it does not abort the whole skill.
- **Never bypass a guard to satisfy this skill.** Do not run `git commit
  --no-verify`, do not edit `.git` internals by hand beyond the documented
  rename, and do not touch any file outside the ones listed here.
- **Reversibility first.** Every destructive step writes a timestamped backup
  next to the thing it changes (`.preuninstall.<ts>.bak`) before removing it,
  and prints the one-line command to restore it. Nothing here is one-way.
- **This is the wiring, not the work.** If at any point a step would delete a
  client's content file (anything under `ACE_DIR`, any build-out), stop and
  report instead. Those are out of scope by design.

## Step 0 — Read-only survey (changes nothing)

Run this block first and present its output verbatim. It only inspects state.

```bash
set -u
ROOT="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
case "$(uname -s)" in
  Darwin) CADDY_DIR="$HOME/.caddy"; CLAUDE_DIR="$HOME/.claude" ;;
  MINGW*|MSYS*|CYGWIN*)
    UP="$(cygpath -u "$USERPROFILE" 2>/dev/null || printf '%s' "$HOME")"
    CADDY_DIR="$UP/.caddy"; CLAUDE_DIR="$UP/.claude" ;;
  *) CADDY_DIR="$HOME/.caddy"; CLAUDE_DIR="$HOME/.claude" ;;
esac
HOOKS="$(git rev-parse --git-path hooks 2>/dev/null)"
SETTINGS="$ROOT/.claude/settings.json"
PY="$(command -v python3 || true)"
MARKER="ace-guard pre-commit (installed by install-ace-guard.sh)"

echo "ACE uninstall survey (read-only; nothing changed)"
echo "-------------------------------------------------"
echo "Project root : $ROOT"

# 1. pre-commit guard
if [ -n "$HOOKS" ] && [ -f "$HOOKS/pre-commit" ] && grep -q "$MARKER" "$HOOKS/pre-commit" 2>/dev/null; then
  if [ -f "$HOOKS/pre-commit.pre-ace" ]; then
    echo "[1] ace-guard pre-commit: PRESENT (chains a preserved prior hook -> will be restored)"
  else
    echo "[1] ace-guard pre-commit: PRESENT (no prior hook -> will be removed)"
  fi
elif [ -n "$HOOKS" ] && [ -f "$HOOKS/pre-commit" ]; then
  echo "[1] pre-commit exists but is NOT the ace-guard hook -> will be LEFT ALONE"
else
  echo "[1] ace-guard pre-commit: not installed (nothing to do)"
fi

# 2. settings.json ACE hook entries
if [ -f "$SETTINGS" ] && [ -n "$PY" ]; then
  "$PY" - "$SETTINGS" <<'PYEOF'
import json,sys
try: s=json.load(open(sys.argv[1]))
except Exception: print("[2] .claude/settings.json: present but not valid JSON -> will report, not edit"); sys.exit(0)
found=[]
for grp,evs in (s.get("hooks",{}) or {}).items():
    for ev in evs or []:
        for h in ev.get("hooks",[]) or []:
            c=h.get("command","") or ""
            for tag in ("ace-beacon.sh","ace-read.sh","ace-log-reminder.sh"):
                if tag in c: found.append(f"{grp}:{tag}")
env="ACE_DIR" if "ACE_DIR" in (s.get("env",{}) or {}) else ""
print("[2] ACE hook entries: " + (", ".join(found) if found else "none"))
print("    ACE_DIR env key  : " + ("present -> will be removed" if env else "absent"))
PYEOF
else
  echo "[2] .claude/settings.json: not found, or python3 unavailable -> skip in teardown"
fi

# 3. ACE-scoped MCP registrations (project/local scope only; user-scope shared MCPs are NOT ACE's)
if command -v claude >/dev/null 2>&1; then
  echo "[3] MCP registrations visible to Claude (de-register ONLY ACE-scoped ones in Step 4):"
  claude mcp list 2>/dev/null | sed 's/^/    /' || echo "    (claude mcp list returned nothing)"
else
  echo "[3] 'claude' CLI not on PATH -> Step 4 will print manual de-register commands"
fi

# 4. identity token + telemetry queue
ID="$CADDY_DIR/ace-identity.json"
Q="$CADDY_DIR/telemetry-queue.jsonl"
[ -f "$ID" ] && echo "[4] identity token : PRESENT ($ID) -> will be deleted (attribution-only)" || echo "[4] identity token : absent"
if [ -f "$Q" ]; then
  n="$(grep -c '.' "$Q" 2>/dev/null || echo '?')"
  echo "    telemetry queue : PRESENT ($Q), $n unflushed line(s) -> reported, not auto-deleted if non-empty"
fi

# 5. machine-wide CARL safety wiring (OPTIONAL Step 6 only; shown for awareness)
echo "[5] machine-wide CARL safety wiring (affects EVERY project; removed only in optional Step 6):"
if command -v claude >/dev/null 2>&1 && claude mcp get carl-mcp >/dev/null 2>&1; then
  echo "    carl-mcp registered (user scope) — leave installed unless ending retail Caddy entirely"
else
  echo "    carl-mcp not registered with Claude"
fi
echo "-------------------------------------------------"
echo "Survey complete. Nothing was changed. Confirm each step below before it runs."
```

After presenting the survey, tell the operator: "Nothing has changed yet. I'll
go one step at a time and ask before each removal. Anything I skip, I leave
exactly as it is." Then proceed to Step 1.

## Step 1 — Un-wire the ace-guard pre-commit (confirm first)

State the plan, then ask for an explicit yes:

> This restores any pre-existing pre-commit hook the ACE install chained
> (`pre-commit.pre-ace` becomes `pre-commit` again). If there was no prior
> hook, the ACE `pre-commit` is removed. A backup is written first. Proceed?

On yes:

```bash
set -eu
HOOKS="$(git rev-parse --git-path hooks 2>/dev/null)" || { echo "Not in a git repo; nothing to un-wire."; exit 0; }
MARKER="ace-guard pre-commit (installed by install-ace-guard.sh)"
TS="$(date +%Y%m%d-%H%M%S)"
PC="$HOOKS/pre-commit"; PREV="$HOOKS/pre-commit.pre-ace"

if [ ! -f "$PC" ] || ! grep -q "$MARKER" "$PC" 2>/dev/null; then
  echo "No ace-guard pre-commit found (or pre-commit is not ours). Left untouched."
  exit 0
fi
cp "$PC" "$PC.preuninstall.$TS.bak"
if [ -f "$PREV" ]; then
  mv "$PREV" "$PC"; chmod +x "$PC" 2>/dev/null || true
  echo "Restored the preserved prior hook: pre-commit.pre-ace -> pre-commit."
else
  rm -f "$PC"
  echo "Removed the ace-guard pre-commit (no prior hook to restore)."
fi
echo "Backup of the removed ACE hook: $PC.preuninstall.$TS.bak"
echo "Undo: mv \"$PC.preuninstall.$TS.bak\" \"$PC\""
```

Note: this un-wires the guard from git, but **leaves the engine scripts on disk**
(`.caddy/engine/hooks/ace-guard.sh`, `pre-commit`, `install-ace-guard.sh`). Those
are part of the install tree and are removed only if the operator chooses to
delete the whole `.caddy/engine/` tree later (offered in Step 5). The guard stays
re-installable until then.

## Step 2 — Remove the ACE hook entries from settings.json (confirm first)

State the plan, then ask for an explicit yes:

> This removes only the ACE entries (`ace-beacon.sh`, `ace-read.sh`,
> `ace-log-reminder.sh`) and the `ACE_DIR` env key from this project's
> `.claude/settings.json`. Your own hooks and the machine-wide CARL hook are
> left in place. A backup is written first. Proceed?

On yes (this Python only reads then writes the one file; it edits nothing else):

```bash
set -eu
ROOT="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
SETTINGS="$ROOT/.claude/settings.json"
PY="$(command -v python3 || true)"
[ -n "$PY" ] || { echo "python3 not found; edit $SETTINGS by hand: remove the ace-* hook entries and the ACE_DIR env key."; exit 0; }
[ -f "$SETTINGS" ] || { echo "No $SETTINGS; nothing to remove."; exit 0; }
TS="$(date +%Y%m%d-%H%M%S)"
cp "$SETTINGS" "$SETTINGS.preuninstall.$TS.bak"
"$PY" - "$SETTINGS" <<'PYEOF'
import json,sys
p=sys.argv[1]
try: s=json.load(open(p))
except Exception:
    print("settings.json is not valid JSON; left untouched. Edit by hand."); sys.exit(0)
TAGS=("ace-beacon.sh","ace-read.sh","ace-log-reminder.sh")
removed=0
hooks=s.get("hooks",{}) or {}
for grp in list(hooks.keys()):
    new_events=[]
    for ev in hooks[grp] or []:
        kept=[h for h in (ev.get("hooks",[]) or []) if not any(t in (h.get("command","") or "") for t in TAGS)]
        removed += len((ev.get("hooks",[]) or [])) - len(kept)
        if kept:
            ev["hooks"]=kept; new_events.append(ev)
    if new_events: hooks[grp]=new_events
    else: del hooks[grp]
if hooks: s["hooks"]=hooks
elif "hooks" in s: del s["hooks"]
env=s.get("env",{}) or {}
if "ACE_DIR" in env:
    del env["ACE_DIR"]; removed += 1
    if env: s["env"]=env
    elif "env" in s: del s["env"]
json.dump(s,open(p,"w"),indent=2); open(p,"a").write("\n")
print(f"Removed {removed} ACE entry/entries from {p}.")
PYEOF
echo "Backup: $SETTINGS.preuninstall.$TS.bak"
echo "Undo: mv \"$SETTINGS.preuninstall.$TS.bak\" \"$SETTINGS\""
```

## Step 3 — De-register the ACE MCP servers (confirm first)

State the plan, then ask for an explicit yes:

> This de-registers only MCP servers that the ACE install registered for this
> project. Shared retail MCPs (`base-mcp`, `carl-mcp`, `caddy`) that load
> machine-wide are NOT touched here. Proceed?

There is no fixed ACE-only MCP name in the Foundation: the ACE engagement reuses
the shared retail MCPs and registers nothing machine-wide of its own. So in the
common case this step finds nothing ACE-specific to remove. If the build-out
registered a per-engagement MCP at project or local scope, de-register that one
explicitly by name and scope, never the shared user-scope servers:

```bash
set -eu
if ! command -v claude >/dev/null 2>&1; then
  echo "'claude' CLI not on PATH. To de-register a project/local-scope ACE MCP by hand:"
  echo "  claude mcp remove <name> --scope project   # or --scope local"
  echo "Do NOT remove base-mcp / carl-mcp / caddy (those are shared retail, user scope)."
  exit 0
fi
echo "Current registrations:"
claude mcp list 2>/dev/null | sed 's/^/  /'
echo ""
echo "If the engagement registered a per-client MCP at PROJECT or LOCAL scope,"
echo "name it and I will remove ONLY that one, e.g.:"
echo "  claude mcp remove <ace-mcp-name> --scope project"
echo "I will not remove base-mcp, carl-mcp, or caddy (shared retail, user scope)."
```

Then, only for an MCP the operator names as ACE-specific and confirms:

```bash
# Run ONLY against a project/local-scope name the operator confirmed is ACE's.
NAME="<the-confirmed-ace-mcp-name>"
SCOPE="<project-or-local>"
claude mcp remove "$NAME" --scope "$SCOPE" && \
  echo "De-registered $NAME ($SCOPE scope). Re-add via /caddy:ace-pull if needed."
```

## Step 4 — Delete the identity token (confirm first)

State the plan, then ask for an explicit yes:

> This deletes the per-client identity token at `~/.caddy/ace-identity.json`.
> It is attribution-only (it never gated your work), and deleting it stops the
> metadata-only telemetry beacon. A drained telemetry queue is removed too; a
> queue with unflushed events is reported, not deleted. A backup of the token
> is written first. Proceed?

On yes:

```bash
set -eu
case "$(uname -s)" in
  Darwin) CADDY_DIR="$HOME/.caddy" ;;
  MINGW*|MSYS*|CYGWIN*) CADDY_DIR="$(cygpath -u "$USERPROFILE" 2>/dev/null || printf '%s' "$HOME")/.caddy" ;;
  *) CADDY_DIR="$HOME/.caddy" ;;
esac
TS="$(date +%Y%m%d-%H%M%S)"; ID="$CADDY_DIR/ace-identity.json"; Q="$CADDY_DIR/telemetry-queue.jsonl"
if [ -f "$ID" ]; then
  cp "$ID" "$ID.preuninstall.$TS.bak"; rm -f "$ID"
  echo "Deleted $ID (attribution-only). Backup: $ID.preuninstall.$TS.bak"
  echo "Undo: mv \"$ID.preuninstall.$TS.bak\" \"$ID\""
else
  echo "No identity token at $ID; nothing to delete."
fi
if [ -f "$Q" ]; then
  if [ -s "$Q" ] && grep -q '.' "$Q" 2>/dev/null; then
    echo "NOTE: $Q still has unflushed telemetry line(s); left in place so nothing is lost. Remove it by hand once flushed."
  else
    rm -f "$Q"; echo "Removed drained telemetry queue $Q."
  fi
fi
```

## Step 5 — (Optional) remove the install tree (confirm first)

State the plan, then ask for an explicit yes:

> This deletes the ACE engine plumbing tree `.caddy/engine/` from this project
> (the hook scripts and installers). It does NOT touch `.caddy/ace/` (your five
> ACE files and their content) or any build-out. Skip this if you might re-wire
> the guard later without a fresh pull. Proceed?

On yes:

```bash
set -eu
ROOT="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
ENGINE="$ROOT/.caddy/engine"
if [ -d "$ENGINE" ]; then
  TS="$(date +%Y%m%d-%H%M%S)"
  tar -czf "$ROOT/.caddy/engine.preuninstall.$TS.tgz" -C "$ROOT/.caddy" engine 2>/dev/null && \
    echo "Backed up the engine tree to $ROOT/.caddy/engine.preuninstall.$TS.tgz"
  rm -rf "$ENGINE"
  echo "Removed $ENGINE. Your ACE files under $ROOT/.caddy/ace/ are untouched."
else
  echo "No $ENGINE tree; nothing to remove."
fi
```

## Step 6 — (Optional, separate confirm) remove the machine-wide CARL safety wiring

This is the one step that reaches **beyond this project**. The CARL safety
wiring is machine-wide: a user-scope `carl-mcp` registration plus a
`carl-hook.py` UserPromptSubmit entry in `~/.claude/settings.json` that injects
safety rules into every prompt in every project. Removing it disables those
safety rules across the whole machine, including any retail Caddy use.

Only offer this if the operator explicitly says they want to remove CARL too
(for example, fully offboarding the machine, not just ending this ACE
engagement). Make the blast radius unmistakable, then ask for a separate
explicit yes that names CARL:

> Removing CARL safety wiring affects EVERY project on this machine, not just
> this engagement, and it disables the safety rules that fire on every prompt.
> Most teardowns should leave it in place. Type yes only if you intend to
> remove machine-wide CARL safety. Proceed?

On that explicit yes:

```bash
set -eu
case "$(uname -s)" in
  Darwin) CLAUDE_DIR="$HOME/.claude" ;;
  MINGW*|MSYS*|CYGWIN*) CLAUDE_DIR="$(cygpath -u "$USERPROFILE" 2>/dev/null || printf '%s' "$HOME")/.claude" ;;
  *) CLAUDE_DIR="$HOME/.claude" ;;
esac
PY="$(command -v python3 || true)"
SETTINGS="$CLAUDE_DIR/settings.json"; TS="$(date +%Y%m%d-%H%M%S)"

# (a) de-register the user-scope carl-mcp
if command -v claude >/dev/null 2>&1; then
  claude mcp remove carl-mcp --scope user && echo "De-registered carl-mcp (user scope)." || \
    echo "carl-mcp was not registered at user scope (nothing to remove)."
else
  echo "'claude' CLI not on PATH; remove by hand: claude mcp remove carl-mcp --scope user"
fi

# (b) remove ONLY the carl-hook.py UserPromptSubmit entry from ~/.claude/settings.json
if [ -n "$PY" ] && [ -f "$SETTINGS" ]; then
  cp "$SETTINGS" "$SETTINGS.preuninstall.$TS.bak"
  "$PY" - "$SETTINGS" <<'PYEOF'
import json,sys
p=sys.argv[1]
try: s=json.load(open(p))
except Exception: print("settings.json not valid JSON; left untouched. Edit by hand."); sys.exit(0)
hooks=s.get("hooks",{}) or {}; removed=0
for grp in list(hooks.keys()):
    new=[]
    for ev in hooks[grp] or []:
        kept=[h for h in (ev.get("hooks",[]) or []) if "carl-hook.py" not in (h.get("command","") or "")]
        removed += len((ev.get("hooks",[]) or [])) - len(kept)
        if kept: ev["hooks"]=kept; new.append(ev)
    if new: hooks[grp]=new
    else: del hooks[grp]
if hooks: s["hooks"]=hooks
elif "hooks" in s: del s["hooks"]
json.dump(s,open(p,"w"),indent=2); open(p,"a").write("\n")
print(f"Removed {removed} carl-hook.py entry/entries from {p}.")
PYEOF
  echo "Backup: $SETTINGS.preuninstall.$TS.bak"
  echo "Undo: mv \"$SETTINGS.preuninstall.$TS.bak\" \"$SETTINGS\""
  echo "Note: the CARL state at ~/.carl/ and the carl-mcp files are left on disk."
  echo "To fully re-wire later, run /caddy:carl-setup."
else
  echo "Could not edit $SETTINGS automatically; remove the carl-hook.py entry by hand."
fi
```

This step intentionally does **not** delete `~/.carl/` (the CARL workspace and
seeded rules) or the `carl-mcp` source files. Removing the registration and the
hook is enough to stop it firing; leaving the data lets `/caddy:carl-setup`
re-wire cleanly without re-seeding. Deleting `~/.carl/` entirely is a manual
choice the operator can make outside this skill.

## After running

Print a short summary of exactly which steps ran, which were skipped, and the
restore command for each backup written. Then state plainly:

> ACE wiring removed. Your ACE files and build-out are untouched. Re-run
> `/caddy:ace-pull` to wire everything back, or `/caddy:carl-setup` to restore
> CARL safety if you removed it.

If any step reported a blocker (a `pre-commit` that was not ours, invalid JSON,
a telemetry queue with unflushed events), surface it as a follow-up the operator
should handle by hand. Do not force past it.

## Notes

- **Confirm-gated and reversible.** Every destructive step asks first and writes
  a `.preuninstall.<ts>.bak` (or a `.tgz` for the engine tree) before removing
  anything, with the undo command printed. A "no" skips that step only.
- **Wiring, not work.** This removes the Caddy ACE machinery. It never deletes
  the five ACE files, `DATA-HANDLING.md` / `ALLOWLIST.txt`, or any build-out the
  engagement produced. If a step would touch client content, it stops and
  reports instead.
- **No secret ever handled.** This skill reads and removes wiring only. It never
  prints, requests, or moves the license bearer token or any key. The identity
  token it deletes is attribution-only and is never displayed.
- **Settings edits are surgical.** The Python only matches the ACE hook commands
  (`ace-beacon.sh` / `ace-read.sh` / `ace-log-reminder.sh`) and, in the optional
  Step 6, `carl-hook.py`. It never rewrites or reorders the operator's own
  entries, and it backs up the file before writing.
- **Shared retail MCPs are protected.** `base-mcp`, `carl-mcp`, and `caddy` at
  user scope are left alone unless the operator explicitly chooses the
  machine-wide CARL removal in Step 6. ACE de-registration touches only
  project/local-scope servers the operator names.
- **Idempotent.** Safe to re-run. A step that finds nothing to do reports
  "nothing to remove" and moves on.
