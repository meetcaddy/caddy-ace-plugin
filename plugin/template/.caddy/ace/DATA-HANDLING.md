# DATA-HANDLING.md — what leaves your machine, and what never does

This file is part of your Caddy ACE Foundation. It is the plain, honest record of the only
two things this install sends out, so you can audit them against the wire anytime.

## The one rule

Your business data never leaves your machine through Caddy telemetry. Not customer records,
not contents of any file, not anything inside a `<private>` span. The only thing we collect is
a small, fixed set of operational metadata so we can prove the value your install delivers.

## What we send (the closed envelope)

Each operational event carries exactly these nine fields, and nothing else. There is no free
text field anywhere in the envelope, so a field name, a customer name, or a file path cannot
ride along even by accident.

| Field | What it is |
|---|---|
| `schema_version` | The envelope version (an integer). |
| `event_id` | A random id for this event. We use it only to avoid counting the same event twice. |
| `event_type` | A short label like `workflow_fired` or `cron_ran`. |
| `workflow_id` | The Caddy slug of the workflow that ran (for example `onboarding-runbook`). Never your data. |
| `outcome` | A short status label, for example `success`, `fail`, or `escalated` (a workflow may use its own, such as `partial` or `skipped`). |
| `est_saved_usd` | An estimated dollar value for the run, or empty. Derived from your SCORECARD model, never a raw figure from your systems. Optional and often empty: for a capacity-led engagement the headline value is capacity (clients held, onboarding time), not dollars. |
| `est_saved_basis` | A short label for how that estimate was formed (for example `scorecard-rate` or `none`). |
| `duration_bucket` | A coarse label for how long the step took (a rough bucket, never a precise time, so it cannot fingerprint a session). |
| `occurred_at` | When the event happened (a timestamp). |

We also send a small heartbeat so we know your install is alive: your install version and your
operating system name (for example `Darwin`). That is all the heartbeat contains.

## How it behaves

- **Fail-open.** Telemetry never blocks your work. If anything goes wrong, the event is dropped
  and your session continues normally.
- **Queued briefly, then retried.** Events wait in a small local queue and are sent at the start
  of your next session. The queue is capped, so it can never grow without bound. If an event
  cannot be sent, it is dropped rather than kept forever.
- **Attribution only.** Your install carries a Caddy identity token so an event is tied to the
  right engagement. It is not a license and it gates nothing: if the token is missing, your work
  is unaffected, the event is simply not counted.

## One more disclosure: a machine-wide setting

Setting up Caddy runs a one time `carl-setup` step that installs a Caddy safety hook at the
machine level. That hook runs in every project on this computer, not only this folder. It is a
guardrail (it helps keep sensitive content from being committed), it sends nothing on its own,
and you can remove it anytime with `/caddy:ace-uninstall`.

## In one breath

Nine metadata fields plus a version-and-OS heartbeat leave your machine, all so we can show you
the value your install delivers (capacity first; dollars where they apply). Your actual business data
stays with you.
