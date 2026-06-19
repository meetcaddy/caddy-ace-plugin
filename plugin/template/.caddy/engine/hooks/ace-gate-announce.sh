#!/usr/bin/env bash
# ace-gate-announce.sh — beacon GATE OPEN to the backend + write the local gate-status sentinel.
# Invoked by /caddy:ace-gate ONLY when the verdict is GATE OPEN. Part of The Living Install engine.
#
# Both jobs FAIL-OPEN — the gate is LOCALLY authoritative; this is advisory and must NEVER change the verdict:
#   1. write ~/.caddy/ace-gate-status.json (the machine-readable sentinel) FIRST, so a crash before the POST
#      still proves the gate ran locally (/caddy:doctor reads it; the backend is the source of truth for 'live').
#   2. POST {"verdict":"GATE_OPEN"} to /api/ace-gate so the engagement becomes observable server-side
#      (stage_status 'pulled' -> 'live'). Backgrounded so the 10s timeout never visibly stalls the skill.
#
# METADATA-ONLY: sends only the verdict + install-version + os. NEVER reads/sends the 5 ACE files, data, or PII.
# Attribution is the per-client identity token at ~/.caddy/ace-identity.json (read, NEVER printed/logged).

set -uo pipefail  # NOT -e: a beacon error must never change the gate verdict (fail-open)

CADDY_HOME="${CADDY_HOME:-$HOME/.caddy}"
ID_FILE="$CADDY_HOME/ace-identity.json"
SENTINEL="$CADDY_HOME/ace-gate-status.json"
ENDPOINT="${ACE_GATE_URL:-https://api.meetcaddy.com/api/ace-gate}"
INSTALL_VERSION="${CADDY_ACE_VERSION:-unknown}"
OS_NAME="$(uname -s 2>/dev/null || echo unknown)"
NOW="$(date -u +%Y-%m-%dT%H:%M:%SZ 2>/dev/null || echo '')"

# Read the identity token value (never print it). No token => backend can't attribute; the sentinel still writes.
read_token() {
  [ -f "$ID_FILE" ] || return 1
  if command -v python3 >/dev/null 2>&1; then
    python3 -c "import json; print(json.load(open('$ID_FILE')).get('identity_token',''))" 2>/dev/null
  else
    grep -oE '"identity_token"[[:space:]]*:[[:space:]]*"[^"]*"' "$ID_FILE" 2>/dev/null | sed -E 's/.*"([^"]*)"$/\1/'
  fi
}

# 1. Write the sentinel FIRST (proves the gate ran locally even if the POST dies). 600 like ace-identity.json.
umask 077
printf '{"verdict":"GATE OPEN","gate_opened_at":"%s","install_version":"%s","os":"%s"}\n' \
  "$NOW" "$INSTALL_VERSION" "$OS_NAME" > "$SENTINEL" 2>/dev/null || true
chmod 600 "$SENTINEL" 2>/dev/null || true

# 2. Beacon the backend (backgrounded; fail-open). Token goes in a header, never the URL.
TOKEN="$(read_token || true)"
if [ -n "${TOKEN:-}" ]; then
  ( curl -s -o /dev/null -m 10 \
      -X POST "$ENDPOINT" \
      -H 'Content-Type: application/json' \
      -H "X-Caddy-Ace-Identity: $TOKEN" \
      --data "{\"verdict\":\"GATE_OPEN\",\"install_version\":\"$INSTALL_VERSION\",\"os\":\"$OS_NAME\"}" \
      >/dev/null 2>&1 || true ) &
fi

echo "ace-gate-announce: sentinel written; gate-open beacon dispatched (fail-open)."
exit 0
