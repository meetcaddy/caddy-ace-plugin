# CLAUDE.md read-protocol snippet

Paste the block below into the client's `CLAUDE.md` (or `AGENTS.md`) at install. It is the canonical,
portable read protocol for "The Living Install." It works with no hooks and no setup beyond the 5
files existing under `.caddy/ace/` (or wherever `ACE_DIR` points).

This supersedes the inline session-start protocol in template 07: keep the two identical when you edit
either one.

---

```
## ACE install protocol (The Living Install)

The 5 ACE files live in .caddy/ace/ (CLIENT.md, RULES.md, PLAYBOOK.md, SCORECARD.md, JOURNAL.md).

At the START of every session: if the install was already injected above (by the SessionStart hook), do
NOT re-read the files — skip straight to the one-sentence orientation below. Otherwise, read them in this
order before doing any work:
1. CLIENT.md    — who this client is and how they speak
2. RULES.md     — what you must never do, before you do anything
3. PLAYBOOK.md  — the workflows active today
4. SCORECARD.md — the value being tracked and where the numbers stand (headline)
5. JOURNAL.md   (last 20 entries) — what you have learned recently

Skip any content inside <private>...</private>: never read it into context and never repeat it.

Then state in ONE sentence: who the client is, which workflows are active today, the current
headline savings number, and any recent journal entries that affect today's work. Then ask what
they would like you to work on.

At the END of every session, run /caddy:ace-log to capture what was learned. Do not write to
JOURNAL.md or SCORECARD.md by hand and do not auto-write client data: /caddy:ace-log applies the
guardrails (no PII capture, <private> exclusion, client-confirmed savings only) and asks you to
approve each entry before it is written.
```

---

## Notes for the installer (not part of the pasted block)

- If the 5 files live somewhere other than `.caddy/ace/`, change the first line and set `ACE_DIR`
  accordingly so the skills and the optional hook agree.
- If the install also wires the optional `hooks/ace-read.sh` SessionStart hook, the file contents are
  injected automatically and the "read them in this order" step becomes belt-and-suspenders. Keep the
  snippet anyway: it is what makes the spine work in environments without hook support.
- The end-of-session line points at the `/caddy:ace-log` skill on purpose. Never instruct the agent to
  edit JOURNAL.md or SCORECARD.md directly: that path has no guardrails.
- The deterministic `<private>` strip is a property of the optional SessionStart hook (`ace-read.sh`). Without
  the hook, the "skip anything inside `<private>`" line above is the model's best effort (not mechanical). The
  mechanical backstop on both paths is `ace-guard.sh` wired as the install repo's pre-commit. Run
  `sh .caddy/engine/hooks/install-ace-guard.sh` once at deploy, for every client install.
