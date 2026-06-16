# SETUP — stand up your Claude Code operating system

A copy-paste-exact walkthrough from zero to a verified setup. **Windows-first** (PowerShell);
macOS/Linux differences are called out inline where they matter.

Each step has the same shape:
- **What this does** — why you're running it
- **Paste this** — the exact command
- **You should see** — how to know it worked
- **If it errors** — the common failure and fix

Work top to bottom. Layer numbers refer to the 6-layer model in the [README](README.md).
Get the repo locally first (clone or download), and `cd` into it before the copy steps.

---

## Step 0 — Install Claude Code (prerequisite)

> Not a "layer" — everything below assumes Claude Code is already running.

**What this does:** installs the Claude Code CLI globally.

**Paste this:**
```bash
npm i -g @anthropic-ai/claude-code
```

**You should see:** a successful npm install, then:
```bash
claude --version
```
prints a version string.

**If it errors:** `command not found` after install means npm's global bin isn't on your
PATH. On Windows, restart the terminal; on macOS/Linux, ensure `$(npm prefix -g)/bin` is on
PATH. You'll also need Node 18+ (`node --version`).

Launch Claude Code once (`claude`) in any folder and sign in before continuing.

---

## Step 1 — Plugins (layer 2)

**What this does:** registers the two marketplaces, then installs the **minimum core**
plugins (the workflow backbone). Full list + optional sets: [docs/plugins.md](docs/plugins.md).

**Paste this** (inside Claude Code, at the `>` prompt — these are slash commands, not shell):
```
/plugin marketplace add anthropics/claude-plugins-official
/plugin marketplace add anthropics/knowledge-work-plugins
/plugin install superpowers@claude-plugins-official
/plugin install code-review@claude-plugins-official
/plugin install claude-md-management@claude-plugins-official
```

**You should see:** a confirmation after each install. Run `/plugin` to list what's active.

**If it errors:** if a marketplace path is rejected, it may have moved — check the repo
exists on GitHub and re-run with the current path. Restart the session so new skills register.

> Add the optional dev/domain plugins now or later from [docs/plugins.md](docs/plugins.md).
> Install deliberately — plugins add skills the model can auto-invoke.

---

## Step 2 — Core config (layer 1)

> ⚠️ **Back up first.** These steps copy files into `~/.claude/`. If you already use Claude
> Code, **back up** before touching anything, and **merge** rather than blind-overwrite.

### 2a — Back up any existing config

**What this does:** snapshots your current `~/.claude` so nothing is lost.

**Paste this (PowerShell):**
```powershell
if (Test-Path "$HOME/.claude") { Copy-Item "$HOME/.claude" "$HOME/.claude.bak-$(Get-Date -Format yyyyMMdd-HHmm)" -Recurse }
```
**macOS/Linux (bash):**
```bash
[ -d "$HOME/.claude" ] && cp -r "$HOME/.claude" "$HOME/.claude.bak-$(date +%Y%m%d-%H%M)"
```

