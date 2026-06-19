---
description: "Stand up (or update) the ACE Foundation on the champion's Mac in one command. Coach through the Mac permission gauntlet, redeem the ONE-TIME setup code the client received in their Caddy channel (POST to the backend, which mints + returns this engagement's attribution-only identity token), write that identity to ~/.caddy/ace-identity.json, lay down the scrubbed .caddy/ace skeleton + engine hooks + CLAUDE.md read-protocol + DATA-HANDLING.md, stamp the per-client ALLOWLIST.txt, wire the ace-guard pre-commit, wire base-mcp + carl-mcp from the plugin's own vendored source, then hand off to /caddy:ace-gate. Idempotent: doubles as the update path and as the verb /caddy:doctor calls to re-pull one broken artifact without clobbering local build-out edits. Triggers: '/caddy:ace-pull', 'set up ACE', 'redeem my setup code', 'pull the ACE Foundation', 'install ACE', 'update ACE', 'refresh the ACE install', 're-pull a broken ACE file'."
---

# /caddy:ace-pull — the one-brief Foundation pull-in

Stand up this engagement's **ACE Foundation** on the champion's Mac, in the Claude desktop app's
Code mode, opened on the project folder. One command does the whole pull-in: it coaches through the
Mac permission prompts, **redeems the one-time setup code** the
client received in their Caddy channel, writes the returned identity token, lays down the scrubbed
Foundation skeleton, wires the commit guard, and hands you to `/caddy:ace-gate`.

**How the credential works (read this once).** The client never types a long-lived secret. During
provisioning we deliver a **one-time setup code** (`cdyax_...`) into the client's own Caddy channel.
This skill POSTs that code to the backend, which **redeems it** (single-use) and returns this
engagement's **identity token** (`caddy_ace_...`, attribution-only telemetry, not a license). The
skill writes that identity token to `~/.caddy/ace-identity.json` itself. So: the client pastes the
short-lived **code**, never the identity token, and the code self-invalidates on redemption or after
72 hours. GitHub stays fully abstracted away: no repo URL, no org, no `git`.

**Idempotent by design.** Run it again any time. The second run is the **update path**, and it is the
verb `/caddy:doctor` calls to **re-pull a single broken artifact**. It never clobbers local build-out
edits to the 5 ACE files (see "Idempotency and merge safety").

## Before you start: the honest budget (say this to the client first)

> Standing up the Foundation on a fresh Mac takes **60 to 120 minutes**, and most of that is macOS
> permission prompts plus connecting your tools (auth), not the download. That is normal. We go one
> step at a time. Nothing here is risky and nothing is irreversible. If a step looks scary (macOS
> warning you about an "unidentified" item), that is the expected Apple gatekeeper behavior on a first
> install, and the fix is two clicks. Stay on the call; I will tell you exactly what to click.

## Step 0 — Prereq: the caddy-ace plugin + Node (so /caddy:* resolves and BASE/CARL can wire)

The `/caddy:*` commands resolve from THIS plugin (caddy-ace) — if you reached this skill, it is installed.
The one machine prerequisite is **Node.js + npm**: `base-mcp` and `carl-mcp` are small Node servers this
pull lays down and registers (Step 6), so Node must be present. ACE does NOT ride on retail Caddy and needs
NO Homebrew frameworks and NO license token.

```bash
# Prereq check (read-only): Node + npm + the claude CLI (needed to register the MCP servers at user scope).
MISS=""
command -v node   >/dev/null 2>&1 || MISS="$MISS node"
command -v npm    >/dev/null 2>&1 || MISS="$MISS npm"
command -v claude >/dev/null 2>&1 || MISS="$MISS claude-cli"
if [ -z "$MISS" ]; then
  echo "PREREQ OK  Node + npm + claude CLI present."
else
  echo "PREREQ MISSING:$MISS  Install Node (macOS: brew install node) and ensure the 'claude' CLI is on PATH, then re-run."
fi
```

If **node/npm** is missing, install Node (macOS: `brew install node`), then re-run.

