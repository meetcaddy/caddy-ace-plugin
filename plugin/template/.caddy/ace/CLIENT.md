# CLIENT.md — Context
# The client's full context. Caddy reads this on every run.
# Target: under 100 lines. If it grows past that, it is documentation, not context.
# Filled with the client at kickoff.

## WHO THEY ARE
Business name: [Client name]
Industry: [e.g. specialty manufacturing, RIA, B2B services]
Primary contact: [Name, role, email]
What they do: [one sentence]

## THEIR VOCABULARY
- [Their word for customers] = [e.g. members, accounts, partners]
- [Their word for their core service] = [e.g. engagements, jobs, mandates]
- [Their key system] = [e.g. Salesforce, GHL, NetSuite, ServiceTitan]

## THEIR SYSTEMS
| System | What it does | How Caddy interacts |
|---|---|---|
| [System] | [Purpose] | [Read / Write / Trigger] |

## THEIR BUSINESS RULES
- [e.g. Always quote the partner rate for existing accounts]
- [e.g. Month-end close is locked, no GL writes after the 3rd business day]

## LAST UPDATED
[YYYY-MM-DD] — [what changed]
