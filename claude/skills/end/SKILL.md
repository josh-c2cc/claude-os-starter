---
name: end
description: End-of-session wrap-up — audits touched git repos for commits/push, evaluates whether a handoff doc is warranted, scans for memory updates or contradictions. Use whenever the user signals session end with "/end", "wrap up", "let's wrap", "end of session", "let's call it", "ending session", or similar phrases.
---

# /end — session wrap-up

> **Config:** assumes your vault is at `$CLAUDE_VAULT` (falls back to `~/claude-vault`). See `vault/README.md`.

Run a structured wrap-up of the current session. **Propose, don't auto-execute** — commits, pushes, handoff writes, and memory writes all need explicit user confirmation. Bias toward brevity: if a section has nothing to do, say so in one line and move on.

---

## 1. Git audit

Identify every git repo touched this session. Read from the current session's file paths; if uncertain, ask which repos are in scope.

For each repo:

- Run `git status` to find uncommitted changes
- Run `git log @{u}..HEAD` to find unpushed local commits
- Run `git fetch --quiet` then `git rev-list --left-right --count HEAD...@{u}` to surface any divergence

If there are uncommitted changes:
- Group changes by intent (feature / fix / chore / docs)
- Draft a commit message per group following the repo's existing convention (check `git log --oneline -10`)
- **Ask before** `git add` + `git commit`. Show the proposed message and the file list

If there are unpushed commits:
- **Ask before** `git push`

If a repo is clean and up-to-date, say "clean" and move on. No commit, no push, no narration.

---

## 2. Handoff evaluation

Decide whether a handoff doc is warranted.

**Warranted** when:
- Work is mid-stream AND likely to resume on a DIFFERENT machine (e.g. desktop ↔ laptop)
- The session ended at a non-obvious next step that benefits from a fresh session starting cold
- External state changed (a deploy, a hosted account, a scheduled task, etc.) and the next session needs to know without re-discovering

**Not warranted** when:
- Work is finished
- Will resume on the same machine in a transcript-recoverable way
- The next step is fully captured in an updated project memory

If warranted:
- Draft to `$CLAUDE_VAULT/handoffs/<topic>-<YYYY-MM-DD>.md` using absolute date (today's date from environment context)
- Include: current state, what's done, what's next (concrete first task), any locked decisions, file paths, relevant memory cross-refs
- Self-contained — assume the reader has no conversation context
- **Ask before** writing

---

## 3. Memory audit

Three checks:

**a) New memory needed?** Did the session generate user / feedback / project / reference facts that aren't yet captured? For each candidate:
- Propose file path under `$CLAUDE_VAULT/memory/`, frontmatter (`name`, `description`, `type`), and body
- For `feedback` and `project` types, body leads with the rule/fact, then `**Why:**` and `**How to apply:**`
- **Ask before** creating

**b) Existing memory needs updating?** Did anything we learned extend or refine an existing memory? Propose the edit, **ask before** writing.

**c) Contradiction?** Did anything we learned CONTRADICT existing memory? Flag the conflict explicitly, propose the resolution (trust current observation, update or remove the stale memory), **ask before** editing.

**Consolidation:** If multiple small findings cluster into one topic, propose a single consolidated memory rather than several small ones.

**Index:** After any memory write/edit, also update `$CLAUDE_VAULT/MEMORY.md` with the one-line entry (≤150 chars).

---

## 4. Summary

End with one tight paragraph:
- What changed (commits + handoffs + memory writes — file paths only, no narration)
- What the next session should pick up (one sentence)
- Which machine the next session should run on if it matters

---

## Decision rules

- **Never commit, push, write a handoff, or write memory without explicit user confirmation.** Propose → confirm → act.
- **Don't ask if there's nothing to ask.** Clean git + finished work + no new memory = one-line "nothing to wrap up" and stop.
- **Match scope to what was actually done.** A research-only session needs the memory audit; it doesn't need a git audit.
- **Don't pad.** Skip sections that don't apply rather than writing "nothing here."
- **Convert relative dates** in any memory or handoff content to absolute ISO dates (`2026-05-13`, not "today" or "Thursday").
- **Never paste secrets in confirmation prompts.** When proposing memory or handoff content, never include credentials, API keys, password-manager item values, IDs, or financial data.

---

## Anti-patterns to avoid

- Auto-committing because the user said "/end" — they authorized the audit, not the commit
- Writing a handoff for a finished one-shot task — clutter
- Creating a new memory file when an existing one should be updated instead
- Listing every file changed in the summary — repo + commit hash is enough
- Re-asking about already-confirmed items if the user re-runs `/end` later in the same session
