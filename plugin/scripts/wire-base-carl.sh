#!/usr/bin/env bash
# wire-base-carl.sh — ACE-OWNED, self-contained wiring of base-mcp + carl-mcp at Claude Code USER scope,
# from source VENDORED INSIDE the ACE plugin (ace-plugin/vendor/). Replaces the retail plugin's
# /caddy:base-setup + /caddy:carl-setup and removes the Homebrew caddy-frameworks dependency: ACE ships
# its own copies of both MCP servers + CARL's companion assets and registers them with `claude mcp add`,
# which works in the Claude desktop app's Code mode (no /plugin slash command needed). Called by
# /caddy:ace-pull during the Foundation pull.
#
# Idempotent + reversible: every `claude mcp add` is remove-then-add (repairs a stale path); the copy,
# npm install, carl.json seed, and hook registration all skip when already present. NO retail plugin,
# NO CADDY_BEARER_TOKEN, NO brew. Source kept in sync by scripts/admin/build-ace-plugin.sh.
#
# Usage: bash wire-base-carl.sh   (resolves the plugin root from $CLAUDE_PLUGIN_ROOT, else its own path)

set -uo pipefail

# --- resolve the vendored source dir (this script lives at <plugin-root>/scripts/) -------------------
SELF_DIR="$(cd "$(dirname "$0")" && pwd)"
PLUGIN_ROOT="${CLAUDE_PLUGIN_ROOT:-$(cd "$SELF_DIR/.." && pwd)}"
VENDOR="$PLUGIN_ROOT/vendor"
if [ ! -d "$VENDOR/base-mcp" ] || [ ! -d "$VENDOR/carl-mcp" ]; then
  echo "FAIL  vendored MCP source not found under $VENDOR (base-mcp/ + carl-mcp/). Re-pull the ACE plugin."
  exit 1
fi

# --- OS-aware preamble (mirrors retail base-setup/carl-setup) ----------------------------------------
case "$(uname -s)" in
  Darwin)
    USER_HOME="$HOME"
    CLAUDE_DIR="$HOME/.claude"
    PYTHON_BIN="$(command -v python3 || true)"
    to_persist() { printf '%s' "$1"; }
    HOOK_CMD_FOR() { printf 'python3 %s' "$1"; }
    ;;
  MINGW*|MSYS*|CYGWIN*)
    USER_HOME="$(cygpath -u "$USERPROFILE" 2>/dev/null || printf '%s' "$HOME")"
    CLAUDE_DIR="$USER_HOME/.claude"
    SCOOP_ROOT="$(cygpath -u "${SCOOP:-$USERPROFILE\\scoop}" 2>/dev/null || printf '%s' "$HOME/scoop")"
    PYTHON_BIN="$SCOOP_ROOT/apps/python/current/python.exe"
    [ -x "$PYTHON_BIN" ] || PYTHON_BIN="$(ls "$SCOOP_ROOT"/apps/python*/current/python.exe 2>/dev/null | head -n1)"
    to_persist() { cygpath -m "$1"; }
    HOOK_CMD_FOR() { printf '"%s" "%s"' "$(cygpath -m "$PYTHON_BIN")" "$(cygpath -m "$1")"; }
    ;;
  *) echo "FAIL  unsupported OS '$(uname -s)' (macOS and Windows only)."; exit 1 ;;
esac

# Node + the claude CLI are the only prerequisites (the brew chain that used to imply them is gone).
command -v node  >/dev/null 2>&1 || { echo "FAIL  Node.js not found. base-mcp/carl-mcp are Node servers. Install Node (macOS: brew install node) and re-run /caddy:ace-pull."; exit 1; }
command -v npm   >/dev/null 2>&1 || { echo "FAIL  npm not found (ships with Node). Install Node and re-run /caddy:ace-pull."; exit 1; }
command -v claude >/dev/null 2>&1 || { echo "FAIL  the 'claude' CLI is not on PATH; cannot register MCP servers. Open a terminal where 'claude --version' works and re-run."; exit 1; }

# ===== base-mcp =====================================================================================
BASE_WS="$USER_HOME/.caddy/base/.base"
BASE_DST="$BASE_WS/base-mcp"
if [ -f "$BASE_DST/index.js" ]; then echo "SKIP  base-mcp already laid down at $BASE_DST"; else
  mkdir -p "$BASE_WS"; cp -R "$VENDOR/base-mcp" "$BASE_DST"; echo "OK    base-mcp copied to $BASE_DST"
fi
if [ -d "$BASE_DST/node_modules/@modelcontextprotocol/sdk" ]; then echo "SKIP  base-mcp deps present"; else
  ( cd "$BASE_DST" && npm install >/dev/null 2>&1 ) && echo "OK    base-mcp npm install" || { echo "FAIL  base-mcp npm install — run: cd $BASE_DST && npm install"; exit 1; }
fi
BASE_IDX_P="$(to_persist "$BASE_DST/index.js")"
claude mcp remove base-mcp --scope user >/dev/null 2>&1 || true
if claude mcp add --scope user base-mcp -- node "$BASE_IDX_P" >/dev/null 2>&1; then
  echo "OK    base-mcp registered at Claude Code user scope"
else
  echo "FAIL  claude mcp add base-mcp — run: claude mcp add --scope user base-mcp -- node \"$BASE_IDX_P\""; exit 1
fi

