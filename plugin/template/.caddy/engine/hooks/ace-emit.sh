#!/usr/bin/env bash
# ace-emit.sh — the ONE place an ACE telemetry event is built. Every emitter (schema-capture, any future
# workflow, the gate/beacon self-tests) goes through here, so the 9-field closed allowlist, the queue
# path, the mkdir, the est_saved clamp, and the event-id namespacing all live in EXACTLY one place
# (sweep top-idea #1 — turns "consistent across 6 surfaces" from prose into one enforced helper).
#
# Modes:
#   default : append the built event as one JSON line to ~/.caddy/telemetry-queue.jsonl (ace-beacon.sh
#             flushes it, truncate-on-2xx). Fail-open: any error is swallowed, never blocks the caller.
#   --print : write the built event JSON to stdout instead of the queue (for the direct-POST self-tests).
#
# Usage: ace-emit.sh [--print] <event_type> <workflow_id> [outcome] [est_saved_usd] [est_saved_basis] [duration_bucket]
#
# METADATA-ONLY BY CONSTRUCTION: only the 9 allowlisted fields are ever produced. There is NO free-text
# field, so a connector name, a field name, or a path can never ride along.

set -uo pipefail
CADDY_HOME="${CADDY_HOME:-$HOME/.caddy}"
QUEUE="$CADDY_HOME/telemetry-queue.jsonl"

PRINT=0
if [ "${1:-}" = "--print" ]; then PRINT=1; shift; fi

EVENT_TYPE="${1:-}"
WORKFLOW_ID="${2:-}"
OUTCOME="${3:-success}"
EST_USD="${4:-}"          # numeric -> kept; empty/non-numeric/out-of-range -> null
EST_BASIS="${5:-none}"
DURATION_BUCKET="${6:-none}"

[ -n "$EVENT_TYPE" ] || exit 0   # nothing to emit

# Clamp est_saved_usd to a finite, non-negative number under 1e7; anything else becomes JSON null.
EST_JSON="null"
if printf '%s' "$EST_USD" | grep -qE '^[0-9]+(\.[0-9]+)?$'; then
  if awk -v v="$EST_USD" 'BEGIN{exit !(v>=0 && v<10000000)}' 2>/dev/null; then EST_JSON="$EST_USD"; fi
fi

EVENT_ID="${EVENT_TYPE}-$(date +%s 2>/dev/null || echo 0)-${RANDOM:-0}$$"
OCCURRED_AT="$(date -u +%Y-%m-%dT%H:%M:%SZ 2>/dev/null || echo '')"

# Minimal defensive JSON-escape of the slug fields (they are workflow-controlled, not free text).
esc() { printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g'; }

LINE="{\"schema_version\":1,\"event_id\":\"$(esc "$EVENT_ID")\",\"event_type\":\"$(esc "$EVENT_TYPE")\",\"workflow_id\":\"$(esc "$WORKFLOW_ID")\",\"occurred_at\":\"$OCCURRED_AT\",\"outcome\":\"$(esc "$OUTCOME")\",\"est_saved_usd\":$EST_JSON,\"est_saved_basis\":\"$(esc "$EST_BASIS")\",\"duration_bucket\":\"$(esc "$DURATION_BUCKET")\"}"

if [ "$PRINT" -eq 1 ]; then
  printf '%s\n' "$LINE"
else
  mkdir -p "$CADDY_HOME" 2>/dev/null || true
  printf '%s\n' "$LINE" >> "$QUEUE" 2>/dev/null || true
fi
exit 0