## Step 1 — Walk the Mac permission gauntlet, only as needed

Hit these only when a step actually triggers one; coach in plain language, never narrate macOS internals.

- **Gatekeeper "unidentified developer."** Expected first-run warning. Fix: **System Settings, Privacy
  and Security**, find the blocked-item message, click **Open Anyway**, confirm. One-time per item. Do
  NOT disable Gatekeeper globally.
- **OAuth / login URL.** Tell the client to **press `c` to copy the wrapped URL, never click it** (a
  wrapped URL click follows only the visible fragment). Copy, paste into the browser.
- **`~/.local/bin` not on PATH.** If a helper is "command not found": `echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.zshrc`
- **PATH not refreshing.** Have the client **fully quit** the Claude desktop app (Cmd-Q) and reopen, so
  the refreshed PATH is inherited. A new tab is not enough.

## Step 2 — Get the one-time setup code (from the client's Caddy channel)

The client received a message in their Caddy channel that says "run `/caddy:ace-pull` and paste this
setup code," with a `cdyax_...` code. Ask the champion to have that code ready. It is **single-use and
expires in 72 hours**; if it has expired, tell them in the channel and we will send a fresh one. The
client reads it from their own channel; they are not pasting a long-lived secret.

## Step 3 — Redeem the setup code (mints + returns the identity token)

POST the setup code to the backend. On success it returns this engagement's identity token, which we
write to `~/.caddy/ace-identity.json` (outside the project tree, never committed). The setup code is
spent by this call.

```bash
CADDY_ACE_ENDPOINT="${CADDY_ACE_ENDPOINT:-https://api.meetcaddy.com/api/ace-foundation}"

# Prefer the setup code passed at install time via `claude plugin install --config setup_code=...`
# (Claude injects it as CLAUDE_PLUGIN_OPTION_SETUP_CODE; sensitive, stored in the OS keychain, never in
# the project or git). Otherwise prompt with hidden input. Either way it is single-use and is spent by
# the redeem POST below.
CODE="${CLAUDE_PLUGIN_OPTION_SETUP_CODE:-}"
if [ -n "$CODE" ]; then
  echo "SETUP CODE  using the code supplied at install time (--config setup_code)."
else
  printf 'Paste your one-time setup code (input hidden), then press Return: '
  stty -echo 2>/dev/null; read -r CODE; stty echo 2>/dev/null; printf '\n'
fi
[ -n "$CODE" ] || { echo "ABORTED  no setup code supplied at install and none entered."; exit 1; }

HTTP="$(curl -sS -m 30 -o /tmp/ace_pull_resp.json -w '%{http_code}' -X POST "$CADDY_ACE_ENDPOINT" \
  -H 'Content-Type: application/json' \
  --data "$(printf '{"exchange_token":"%s"}' "$CODE")" 2>/dev/null || echo 000)"
unset CODE  # do not keep the code in the shell
RESP="$(cat /tmp/ace_pull_resp.json 2>/dev/null)"; rm -f /tmp/ace_pull_resp.json
case "$HTTP" in
  2*) : ;;  # success — parse below
  503|000) echo "REDEEM RETRY  temporary backend issue or offline. Your setup code is STILL VALID — wait a moment and re-run /caddy:ace-pull (do NOT request a new code)."; exit 1 ;;
  *) echo "REDEEM FAILED ($HTTP)  the setup code was invalid, expired, or already used. Ask us in your channel for a fresh code, then re-run."; exit 1 ;;
esac

# The backend returns the identity token AND this engagement's id (authoritative — no client-side parsing).
IDENTITY="$(printf '%s' "$RESP" | /usr/bin/python3 -c 'import json,sys;print(json.load(sys.stdin).get("identity_token","")) ' 2>/dev/null)"
ENGAGEMENT_ID="$(printf '%s' "$RESP" | /usr/bin/python3 -c 'import json,sys;print(json.load(sys.stdin).get("engagement_id","")) ' 2>/dev/null)"
[ -n "$IDENTITY" ] || { echo "REDEEM FAILED  unexpected empty response. Ask us for a fresh code, then re-run."; exit 1; }

# Write the attribution-only identity to the user's home (never the project, never git).
mkdir -p "$HOME/.caddy"; umask 077
/usr/bin/python3 - "$HOME/.caddy/ace-identity.json" "$IDENTITY" "$ENGAGEMENT_ID" <<'PYEOF'
import json, sys, datetime
path, token, eid = sys.argv[1], sys.argv[2], sys.argv[3]
json.dump({"identity_token": token, "engagement_id": eid, "kind": "ace-attribution-only",
           "placed_at": datetime.datetime.utcnow().isoformat() + "Z"}, open(path, "w"), indent=2)
PYEOF
unset IDENTITY
echo "IDENTITY SET  written to ~/.caddy/ace-identity.json (attribution-only; outside the project; not committed)."
```

