#!/usr/bin/env bash
# ace-log-reminder.sh — optional Stop hook for The Living Install.
#
# Nudges the operator to capture what the session learned. It NEVER writes client data and NEVER
# touches an ACE file: the guardrailed capture happens in the /caddy:ace-log skill (model + operator
# in the loop). This hook only prints a reminder.
#
# Wire it via .claude/settings.json (see settings.example.json).

set -euo pipefail

echo "[ACE] Session ending. Run /caddy:ace-log to capture corrections, escalations, gaps, and any"
echo "      client-confirmed savings into the install. Nothing is written until you approve it."
