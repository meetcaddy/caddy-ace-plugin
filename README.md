# Caddy ACE plugin (private mirror)

The private distribution mirror for the **caddy-ace** Claude Code plugin: the ACE Foundation that layers on top of retail Caddy. This repo is invite only. It is shared with active ACE engagement clients, and it is not the public retail plugin.

## For an ACE engagement client (you were invited to this repo)

Install retail Caddy first (your Caddy onboarding walks you through it), then add this marketplace and install the ACE Foundation inside Claude Code:

```sh
/plugin marketplace add meetcaddy/caddy-ace-plugin
/plugin install caddy-ace@meet-caddy-ace
```

Then run `/caddy:ace-pull` and redeem the one time setup code from your Caddy channel. It lays down your Foundation (the five ACE files, the build out home, the hooks, the read protocol). Run `/caddy:ace-gate` to prove the install end to end before any build out begins.

## What is in here

- `plugin/` : the caddy-ace plugin itself (skills, the scrubbed Foundation template, the engine hooks). This is a generated mirror of the canonical source that lives in the Caddy backend. Do not edit it here.
- `.claude-plugin/marketplace.json` : the marketplace manifest Claude Code reads when you add this repo.

## How it is built (operators only)

Generated from the canonical `apps/caddy-app/ace-plugin/` (same generated mirror discipline as the retail `caddy-plugin` mirror). To refresh after a plugin change lands on caddy-app `main`, run `scripts/refresh-from-canonical.sh` from the Bern Dev workspace, then commit and push. Never hand edit `plugin/`.
