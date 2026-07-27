#!/usr/bin/env bash
# refresh-from-canonical.sh — re-sync plugin/ from the CANONICAL caddy-ace plugin on caddy-app `main`.
#
# The caddy-ace plugin is authored canonically at meetcaddy/code-base/caddy-app/ace-plugin/ (in the meetcaddy/caddy-app
# private backend repo). This mirror is a GENERATED, customer-safe copy — same discipline as the retail
# caddy-plugin mirror. Run this after a plugin change lands on caddy-app `main`, then commit + push.
#
# Usage (from the Bern Dev workspace root, or set CADDY_APP_REPO):
#   bash scripts/refresh-from-canonical.sh
#
# It extracts origin/main:ace-plugin so the mirror always matches the merged canonical, never a local WIP.

set -euo pipefail

MIRROR_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
CADDY_APP_REPO="${CADDY_APP_REPO:-$MIRROR_ROOT/../caddy-app}"

[ -d "$CADDY_APP_REPO/.git" ] || {
  echo "caddy-app repo not found at $CADDY_APP_REPO — set CADDY_APP_REPO to the meetcaddy/caddy-app checkout." >&2
  exit 1
}

echo "[refresh] fetching caddy-app origin/main..."
git -C "$CADDY_APP_REPO" fetch origin -q

echo "[refresh] replacing plugin/ with origin/main:ace-plugin (canonical)..."
rm -rf "$MIRROR_ROOT/plugin"
mkdir -p "$MIRROR_ROOT/plugin"
git -C "$CADDY_APP_REPO" archive origin/main:ace-plugin | tar -x -C "$MIRROR_ROOT/plugin/"

# The client onboarding brief SETUP.md is authored canonically at ace-plugin/SETUP.md but lives at the
# MIRROR ROOT here (it is what README links and what a client points their Claude at). Pull it to the
# root and drop the in-plugin copy. Guarded so this is a no-op until the canonical file lands on
# caddy-app origin/main (forward-compatible with either merge order).
if git -C "$CADDY_APP_REPO" cat-file -e origin/main:ace-plugin/SETUP.md 2>/dev/null; then
  echo "[refresh] syncing SETUP.md from canonical to mirror root..."
  git -C "$CADDY_APP_REPO" show origin/main:ace-plugin/SETUP.md > "$MIRROR_ROOT/SETUP.md"
  rm -f "$MIRROR_ROOT/plugin/SETUP.md"
else
  echo "[refresh] NOTE: canonical ace-plugin/SETUP.md not on caddy-app origin/main yet; left mirror SETUP.md unchanged."
fi

echo "[refresh] done. Review the diff, then commit + push:"
echo "    git -C \"$MIRROR_ROOT\" add -A && git -C \"$MIRROR_ROOT\" commit -m 'chore: refresh caddy-ace plugin from canonical' && git -C \"$MIRROR_ROOT\" push"
echo "[refresh] NOTE: if marketplace.json pins a sha/tag (vs ref: main), bump it to the new plugin commit."
