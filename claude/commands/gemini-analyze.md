---
description: Run Gemini CLI in multimodal mode against a PDF, image, video, or audio file. Returns analysis (or path+summary if output is long).
argument-hint: "<absolute-path-to-file> [optional question]"
allowed-tools:
  - Bash
  - Read
  - Write
---

You are running a Gemini multimodal analysis on the user's behalf. Gemini reads the file via the Files API and answers the question.

## Steps

1. Parse `$ARGUMENTS`:
   - First token: absolute path to the file. Verify with the `Read` or `Bash` tool that the path exists. If not, stop and ask the user to clarify.
   - Remaining tokens: the question. If empty, default the question to: *"Summarize this content. If it's a PDF or audio, hit the key points. If it's an image, describe what's in it and call out anything notable."*
2. Detect file type by extension and pick the timeout:
   - `.pdf` → 90-second timeout (90000 ms)
   - `.png`, `.jpg`, `.jpeg`, `.webp`, `.gif` → 90-second timeout
   - `.mp4`, `.mov`, `.avi`, `.webm` → 8-minute timeout (480000 ms)
   - `.mp3`, `.wav`, `.flac`, `.m4a` → 5-minute timeout (300000 ms)
   - Anything else: ask the user to confirm before invoking.
3. **Compute the file's parent directory** from the absolute path. Gemini's workspace sandbox rejects `@<path>` arguments outside the current working directory unless you pass `--include-directories <parent>` to expand the workspace. This is required for nearly every `/gemini-analyze` call since the file is rarely under cwd.

4. Invoke Gemini via the Bash tool:

   ```bash
   gemini --skip-trust --include-directories "<parent-dir>" -p "@<absolute-file-path>  <question>"
   ```

   Example — for `/gemini-analyze D:\docs\report.pdf`, parent is `D:/docs`, so:
   ```bash
   gemini --skip-trust --include-directories "D:/docs" -p "@D:/docs/report.pdf  summarize"
   ```

5. Output handling:
   - If stdout is <2000 tokens (~8KB), surface inline.
   - If stdout is longer (transcripts, big reports), write it to `$env:TEMP\gemini-<unix-timestamp>.md`, then surface a 5-bullet summary plus the absolute path of the saved file.

## Failure handling

Follow the failure-mode table in `peer-agent-routing` SKILL.md: auth, rate limit, command not found — surface and stop. If Gemini reports a file-size or format error, surface that and stop; do not retry with a re-encoded file unless the user asks.

**Rate-limit specifics:** Gemini CLI retries INTERNALLY when quota is exhausted (you will see `Attempt N failed: You have exhausted your capacity ... Retrying after Xms...` messages). This retry loop is built into Gemini and cannot be disabled by a flag in v0.41.2. The Bash timeout (90s for PDF/image) will terminate the process before the retry storm runs long. When you see this pattern, surface "Gemini quota exhausted; wait for reset and retry" — do NOT manually re-invoke.
