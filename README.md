# Caddy ACE plugin

The distribution mirror for the **caddy-ace** Claude Code plugin: the self-contained ACE Foundation. It vendors BASE and CARL and needs no retail Caddy, no Homebrew, and no license token. It is for ACE engagement clients, gated by a one time setup code, and it is not the retail Caddy plugin.

## For an ACE engagement client

Your setup lives in [`SETUP.md`](SETUP.md). It is written for your Claude to run end to end: point your Claude at that file and it installs this ACE plugin, wires up BASE and CARL from the plugin's own bundled copies, pulls your Foundation, and proves it with the gate. Every step is safe to re run, and your Claude pauses for you at anything that needs your approval.

During the pull you redeem a one time setup code from your Caddy channel. When the gate reads GATE OPEN, your Foundation is live and ready for build out.

## What is in here

- `plugin/` : the caddy-ace plugin itself (skills, the scrubbed Foundation template, the engine hooks). This is a generated mirror of the canonical source that lives in the Caddy backend. Do not edit it here.
- `.claude-plugin/marketplace.json` : the marketplace manifest Claude Code reads when you add this repo.

## How it is built (operators only)

Generated from the canonical `meetcaddy/code-base/caddy-app/ace-plugin/` (same generated mirror discipline as the retail `caddy-plugin` mirror). To refresh after a plugin change lands on caddy-app `main`, run `scripts/refresh-from-canonical.sh` from the Bern Dev workspace, then commit and push. Never hand edit `plugin/`.
