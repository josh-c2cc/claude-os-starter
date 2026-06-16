# settings.json.example — what's in it and why

JSON has no comments, so the explanations live here. Copy `settings.json.example` to
`~/.claude/settings.json` and edit before use. **Replace every `<YOUR_HOME>`** with your
home directory:
- Windows (PowerShell): `C:/Users/<you>`
- macOS/Linux: `/Users/<you>` or `/home/<you>`

> This is a deliberately **allowlisted** example. It ships only generic, non-secret keys.
> Anything machine-specific or account-specific from a real config was removed (see
> "Deliberately removed" below). Review every line before trusting it.

## Retained keys

| Key | What it does | Notes |
|-----|--------------|-------|
| `permissions.deny` | Hard blocklist of dangerous actions (`rm -rf`, `sudo`, `curl \| sh`, reading `.env*`, etc.) | **The most valuable part. Keep it.** Safe defaults for any project. |
| `permissions.allow` | Auto-approves common read-only + scoped-write actions so you get fewer prompts | Generic only: file reads/edits, scoped writes, read-only git, npm/npx test+lint. Tune to your workflow. |
| `permissions.defaultMode` | `acceptEdits` — auto-accept file edits, still prompt for the riskier stuff | Change to `default` if you want to confirm every edit. |
| `hooks.PostToolUse` | Runs Biome format after edits; mirrors TodoWrite state to your vault | Needs `biome-format.ps1` + `task-mirror.js` in `~/.claude/hooks/`. PowerShell hook is Windows-specific — drop or rewrite on macOS/Linux. |
| `hooks.UserPromptSubmit` | Reloads the active-tasks file if it changed on another device | Part of the cross-device task mirror. |
| `enabledPlugins` | Which installed plugins are active | Lists only the **core 3** (superpowers, code-review, claude-md-management) so it matches the minimum install in SETUP Step 1. **Add a line per optional plugin only after you install it** (per `docs/plugins.md`) — don't enable a plugin you haven't installed. |
| `extraKnownMarketplaces` | The two plugin marketplaces this kit draws from | Public GitHub sources. |
| `statusLine` | Custom status line (model, context %, git branch, dir) | Needs `statusline.ps1`. Windows-specific; rewrite for your shell if needed. |
| `effortLevel` | `high` reasoning effort | Optional. |
| `agentPushNotifEnabled` / `inputNeededNotifEnabled` | Desktop notifications | Optional. |

## Deliberately removed (do NOT copy these from a real config)

These were stripped from the source config because they're machine- or account-specific,
or would broaden access in ways you should opt into yourself:

- **`permissions.additionalDirectories`** — pointed at a specific user home directory. Add your own only if you need cross-directory access.
- **A private MCP server allow rule** (`mcp__<uuid>__*`) — server IDs are account-specific.
- **An account-specific domain `WebFetch` allow** and **all allow entries for a specific social-media MCP** — tied to one person's accounts.
- **An absolute `Read(//c/Users/<name>/**)` allow** — machine-specific path.

When you add MCP-tool allow rules, scope them to the specific tools you use (see
`docs/mcp-connectors.md`), and never paste auth material into settings.