**You should see:** a new `~/.claude.bak-<timestamp>` folder (or nothing, if you had no
existing config — that's fine).

### 2b — Copy skills, commands, hooks, agents (merge, don't clobber)

**What this does:** adds the kit's skills/commands/hooks/agents alongside anything you have.

**Paste this (PowerShell, from the repo root):**
```powershell
New-Item -ItemType Directory -Force -Path "$HOME/.claude/skills","$HOME/.claude/commands","$HOME/.claude/hooks","$HOME/.claude/agents" | Out-Null
Copy-Item claude/skills/*    "$HOME/.claude/skills/"    -Recurse -Force
Copy-Item claude/commands/*  "$HOME/.claude/commands/"  -Force
Copy-Item claude/hooks/*     "$HOME/.claude/hooks/"     -Force
Copy-Item claude/agents/*    "$HOME/.claude/agents/"    -Force
Copy-Item claude/statusline.ps1 "$HOME/.claude/statusline.ps1" -Force
```
**macOS/Linux (bash):**
```bash
mkdir -p "$HOME/.claude/skills" "$HOME/.claude/commands" "$HOME/.claude/hooks" "$HOME/.claude/agents"
cp -r claude/skills/*  "$HOME/.claude/skills/"
cp    claude/commands/* "$HOME/.claude/commands/"
cp    claude/hooks/*    "$HOME/.claude/hooks/"
cp    claude/agents/*   "$HOME/.claude/agents/"
```
> Note: `statusline.ps1`, `biome-format.ps1`, and the PowerShell hook wiring are
> Windows-oriented. On macOS/Linux, skip `statusline.ps1` or rewrite it for your shell.

**You should see:** the skill folders now present under `~/.claude/skills/`. Verify in Step 6.

**If a name collides:** you already had a skill/command with that name. Don't blindly
overwrite — diff the two and keep the version you want.

### 2c — Install CLAUDE.md (only if you don't have one)

**What this does:** sets your global behavioral instructions.

**Paste this (PowerShell):**
```powershell
if (Test-Path "$HOME/.claude/CLAUDE.md") {
  Copy-Item claude/CLAUDE.md.template "$HOME/.claude/CLAUDE.md.from-starter"
  Write-Host "You already have a CLAUDE.md. Saved the template as CLAUDE.md.from-starter - merge by hand."
} else {
  Copy-Item claude/CLAUDE.md.template "$HOME/.claude/CLAUDE.md"
  Write-Host "Installed CLAUDE.md. Now edit it and fill the <YOUR_...> placeholder fields."
}
```
**macOS/Linux (bash):**
```bash
if [ -f "$HOME/.claude/CLAUDE.md" ]; then
  cp claude/CLAUDE.md.template "$HOME/.claude/CLAUDE.md.from-starter"
  echo "You already have a CLAUDE.md. Saved template as CLAUDE.md.from-starter - merge by hand."
else
  cp claude/CLAUDE.md.template "$HOME/.claude/CLAUDE.md"
  echo "Installed CLAUDE.md. Now edit it and fill the <YOUR_...> placeholder fields."
fi
```

**Then:** open `~/.claude/CLAUDE.md` and fill every angle-bracket placeholder —
`<YOUR_NAME>`, `<YOUR_REGION>`, `<WHAT_YOU_DO>`, `<YOUR_OS_AND_SHELL>` (and any others you
spot). The 18 behavioral rules are the durable core — keep them; customize the EXAMPLE
sections (region defaults, stack, skip-list). `verify-setup` (Step 6) fails until these
are filled.

### 2d — Settings (optional but recommended)

Review [claude/settings.json.example](claude/settings.json.example) and its companion
[explainer](claude/settings.json.example.md). Copy it to `~/.claude/settings.json`,
**replace every `<YOUR_HOME>`** with your home path, and merge with any settings you have.
The `permissions.deny` block alone is worth keeping.

---

## Step 3 — Peer agents (layer 4)

**What this does:** installs Codex and Gemini CLIs for cross-model review and
multimodal/large-context work. Full detail: [docs/peer-agents.md](docs/peer-agents.md).

**Paste this:**
```bash
npm i -g @openai/codex
npm i -g @google/gemini-cli
codex --version
gemini --version
```

**You should see:** version strings for both. Then authenticate:
- Codex: `codex login` (browser flow)
- Gemini: run `gemini`, then `/auth` inside its prompt

**If it errors:** `command not found` → PATH issue (same fix as Step 0). Don't loosen
Codex's `--sandbox read-only` to work around anything.

**The habit this unlocks:** Claude-written specs/plans/non-trivial code get a Codex review
before commit (`/codex-review`). Cross-model review catches what same-model self-review
misses. Don't use a Claude subagent as the reviewer — that defeats the purpose.

---

## Step 4 — MCP connectors (layer 3) — optional

**What this does:** connects external services (image gen, deploy, calendar, CRM…).
**None are required.** Add only what you'll use.

**Do this:** follow [docs/mcp-connectors.md](docs/mcp-connectors.md). Start with zero;
add a connector when a task needs it. For anything touching email, files, or payments
(Tier 2), use the narrowest scope and consider a test account first. Never paste tokens
into settings or skills — authorization happens in the provider's browser flow.

---

## Step 5 — Second brain (layer 5)

**What this does:** creates your persistent memory vault. Architecture:
[vault/README.md](vault/README.md).

**Paste this (PowerShell)** — pick a vault path, set the env var, scaffold it:
```powershell
setx CLAUDE_VAULT "$HOME/claude-vault"
$v = "$HOME/claude-vault"
New-Item -ItemType Directory -Force -Path "$v/memory","$v/handoffs","$v/active-tasks" | Out-Null
Copy-Item vault/MEMORY.md.template "$v/MEMORY.md"
```
**macOS/Linux (bash)** — add the export to your shell rc, then scaffold:
```bash
echo 'export CLAUDE_VAULT="$HOME/claude-vault"' >> ~/.zshrc   # or ~/.bashrc
export CLAUDE_VAULT="$HOME/claude-vault"
mkdir -p "$CLAUDE_VAULT/memory" "$CLAUDE_VAULT/handoffs" "$CLAUDE_VAULT/active-tasks"
cp vault/MEMORY.md.template "$CLAUDE_VAULT/MEMORY.md"
```

**You should see:** the vault folders and a `MEMORY.md` at `$CLAUDE_VAULT`.

**If it errors:** `setx` sets the var for *new* terminals — open a fresh one before relying
on `$env:CLAUDE_VAULT`. Want cross-device sync? Put the vault inside a synced folder
(Obsidian Sync, Syncthing, Dropbox…) — see vault/README.md. Keep secrets out of a synced vault.

---

## Step 6 — Verify

**What this does:** checks each layer and prints PASS/FAIL. Read-only; changes nothing.

**Paste this (PowerShell):**
```powershell
pwsh scripts/verify-setup.ps1
```
**macOS/Linux (bash):**
```bash
bash scripts/verify-setup.sh
```

**You should see:** mostly `PASS`. `WARN` on the plugin registry just means verify plugins
manually with `/plugin`. Any `FAIL` prints the fix hint — address it and re-run.

**If `CLAUDE.md customized` FAILs:** you still have `<YOUR_NAME>` in the file — finish
editing the placeholders (Step 2c).

---

## You're done

Open Claude Code and try:
- `/begin` — start-of-session drift check
- a small task, then `/codex-review` before you commit
- `/end` — wrap-up that proposes commits, a handoff, and memory updates

Tune from here: add optional plugins, connect an MCP server when you need it, and start
writing memories. The behavioral rules in `~/.claude/CLAUDE.md` are yours to adjust.
