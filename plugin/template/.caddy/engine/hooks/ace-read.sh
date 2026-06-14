#!/usr/bin/env bash
# ace-read.sh — optional SessionStart hook for The Living Install.
#
# Deterministically reads the 5 ACE files and prints an orientation block on stdout, which Claude Code
# injects as session context. Reading only: this script never writes to any ACE file.
#
# It is the OPTIONAL reinforcement layer. The portable primary mechanism is the CLAUDE.md read-protocol
# snippet (see ../claude-md-snippet.md), which works in environments without hook support. Where hooks
# DO run, this makes the read non-skippable.
#
# Wire it via .claude/settings.json (see settings.example.json).
#
# Guardrails honored here:
#   - <private>...</private> spans are stripped before anything is printed (never injected, never logged).
#   - SCORECARD: only the HEADLINE + WHAT WE'RE MEASURING sections are surfaced (not the full file).
#   - JOURNAL: only the last 20 entries are surfaced.
#
# Config: ACE_DIR points at the folder holding the 5 files. Defaults are tried in order.

set -euo pipefail

# --- locate the ACE install -------------------------------------------------
find_ace_dir() {
  if [[ -n "${ACE_DIR:-}" && -f "${ACE_DIR}/CLIENT.md" ]]; then
    printf '%s' "$ACE_DIR"; return 0
  fi
  for d in ".caddy/ace" "ace" "."; do
    if [[ -f "$d/CLIENT.md" && -f "$d/JOURNAL.md" ]]; then
      printf '%s' "$d"; return 0
    fi
  done
  return 1
}

if ! DIR="$(find_ace_dir)"; then
  # Stay silent-but-helpful: a missing install should not break the session.
  echo "[ACE] No install found. Set ACE_DIR to the folder with CLIENT.md/RULES.md/PLAYBOOK.md/SCORECARD.md/JOURNAL.md (or place them under .caddy/ace/)."
  exit 0
fi

# --- helpers ----------------------------------------------------------------
# Strip <private>...</private> spans before anything is printed. DETERMINISTIC and FAIL-CLOSED:
#   - perl (preferred): multi-line, non-greedy, exact.
#   - awk (fallback): perl-free span strip. awk is already required by this script (SCORECARD parsing),
#     so the deterministic strip now holds in any environment where ace-read.sh runs at all — it no
#     longer silently depends on perl. The awk path over-redacts adjacent same-line spans and renders a
#     multi-line span as a marker per boundary line (the SAFE direction); it never under-redacts.
#   - neither present: REFUSE to pass content through. The old behavior here was a silent `cat` no-op,
#     which would inject unredacted <private> content — a privacy hole. The strip is the whole purpose
#     of this hook, so "no redactor" means "no file body."
strip_private() {
  if command -v perl >/dev/null 2>&1; then
    perl -0777 -pe 's{<private>.*?</private>}{[redacted: private]}gs'
  elif command -v awk >/dev/null 2>&1; then
    awk '
      { line = $0 }
      # Continuing a multi-line span opened on an earlier line: drop until its close.
      inpriv {
        if (sub(/^.*<\/private>/, "[redacted: private]", line)) { inpriv = 0 }
        else { next }
      }
      {
        # Collapse spans that open AND close on this line (greedy: over-redacts between same-line spans).
        gsub(/<private>.*<\/private>/, "[redacted: private]", line)
        # An opening tag with no close on this line begins a new multi-line span.
        if (sub(/<private>.*$/, "[redacted: private]", line)) { inpriv = 1 }
        print line
      }
    '
  else
    cat >/dev/null
    echo "[redacted: private — redactor unavailable; file body suppressed]"
    echo "[ace-read] WARNING: neither perl nor awk found; cannot strip <private> spans. Body suppressed to avoid leaking unredacted content. Install perl or awk." 1>&2
  fi
}

emit_file() { # $1=path  $2=label
  [[ -f "$1" ]] || { echo "  ($2 not found)"; return; }
  strip_private < "$1"
}

# --- build the orientation block -------------------------------------------
echo "===== ACE install (read this before any work) ====="
echo
echo "----- CLIENT.md (Context) -----"
emit_file "$DIR/CLIENT.md" "CLIENT.md"
echo
echo "----- RULES.md (Audit — binding for this whole session) -----"
emit_file "$DIR/RULES.md" "RULES.md"
echo
echo "----- PLAYBOOK.md (Workflow) -----"
emit_file "$DIR/PLAYBOOK.md" "PLAYBOOK.md"
echo
echo "----- SCORECARD.md (Value — headline + value model) -----"
if [[ -f "$DIR/SCORECARD.md" ]]; then
  # Surface from "WHAT WE'RE MEASURING" through the end of "HEADLINE" only.
  awk '
    /^## WHAT WE.RE MEASURING/ {p=1}
    /^## MEASURED OUTCOMES/    {p=0}
    /^## HEADLINE/             {p=1}
    /^## QUARTERLY ROLL-UP/    {p=0}
    p {print}
  ' "$DIR/SCORECARD.md" | strip_private
else
  echo "  (SCORECARD.md not found)"
fi
echo
echo "----- JOURNAL.md (Memory — last 20 entries) -----"
if [[ -f "$DIR/JOURNAL.md" ]]; then
  # Entry lines start with a [YYYY-MM-DD timestamp. Keep the most recent 20.
  grep -E '^\[[0-9]{4}-[0-9]{2}-[0-9]{2}' "$DIR/JOURNAL.md" | tail -n 20 | strip_private \
    || echo "  (no journal entries yet)"
else
  echo "  (JOURNAL.md not found)"
fi
echo
echo "===== End ACE install ====="
echo "Now state in ONE sentence: who the client is, active workflows today, the headline savings number,"
echo "and any recent journal entries affecting today's work. Then ask what to work on."
echo "At session end, run /caddy:ace-log to capture what was learned (do not hand-edit the files)."
