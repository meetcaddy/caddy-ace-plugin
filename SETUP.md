---
brief: ace-foundation-setup
title: Stand up your Caddy ACE Foundation
purpose: Install retail Caddy plus the caddy-ace plugin, pull the Foundation, and prove it with the gate.
context: bootstrap
prereqs:
  - Claude Code on the Max plan (individual) or Teams or Enterprise, signed in with your work email
  - You accepted the GitHub invite to meetcaddy/caddy-ace-plugin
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

### Step 3 : Accept the plugin repo invite   [CHAMPION]
do: Accept the GitHub invitation to meetcaddy/caddy-ace-plugin (check your email, or github.com/notifications).
skip-if: You already have access to that repo.
verify: github.com/meetcaddy/caddy-ace-plugin opens for you.
on-fail: Tell your Caddy contact you did not receive the invite.

### Step 4 : Install retail Caddy and the ACE plugin   [AUTO]
do: In Claude Code run  /plugin marketplace add meetcaddy/caddy-ace-plugin  then  /plugin install caddy-ace@meet-caddy-ace
skip-if: The caddy-ace plugin is already installed.
verify: After a full quit and reopen of Claude, /caddy: commands resolve.
on-fail: Confirm Step 3 (repo access) and that retail Caddy is installed, then retry.
note: A full quit and reopen of Claude is needed here so the plugin and its hooks load. Accept the folder trust prompt when it appears.

### Step 5 : Pull your Foundation   [AUTO]
do: Run  /caddy:ace-pull  . When it asks for your one time setup code, the champion pastes it from the Caddy channel.
skip-if: A .caddy/ace/ folder already exists with your identity.
verify: The five ACE files plus .caddy/ace/build/ and .caddy/ace/schema/ exist.
on-fail: Re run /caddy:ace-pull. If the code is expired, ask your Caddy contact to re issue one.

### Step 6 : Prove the install   [VERIFY]
do: Run  /caddy:ace-gate  .
verify: The verdict reads GATE OPEN.
on-fail: Do exactly what the gate lists under "blocked on", then run /caddy:ace-gate again. If anything is unclear, run /caddy:doctor.
emit: onboarding_completed

When the gate reads GATE OPEN, your Foundation is live. From here, when we deploy a build out into your .caddy/ace/build/, this same install reads it and wires it up on your next session, and /caddy:ace-log keeps your SCORECARD and JOURNAL growing as it works.
