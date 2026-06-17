# Caddy ACE plugin (private mirror)

The private distribution mirror for the **caddy-ace** Claude Code plugin: the ACE Foundation that layers on top of retail Caddy. This repo is invite only. It is shared with active ACE engagement clients, and it is not the public retail plugin.

## For an ACE engagement client (you were invited to this repo)

Your setup lives in [`SETUP.md`](SETUP.md). It is written for your Claude to run end to end: point your Claude at that file and it installs retail Caddy (the base layer that ships BASE and CARL), installs this ACE plugin, wires everything up, pulls your Foundation, and proves it with the gate. Every step is safe to re run, and your Claude pauses for you at anything that needs your approval.

During the pull you redeem a one time setup code from your Caddy channel. When the gate reads GATE OPEN, your Foundation is live and ready for build out.

## What is in here

- `plugin/` : the caddy-ace plugin itself (skills, the scrubbed Foundation template, the engine hooks). This is a generated mirror of the canonical source that lives in the Caddy backend. Do not edit it here.
- `.claude-plugin/marketplace.json` : the marketplace manifest Claude Code reads when you add this repo.

## How it is built (operators only)

Generated from the canonical `apps/caddy-app/ace-plugin/` (same generated mirror discipline as the retail `caddy-plugin` mirror). To refresh after a plugin change lands on caddy-app `main`, run `scripts/refresh-from-canonical.sh` from the Bern Dev workspace, then commit and push. Never hand edit `plugin/`.