# ===== carl-mcp =====================================================================================
CARL_WS="$USER_HOME/.carl"
CARL_DST="$CARL_WS/carl-mcp"
if [ -f "$CARL_DST/index.js" ]; then echo "SKIP  carl-mcp already laid down at $CARL_DST"; else
  mkdir -p "$CARL_WS"; cp -R "$VENDOR/carl-mcp" "$CARL_DST"; echo "OK    carl-mcp copied to $CARL_DST"
fi
# seed carl.json + sessions/ on first init only (preserves prior CARL state)
if [ -f "$CARL_WS/carl.json" ]; then echo "SKIP  carl.json present (CARL state preserved)"; else
  cp "$VENDOR/carl-extras/carl-template/carl.json" "$CARL_WS/carl.json"; mkdir -p "$CARL_WS/sessions"; echo "OK    carl.json + sessions/ seeded"
fi
if [ -d "$CARL_DST/node_modules/@modelcontextprotocol/sdk" ]; then echo "SKIP  carl-mcp deps present"; else
  ( cd "$CARL_DST" && npm install >/dev/null 2>&1 ) && echo "OK    carl-mcp npm install" || { echo "FAIL  carl-mcp npm install — run: cd $CARL_DST && npm install"; exit 1; }
fi
CARL_IDX_P="$(to_persist "$CARL_DST/index.js")"
claude mcp remove carl-mcp --scope user >/dev/null 2>&1 || true
if claude mcp add --scope user carl-mcp -- node "$CARL_IDX_P" >/dev/null 2>&1; then
  echo "OK    carl-mcp registered at Claude Code user scope"
else
  echo "FAIL  claude mcp add carl-mcp — run: claude mcp add --scope user carl-mcp -- node \"$CARL_IDX_P\""; exit 1
fi

# seed the Caddy-managed caddy-safety domain (idempotent; preserves customer-edited rules)
SEEDER="$VENDOR/carl-extras/lib/seed-carl-domain.py"
RULES="$VENDOR/carl-extras/carl-rules/caddy-safety.json"
if [ -n "$PYTHON_BIN" ] && [ -f "$SEEDER" ] && [ -f "$RULES" ]; then
  if "$PYTHON_BIN" "$(to_persist "$SEEDER")" \
      --rules-file "$(to_persist "$RULES")" \
      --carl-json "$(to_persist "$CARL_WS/carl.json")" \
      --state-file "$(to_persist "$CARL_WS/caddy-carl-state.json")"; then
    echo "OK    caddy-safety domain seeded into ~/.carl/carl.json"
  else
    echo "WARN  caddy-safety seed exited non-zero (carl-mcp still wired)"
  fi
else
  echo "WARN  python3 or caddy-safety assets missing; skipping safety-rule seed (carl-mcp still wired)"
fi

# register the CARL UserPromptSubmit hook so seeded rules inject into every prompt (idempotent)
cp "$VENDOR/carl-extras/hooks/carl-hook.py" "$CARL_WS/carl-hook.py" 2>/dev/null || true
HOOK_DST="$CARL_WS/carl-hook.py"
SETTINGS="$CLAUDE_DIR/settings.json"
if [ -n "$PYTHON_BIN" ] && [ -f "$HOOK_DST" ]; then
  if [ -f "$SETTINGS" ] && [ ! -f "$SETTINGS.pre-caddy-carl.bak" ]; then cp "$SETTINGS" "$SETTINGS.pre-caddy-carl.bak" 2>/dev/null || true; fi
  HOOK_CMD="$(HOOK_CMD_FOR "$(to_persist "$HOOK_DST")")"
  RES="$(CADDY_SETTINGS="$(to_persist "$SETTINGS")" CADDY_HOOK_CMD="$HOOK_CMD" "$PYTHON_BIN" -c '
import json, os, pathlib, sys
p = pathlib.Path(os.environ["CADDY_SETTINGS"]); cmd = os.environ["CADDY_HOOK_CMD"]
p.parent.mkdir(parents=True, exist_ok=True)
try:
    s = json.loads(p.read_text()) if p.exists() else {}
except json.JSONDecodeError:
    print("invalid-json"); sys.exit(1)
ups = s.setdefault("hooks", {}).setdefault("UserPromptSubmit", [])
for e in ups:
    for h in e.get("hooks", []):
        if "carl-hook.py" in h.get("command", ""):
            print("kept"); sys.exit(0)
ups.append({"matcher": "*", "hooks": [{"type": "command", "command": cmd}],
            "description": "Caddy: CARL UserPromptSubmit hook (injects active rules from ~/.carl/carl.json into every prompt).",
            "id": "user-prompt-submit:caddy-carl-hook"})
t = p.with_suffix(p.suffix + ".tmp"); t.write_text(json.dumps(s, indent=2)); os.replace(t, p); print("merged")
' 2>/dev/null)"
  case "$RES" in
    merged)       echo "OK    carl-hook.py registered in $SETTINGS" ;;
    kept)         echo "SKIP  carl-hook.py already registered" ;;
    invalid-json) echo "WARN  $SETTINGS is not valid JSON; hook not registered (carl-mcp still wired)" ;;
    *)            echo "WARN  carl-hook registration result: '$RES' (seeded rules may not auto-inject)" ;;
  esac
else
  echo "WARN  carl-hook.py not laid down; seeded rules will not auto-inject"
fi

echo ""
echo "DONE  base-mcp + carl-mcp wired at user scope (self-contained: ACE-vendored source, no retail plugin, no token)."
echo "      Restart Claude (or run /mcp) to load them; both then show connected in every session, including the desktop app."
