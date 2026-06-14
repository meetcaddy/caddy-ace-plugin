#!/usr/bin/env bash
# ace-guard.sh — deterministic guardrail scan for a Living Install (the 5 ACE files).
#
# Backstops the engine's PROMPT-level guardrails with a MECHANICAL check. Two guardrails (the skills +
# this script) make the auditability wedge + savings-share billing defensible. Read-only: never edits a
# file. Reports violations by file + line number ONLY (never echoes the offending content, so the guard
# itself can't leak PII into a terminal or log). Exits non-zero on any violation, so it works both
# on-demand (`bash ace-guard.sh [ACE_DIR]`) and as a pre-commit hook on the client's install repo.
#
# Ported from workflows/caddy-ace/.githooks/pre-commit (reuse the proven regexes + allowlist).
# Config: ACE_DIR (or $1) = the folder with the 5 files. Default `.caddy/ace`.

set -uo pipefail

DIR="${ACE_DIR:-${1:-.caddy/ace}}"
[ -d "$DIR" ] || { echo "[ace-guard] ACE_DIR not found: $DIR"; exit 2; }

fail=0
flag() { printf '  ✗ %s\n' "$1"; fail=1; }
lines() { cut -d: -f1 | sort -un | tr '\n' ',' | sed 's/,$//'; }   # line numbers only, deduped

# --- patterns + allowlist (ported from the repo pre-commit) ---
ALLOW='@meetcaddy\.com|@berninvestment\.com|@example\.|@client\.|@company\.|@yourcompany\.|@domain\.|@customer\.com|noreply|@anthropic\.|@notion\.|@tally\.|\.example'
# Per-client allowlist (deploy-stamped at provisioning): merge the CLIENT's OWN domains so their real
# address in CLIENT.md/JOURNAL never false-blocks their first commit. One PLAIN DOMAIN per line (e.g.
# createassistants.ai or @createassistants.ai); blank lines and #-comments ignored.
#
# HARDENED (sweep F3): each line is VALIDATED as a plain domain and the dots are auto-escaped here — a
# champion-supplied regex metacharacter (a bare `@`, `.*`, `|`, etc.) is REJECTED, never concatenated raw.
# A raw wildcard would have made the alternation match every address and silently disabled the EMAIL guard.
# This only ever WIDENS the allow list with a specific @domain tail; it can never disable a PII pattern.
if [ -f "$DIR/ALLOWLIST.txt" ]; then
  while IFS= read -r _al; do
    _al="$(printf '%s' "$_al" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"   # trim
    case "$_al" in ''|'#'*) continue ;; esac
    _dom="${_al#@}"                                                                    # strip a leading @
    case "$_dom" in
      *[!A-Za-z0-9.-]*) echo "[ace-guard] ALLOWLIST: skipped invalid entry (plain domains only, no wildcards): $_al" 1>&2; continue ;;
    esac
    case "$_dom" in
      *.*) : ;;
      *)   echo "[ace-guard] ALLOWLIST: skipped entry without a domain dot: $_al" 1>&2; continue ;;
    esac
    _esc="$(printf '%s' "$_dom" | sed 's/\./\\./g')"                                   # escape literal dots
    ALLOW="$ALLOW|@$_esc"                                                              # anchor to the @domain tail
  done < "$DIR/ALLOWLIST.txt"
fi
EMAIL='[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}'
PHONE='(\+?1[ .-])?\(?[0-9]{3}\)?[ .-][0-9]{3}[ .-][0-9]{4}'
SSN='\b[0-9]{3}-[0-9]{2}-[0-9]{4}\b'
CARD='\b[0-9]{4}[ -][0-9]{4}[ -][0-9]{4}[ -][0-9]{4}\b'   # 16-digit grouped (conservative; avoids markdown false-positives)
SECRET='(password|passwd|api[ _-]?key|secret[ _-]?key|bank[ _-]?account|routing[ _-]?number)[ ":=]'

ALL5="CLIENT.md RULES.md PLAYBOOK.md SCORECARD.md JOURNAL.md"
GROWTH="JOURNAL.md SCORECARD.md"   # the append targets — where a leak actually happens

# --- 1. PII number patterns + non-allowlisted email, across all 5 (these don't match rule-text) ---
for n in $ALL5; do
  f="$DIR/$n"; [ -f "$f" ] || continue
  el=$(grep -inoE "$EMAIL" "$f" 2>/dev/null | grep -ivE "$ALLOW" | lines); [ -n "$el" ] && flag "$n: non-allowlisted EMAIL at line(s) $el"
  pl=$(grep -noE "$PHONE" "$f" 2>/dev/null | lines);                      [ -n "$pl" ] && flag "$n: US PHONE at line(s) $pl"
  sl=$(grep -noE "$SSN"   "$f" 2>/dev/null | lines);                      [ -n "$sl" ] && flag "$n: SSN pattern at line(s) $sl"
  cl=$(grep -noE "$CARD"  "$f" 2>/dev/null | lines);                      [ -n "$cl" ] && flag "$n: card-number pattern at line(s) $cl"
