#!/usr/bin/env bash
# lay-template.sh — copy the bundled ACE Foundation skeleton into the user's project. Invoked by
# /caddy:ace-pull.
#
# Locating a plugin's bundled files from a skill is the documented pain point ($CLAUDE_PLUGIN_ROOT is the
# canonical mechanism, but it does not always expand inline in markdown — Claude Code issue #9354). So this
# is a real SCRIPT: it resolves the plugin root reliably from its OWN location ($0) and prefers
# $CLAUDE_PLUGIN_ROOT when the env var is present in the subprocess.
#
# Usage: lay-template.sh [PROJECT_ROOT]   (defaults to the current directory)
# Idempotent: refreshes scaffolding every run, but lays the 5 ACE files ONLY if absent, so a re-run (or a
# doctor re-pull) NEVER clobbers build-out content.

set -uo pipefail

PROJECT_ROOT="${1:-$(pwd)}"

# Plugin root: prefer the documented env var (when set + valid); fall back to this script's parent dir,
# which is reliable because a script invoked by path knows its own location.
if [ -n "${CLAUDE_PLUGIN_ROOT:-}" ] && [ -d "$CLAUDE_PLUGIN_ROOT/template/.caddy" ]; then
  PLUGIN_ROOT="$CLAUDE_PLUGIN_ROOT"
else
  PLUGIN_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
fi
TPL="$PLUGIN_ROOT/template"
[ -d "$TPL/.caddy" ] || { echo "lay-template: template not found under $PLUGIN_ROOT" >&2; exit 1; }

mkdir -p "$PROJECT_ROOT/.caddy/ace" "$PROJECT_ROOT/.caddy/ace/build" "$PROJECT_ROOT/.caddy/ace/schema" "$PROJECT_ROOT/.caddy/engine/hooks" "$PROJECT_ROOT/.claude"

# Scaffolding — always refreshed to current.
cp -R "$TPL/.caddy/engine/hooks/." "$PROJECT_ROOT/.caddy/engine/hooks/"
cp "$TPL/.caddy/ace/DATA-HANDLING.md" "$PROJECT_ROOT/.caddy/ace/DATA-HANDLING.md"

# The 5 ACE files — laid down ONLY if absent (never clobber build-out content on a re-run).
for f in CLIENT RULES PLAYBOOK SCORECARD JOURNAL; do
  [ -f "$PROJECT_ROOT/.caddy/ace/$f.md" ] || cp "$TPL/.caddy/ace/$f.md" "$PROJECT_ROOT/.caddy/ace/$f.md"
done

# ALLOWLIST.txt — header-only stub, laid ONLY if absent so the skeleton is SELF-COMPLETE even when this
# script runs standalone (e.g. a future script-only doctor re-pull). /caddy:ace-pull's skill appends the
# per-client domain after this; laying it if-absent never clobbers a client's customized allowlist, and
# it keeps the gate's check-2 (which requires ALLOWLIST.txt) from falsely failing on a script-only lay.
[ -f "$PROJECT_ROOT/.caddy/ace/ALLOWLIST.txt" ] || \
  printf '# Per-client allowed domains. One PLAIN domain per line (e.g. createassistants.ai). No wildcards.\n' \
    > "$PROJECT_ROOT/.caddy/ace/ALLOWLIST.txt"

# Build-out home — part of the Foundation CONTRACT so clients #2..N inherit the same layout. build/ holds
# the bespoke skills + workflows the engagement ships (the flagship and everything after); schema/ holds
# captured field SHAPES (not data rows). Laid as self-documenting READMEs ONLY if absent — lay-template
# never writes anything else into build/, so a re-run / doctor re-pull NEVER clobbers build-out content.
[ -f "$PROJECT_ROOT/.caddy/ace/build/README.md" ] || cat > "$PROJECT_ROOT/.caddy/ace/build/README.md" <<'BUILDREADME'
# build/ — your engagement's build-out lives here
The bespoke skills and workflows Caddy builds for THIS engagement (the flagship and everything after it).
PLAYBOOK.md names each active workflow; the implementation lives here as `build/<workflow-slug>.md` (or a
skill folder). ace-guard scans this folder for PII on every commit, and a re-pull / `/caddy:doctor` repair
NEVER overwrites anything in here — it is yours.
BUILDREADME
[ -f "$PROJECT_ROOT/.caddy/ace/schema/README.md" ] || cat > "$PROJECT_ROOT/.caddy/ace/schema/README.md" <<'SCHEMAREADME'
# schema/ — captured field SHAPES (never data rows)
Read-only field shapes captured by /caddy:schema-capture (column names + types, NOT customer records), so
a build-out skill knows the structure of your systems without copying your data. ace-guard scans this
folder for PII on every commit; a re-pull never overwrites it.
SCHEMAREADME

# Settings — copy only if absent; if the project already has one, do NOT clobber it (merge manually).
if [ -f "$TPL/.claude/settings.json" ]; then
  if [ -f "$PROJECT_ROOT/.claude/settings.json" ]; then
    echo "lay-template: NOTE existing .claude/settings.json found — NOT overwritten. Merge the ACE hooks (SessionStart: ace-read + ace-beacon; Stop: ace-log-reminder) and env ACE_DIR=.caddy/ace from the template." >&2
  else
    cp "$TPL/.claude/settings.json" "$PROJECT_ROOT/.claude/settings.json"
  fi
fi

# Read-protocol snippet — appended to CLAUDE.md (preserving any existing content), created if absent.
# Marker-guarded so a re-run / doctor re-pull NEVER duplicates the protocol block (idempotent).
if [ -f "$TPL/CLAUDE.snippet.md" ]; then
  if [ -f "$PROJECT_ROOT/CLAUDE.md" ] && grep -q "ACE install protocol" "$PROJECT_ROOT/CLAUDE.md" 2>/dev/null; then
    : # protocol already present — do not append a duplicate
  else
    [ -f "$PROJECT_ROOT/CLAUDE.md" ] && printf '\n' >> "$PROJECT_ROOT/CLAUDE.md"
    cat "$TPL/CLAUDE.snippet.md" >> "$PROJECT_ROOT/CLAUDE.md"
  fi
fi

echo "lay-template: laid down .caddy/ace (5 files, preserved if present) + .caddy/engine/hooks + DATA-HANDLING.md + settings + CLAUDE.md protocol from $PLUGIN_ROOT"
