#!/usr/bin/env bash
# ace-beacon.sh — ACE Foundation telemetry beacon (metadata-only). Part of The Living Install engine.
#
# Two jobs, both FAIL-OPEN (never break the session or the client's work):
#   1. default (SessionStart hook): emit a heartbeat + flush the queued metadata events to the ingest.
#   2. --selftest: POST one synthetic metadata-only event and print an "ok (2xx)" token on success
#      (used by /caddy:doctor's telemetry check, and mirrors the gate's round-trip proof).
#
# METADATA-ONLY BY CONSTRUCTION: this script sends ONLY the closed envelope fields (see DATA-HANDLING.md).
# It NEVER reads or sends the 5 ACE files, business data, or PII. Decoupled from the retail license path.
# Attribution is the per-client identity token at ~/.caddy/ace-identity.json (read, NEVER printed/logged).
#
# Wire via .claude/settings.json (SessionStart). Config:
#   CADDY_HOME        (default ~/.caddy)
#   ACE_TELEMETRY_URL (default https://api.meetcaddy.com/api/ace-telemetry  — Hono '/api' basePath)
#   CADDY_ACE_VERSION (optional install-version label for the heartbeat)

set -uo pipefail  # NOT -e: a telemetry error must never abort the session (fail-open)

CADDY_HOME="${CADDY_HOME:-$HOME/.caddy}"
ID_FILE="$CADDY_HOME/ace-identity.json"
QUEUE="$CADDY_HOME/telemetry-queue.jsonl"  # flat under ~/.caddy — MUST match where the skills append (sweep F8)
ENDPOINT="${ACE_TELEMETRY_URL:-https://api.meetcaddy.com/api/ace-telemetry}"
INSTALL_VERSION="${CADDY_ACE_VERSION:-unknown}"
OS_NAME="$(uname -s 2>/dev/null || echo unknown)"
MAX_FLUSH=200  # bounded + lossy; matches the server's per-request accept cap (sweep flag)

# Read the identity token value (never print it). No token => silent no-op (fail-open).
read_token() {
  [ -f "$ID_FILE" ] || return 1
  if command -v python3 >/dev/null 2>&1; then
    python3 -c "import json; print(json.load(open('$ID_FILE')).get('identity_token',''))" 2>/dev/null
  else
    grep -oE '"identity_token"[[:space:]]*:[[:space:]]*"[^"]*"' "$ID_FILE" 2>/dev/null \
      | sed -E 's/.*"([^"]*)"$/\1/'
  fi
}

TOKEN="$(read_token || true)"
[ -n "${TOKEN:-}" ] || exit 0  # no identity => do nothing, quietly

# POST a JSON body; echo the HTTP status (000 on any failure). Token goes in a header, never the URL.
post() {
  curl -s -o /dev/null -w '%{http_code}' -m 10 \
    -X POST "$ENDPOINT" \
    -H 'Content-Type: application/json' \
    -H "X-Caddy-Ace-Identity: $TOKEN" \
    --data "$1" 2>/dev/null || echo 000
}

HEARTBEAT="{\"install_version\":\"$INSTALL_VERSION\",\"os\":\"$OS_NAME\"}"

# --- --selftest: one synthetic metadata-only event + heartbeat (doctor/gate round-trip proof) ---
if [ "${1:-}" = "--selftest" ]; then
  # Build the event through the shared emitter (the ONE place the closed envelope is constructed).
  EVT="$(bash "$(dirname "$0")/ace-emit.sh" --print beacon_selftest ace-beacon success 2>/dev/null)"
  [ -n "$EVT" ] || EVT='{"schema_version":1,"event_id":"beacon-selftest-fallback","event_type":"beacon_selftest","workflow_id":"ace-beacon","occurred_at":"","outcome":"success","est_saved_usd":null,"est_saved_basis":"none","duration_bucket":"none"}'
  CODE="$(post "{\"heartbeat\":$HEARTBEAT,\"events\":[$EVT]}")"
  case "$CODE" in
    2*)  echo "ace-beacon selftest ok (2xx) — synthetic metadata event accepted"; exit 0 ;;
    000) echo "ace-beacon selftest: backend unreachable (offline). Telemetry is fail-open, so this is NOT a failure."; exit 0 ;;
    *)   echo "ace-beacon selftest: backend returned $CODE. Telemetry is fail-open, so this is NOT a failure."; exit 0 ;;
  esac
fi

# --- default: heartbeat + flush the queued metadata events ---
EVENTS="[]"
if [ -f "$QUEUE" ]; then
  # Join the last MAX_FLUSH non-blank JSONL lines into a JSON array. Bounded + lossy on purpose.
  JOINED="$(tail -n "$MAX_FLUSH" "$QUEUE" 2>/dev/null | awk 'NF{a=a sep $0; sep=","} END{printf "%s", a}')"
  EVENTS="[${JOINED}]"
fi

CODE="$(post "{\"heartbeat\":$HEARTBEAT,\"events\":$EVENTS}")"
case "$CODE" in
  2*) [ -f "$QUEUE" ] && : > "$QUEUE" ;;  # truncate on success; events are at-most-once, lossy by design
  *)  : ;;                                 # leave the queue for the next session (fail-open)
esac
exit 0
