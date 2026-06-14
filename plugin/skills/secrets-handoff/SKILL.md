---
description: "The stop-and-do-it-right procedure for the moment a secret (API key, OAuth grant, connection string, bearer token) has to be entered during an ACE co-build or the gate. Pauses any screen share and stops any recording first, prefers a browser OAuth grant over a pasted key, has the champion paste on their OWN machine into a non-displayed field, confirms success only from a downstream tool result (never from seeing the key), and treats any exposed key as compromised (rotate plus revoke). We never receive the secret. Triggers: 'caddy secrets-handoff', 'we need to enter an API key', 'paste a secret', 'add a token', 'connect needs credentials', 'OAuth grant', 'where do I put the key', 'a key got pasted in chat', 'I think I leaked a key', secret entry during a screen share, during /caddy:ace-gate auth preflight."
---

# /caddy:secrets-handoff — safe secret entry during a co-build or the gate

The single most common way an AI engagement leaks a credential is the most innocent one:
a secret gets typed while a screen is shared, said out loud, or pasted into the chat to
"just get it working." This skill is the procedure for that exact moment. It runs whenever
a secret has to be entered: during a live co-build, during the `/caddy:ace-gate` auth
preflight, or any time `/caddy:connect` reaches the step where it needs credentials.

**The one rule everything else serves: the secret stays on the champion's machine, and
we never receive it.** We confirm it worked by watching a downstream action succeed, not
by ever seeing the value.

This is an operator plus champion SOP. The operator (Caddy side) runs the call. The champion
(client side) is the only person who touches the secret. Read it top to bottom before the
first key of an engagement is entered, then follow it every time.

## Before any secret is touched (the hard stop)

Do all of these, in order, before a single character of a key or any auth screen is on screen:

1. **Pause the screen share.** Whoever is sharing stops sharing. Not "minimize the window,"
   not "look away." The share is OFF until the secret is entered and the field is cleared.
2. **Stop the recording.** Fathom, Otter, Zoom cloud recording, local capture: all stopped,
   not paused-with-a-blinking-dot. A recording that captures a key is the same leak as a
   pasted one. Confirm out loud that recording has stopped before continuing.
3. **State who will type it.** Only the champion enters the secret, on their own machine.
   The operator never types it, never reads it back, never asks for it to be sent over.
4. **Confirm the destination is a non-displayed field.** An env file the champion opens in
   their own editor, a password field that masks input, or a provider's own OAuth page. Never
   the chat, never a shared doc, never a terminal that is being screen-shared or recorded.

If any of the four cannot be confirmed, stop. Do not proceed with a degraded version.

## Prefer an OAuth grant over a pasted key

When the provider offers it, an OAuth browser-redirect grant is always preferred over a
pasted API key, because no secret is ever visible to anyone:

- The champion clicks through the provider's own consent screen in their browser and approves.
- The token is exchanged and stored by the tool, never displayed, never copied by hand.
- Google (Calendar, Docs, Drive) is the standard example: Caddy does not host the OAuth, the
  champion grants it on the provider's page.

Only fall back to a pasted API key or connection string when the provider has no OAuth path.
When you do, use least-privilege credentials (a read-only database role, a scoped token), so
that even the worst case is bounded.

## How the champion enters a pasted secret

When a key or connection string must be pasted (no OAuth available):

1. The champion opens the destination on their own machine: the env file path the tool
   specified (for example `~/.caddy/<server>.env`), or the provider's masked field.
2. The champion pastes the value there directly. The value never passes through the chat,
   is never typed into a shared window, and is never spoken.
3. The operator does not see the value and does not ask to. If the operator can see it, the
   screen share was not actually paused: stop and go back to the hard-stop steps.
4. The champion saves and closes the file.

The key is **never verbalized.** Not the whole key, not "the last four," not "it starts with
sk." If you need to confirm two people are looking at the same credential, confirm the
provider name and the account, never any part of the secret itself.

