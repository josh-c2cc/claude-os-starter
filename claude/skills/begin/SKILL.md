---
name: begin
description: Start-of-session drift check for cross-device work — surfaces repos behind origin, recently modified vault memory, and recent handoff docs you may not have seen on this machine. Use whenever the user signals session start with "/begin", "drift check", "check for drift", "what's new since I was last here", "starting fresh", "starting a session", "catch me up", or similar phrases.
---

# /begin — start-of-session drift check

> **Config:** these skills assume your second-brain vault is at `$CLAUDE_VAULT` (set the env var; falls back to `~/claude-vault`) and your git repos live under `~/code` (edit the paths below if yours differ). See `vault/README.md`.

Run a tight scan to surface cross-device state before any other work. **Bias toward surfacing, not pulling** — `git pull` needs explicit confirmation. Skip sections that have nothing to report rather than padding.

---

## 1. Git drift

For each git repo under your code directory (`~/code`):

- `git fetch --quiet` to refresh remote refs
- Compute ahead/behind vs `origin/<current-branch>` with `git rev-list --left-right --count HEAD...@{u}`
- Surface any repo behind > 0 with: repo name, branch, behind count, and the subject line of the newest incoming commit
- Also flag any uncommitted working-tree changes (could be WIP left from a prior session on THIS machine — not necessarily a problem, just worth knowing)
- Skip empty / detached-HEAD repos with a one-line note

**Ask before** running `git pull`. Default suggestion: `--ff-only`.

---

## 2. Recent vault activity

Surface files the operator may not have seen yet. Don't paste contents — paths + one-line context only.

- **Memory:** `$CLAUDE_VAULT/memory/*.md` modified in the last 48 hours. List with `description` from frontmatter.
- **Handoffs:** `$CLAUDE_VAULT/handoffs/*.md` modified in the last 48 hours. List filenames.
- **Pending callouts:** If any of the above mention "still pending", "deferred", "next session", or a specific machine name (e.g. desktop / laptop), flag those entries.

If nothing modified in the last 48 hours, say "no recent vault activity" in one line.

---

## 3. Context check

Briefly ask: **"What are you picking up this session?"**

Use the answer to:
- Read the relevant project memory file(s) into context (actual `Read`, not summary — they're short)
- If there's an active handoff doc for that work, surface it and offer to read it
- Decide which drifted repos (if any) are blockers for this session vs. background

---

## 4. Summary

Tight, three lines max:
- **Repos behind:** N drifted (named) — or "all in sync"
- **Recent vault changes:** N items worth knowing — or "none"
- **Recommendation:** pull `<repo>` first / read `<handoff>` / "clear — what are we doing?"

---

## Decision rules

- **Never auto-pull.** Show ahead/behind, ask for green light. Default `--ff-only` so a divergence forces a conversation, not a merge commit.
- **Don't dump.** Reference files by path; let the user choose which to read.
- **Skip clean state.** If git is fully in sync and no recent vault activity, one line: "no drift, all clear" and ask what we're doing.
- **Don't overlap with `/end`.** This is a START hook. Don't propose commits, handoffs, or memory writes — that's `/end`'s job.
- **Never paste secrets** when surfacing vault file contents (e.g., if a memory file accidentally contains an env value, redact in the summary and flag it to clean up).

---

## Relationship to `/resume`

The git-drift and recent-vault-activity surfaces are shared with `/resume` (which runs them as a preamble before reading a named handoff doc). The two skills serve different purposes:

- **`/begin`** (this skill): ad-hoc cross-device check-in with no specific handoff target. "What's the state of the world right now?"
- **`/resume`**: handoff-driven session start. Runs the same drift surfaces, then picks up a named handoff doc.

Use `/begin` for ad-hoc context, `/resume` for picking up a named handoff.

---

## Anti-patterns to avoid

- Running `git pull` without confirmation, even if fast-forward looks clean
- Dumping full file contents from memory/handoff files into chat
- Surfacing every recently-modified vault file regardless of relevance — filter to the last 48 hours
- Spending tool budget on a thorough scan when the operator's intent (Section 3) makes most repos irrelevant
- Re-running the drift check if the user re-invokes `/begin` later in the same session (it'll produce the same result; just ask what changed)
