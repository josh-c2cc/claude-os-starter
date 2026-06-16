$ErrorActionPreference = 'SilentlyContinue'
$inp = [Console]::In.ReadToEnd() | ConvertFrom-Json
$f = $inp.tool_input.file_path
if (-not $f -or $f -notmatch '\.(ts|tsx|js|jsx|mjs|cjs)$') { exit 0 }
$d = if ($env:CLAUDE_PROJECT_DIR) { $env:CLAUDE_PROJECT_DIR } else { Split-Path -Parent $f }
if ((Test-Path (Join-Path $d 'biome.json')) -or (Test-Path (Join-Path $d 'biome.jsonc'))) {
  Push-Location $d
  & npx --no-install biome format --write $f *> $null
  Pop-Location
}
