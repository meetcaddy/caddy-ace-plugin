---
brief: ace-foundation-setup
title: Stand up your Caddy ACE Foundation
purpose: Install the caddy-ace plugin, pull the Foundation (which wires BASE + CARL from the plugin's own bundled source), and prove it with the gate.
context: bootstrap
prereqs:
  - Claude Code on the Max plan (individual) or Teams or Enterprise, signed in with your work email
  - You have your one time ACE setup code in your Caddy channel
emits: onboarding_completed
---

# Caddy ACE Foundation setup brief

This is written for your Claude to run, not for you to study. On your kickoff call, point your Claude at this file and it executes the steps below. Your Claude pauses at every CHAMPION step, tells you in plain words what is about to happen, and waits for you to do it and approve. It never enters a credential for you. Re running is safe: each step skips itself if it is already done.

### Step 1 : Confirm the account and plan   [CHAMPION]
do: Confirm you are signed in to Claude Code with your work email on the Max plan (individual) or Teams or Enterprise.
skip-if: Claude Code is open and responding on a qualifying plan.
verify: Claude Code responds to a prompt.
on-fail: Stop. A qualifying plan is required and your Caddy contact covered this before today.

### Step 2 : Connect your email   [CHAMPION]
do: Connect your Gmail through the Gmail connector. If the connector offers it, scope it to your Caddy label.
skip-if: The Gmail connector is already authorized.
verify: Ask your Claude to read one recent message; it returns it.
on-fail: Re run the connector authorization.
note: This grants your Claude read access to your mailbox. What it uses that for, and what it never does, is in your DATA-HANDLING file.

### Step 3 : Install the ACE plugin   [AUTO]
do: Have your Claude run this one line (in a Terminal, or its own Bash tool, since the desktop app's Code mode does not expose the /plugin command):  claude plugin marketplace add meetcaddy/caddy-ace-plugin && claude plugin install caddy-ace@meet-caddy-ace  . Then fully quit Claude (Cmd Q) and reopen once so it loads; the desktop app picks it up automatically from then on.
skip-if: The caddy-ace plugin is already installed (/caddy:ace-pull resolves).
verify: After the reopen, /caddy:ace-pull resolves.
on-fail: If the install cannot find the plugin, re run the  claude plugin marketplace add meetcaddy/caddy-ace-plugin  line first, then the install line. Accept the folder trust prompt when it appears.
note: ACE is self-contained. It does NOT install retail Caddy, needs NO Homebrew frameworks, and needs NO license token. The marketplace repo is public, so no GitHub access or invite is needed. Optional: append  --config setup_code=YOUR_CODE  to the install line to redeem your setup code right here, so Step 4 skips the paste. BASE and CARL are wired by /caddy:ace-pull in the next step from the plugin's own bundled copies.

### Step 4 : Pull your Foundation   [AUTO]
do: Run  /caddy:ace-pull  . If you passed  --config setup_code=...  at install it redeems automatically; otherwise it asks for your one time setup code and the champion pastes it from the Caddy channel. This also wires BASE + CARL (base-mcp and carl-mcp) at user scope from the ACE plugin's own bundled source, so no retail Caddy is needed. (Needs Node + npm on the Mac; if missing, the pull tells you to run: brew install node.)
skip-if: A .caddy/ace/ folder already exists with your identity.
verify: The five ACE files plus .caddy/ace/build/ and .caddy/ace/schema/ exist.
on-fail: Re run /caddy:ace-pull. If the code is expired, ask your Caddy contact to re issue one.

### Step 5 : Prove the install   [VERIFY]
do: Run  /caddy:ace-gate  .
verify: The verdict reads GATE OPEN.
on-fail: Do exactly what the gate lists under "blocked on", then run /caddy:ace-gate again. If anything is unclear, run /caddy:doctor.
emit: onboarding_completed

When the gate reads GATE OPEN, your Foundation is live. From here, when we deploy a build out into your .caddy/ace/build/, this same install reads it and wires it up on your next session, and /caddy:ace-log keeps your SCORECARD and JOURNAL growing as it works.
