# Peer agents — Codex CLI + Gemini CLI

Claude Code is the orchestrator. **Codex** and **Gemini** are peer command-line agents on
the same filesystem that Claude delegates to. They are CLIs on your PATH, not MCP
connectors. The `peer-agent-routing` skill (in `claude/skills/`) has the full routing
rubric; this doc gets them installed and explains the review pattern.

## Why two peers

| Need | Peer | Why |
|------|------|-----|
| Code review / second opinion before commits | **Codex** | Different model family → genuinely independent review. Catches what same-model self-review misses. |
| PDF / image / video / audio analysis | **Gemini** | Native multimodal via `@file`. |
| Whole-codebase Q&A (>~200K tokens in scope) | **Gemini** | 1M-token context window via `@./`. |

## Install Codex CLI

**What this does:** installs the `codex` command globally via npm.

```bash
npm i -g @openai/codex
```

**Verify:**

```bash
codex --version
```

You should see a version string. **First-run auth:**

```bash
codex login
```

Follow the browser flow. If a later call fails with an auth error, re-run `codex login`.

**If it errors:** `command not found` means npm's global bin isn't on PATH — fix your
PATH or reinstall. Don't work around an auth failure by loosening sandboxing.

## Install Gemini CLI

**What this does:** installs the `gemini` command globally.

```bash
npm i -g @google/gemini-cli
```

**Verify:**

```bash
gemini --version
```

**First-run auth:** run `gemini`, then `/auth` inside its prompt, and follow the flow.

## The mandatory cross-model review pattern

This is the highest-value habit in the whole setup.

**Rule:** Claude-written specs, implementation plans, and non-trivial code get a **Codex
review before commit/push**. Same-model self-review has confirmation bias; a different
model family reviews independently and reliably surfaces real findings.

**Triggers a Codex review:**
- Design specs, before commit
- Implementation plans, before execution
- Non-trivial code, before commit + push
- Any SQL touching RLS / triggers / security-sensitive shapes
- Anything that will run in production

**Skip it for:** doc-only edits, formatting/lint/dependency bumps, throwaway code.

**Process:** invoke the `codex-review` skill (or `/codex-review`). Codex runs **read-only**
and returns findings grouped by severity (High / Medium / Low). You triage and apply the
ones you accept. **No auto-fix.**

**Critical:** do **not** substitute a Claude subagent as the reviewer. A subagent shares
the same model and reasoning patterns, so its bias is identical to self-review. The point
is cross-model independence — that only comes from Codex (or another non-Claude model).

### Codex invocation (read-only, always)

```bash
codex exec --cd <project-root> --sandbox read-only --skip-git-repo-check --json "<prompt>"
```

Parse the `--json` event stream: take `item.text` from the final event where
`type == "item.completed"` and `item.type == "agent_message"`. Verify at least one such
event exists — exit 0 with no `agent_message` is **not** a successful review.

### Gemini multimodal / whole-codebase

```bash
# Multimodal — file usually lives outside cwd, so expand the workspace:
gemini --skip-trust --include-directories "<parent-dir>" -p "@<abs-file-path>  <question>"

# Whole-codebase (from project root):
gemini --skip-trust -p "@./  <question>"
```

Always **spot-check Gemini's cited file paths** with Read before trusting them — 1M-context
dumps occasionally hallucinate paths. Flag any unverified citation as low-confidence.

## Cost discipline

Each peer call rehydrates context. Scope tight (`--files` / `@path`), batch related
questions into one prompt, and don't fire a second call on the same target — fold it into
the first. (See behavioral rules 13 & 15 in `claude/CLAUDE.md.template`.)