The identity token is **never displayed, never echoed, never committed.** A missing or rejected token
is a silent no-op on telemetry, never a block to the client's work.

## Step 4 — Lay down the scrubbed skeleton + stamp the allowlist

Copy the **scrubbed** Foundation skeleton (bundled with this plugin, generated clean from the canonical
engine, never our dogfood data) into the project, then stamp the per-client allowlist.

```bash
# Lay down the scrubbed skeleton via the plugin's bundled helper. It finds the plugin via
# $CLAUDE_PLUGIN_ROOT (the documented mechanism for a skill to reach its own plugin's files; it also
# self-resolves from its own path as a fallback). The helper REFRESHES scaffolding (hooks, DATA-HANDLING,
# settings-if-absent, the CLAUDE.md protocol) but lays the 5 ACE files ONLY if absent, so a re-run or a
# doctor re-pull never clobbers build-out content.
bash "$CLAUDE_PLUGIN_ROOT/scripts/lay-template.sh" "$(pwd)"
```

Then stamp the allowlist so the commit guard never false-blocks the client's own company email. Ask the
champion which email domains their company uses, and write **one plain domain per line** — no escaping,
no wildcards. The guard validates and escapes each entry itself and skips anything that is not a plain
domain, so a stray metacharacter can never disable the PII guard, only widen the allow list:

```bash
# Ask the champion; do not guess. Plain domains only, one per line (e.g. createassistants.ai).
PROJECT_ROOT="$(pwd)"   # the project the skeleton was just laid into (lay-template used $(pwd) too).
                        # Without this, $PROJECT_ROOT was unset → the write went to /.caddy/... and the
                        # client's domain never landed, so their own email false-blocked on first commit.
printf '# Per-client allowed domains. One PLAIN domain per line (e.g. createassistants.ai). No wildcards.\n' > "$PROJECT_ROOT/.caddy/ace/ALLOWLIST.txt"
# For each domain the champion names, append it verbatim and plain (ace-guard escapes the dots + anchors
# it to the @domain tail). Example: printf 'createassistants.ai\n' >> "$PROJECT_ROOT/.caddy/ace/ALLOWLIST.txt"
echo "ALLOWLIST  stamped (plain domains; the guard validates + escapes each)."
```

> **Build note (not client-facing):** the scrubbed `template/` is bundled into the ACE plugin build,
> generated from the canonical `ace-framework/engine/` skeleton at build time with the dogfood scrub
> applied (client-zero's real proposals/JOURNAL/SCORECARD/CLIENT content is excluded). The plugin is a
> generated mirror of canonical sources, same pattern as the existing plugin mirror.

## Step 5 — Wire the ace-guard pre-commit

```bash
# Idempotent; chains (does not clobber) any existing pre-commit hook. Run from the project root.
sh .caddy/engine/hooks/install-ace-guard.sh
```

If the project is not a git repo yet, the script says so. Walk the client through `git init` (one-time,
non-destructive), then re-run.

## Step 6 — Wire BASE + CARL (self-contained)

Lay down and register `base-mcp` (BASE workspace state) and `carl-mcp` (CARL decision logging + the
`caddy-safety` rule injection) at Claude Code **user scope**, from this plugin's OWN vendored source. No
retail Caddy plugin, no Homebrew, no license token: ACE ships its own copies and registers them with the
`claude mcp add` CLI, which works in the desktop app's Code mode (the `/plugin` slash command is not
needed). Idempotent, so it is safe on a re-run or a `/caddy:doctor` re-pull.

