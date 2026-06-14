# Set up your Caddy ACE Foundation

This is the one time setup that gets your Claude wired into your Caddy Foundation. Budget about 15 to 30 minutes. You do each step once. After this, your install runs itself every session.

## Before you start

1. **Claude Code**, using the desktop app in Code mode (full quit and reopen is needed a couple of times below, so the desktop app is the smoothest).
2. **Retail Caddy installed** (your Caddy onboarding covers this) plus your Caddy bearer token.
3. **A GitHub account** with access to the `meetcaddy/caddy-ace-plugin` repo. You will get an invite from us; accept it before step 1.
4. **Your one time ACE setup code**, which we drop into your Caddy Slack channel.

## Step 1: install the Foundation plugin

In Claude Code, run:

```
/plugin marketplace add meetcaddy/caddy-ace-plugin
/plugin install caddy-ace@meet-caddy-ace
```

Then **fully quit Claude (Cmd Q) and reopen it** on your project folder, so the new plugin and its hooks load. Accept the folder trust prompt if it appears.

## Step 2: pull in your Foundation

Run:

```
/caddy:ace-pull
```

It will ask for the one time setup code from your Caddy Slack channel. Paste it. The pull lays down your Foundation: the five ACE files under `.caddy/ace/` (CLIENT, RULES, PLAYBOOK, SCORECARD, JOURNAL), your build out home (`.caddy/ace/build/` and `.caddy/ace/schema/`), the engine hooks, the read protocol, and your attribution identity. It never overwrites your own content on a re run, so it is safe to run again anytime.

## Step 3: prove the install

Run:

```
/caddy:ace-gate
```

The gate runs the full health check, walks the connections you need authed, proves the safety guard, and returns one verdict: **GATE OPEN** or **GATE BLOCKED**. If it says BLOCKED, it tells you the one step to fix each item. Fix them and run it again until it reads GATE OPEN. Do not start build out work until it does.

## Step 4: activate it (the copy and paste kickoff)

Your read protocol is already wired to run automatically at the start of every session. The first time, paste the prompt below into your Claude to kick it off and confirm everything is reading and wiring up correctly:

```
Read my ACE Foundation install before doing anything else. In this order, read
.caddy/ace/CLIENT.md, then RULES.md, then PLAYBOOK.md, then SCORECARD.md, then
the last 20 entries of JOURNAL.md. Skip anything inside <private>...</private>:
never read it in, never repeat it. Then list which build out skills and
workflows are installed under .caddy/ace/build/, and tell me in one sentence
who this engagement is for, which workflows are active today, and the headline
capacity metric from SCORECARD. Then ask me what I want to work on.

From now on, at the START of every session run this read protocol, and at the
END run /caddy:ace-log to capture what you learned. Never hand edit JOURNAL.md
or SCORECARD.md yourself: /caddy:ace-log applies the guardrails and asks me to
approve each line first.
```

That is the moment your system starts digesting the Foundation and running itself. From here, when we deploy a build out into your `.caddy/ace/build/`, your install reads it and wires it up on the next session, and `/caddy:ace-log` keeps your SCORECARD and JOURNAL growing as it works.

## If anything looks off

Run `/caddy:doctor`. It diagnoses the whole install and repairs what it safely can, or tells you the one step to fix the rest. It is the same instrument the gate uses.
