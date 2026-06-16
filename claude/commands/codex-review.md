---
description: Run Codex CLI as a read-only code reviewer against the current project's pending changes (or specified files). Reports findings grouped by severity; you decide what to fix.
argument-hint: "[optional file paths to focus on]"
allowed-tools:
  - Bash
  - Read
  - Edit
---

You are running a Codex code review on the user's behalf. Codex acts as a read-only second opinion — it reports findings but does not write any code. The user picks what to fix; you make the edits with the Edit tool afterward.

## Steps

1. Determine the project root (current working directory).
2. If `$ARGUMENTS` is non-empty, treat it as a list of file paths to focus on. Otherwise review the full pending diff against `main` (or `master`).
3. Construct the Codex prompt:
   - With arguments: `"Review the following files for bugs, security issues, broken tests, and design concerns. Group findings by severity (High/Medium/Low). Skip stylistic nitpicks. Files: <list>"`
   - Without arguments: `"Review pending changes in this repository against the main branch. Group findings by severity (High/Medium/Low). Flag bugs, security issues, broken tests, and design concerns. Skip stylistic nitpicks unless they conflict with CLAUDE.md."`
4. Invoke Codex via the Bash tool with a 5-minute timeout:

   ```bash
   codex exec --cd <project-root-abs-path> --sandbox read-only --skip-git-repo-check --json "<prompt>"
   ```

5. Parse the JSONL event stream as documented in the `peer-agent-routing` skill: filter events where `type == "item.completed"` AND `item.type == "agent_message"`, then take `item.text` from the final such event.
6. Regroup findings into a markdown summary as documented in the `peer-agent-routing` skill (High / Medium / Low sections, file:line citations).
7. Surface the summary. **Wait for the user** to say which findings to fix. Do not auto-apply.

## Failure handling

Follow the failure-mode table in `peer-agent-routing` SKILL.md exactly: auth, rate limit, command not found, sandbox refusal — surface and stop, no retries.