```bash
bash "$CLAUDE_PLUGIN_ROOT/scripts/wire-base-carl.sh"
```

This copies the vendored servers to `~/.caddy/base` and `~/.carl`, runs `npm install` in each, registers
both at user scope, seeds the CARL workspace + the Caddy-managed `caddy-safety` domain, and wires the CARL
prompt hook. After it finishes, restart Claude (or run `/mcp`) so both load; they then show connected in
every session, including the desktop app. (Needs Node + npm from Step 0.)

## Step 7 — Hand off to the gate

> Foundation is in place. **Now run `/caddy:ace-gate`** to prove the install end to end (identity,
> skeleton, core skills, read-protocol, auth preflight, guard block test, telemetry). Build-out cannot
> begin until the gate returns **GATE OPEN**.

Do not start build-out and do not commit anything from this skill beyond the guard wiring.

## Idempotency and merge safety (the doctor re-pull contract)

- **Scaffolding is refreshed, content is preserved.** Engine hooks, the `CLAUDE.md` protocol,
  `DATA-HANDLING.md`, `.claude/settings.json`, and the pre-filled `RULES.md` universals are brought
  current. The **build-out content** of `CLIENT.md`, `PLAYBOOK.md`, `SCORECARD.md`, `JOURNAL.md` is
  **never** silently overwritten once edited for the engagement.
- **Single-artifact re-pull.** When doctor invokes this to fix one broken file, replace only that named
  file. If it is a content-bearing file with local edits, surface the conflict and confirm first.
- **Identity is not re-fetched on a plain re-run.** If `~/.caddy/ace-identity.json` already exists and
  parses, Step 3 is skipped (no new code needed). A fresh code is only needed for a new machine.

## Telemetry note (disclosed, metadata-only, fail-open)

Once live, the `ace-beacon` SessionStart hook emits **metadata-only** telemetry on a **closed envelope**
(`schema_version`, `event_id`, `event_type`, `workflow_id`, `occurred_at`, `outcome`, `est_saved_usd`
nullable, `est_saved_basis`, `duration_bucket`). **No free-text field.** Fail-open: if the backend is
unreachable it queues and retries, never blocks. All disclosed in `DATA-HANDLING.md`, which this skill
lays down.

## Escalation (when a step is blocked)

Produce a single copy-paste escalation packet (check id, machine facts, what was tried, next human
action). **Any free text or filesystem path must be run through the redactor (`/caddy:doctor`'s string
redactor) before it is shown or routed** — a path can carry the client's company name. Never surface a
raw path or raw free text. Route the redacted packet to hi@meetcaddy.com.

## Hard rules (every run)

- **The client pastes the one-time setup code, never a long-lived secret.** The identity token is
  written by this skill from the redemption response; it is never hand-typed, echoed, or committed.
- **Never accept the setup code or identity token in the chat.** If pasted into the conversation, treat
  it as exposed and route to us for a fresh code.
- **Never show a repo URL, an org, or a git command to the client.** GitHub stays abstracted away.
- **Never auto-install a new THIRD-PARTY MCP.** `base-mcp` and `carl-mcp` are first-party ACE Foundation
  components, vendored in this plugin and wired by Step 6 from that vendored source; that is not a
  third-party install.
- **The identity token is attribution-only**, lives only at `~/.caddy/ace-identity.json`, and is never
  committed. A missing or rejected token is a silent no-op, never a block.
- **Never overwrite build-out content** in the 5 ACE files on a re-run; refresh scaffolding only.
- **Telemetry is metadata-only, fail-open, disclosed.** No free-text field, ever.
- **Never expose Caddy internal component versions or internal tooling names** to the client.
