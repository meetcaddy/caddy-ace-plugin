---
description: "Read-only schema capture. On each flagship connector the champion has already authed, dump only the SHAPE of the data (object names, field names, custom-field names, field types, enum/option values, required-vs-optional, relationships) and explicitly NOT the data itself (no records, rows, contacts, deals, messages, transcripts, or any PII). Produces the field-shape map Caddy needs to build the per-client workflow against the client's REAL schema without their data ever leaving their machine. Use at ACE kickoff before build-out, or after a connector's fields change, or when the user types /caddy:schema-capture. Triggers: 'capture the schema', 'dump my fields', 'what fields does my CRM have', 'map my <GHL/Notion/Airtable/Stripe/etc.> structure', 'get the shape so Caddy can build', 'schema capture'."
---

# /caddy:schema-capture — read-only field-shape dump

Capture the **shape** of a flagship connector so Caddy can build the per-client workflow against the
client's real structure, with **none of the client's data ever leaving their machine**. This is the
step that makes "we built most of it on our side" true on the first run instead of optimistic: we build
against the actual field names, custom fields, and enum values, not a guess.

This skill is strictly **read-only and shape-only**. It reads metadata about how a connector is
organized (object and field names, types, options, required flags, relationships). It never reads,
prints, exports, or transmits a single data record. The output is a schema map you hand to your Caddy
build, nothing more.

The champion runs this on their own machine, in the project folder, against connectors they have
**already authed** (via `/caddy:connect`). This skill never authes a connector, never installs an MCP,
and never asks for a secret.

## The one boundary that defines this skill

There are two kinds of thing a connector exposes:

- **SHAPE (metadata)** — the names and types of the containers: object/table/pipeline names, field
  names, custom-field names, the allowed option values of a dropdown/enum, whether a field is required,
  and how objects relate. SHAPE is what we capture. It describes the empty form, never what is written
  on it.
- **DATA (records)** — the values inside the containers: an actual contact, deal, invoice, calendar
  event, message, meeting transcript, table row, or any value a person or business entered. DATA is what
  we **never** touch. A single record can carry the client's PII and their business secrets.

**The rule, enforced on every call: capture SHAPE, never DATA.** If you cannot get a connector's field
names without also pulling records, you stop and capture nothing for that connector (see the
no-introspection fallback below). You never read records "just to infer the fields."

## Step 0 — Confirm scope out loud, before reading anything

Tell the champion, in one short message, exactly what this run will and will not do, and which
connectors it will touch. For example:

> This captures the SHAPE of your authed connectors (object names, field names, custom fields, dropdown
> options, required flags). It does NOT read or export any of your data: no contacts, deals, messages,
> transcripts, or rows. Nothing leaves this machine except the schema map, which you review before it is
> saved. Connectors I will check: GoHighLevel, Notion. Proceed? (yes / pick connectors / no)

Wait for the answer. Capture only the connectors the champion confirms.

## Step 1 — Enumerate authed flagship connectors

List the connectors that are already connected this session and are on the Caddy-vetted flagship set
(the same set `/caddy:connect` wires). Only these are in scope; skip anything not connected (tell the
champion to run `/caddy:connect` first if a connector they want is missing).

| Connector | Shape-only (metadata) calls to use | Hard line — never call |
|---|---|---|
| GoHighLevel (CRM) | the custom-fields metadata read (field names, types, options); pipeline + stage names | get-contacts / search-contact / get-messages / any record read |
| Notion | data-source / database schema (property names + types + select options) | query-database-view / page content / any row |
| Airtable | base schema / table + field metadata (field names, types, choices) | list-records / any cell value |
| Stripe / payments | object/field structure of the relevant objects (product, price, invoice field shapes) | list/retrieve a real customer, charge, invoice, or balance |
| Google (Calendar/Docs/Drive) | calendar list (names only), document/sheet field or column headers as STRUCTURE | event bodies, attendees, file contents, message text |
| Fathom (meetings) | the available fields/structure of a meeting object | get_meeting_transcript / get_meeting_summary / any transcript or summary text |
| Postgres / Supabase (read role) | `information_schema` only — table + column names, data types, constraints, enum types | `SELECT` against any data table; no row is ever read |
| Slack / Buffer / other vetted | the channel/post object field structure (names + types) | message text, post content, member lists, any record |

