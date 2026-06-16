---
name: context-budget
description: Use when a session feels sluggish, output quality is degrading, you've just added skills/agents/MCP servers, or you want to know how much context headroom you have before adding more. Audits always-loaded token overhead in this Claude Code setup.
---

# Context Budget

Measure what actually consumes the context window before the conversation even starts, and surface the few high-value cuts.

**Core principle: only *always-loaded* content costs you startup headroom.** Skill, agent, and command **bodies are lazy-loaded** — at session start only their one-line `description` (plus `when_to_use`, if present) is in context. The always-on budget is: system prompt + MCP tool schemas + skill/command *descriptions* + CLAUDE.md chain + auto-loaded vault MEMORY.md. Auditing skill *bodies* (a common mistake) overcounts startup overhead ~10×.

Two caveats: (1) a body **stays in context once invoked this session** — so a frequently-fired skill's body is real recurring cost, and a subagent invoked with `--agent` loads its full body as system prompt; (2) skills marked `disable-model-invocation: true` have **no** description in context (body loads only on manual call), so the count below slightly over-includes them.

## The levers, biggest first

1. **MCP tool schemas (~500 tok/tool)** — the largest lever by far. A 60-tool server (e.g. Higgsfield) can cost more than every skill description combined. Disable MCP servers you aren't using this session.
2. **Vault `$CLAUDE_VAULT/MEMORY.md`** — auto-loaded every session (~6–7K tok). Prune stale index lines.
3. **Global `~/.claude/CLAUDE.md`** — always loaded (~4K tok). Move project-specific or rarely-relevant rules out.
4. **Skill/command descriptions** — ~118 skills ≈ 3.4K tok always-on. Cheap individually; only matters in aggregate. Adding a skill costs its *description*, not its body.

## Measurement (run these, git-bash)

```bash
cd ~/.claude
VAULT="${CLAUDE_VAULT:-$HOME/claude-vault}"             # your vault root
w2t() { awk '{w+=NF} END{printf "%d", int(w*1.3)}'; }   # words -> ~tokens (prose); use chars/4 for code

# Resolve only the CURRENT (highest) version dir per plugin, then its skills.
# (The cache keeps stale versions — firecrawl 1.0.8 AND 1.0.9, security-guidance 2.0.0..2.0.6 —
#  a flat plugins/cache/*/*/*/skills glob double-counts them.)
plugin_skills() {
  for pv in plugins/cache/*/*/; do
    v=$(ls -dv "$pv"*/ 2>/dev/null | tail -1)
    [ -n "$v" ] && find "${v}skills" -name SKILL.md 2>/dev/null
  done
}

# Always-loaded
printf "CLAUDE.md:    %6s tok\n" "$(cat CLAUDE.md | w2t)"
printf "MEMORY.md:    %6s tok\n" "$(cat "$VAULT/MEMORY.md" | w2t)"
all=$({ ls skills/*/SKILL.md; plugin_skills; } | sort -u)
printf "skill descriptions (%s skills, user+plugins): ~%s tok\n" \
  "$(echo "$all" | wc -l)" \
  "$(echo "$all" | while read f; do grep -hE '^(description|when_to_use):' "$f"; done | w2t)"

# Heaviest skill/agent bodies (only matter once INVOKED — trim if fired every session)
for f in skills/*/SKILL.md agents/*.md; do echo "$(wc -w < "$f") $f"; done | sort -rn | head -8
```

Scope note: this counts user-global (`~/.claude`) + plugin skills only — it does **not** see project-level `.claude/skills`, `--add-dir` skills, or legacy `.claude/commands/*.md`. Add those paths if a project loads them.

MCP tools: there's no clean on-disk count; read the active server list (enabled plugins + `.mcp.json`) and estimate `tools × 500`. The deferred-tool list injected at session start is the ground truth for what's wired up.

## Report (terse — no ASCII tables)

```
Always-loaded: ~XX,XXX tok (X% of the active window — 1M for Opus 4.8 [1m], 200K otherwise)
  MCP tools   ~XX,XXX   (N servers, M tools)   <- usually the cut
  MEMORY.md    ~X,XXX
  CLAUDE.md    ~X,XXX
  descriptions ~X,XXX   (N skills)
Top cuts:
  1. <action> -> ~X,XXX tok
  2. <action> -> ~X,XXX tok
```

## Common mistakes

- **Counting skill bodies as overhead.** They're lazy. A 4K-token skill you never invoke costs you its ~30-token description, nothing more. Only audit bodies of skills that load *every* session.
- **Ignoring MCP.** It's the dominant lever and the one people forget. Always estimate tool-schema cost first.
- **Trimming CLAUDE.md before MCP.** Wrong order — CLAUDE.md is rarely the biggest line item.
- **Hardcoding the window at 200K.** This setup runs Opus 4.8 [1m] — a 1M window. Compute % against the actual window, not a fixed 200K.
