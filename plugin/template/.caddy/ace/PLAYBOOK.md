# PLAYBOOK.md — Workflow
# The workflows we automated. Step by step. Verbs only.
# Target: four lines per workflow. Under 80 lines total.
# Built during the Week-1 workflow pass; ships empty.
#
# Each workflow's IMPLEMENTATION lives in the build-out home at .caddy/ace/build/<workflow-slug>.md
# (or a skill folder). This file is the INDEX — the agent reads the matching build/ file when it runs a
# workflow. Keep entries here to four lines; put the detailed steps in build/.

## FORMAT
Trigger / Agent does / Escalate if / Human approves / Build-out

## [Workflow 1 — e.g. Inbound Lead Triage]
Trigger: [New lead lands in <system>]
Agent does: [Enrich. Score. Route to owner. Draft first-touch. Log.]
Escalate if: [Enterprise-tier lead / data conflict / no owner match]
Human approves: [Any outbound to a named target account before send]
Build-out: [build/<workflow-slug>.md — the file under .caddy/ace/build/ that implements this entry]

## [Add more workflows in the same format]
