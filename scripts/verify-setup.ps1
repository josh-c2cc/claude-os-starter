# Read-only setup verifier. Prints PASS/FAIL per layer. Mutates nothing.
#   pwsh scripts/verify-setup.ps1
$claude = "$HOME/.claude"

function Test-Item($name, $ok, $hint) {
  if ($ok) { Write-Host "PASS  $name" -ForegroundColor Green }
  else     { Write-Host "FAIL  $name - $hint" -ForegroundColor Red }
}

Write-Host "== claude-os-starter setup check ==" -ForegroundColor Cyan

# CLIs
Test-Item "claude CLI" ([bool](Get-Command claude -ErrorAction SilentlyContinue)) "install Claude Code"
Test-Item "codex CLI"  ([bool](Get-Command codex  -ErrorAction SilentlyContinue)) "npm i -g @openai/codex (see docs/peer-agents.md)"
Test-Item "gemini CLI" ([bool](Get-Command gemini -ErrorAction SilentlyContinue)) "npm i -g @google/gemini-cli (see docs/peer-agents.md)"

# Plugins (graceful degrade if the registry isn't where we expect)
$reg = "$claude/plugins/installed_plugins.json"
if (Test-Path $reg) {
  try {
    $plugins = (Get-Content $reg -Raw | ConvertFrom-Json).plugins.PSObject.Properties.Name
    Test-Item "superpowers plugin" ([bool]($plugins -match "superpowers")) "see docs/plugins.md"
  } catch {
    Write-Host "WARN  plugin registry unreadable/invalid JSON at $reg - verify manually with /plugin" -ForegroundColor Yellow
  }
} else {
  Write-Host "WARN  plugin registry not found at $reg - verify plugins manually with /plugin" -ForegroundColor Yellow
}

# OS skills present
foreach ($s in @("begin","end","handoff","resume","peer-agent-routing","security-and-hardening")) {
  Test-Item "skill: $s" (Test-Path "$claude/skills/$s") "copy from claude/skills/ (see SETUP.md)"
}

# CLAUDE.md present + customized (not still the template)
$cmd = "$claude/CLAUDE.md"
Test-Item "CLAUDE.md present" (Test-Path $cmd) "rename CLAUDE.md.template -> ~/.claude/CLAUDE.md"
if (Test-Path $cmd) {
  $isTemplate = (Get-Content $cmd -Raw) -match "<YOUR_NAME>|<YOUR_REGION>|<WHAT_YOU_DO>|<YOUR_OS_AND_SHELL>"
  Test-Item "CLAUDE.md customized" (-not $isTemplate) "fill the <YOUR_...> placeholder fields in CLAUDE.md"
}

# Vault + MEMORY.md
$vault = $env:CLAUDE_VAULT; if (-not $vault) { $vault = "$HOME/claude-vault" }
Test-Item "vault + MEMORY.md ($vault)" (Test-Path "$vault/MEMORY.md") "create `$CLAUDE_VAULT/MEMORY.md (see vault/README.md)"

Write-Host "== done ==" -ForegroundColor Cyan