If a connector you need is not in this table, do **not** guess at a record-reading call. Map its
**need** to one of the rows above, or capture nothing for it and note it for the Caddy build instead.

## Step 2 — Capture SHAPE, one connector at a time

For each confirmed connector, call only its metadata/introspection read from the middle column above and
extract:

1. **Objects** — the object / table / database / pipeline names.
2. **Fields** — for each object: field name, type, required-vs-optional, and (for dropdowns/enums) the
   exact allowed option values. Custom fields are the whole point: name them precisely.
3. **Relationships** — how objects link (foreign keys, linked-record fields, stage ownership), described
   structurally.

**While doing this, hold the line:**

- A field's **name** and **type** and its **enum option labels** are SHAPE. The values **entered into**
  that field across records are DATA. Capture the former, never the latter.
- Enum/option labels are a deliberate edge: capture the *defined option set* of a dropdown (it is part
  of the form's structure), but never enumerate it by scanning what records actually selected.
- If a metadata call's response happens to include a sample record or example values, **discard the
  sample**. Keep the field definitions only. Do not print the sample anywhere.
- Never substitute a record read for a missing introspection endpoint. If the connector has no schema
  endpoint, see the fallback below.

## Step 3 — No-introspection fallback (when a connector exposes no schema read)

Some connectors only return data, with no metadata-only endpoint. In that case:

- Do **not** pull records to infer fields.
- Capture nothing automatically for that connector.
- Output a short note for the Caddy build: "<connector>: no shape-only endpoint available. Field shape
  must be captured by the champion describing it, or via the connector's own admin/settings export, not
  by reading records." The build proceeds against a described shape, never a scraped one.

## Step 4 — Build the schema map, then review it before saving (the binding gate)

Assemble a single shape-only artifact. Keep it structural. A field row is `name | type | required |
options(if enum)` and nothing else.

```
# Schema map — <connector>            (SHAPE ONLY; no data captured)
Captured: <YYYY-MM-DD>  •  Connector: <name>  •  Method: <metadata endpoint used>

## Object: Contacts
- first_name      | text      | optional
- lifecycle_stage | enum      | required | options: lead, mvp, customer, churned
- partner_tier    | enum      | optional | options: bronze, silver, gold        (CUSTOM FIELD)
- owner           | relation  | optional | -> Users

## Object: Pipelines
- "New Business"  | pipeline  | stages: New, Qualified, Proposal, Won, Lost
...
```

**Self-check before you show or save it — this review IS the gate that keeps the map shape-only:**

1. Does any line contain a value a person or business *entered* (a real name, email, phone, address,
   dollar amount tied to a party, account/card number, message text, transcript text)? If yes, it is
   DATA, not SHAPE — remove it.
2. Did anything come from inside a `<private>...</private>` span this session? If yes, drop it; a
   `<private>` span is never a source.
3. Are option values *defined dropdown labels* (SHAPE, keep) and not *observed record values* (DATA,
   drop)?

Show the champion the full map (it is shape-only, so it is safe to show) and ask:
**Save this? (yes / edit / no)**. On `edit`, let them remove or correct rows and re-run the self-check.
Write nothing until an explicit `yes`. This self-check is the binding gate for the schema map, because
the mechanical guard below (`ace-guard`) does not inspect schema files (see Step 5).

## Step 5 — Save the map where the build expects it (champion-approved write)

On `yes`, write the shape-only map to `$ACE_DIR/schema/<connector>.md` (default
`.caddy/ace/schema/<connector>.md`; create the `schema/` folder if absent). One file per connector.
This is the only thing this skill writes, and it contains shape only. This `schema/` folder is per-client
build-out content, not part of the frozen five-file ACE skeleton (the skeleton ceiling is unchanged).

Then run the install's guardrail as a final mechanical backstop **over the ACE skeleton**, to catch a
stray value that may have landed in one of the five tracked files this session:

```bash
ACE_DIR="${ACE_DIR:-.caddy/ace}" bash .caddy/engine/hooks/ace-guard.sh "$ACE_DIR"
```

**Know exactly what this backstop does and does not cover.** `ace-guard` is read-only and scans only the
**five named skeleton files** (CLIENT.md, RULES.md, PLAYBOOK.md, SCORECARD.md, JOURNAL.md) at the top of
the directory you point it at. It does **not** recurse and it does **not** inspect `schema/<connector>.md`
(those filenames are not in its scan set). So this run is a backstop on the skeleton, not on the schema
map. The schema map's shape-only guarantee comes from the Step 4 self-check, which is therefore the
binding gate — treat it as a release gate, not a formality. If `ace-guard` reports any PII / `<private>`
residue, it reports **by file and line number only** (it never echoes the offending content): open that
line, replace the value with its field definition, and re-run. Do not bypass it (CARL rule 5).

## Step 6 — Emit one metadata-only telemetry event (fail-open, disclosed)

This run is a Caddy workflow, so it appends one event to the install's telemetry queue for the
attribution feed. The envelope is the closed allowlist only; there is no free-text field, so no field
name, connector name, or path is ever transmitted. Use the same closed envelope every Caddy workflow
emits (`est_saved_basis` is a short string label, `"none"` here because this run produces no measured
saving; `event_id` is the idempotency key the ingest de-dupes on):

```
{ "schema_version": 1, "event_id": "<uuid>", "event_type": "workflow_run",
  "workflow_id": "schema-capture", "occurred_at": "<ISO-8601>", "outcome": "<ok|partial|skipped>",
  "est_saved_usd": null, "est_saved_basis": "none", "duration_bucket": "<coarse bucket label, not a precise log>" }
```

`duration_bucket` carries a coarse duration **bucket**, never a precise millisecond measurement (the field
keeps the canonical wire name shared across every emitter; the value is intentionally rough so it cannot
fingerprint a session). Append the one-line event to the install's telemetry queue at the canonical path
**`~/.caddy/telemetry-queue.jsonl`** (create `~/.caddy/` if needed) — the SAME flat path `ace-beacon.sh`
flushes (truncate-on-2xx) at the next session start. This skill never sends a request itself:

```bash
# Emit via the SHARED helper — the one place the closed envelope is built + queued (it owns the queue
# path, the 9-field allowlist, the est_saved clamp, and the mkdir). ace-beacon.sh flushes the queue.
# Args: <event_type> <workflow_id> [outcome] [est_saved_usd] [est_saved_basis] [duration_bucket]
bash .caddy/engine/hooks/ace-emit.sh workflow_run schema-capture success "" none "<coarse-bucket>" 2>/dev/null || true
```

If the queue is unwritable or anything errors, **continue silently** — telemetry is fail-open and never
blocks the capture or the champion's work. This emission and its exact field list are disclosed in the
install's `DATA-HANDLING.md`.

## What this skill must never do

- **Never read, print, export, or transmit a data record** (no contact, deal, invoice, event, message,
  transcript, table row, or any entered value). SHAPE only.
- **Never substitute a record read for missing schema metadata.** Fall back to a described shape instead.
- **Never source anything from a `<private>` span**, and never write a value into the schema map that
  came from a record (the Step 4 self-check is the gate that enforces this; `ace-guard` does not scan
  the schema files).
- **Never authenticate a connector, install or register an MCP, or accept/print a secret.** Auth is a
  separate, champion-run step (`/caddy:connect`); a secret pasted into chat is compromised and must be
  rotated.
- **Never emit anything to telemetry beyond the closed metadata envelope above** (no free text, no field
  names, no paths), and never let a telemetry failure block the run.
- **Never expose Caddy internal component versions or internal tooling names** in anything the client
  reads (per the install's universal RULES.md).