done

# --- 1b. Build-out home (.caddy/ace/build + .caddy/ace/schema): the bespoke build-out + captured field
#         shapes. Same PII number patterns + non-allowlisted email + <private> residue, recursive. The
#         sweep flagged these as unguarded at commit; the build-out home must carry the same PII gate. ---
if [ -d "$DIR/build" ] || [ -d "$DIR/schema" ]; then
  while IFS= read -r f; do
    [ -f "$f" ] || continue
    rel="${f#"$DIR"/}"
    el=$(grep -inoE "$EMAIL" "$f" 2>/dev/null | grep -ivE "$ALLOW" | lines); [ -n "$el" ] && flag "$rel: non-allowlisted EMAIL at line(s) $el"
    pl=$(grep -noE "$PHONE" "$f" 2>/dev/null | lines);                      [ -n "$pl" ] && flag "$rel: US PHONE at line(s) $pl"
    sl=$(grep -noE "$SSN"   "$f" 2>/dev/null | lines);                      [ -n "$sl" ] && flag "$rel: SSN pattern at line(s) $sl"
    cl=$(grep -noE "$CARD"  "$f" 2>/dev/null | lines);                      [ -n "$cl" ] && flag "$rel: card-number pattern at line(s) $cl"
    rl=$(grep -niE "<private>" "$f" 2>/dev/null | grep -viE "<private>\.\.\.</private>" \
          | grep -viE "(skip|inside|wrap|span|exclud|never|redact|sensitive|content inside|guardrail|honou?r|placeholder)" | lines)
    [ -n "$rl" ] && flag "$rel: <private> span persisted at line(s) $rl"
  done < <(find "$DIR/build" "$DIR/schema" -type f 2>/dev/null)
fi

# --- 2. Secret keywords, only on the append-target files (RULES.md legitimately names these in rule-text) ---
for n in $GROWTH; do
  f="$DIR/$n"; [ -f "$f" ] || continue
  kl=$(grep -inE "$SECRET" "$f" 2>/dev/null | lines); [ -n "$kl" ] && flag "$n: secret keyword (password/api-key/bank/routing) at line(s) $kl"
done

# --- 3. <private> residue: a span must never be persisted. Exclude INSTRUCTIONAL mentions
#        (the template's own "<private>...</private>" placeholder + lines describing the convention),
#        which legitimately reference the tag without wrapping real content. ---
for n in $ALL5; do
  f="$DIR/$n"; [ -f "$f" ] || continue
  rl=$(grep -niE "<private>" "$f" 2>/dev/null \
        | grep -viE "<private>\.\.\.</private>" \
        | grep -viE "(skip|inside|wrap|span|exclud|never|redact|sensitive|content inside|guardrail|honou?r|placeholder)" \
        | lines)
  [ -n "$rl" ] && flag "$n: <private> span persisted at line(s) $rl (a real span with content — must be excluded, never written)"
done

# --- 4. SCORECARD integrity: every MEASURED OUTCOMES entry needs client-confirmed: yes (the billing control) ---
sc="$DIR/SCORECARD.md"
if [ -f "$sc" ]; then
  # Extract the MEASURED OUTCOMES section (header → next "## "), keep numbered/dated entry lines, skip comments/placeholders.
  bad=$(awk '
    /^## MEASURED OUTCOMES/ {inmo=1; next}
    /^## / && inmo {inmo=0}
    inmo {
      line=$0
      if (line ~ /^[[:space:]]*#/) next               # comment
      if (line ~ /^[[:space:]]*$/) next               # blank
      if (line ~ /\(none/ || line ~ /^\[YYYY/) next   # placeholder rows
      # Flag ANY line carrying a $-amount or a %% figure that is NOT client-confirmed — not just bracketed
      # rows. A prose "$4,200/mo" outcome is just as much a billing claim as a "[date] ..." row; the old
      # ^\[ / ^- \[ shape check let prose figures bypass the billing control (sweep HIGH finding).
      if ((line ~ /\$[0-9]/ || line ~ /[0-9]%/) && line !~ /client-confirmed:[[:space:]]*yes/) print NR
    }
  ' "$sc")
  [ -n "$bad" ] && flag "SCORECARD.md: MEASURED OUTCOMES entry without 'client-confirmed: yes' at line(s) $(echo "$bad" | tr '\n' ',' | sed 's/,$//')"
fi

# --- verdict ---
if [ "$fail" -ne 0 ]; then
  echo ""
  echo "================================================================"
  echo " ACE-GUARD BLOCKED — guardrail violation in $DIR."
  echo " Fix the flagged line(s): redact PII (refer to people by GHL ID,"
  echo " not name/email/phone), remove <private> residue, and ensure every"
  echo " counted saving has client-confirmed: yes + evidence."
  echo " Do NOT bypass (CARL rule 5). See engine/guardrail-scan-DESIGN.md."
  echo "================================================================"
  exit 1
fi
echo "[ace-guard] OK — $DIR clean (PII / <private> / SCORECARD integrity)."
exit 0
