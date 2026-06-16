# The second brain (vault + memory)

A persistent, file-based memory that survives across sessions and (optionally) syncs
across machines. It's how the model remembers who you are, your preferences, and ongoing
project state without you re-explaining every session.

## Layout

```
<your-vault>/                  # path you set as $CLAUDE_VAULT
├── MEMORY.md                  # auto-loaded index — one line per memory
├── memory/                    # one file per fact
│   ├── <slug>.md
│   └── ...
├── handoffs/                  # cross-session/-machine handoff docs (from /handoff, read by /resume)
└── active-tasks/              # per-project TodoWrite mirror (from the task-mirror hook)
```

## Setup

1. Pick a vault location. Anywhere outside your code repos. Examples:
   - `~/claude-vault`
   - a notes-app folder you already sync (e.g. an Obsidian vault)
2. Set the `CLAUDE_VAULT` environment variable to that path so the skills find it:
   - **Windows (PowerShell, persistent):** `setx CLAUDE_VAULT "C:/Users/<you>/claude-vault"` (forward slashes work fine in the value)
   - **macOS/Linux (bash/zsh):** add `export CLAUDE_VAULT="$HOME/claude-vault"` to your shell rc
   - If unset, the skills and the `task-mirror` hook fall back to `~/claude-vault`.
3. Create the structure and the index:
   - `mkdir -p "$CLAUDE_VAULT/memory" "$CLAUDE_VAULT/handoffs" "$CLAUDE_VAULT/active-tasks"`
   - Copy `MEMORY.md.template` → `$CLAUDE_VAULT/MEMORY.md`
4. Point your global CLAUDE.md's auto-memory section at this path (the template already does).

## How a memory file looks

`$CLAUDE_VAULT/memory/<slug>.md`:

```markdown
---
name: <short-kebab-case-slug>
description: <one-line summary — used to decide relevance during recall>
metadata:
  type: user | feedback | project | reference
---

<the fact. For feedback/project, follow with **Why:** and **How to apply:** lines.
Link related memories with [[their-slug]].>
```

- `user` — who you are (role, expertise, preferences).
- `feedback` — how you want the model to work (corrections + confirmed approaches). Include the why.
- `project` — ongoing work/goals/constraints not derivable from code or git. Use absolute dates.
- `reference` — pointers to external resources (URLs, dashboards, tickets).

After writing a file, add a one-line pointer to `MEMORY.md`. Before adding a new file,
check for an existing one that already covers the topic and update that instead.

## The index discipline

`MEMORY.md` loads into context every session, so it earns its keep only if it stays small:
**one line per memory, no content.** Prune stale lines. The `context-budget` skill can tell
you how many tokens it costs.

## Optional: cross-device sync

If you work across machines, sync the vault with any background tool — **Obsidian Sync,
Syncthing, Dropbox, iCloud, etc.** The `/begin`, `/end`, `/handoff`, `/resume` skills are
built around a synced vault: `/handoff` writes a handoff doc on machine A; `/resume` on
machine B picks it up.

**Privacy:** if the vault syncs to a phone or a third-party service, **never store
credentials, API keys, government IDs, financial data, or legal-formation documents** in
it. Those belong outside the synced vault. The memory rules in the CLAUDE.md template
enforce this.
