#!/usr/bin/env bash
# Read-only setup verifier (macOS/Linux twin of verify-setup.ps1). Mutates nothing.
#   bash scripts/verify-setup.sh
claude_dir="$HOME/.claude"

pass() { printf '\033[32mPASS\033[0m  %s\n' "$1"; }
fail() { printf '\033[31mFAIL\033[0m  %s - %s\n' "$1" "$2"; }
warn() { printf '\033[33mWARN\033[0m  %s\n' "$1"; }
check() { if [ "$2" = "1" ]; then pass "$1"; else fail "$1" "$3"; fi; }

echo "== claude-os-starter setup check =="

# CLIs
command -v claude >/dev/null 2>&1 && check "claude CLI" 1 || check "claude CLI" 0 "install Claude Code"
command -v codex  >/dev/null 2>&1 && check "codex CLI" 1  || check "codex CLI" 0  "npm i -g @openai/codex (see docs/peer-agents.md)"
command -v gemini >/dev/null 2>&1 && check "gemini CLI" 1 || check "gemini CLI" 0 "npm i -g @google/gemini-cli (see docs/peer-agents.md)"

# Plugins (graceful degrade)
reg="$claude_dir/plugins/installed_plugins.json"
if [ -f "$reg" ]; then
  if command -v jq >/dev/null 2>&1; then
    if jq -e '.plugins | keys[] | select(test("superpowers"))' "$reg" >/dev/null 2>&1; then
      check "superpowers plugin" 1
    else
      check "superpowers plugin" 0 "see docs/plugins.md"
    fi
  elif grep -q "superpowers" "$reg" 2>/dev/null; then
    check "superpowers plugin" 1
  else
    warn "plugin registry present but jq missing - verify manually with /plugin"
  fi
else
  warn "plugin registry not found at $reg - verify plugins manually with /plugin"
fi

# OS skills present
for s in begin end handoff resume peer-agent-routing security-and-hardening; do
  [ -d "$claude_dir/skills/$s" ] && check "skill: $s" 1 || check "skill: $s" 0 "copy from claude/skills/ (see SETUP.md)"
done

# CLAUDE.md present + customized
cmd="$claude_dir/CLAUDE.md"
[ -f "$cmd" ] && check "CLAUDE.md present" 1 || check "CLAUDE.md present" 0 "rename CLAUDE.md.template -> ~/.claude/CLAUDE.md"
if [ -f "$cmd" ]; then
  if grep -Eq "<YOUR_NAME>|<YOUR_REGION>|<WHAT_YOU_DO>|<YOUR_OS_AND_SHELL>" "$cmd" 2>/dev/null; then
    check "CLAUDE.md customized" 0 "fill the <YOUR_...> placeholder fields in CLAUDE.md"
  else
    check "CLAUDE.md customized" 1
  fi
fi

# Vault + MEMORY.md
vault="${CLAUDE_VAULT:-$HOME/claude-vault}"
[ -f "$vault/MEMORY.md" ] && check "vault + MEMORY.md ($vault)" 1 || check "vault + MEMORY.md ($vault)" 0 "create \$CLAUDE_VAULT/MEMORY.md (see vault/README.md)"

echo "== done =="
