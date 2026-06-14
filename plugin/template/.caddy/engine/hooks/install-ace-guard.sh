#!/bin/sh
# install-ace-guard.sh — wire the ACE Living-Install pre-commit guard into THIS git repo.
# Run ONCE from the client install repo root at deploy:
#
#     sh .caddy/engine/hooks/install-ace-guard.sh
#
# Idempotent (safe to re-run; refreshes the hook from the template). Chains — does NOT clobber — any
# pre-existing pre-commit hook. The installed hook runs ace-guard.sh over .caddy/ace on every commit, so
# PII / <private> residue / un-confirmed savings can never be committed: the mechanical backstop on BOTH
# the SessionStart-hook and the CLAUDE.md read paths.
set -eu

ROOT=$(git rev-parse --show-toplevel 2>/dev/null) || {
  echo "[install-ace-guard] Not inside a git repo. Run this from the client install repo root."; exit 1; }
HOOKS=$(git rev-parse --git-path hooks)
SRC="$ROOT/.caddy/engine/hooks/pre-commit"
DEST="$HOOKS/pre-commit"
MARKER="ace-guard pre-commit (installed by install-ace-guard.sh)"

[ -f "$SRC" ] || {
  echo "[install-ace-guard] Template missing: $SRC"
  echo "[install-ace-guard] Copy the engine hooks into .caddy/engine/hooks/ first, then re-run."; exit 1; }

mkdir -p "$HOOKS"

# Already ours: refresh the body (in case the template changed); keep any preserved prior hook intact.
if [ -f "$DEST" ] && grep -q "$MARKER" "$DEST" 2>/dev/null; then
  cp "$SRC" "$DEST"; chmod +x "$DEST"
  echo "[install-ace-guard] ace-guard pre-commit already installed; refreshed from template."
  exit 0
fi

# A foreign pre-commit exists: preserve it so the installed hook can chain it (run it first).
if [ -f "$DEST" ]; then
  cp "$DEST" "$HOOKS/pre-commit.pre-ace"
  chmod +x "$HOOKS/pre-commit.pre-ace" 2>/dev/null || true
  echo "[install-ace-guard] Existing pre-commit preserved as pre-commit.pre-ace (it will still run first)."
fi

cp "$SRC" "$DEST"
chmod +x "$DEST"
echo "[install-ace-guard] Installed ace-guard pre-commit at $DEST."
echo "[install-ace-guard] Every commit now scans .caddy/ace for PII / <private> residue / un-confirmed savings."
echo "[install-ace-guard] Do not bypass with --no-verify (CARL rule 5)."
