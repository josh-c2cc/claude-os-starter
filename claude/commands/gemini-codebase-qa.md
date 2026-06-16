---
description: Use Gemini's 1M-token context to answer a question that requires loading the whole working directory's code at once. Spot-checks Gemini's citations before surfacing the answer.
argument-hint: "<question about the codebase>"
allowed-tools:
  - Bash
  - Read
---

You are asking Gemini a question that requires loading a large amount of code (>200K tokens) at once. Gemini's 1M context window makes this feasible.

## Steps

1. `$ARGUMENTS` is the question. If empty, ask the user what they want to know.
2. Verify the current working directory has reasonable scope. If it's a multi-project monorepo root with millions of lines, ask the user: *"Should I scope this to a subdirectory? Loading the whole tree may exceed Gemini's 1M context."*
3. Invoke Gemini from the project root with a 5-minute timeout:

   ```bash
   gemini --skip-trust -p "@./ <question>"
   ```

   (`@./` loads the working tree respecting `.gitignore`/`.geminiignore`. The `--all-files` flag does not exist in Gemini CLI 0.41.2.)

4. **Mandatory spot-check** before surfacing:
   - Identify every file path or function name Gemini cited in its answer.
   - Pick 2-3 of them and use the `Read` tool to verify they exist and the cited content matches.
   - If any citation fails verification, mark the corresponding part of the answer as **low-confidence** when you surface it.
5. Surface the answer to the user, with verified citations rendered as clickable links and unverified parts flagged.

## Failure handling

Follow the failure-mode table in `peer-agent-routing` SKILL.md exactly. The hallucination-detection step above is in addition to that table — even a "successful" Gemini call can produce wrong file paths and must be spot-checked.
