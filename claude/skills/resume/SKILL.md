---
name: resume
description: Run a cross-device drift check, then pick up the latest unconsumed handoff doc from your vault's handoffs/ dir and start work. Use this skill whenever the user says "/resume", "resume the handoff", "what was I working on", or otherwise signals they're starting a fresh Claude Code session and want to continue work that was bookended on the same or another machine. The skill surfaces git drift + vault activity, scans for pending handoffs, summarizes the chosen one, claims it, optionally pulls touched git repos, then kicks off the work.
---

# /resume: session-start handoff picker

> **Config:** assumes your vault is at `$CLAUDE_VAULT` (falls back to `~/claude-vault`) and your git repos live under `~/code`. See `vault/README.md`.

Start-of-session ritual. Surfaces cross-device drift (git repos behind origin, recent vault activity), finds the latest unconsumed handoff doc, summarizes it, marks it claimed in frontmatter, optionally pulls touched repos, then begins executing the doc's "What's next" section.

The git-drift and recent-vault-activity surfaces (Steps 2 and 3) are shared with `/begin`. `/begin` remains a separate skill for ad-hoc drift checks without a specific handoff target; this skill runs the same surfaces as a preamble to picking up a named handoff doc.

## When invoked

Follow steps 1 through 9 in order. Do not skip steps. Surface failures, do not silently continue. Steps 2 and 3 surface state across `~/code` and the vault BEFORE Step 4 reads the named handoff doc, so the doc is interpreted against fresh context.

## Step 1: Vault freshness check

If your vault syncs across machines (Obsidian Sync, Syncthing, Dropbox, etc.) and the sync process is not running on this machine, the local copy may be stale and a freshly-written handoff from the other machine may not be visible yet.

Check whether your sync process is running (adapt to your tool):

```bash
tasklist | findstr /i obsidian      # Windows example for Obsidian Sync
# or: pgrep -fl syncthing           # macOS/Linux example for Syncthing
```

If it's not running, warn the user and continue anyway. Do not block:

```
Vault sync tool isn't running. Vault may be stale. Start it, wait 30-60s, then re-run /resume.
```