## Confirm success the safe way (downstream result, never the key)

We never confirm a secret by looking at it. We confirm it by running the next real action
and watching it succeed:

- After an email key is entered, draft a throwaway and confirm the tool returns a draft id.
- After a CRM token is entered, list one record and confirm a row comes back.
- During the gate, the auth preflight check flips to PASS because the connection resolved,
  not because anyone saw the token.

A clean downstream tool result is the proof. If the action fails, the fix is to re-enter the
secret on the champion's machine, not to read it aloud to debug it together.

The ACE identity token (`caddy_ace_<engagement_id>`) follows the same rule: it is pasted
masked on the champion's own machine into `~/.caddy/ace-identity.json` and is never committed
to the repo or sent to us. It is attribution-only, so a missing token is a silent no-op, never
a reason to rush the handoff.

## After the session: scan for anything that slipped

Before any transcript, recording, or notes from the session are saved or shared:

1. **Scan the transcript and any chat log for key-shaped strings.** Look for the obvious
   prefixes (`sk-`, `sk_live`, `xoxb-`, `ghp_`, `AKIA`, `Bearer `, `postgres://...:...@`),
   long high-entropy strings, and any place a credential could have been pasted or read out.
2. **Redact before anything with free text or a file path leaves the room.** Two different
   tools do two different jobs here, so reach for the right one:
   - For a free-text string or a single filesystem path (an escalation packet field, a
     pasted log line, a path that names the client's company), run it through **`doctor`'s
     `redact()` string helper** — the same redactor `/caddy:doctor` applies to every
     escalation packet before it is shown or routed. It masks key-shaped strings, emails,
     phone numbers, and path segments in place and returns the sanitized text. That is the
     mechanism for sanitizing a string or a path, and it is the only thing that produces a
     redacted output you can safely share.
   - For the five ACE install files themselves (`CLIENT.md`, `RULES.md`, `PLAYBOOK.md`,
     `SCORECARD.md`, `JOURNAL.md`), run `bash .caddy/engine/hooks/ace-guard.sh` against the
     `.caddy/ace` directory. ace-guard is a directory scanner: it reports any PII or
     `<private>` residue by file and line number only and never echoes the content, so you
     fix the flagged line yourself. It does NOT take a loose string or a path and it does NOT
     emit a redacted version, so never point it at a transcript, a packet field, or a path
     expecting sanitized output. Use it to prove the install files are clean, and use
     `doctor`'s `redact()` for everything else.
3. **If anything is found, treat the next section as if a leak happened.** It did.

## If a secret was ever exposed: rotate plus revoke

A key that touched the chat, a shared screen, a recording, or anyone's eyes other than the
champion's own private field is **compromised.** There is no "probably fine." Treat it as
burned:

1. **Rotate it.** The champion generates a new credential in the provider's console.
2. **Revoke the old one.** The champion deletes or revokes the exposed credential so it can
   never be used, even if it leaked somewhere we cannot see.
3. **Re-enter the new credential** using the safe handoff above (share off, recording off,
   champion's own field, no verbalizing).
4. **Purge the exposure.** Delete the message, scrub the transcript, delete the recording
   segment. Note in the journal that a rotation happened (the fact, never the value).

The champion does the rotation and revocation on their own machine and in their own provider
console. We do not do it for them and we never hold the new credential.

## What this skill must never do

- **Never** auto-paste a secret, auto-fill a credential field, or read a secret value back.
- **Never** auto-install or auto-register a new MCP as part of handling a secret. Wiring a new
  integration is a separate, gated step (`/caddy:connect` with its mandatory audit).
- **Never** accept a secret pasted into the chat. If one appears, stop, tell the champion it
  is now compromised, and run the rotate-plus-revoke steps.
- **Never** receive, store, or transmit the client's secret to us by any path.
- **Never** continue with the screen share on or the recording running.
- **Never** show or route a path or free-text field that has not been through `doctor`'s
  `redact()` string helper first.
