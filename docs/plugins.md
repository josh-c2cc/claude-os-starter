# Plugins

Claude Code plugins bundle skills, agents, and commands. They install from
**marketplaces** (GitHub repos). This kit draws from two official Anthropic marketplaces.

> **Verify before trusting.** Plugin names, versions, and marketplace sources drift over
> time. The commands below are accurate **as of 2026-06-13**. Before installing, confirm
> current names against the marketplace repos linked under each section. Treat a plugin's
> install the same as any dependency: know who maintains it and what it can do.

> **Plugins affect your environment.** A plugin can add skills the model will auto-invoke,
> agents it can spawn, and commands it exposes. Install the **minimum core** first, get
> comfortable, then add the rest deliberately — not all at once.

## Step 1 — add the marketplaces (once)

```
/plugin marketplace add anthropics/claude-plugins-official
/plugin marketplace add anthropics/knowledge-work-plugins
```

You should see each marketplace registered. If a command errors, check the repo path is
current (the marketplace may have moved or been renamed).

## Step 2 — install the minimum core (recommended for everyone)

These give you the workflow backbone this whole kit is built around.

| Plugin | Source | What it adds | Why core |
|--------|--------|--------------|----------|
| `superpowers` | claude-plugins-official | Brainstorming, writing-plans, TDD, debugging, code-review, worktrees, subagent orchestration | The workflow system. Most of the disciplined process lives here. |
| `code-review` | claude-plugins-official | `/code-review` over a diff/PR | Cross-checks your own changes. |
| `claude-md-management` | claude-plugins-official | Audit/improve CLAUDE.md files | Keeps your instructions healthy. |

```
/plugin install superpowers@claude-plugins-official
/plugin install code-review@claude-plugins-official
/plugin install claude-md-management@claude-plugins-official
```

Expect a confirmation per install. Restart the session (or reload) so new skills register.

## Step 3 — dev / consultant set (optional)

Add the ones that match your work.

| Plugin | Source | What it adds | Optional/when |
|--------|--------|--------------|---------------|
| `github` | claude-plugins-official | GitHub PR/issue/repo operations | If you use GitHub. |
| `vercel` | claude-plugins-official | Vercel deploy, env, Next.js/AI-SDK guidance | If you deploy on Vercel. |
| `frontend-design` | claude-plugins-official | Production-grade UI generation | If you build web UIs. |
| `firecrawl` | claude-plugins-official | Web search/scrape/crawl + build-time integration | If you do web research or scraping. Needs a Firecrawl API key for live use. |
| `security-guidance` | claude-plugins-official | Security review + hardening guidance | Recommended if you ship anything to production. |

```
/plugin install github@claude-plugins-official
/plugin install vercel@claude-plugins-official
/plugin install frontend-design@claude-plugins-official
/plugin install firecrawl@claude-plugins-official
/plugin install security-guidance@claude-plugins-official
```

## Step 4 — domain / extras (optional)

| Plugin | Source | What it adds | Optional/when |
|--------|--------|--------------|---------------|
| `small-business` | knowledge-work-plugins | Sales, CRM, invoicing, month-end, and other SMB workflows | If you run a small business / agency. |
| `telegram` | claude-plugins-official | Phone bridge — reach a session from Telegram | If you want mobile access. Requires a bot token; see the plugin's own setup. |

```
/plugin install small-business@knowledge-work-plugins
/plugin install telegram@claude-plugins-official
```

## Verifying

- `/plugin` (no args) lists installed plugins and their status.
- The kit's `scripts/verify-setup.ps1` / `.sh` checks that the core plugin (`superpowers`)
  is present, and degrades gracefully if the plugin registry isn't where it expects.

## Notes

- Mirror your final selection into `~/.claude/settings.json` `enabledPlugins` (see
  `claude/settings.json.example`) so it persists.
- Removing a plugin: `/plugin uninstall <name>@<marketplace>`.