Then glob for sync-conflict files in the handoffs directory (tool-specific pattern; Obsidian's is shown):

```
$CLAUDE_VAULT/handoffs/*.sync-conflict-*.md
```

If any matches exist, surface them so the user can reconcile manually. Do not block:

```
Found <N> sync conflict file(s) in handoffs/. Reconcile manually before proceeding:
  - <filename 1>
  - <filename 2>
```

Sync-conflict files are excluded from the picker logic in Step 4. They never block `/resume`; they are surfaced for awareness.

## Step 2: Git drift overview

Surface drift across all repos under `~/code` so the user sees the state of the world before the named handoff is loaded.

For each immediate subdirectory of `~/code` that contains a `.git/`:

- Fetch remote refs quietly:

  ```bash
  git -C <repo> fetch --quiet
  ```

- Compute ahead/behind versus the current branch's upstream:

  ```bash
  git -C <repo> rev-list --left-right --count "HEAD...@{u}"
  ```

  The output is `<ahead>\t<behind>`. Repos with `behind > 0` are drifted; surface those first.

- For each drifted repo, also capture the subject line of the newest incoming commit so the user can judge whether the drift matters:

  ```bash
  git -C <repo> log -1 --format=%s "@{u}"
  ```

- Flag any uncommitted working-tree changes:

  ```bash
  git -C <repo> status --porcelain
  ```

  Empty output is clean; any output means dirty. Could be WIP left from a prior session on this machine.

- Skip detached-HEAD and empty repos with a single-line note rather than running the rest of the checks.

Print a tight summary of drifted and dirty repos: repo name, branch, behind count, newest incoming subject, dirty flag. **Surface only at this step. Do not pull.** Per-touched-repo pull prompts happen in Step 7 for the repos named in the handoff's `touched_repos`. Drift outside `touched_repos` is informational; the user decides whether to pull those separately.

If no drift and no dirty trees are detected anywhere, print one line:

```
no git drift across ~/code
```

Keep the working state (per-repo ahead / behind / dirty / upstream / branch) in memory. Step 7 reuses it for any `touched_repos` path that lives under `~/code`, so you do not have to re-fetch.

## Step 3: Recent vault activity

Surface files the user may not have seen yet on this machine. Do not paste contents; paths plus one-line context only.

- **Memory:** glob `$CLAUDE_VAULT/memory/*.md` and filter to files with mtime within the last 48 hours. For each, list the filename and the `description` field from the YAML frontmatter.
- **Handoffs:** glob `$CLAUDE_VAULT/handoffs/*.md` (exclude `*.sync-conflict-*.md`) and filter to files with mtime within the last 48 hours. List filenames.
- **Pending callouts:** flag any entry whose contents mention "still pending", "deferred", "next session", or a specific machine identifier (e.g. `desktop`, `laptop`). These are likely cross-machine breadcrumbs worth surfacing prominently.

If nothing in either directory has mtime within the last 48 hours, print one line:

```
no recent vault activity
```

This is informational. Continue to Step 4 regardless of what was surfaced.

## Step 4: Scan and pick handoff

Glob `$CLAUDE_VAULT/handoffs/*.md`, excluding `*.sync-conflict-*.md`. Read each match's YAML frontmatter and bucket the files:

- `latest_consumed`: file with the max `consumed_at` value where `consumed_at` is not null.
- `pending`: files where `consumed_at` is null.
- `claimed_pending`: subset of `pending` where `claimed_at` is not null.
- `unclaimed_pending`: subset of `pending` where `claimed_at` is null.
- `malformed`: files whose frontmatter could not be parsed (missing delimiters, broken YAML, etc.).

If `malformed` is non-empty, surface the filenames so the user knows they exist, and exclude them from picker logic. Do not block the scan:

```
Skipping malformed handoff docs (frontmatter parse failed):
  - <filename 1>
  - <filename 2>
```

Then branch on the bucket counts. There are four cases:

**Zero pending.** No file has `consumed_at == null`. Report and stop.

- If `latest_consumed` exists:

  ```
  No pending handoffs. Last consumed: `<filename>` by `<consumed_by>` at `<consumed_at>`.
  ```

- If there are no handoff docs at all in the directory:

  ```
  No handoff docs found in $CLAUDE_VAULT/handoffs/.
  ```

Stop here. Do not proceed to Step 5.

**One unclaimed pending.** Exactly one file in `pending` with `claimed_at == null`. Load it as the chosen doc and continue to Step 5.

**One claimed pending, no unclaimed.** The only pending file is already claimed (likely by a sibling `/resume` that did not finish, or by the other machine). Warn and prompt:

```
Only pending handoff is already claimed by `<claimed_by>` at `<claimed_at>`. Proceed anyway? [y/N]
```

- On `y`: load that doc and continue to Step 5.
- On `N` (or any non-affirmative reply): stop without claiming.

**Multiple pending.** Render a numbered list with claim state, relative time since written, and source hostname. Default to the most recent unclaimed pending. Example shape:

```
Pending handoffs:
  1. <filename> -- <topic>, written <relative time> on <hostname> [unclaimed]   (default)
  2. <filename> -- <topic>, written <relative time> on <hostname> [claimed by <host> at <time>]
  3. <filename> -- <topic>, written <relative time> on <hostname> [unclaimed]

Reply with a number, or press enter for the default.
```

Wait for the selection before continuing. If the user picks a claimed entry, repeat the "already claimed, proceed anyway?" warning before loading.

## Step 5: Summarize

Read the full chosen doc into context. Print a provenance line, the TL;DR, and the "What's next" section so the user can sanity-check the starting point before any claim or pull happens.

Provenance line format:

```
Last handoff: <topic>, written <relative time> on <hostname>. Current machine: <this hostname>.
```

Determine "this hostname" via `hostname` (Bash) or `$env:COMPUTERNAME` (PowerShell). Compare against the doc's `written_by` field. If they match, append `(same machine, unusual)` to the provenance line. Cross-machine handoffs are the common case; same-machine handoffs are rare and worth flagging.

Then print the TL;DR section verbatim from the doc, followed by the "What's next" section verbatim. Do not paraphrase; the user wrote those at handoff time for exactly this read.

Finally, ask:

```
Ready to start? Reply `go` to begin, `full` to print the whole doc first, or `cancel` to stop.
```

Process the reply token explicitly:

- `go`: continue to Step 6.
- `full`: print the entire doc body (everything after the YAML frontmatter) as a fenced markdown block, then re-ask the same question.
- `cancel`: stop. Do not write `claimed_at`. Do not proceed.

Reject ambiguous replies and re-ask rather than guessing intent.

## Step 6: Claim

This step happens BEFORE any git operations in Step 7, so the claim is visible to the other machine (and to any sibling `/resume` invocations) as early as possible.

Use the Edit tool on the chosen doc to update two frontmatter fields:

- `claimed_at`: current local time as ISO 8601 with offset (e.g. `2026-05-13T14:30-04:00`). Replace the `null` value.
- `claimed_by`: current hostname, lowercased. Replace the `null` value.

Leave `consumed_at`, `consumed_by`, and `consumed_summary` as `null` for now. They are set in Step 9 after work actually begins.

If the Edit fails (file moved, malformed YAML, etc.), surface the error and ask whether to retry, fix manually, or abort.

## Step 7: Per-repo pull prompt (touched_repos only)

For each entry in the chosen doc's `touched_repos` frontmatter list, walk through this sequence. Skip an entry only when explicitly told to.

**1. Verify the path exists on this machine.**

```bash
test -d <path>
```

If the path is missing, prompt:

```
Repo `<path>` not on this machine. Reply `skip` to skip this repo, or `abort` to stop /resume.
```

- `skip`: continue to the next entry.
- `abort`: leave the claim in place (do not unwind Step 6) and stop. Investigate and re-invoke later.

**2. Fetch (if needed).**

Step 2 already ran `git fetch` on every repo under `~/code`, and you kept that state in memory. If this `touched_repos` path lives under `~/code`, reuse the cached ahead / behind / dirty / branch / upstream values without re-fetching.

If the path is OUTSIDE `~/code` (e.g., a worktree elsewhere), run a fresh fetch:

```bash
git -C <path> fetch
```

On fetch failure (network down, auth issue), surface stderr and continue to the next step without pulling for that repo. Do not abort the whole flow.

**3. Determine current branch.**

```bash
git -C <path> rev-parse --abbrev-ref HEAD
```

- If the output is `HEAD`, the repo is in detached state. Report and skip the pull:

  ```
  `<path>` is in detached HEAD state, skipping pull.
  ```

  Continue to the next entry.

- If the output differs from the handoff entry's `branch` value, surface the mismatch and require an explicit token:

  ```
  On `<local-branch>` but handoff worked on `<handoff-branch>`. Reply `switch` to checkout the handoff branch (only if clean), `proceed` to pull the current branch's upstream, or `skip` to skip this repo.
  ```

  Process:

  - `switch`: only proceed if the working tree is clean (`git status --porcelain` empty). Run `git -C <path> checkout <handoff-branch>`. If checkout fails (uncommitted changes, branch missing locally, etc.), surface the error and treat the entry as skipped. If checkout succeeds, refresh branch / upstream / ahead / behind before continuing.
  - `proceed`: use the current local branch's state for the pull prompt below.
  - `skip`: continue to the next entry.

**4. Determine upstream.**

```bash
git -C <path> rev-parse --abbrev-ref "@{u}" 2>/dev/null
```

If the output is empty, report and skip:

```
`<path>:<branch>` has no upstream, skipping pull.
```

Continue to the next entry.

**5. Compute behind / ahead / dirty.**

Already known from Step 2 for repos under `~/code`. For outside-of-`~/code` paths, compute now via:

```bash
git -C <path> rev-list --left-right --count "HEAD...@{u}"
git -C <path> status --porcelain
```

Print the per-repo pull prompt:

```
<repo> (branch: <X>, behind N, ahead M, dirty: <Y/N>) -> fast-forward pull? [Y/n]
```

Default Y. Process the reply against the computed state:

- **Y + clean + ahead == 0 + behind > 0:** run `git -C <path> pull --ff-only`. Report the outcome (commits brought in, files changed, or stderr on failure).
- **Y + dirty:** refuse and explain, then continue to the next entry:

  ```
  Uncommitted changes present in `<path>`. Refusing pull. Resolve manually before pulling.
  ```

- **Y + ahead > 0:** refuse and explain, then continue:

  ```
  `<path>` has local commits not on remote. Pulling would require a merge or rebase, not a fast-forward. Skipping.
  ```

- **Y + behind == 0 + clean:** report "already up to date" and continue.
- **n:** skip and continue.

Do this for every entry in `touched_repos` before moving to Step 8.

## Step 8: Start work

Once Step 7 is complete (or all entries handled), print the kickoff line:

```
Resumed `<topic>` from `<filename>`. Starting on step 1 of "What's next".
```

Then begin executing the work described in the doc's "What's next" section. Treat that section as the authoritative starting point. Do not re-prompt the user for direction unless the section explicitly says to.

Use the doc's `## When you're done` checklist as the completion criteria for this resumed work. Track those items mentally (or via TodoWrite if substantive) so the eventual `/handoff` at session end can report against them.

## Step 9: Mark consumed

A claim alone is not enough. `consumed_at` marks the transition from "user confirmed and `/resume` claimed" to "work has actually begun on the new machine". Set it AFTER the first real tool use beyond reading the handoff doc itself (the first Write, Edit, Bash invocation that advances the work, etc.). Reading the handoff in Step 5 does not count; that is `/resume` infrastructure, not the resumed work.

Once that first real action lands, use the Edit tool on the chosen doc to update frontmatter:

- `consumed_at`: current local time as ISO 8601 with offset.
- `consumed_by`: current hostname, lowercased.

Leave `claimed_at` and `claimed_by` as they were set in Step 6 (forensic record of pickup time). Leave `consumed_summary: null`. That field is user-populated, optional, and never required. Do not populate it automatically.

Near session end, remind the user once:

```
When this work wraps, /handoff will write the next doc. Optionally populate `consumed_summary` on <filename> with a one-liner.
```

Do not stack the reminder if the user ignores it. One mention is enough.

## Failure handling

**Malformed YAML frontmatter on the chosen doc.** The picker in Step 4 already skipped malformed docs in the broader scan, but if the chosen doc itself fails to parse on a re-read (race condition, partial sync, manual edit between scan and load), surface the parse error and ask:

```
Frontmatter parse failed on `<filename>`. Reply `skip` to pick another, `fix` to open and repair manually, or `abort` to stop /resume.
```

Process the explicit token. On `skip`, return to the Step 4 picker excluding this doc. On `fix`, surface the offending lines and pause for repair. On `abort`, stop without claiming.

**Git fetch fails (offline, auth, network).** Report the stderr to the user and continue. Do not abort the whole flow for one fetch failure. The drift surface in Step 2 and the pull prompt in Step 7 both degrade gracefully: missing remote state means no pull is offered for that repo. Note the failure in the surface so the user knows the drift snapshot may be incomplete.

**Repo path from `touched_repos` does not exist on this machine.** Handled in Step 7 sub-step 1. Surface and prompt `skip` / `abort`. Never silently drop a missing repo.

**Branch checkout fails (uncommitted changes, branch missing locally).** Handled inline in Step 7 sub-step 3 under the `switch` token. Surface the git error, treat the entry as skipped, and continue to the next `touched_repos` entry. Do not retry, do not auto-stash; resolve manually.
