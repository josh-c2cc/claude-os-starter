---
name: handoff
description: Write a structured cross-machine session handoff doc to your vault's handoffs/ dir. Use this skill whenever the user says "/handoff", "write a handoff", "end this session and hand off to the other machine", or otherwise signals they're wrapping a Claude Code session and want the next session (likely on the other machine) briefed. The skill drafts the doc from session context, gets approval, optionally pushes touched git repos, and writes the doc to the vault.
---

# /handoff: session-end handoff writer

> **Config:** assumes your vault is at `$CLAUDE_VAULT` (falls back to `~/claude-vault`) and your git repos live under `~/code`. See `vault/README.md`.

End-of-session ritual. Captures what got done, what is next, and which repos were touched, into a handoff `.md` file at `$CLAUDE_VAULT/handoffs/` that the next `/resume` will pick up.

## When invoked

Follow steps 1 through 8 in order. Do not skip steps. Surface failures, do not silently continue. The draft is shown to the user only AFTER per-repo push prompts resolve, so the body reflects final repo state.

## Step 1: Gather session context (silent)

Do this work silently. Do not narrate it; just collect the facts you will need to draft the doc.

Use your in-conversation memory of this session (Claude's own context, not file logs on disk) to identify:

- Files edited via the Write or Edit tools.
- Shell commands run (especially anything that mutated repo state).
- Memory files written under `$CLAUDE_VAULT/memory/` this session.
- TodoWrite items closed during the session.

For each file path you touched, walk up to the nearest `.git/` to find the enclosing repo root:

```bash
git -C <path> rev-parse --show-toplevel
```

Collect the unique repo roots into a working `touched_repos` list. If a touched path is not inside any git repo, ignore it for the repo list (it can still be mentioned in body prose if relevant).

For each repo in the list, capture:

- **Branch:**

  ```bash
  git -C <repo> rev-parse --abbrev-ref HEAD
  ```

  If the output is literally `HEAD`, flag the repo as **detached** and skip the push prompt for it in Step 4.

- **Upstream:**

  ```bash
  git -C <repo> rev-parse --abbrev-ref "@{u}" 2>/dev/null
  ```

  If the output is empty, flag the repo as **no-upstream** and skip the push prompt in Step 4.

- **Ahead** (only if upstream exists):

  ```bash
  git -C <repo> rev-list --count "@{u}..HEAD"
  ```

- **Behind** (only if upstream exists):

  ```bash
  git -C <repo> rev-list --count "HEAD..@{u}"
  ```

- **Dirty** (working-tree changes):

  ```bash
  git -C <repo> status --porcelain
  ```

  Empty output means clean. Any output means dirty; keep the text so you can summarize it in the draft body.

Hold all of this in working state. You will use it in Steps 4 (push prompt) and 5 (draft body).

## Step 2: Propose topic slug

Propose a 1 to 4 word kebab-case topic slug that captures the session's intent. Prefer concrete nouns over verbs; prefer the system or feature name over the action.

Show it to the user and wait for confirmation:

```
Topic slug: `<slug>`. Looks good or edit?
```

Accept either a confirmation (any affirmative reply) or a replacement slug. Re-validate that the replacement is kebab-case before continuing. Do not move on to Step 3 until the slug is confirmed.

## Step 3: Optional dirty-repo scan

Offer the broader scan as a fallback for indirect changes (lockfile updates, formatter output, sibling-repo edits) that Step 1's session-memory scan may have missed:

```
Scan ~/code for additionally dirty repos not detected in session context? [y/N]
```

Default N. If the user declines, continue to Step 4 with the existing `touched_repos` list unchanged.

If the user accepts, iterate the immediate subdirectories of `~/code` that contain a `.git/` directory. For each one not already in `touched_repos`, run:

```bash
git -C <repo> status --porcelain
```

For each dirty repo found, ask:

```
include `<path>` in touched_repos? [y/N]
```

On y, add it to `touched_repos` and capture its branch / upstream / ahead / behind / dirty state per Step 1. On N, skip.

## Step 4: Per-repo push prompt

Run this BEFORE drafting in Step 5, so the body reflects final repo state.

For each repo in `touched_repos` where **ahead > 0 AND not detached AND has upstream**, print:

```
<repo path> (branch: <X>, ahead by N, dirty: <Y/N>) -> push? [Y/n]
```

Default Y. Process the reply:

- **Y:** run `git -C <repo> push`. Capture stdout and stderr.
  - On success: record outcome as "pushed N commits to `<upstream>`".
  - On failure: surface stderr to the user, and record outcome as "push failed (see error above); N commits unpushed at handoff".
- **n:** skip. Record outcome as "N commits unpushed at handoff (user declined push)".

For each repo where **dirty** is true: capture the porcelain output for the draft body. **Do not offer to commit.** `/handoff` never auto-commits; uncommitted work is documented verbatim so the next session can pick it up.

For each repo flagged **detached** or **no-upstream**: record the flag for the body (for example "detached HEAD on `<sha>`" or "branch `<X>` has no upstream"). No push offered.

You will fold these outcomes into the draft body in Step 5.

## Step 5: Draft the doc

Build the YAML frontmatter using the confirmed slug from Step 2, the current local time as ISO 8601 with offset, the lowercased hostname, and the `touched_repos` list with path + branch only (no ahead/behind/dirty in frontmatter; those go in prose body if useful):

```yaml
---
topic: <slug>
written_at: <ISO 8601 with offset, e.g. 2026-05-13T14:30-04:00>
written_by: <hostname>
touched_repos:
  - path: <absolute repo root>
    branch: <branch name at handoff time>
claimed_at: null
claimed_by: null
consumed_at: null
consumed_by: null
consumed_summary: null
---
```

Then write the body. The required sections (5 total) must be present in every handoff doc:

1. `# <Topic> Handoff (YYYY-MM-DD)` plus a short intro paragraph. **Cross-link memory files written this session by name** in the intro. Use the names you remember writing via Write to `$CLAUDE_VAULT/memory/` in this session (do not run `git status` on the vault; it may or may not be a git repo).
2. `## TL;DR`: two or three sentences. State the work, the current state, and what the next session needs to do first.
3. `## What got done in this session`: bulleted list of concrete deliverables (file paths, commits pushed, decisions locked). Reference the push outcomes captured in Step 4 here.
4. `## What's next`: numbered, concrete first task for the receiving session, plus any subsequent steps. Be specific enough that a cold session can start without re-deriving context.
5. `## When you're done`: checklist of completion criteria for the work being handed off.

Include any of these optional sections only when they have substance. Skip them entirely if there is nothing to say:

- `## Why this exists`: only if motivation is not obvious from TL;DR.
- `## Architecture` or `## What's already in place`: only for substantial system context.
- `## Pending / out of scope`: only if there are deliberate non-goals. Mention any push failures or "N commits unpushed at handoff" outcomes here.
- `## Important design decisions`: only when reasoning needs to be preserved.
- `## Slips recorded`: only when actual slips occurred this session.
- `## Quick reference` table: only when paths / IDs / hostnames are dense enough to benefit from a lookup table.

**Apply the no-em-dash rule.** Em dashes (U+2014) are banned everywhere in the doc. Use en dashes, hyphens, commas, parentheses, or sentence breaks instead.

## Step 6: Show draft, get approval

Render the complete draft (frontmatter plus all body sections) inside a fenced markdown block so the user can read it as the final artifact. Then ask:

```
Looks good, or anything to revise?
```

Loop:

- If the user requests revisions, apply them, re-render the full draft as a fenced block, and re-ask.
- If the user confirms (any affirmative reply), proceed to Step 7.

Do not write the file until the user explicitly approves.

## Step 7: Write the doc

Construct the filename using local time and the lowercased hostname:

```
<topic>-handoff-<YYYY-MM-DD>-<HHMM>-<hostname>.md
```

Full path:

```
$CLAUDE_VAULT/handoffs/<filename>
```

Use the Write tool to create the file. If `$CLAUDE_VAULT/handoffs/` does not exist, create it first (see Failure handling).

Print the final path:

```
Handoff written: $CLAUDE_VAULT/handoffs/<filename>
```

## Step 8: Sync reminder

If your vault syncs across machines via a background tool (Obsidian Sync, Syncthing, Dropbox, etc.), check that it's running so the handoff reaches the other machine.

Example check (adapt to your sync tool):

```bash
tasklist | findstr /i obsidian      # Windows example for Obsidian Sync
# or: pgrep -fl syncthing           # macOS/Linux example for Syncthing
```

If the sync process is not running, warn the user:

```
Your vault sync tool isn't running. Start it so the handoff reaches the other machine.
```

If it's running (or you don't sync cross-machine), say nothing. The skill is done.

## Failure handling

**Any git command fails.** Surface the stderr to the user verbatim, then ask:

```
git command failed. Reply `retry` to retry, `skip` to skip this repo and continue, or `abort` to stop /handoff.
```

Process the explicit token. Do not silently swallow the error.

**`$CLAUDE_VAULT/handoffs/` is missing.** Create the directory before writing, then proceed with the Write.

**Filename collision on the same machine in the same minute.** If a file already exists at the target path (rare: same slug + same minute + same hostname), append `-2`, then `-3`, and so on, to the slug portion of the filename until the path is unique. Do not overwrite an existing handoff doc.
