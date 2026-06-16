$json = [Console]::In.ReadToEnd()
try { $data = $json | ConvertFrom-Json } catch { Write-Output "claude"; exit 0 }

$model = if ($data.model.display_name) { $data.model.display_name } elseif ($data.model.id) { $data.model.id } else { $null }

$cwd = $data.workspace.current_dir
if (-not $cwd) { $cwd = $data.cwd }

$branch = ""
if ($cwd -and (Test-Path $cwd)) {
    try {
        $branch = (& git -C $cwd rev-parse --abbrev-ref HEAD 2>$null)
        if ($LASTEXITCODE -ne 0) { $branch = "" }
    } catch { $branch = "" }
}

$window = 200000
if ($data.model.id -and ($data.model.id -match '\[1m\]')) { $window = 1000000 }

$ctx = ""
$transcript = $data.transcript_path
if ($transcript -and (Test-Path $transcript)) {
    try {
        $lines = Get-Content $transcript -Tail 60
        for ($i = $lines.Count - 1; $i -ge 0; $i--) {
            try {
                $entry = $lines[$i] | ConvertFrom-Json
                $u = $entry.message.usage
                if ($u) {
                    $total = 0
                    if ($u.input_tokens) { $total += [int]$u.input_tokens }
                    if ($u.cache_read_input_tokens) { $total += [int]$u.cache_read_input_tokens }
                    if ($u.cache_creation_input_tokens) { $total += [int]$u.cache_creation_input_tokens }
                    if ($total -gt 0) {
                        $pct = [math]::Round(($total / $window) * 100)
                        if ($total -ge 1000000) {
                            $tok = "{0:0.0}M" -f ($total / 1000000)
                        } elseif ($total -ge 1000) {
                            $tok = "{0:0.0}k" -f ($total / 1000)
                        } else {
                            $tok = "$total"
                        }
                        $ctx = "ctx:${pct}% (${tok})"
                        break
                    }
                }
            } catch { continue }
        }
    } catch { }
}

$dir = if ($cwd) { Split-Path $cwd -Leaf } else { "" }

$parts = @()
if ($model)  { $parts += $model }
if ($ctx)    { $parts += $ctx }
if ($branch) { $parts += "[$branch]" }
if ($dir)    { $parts += $dir }

$parts -join "  ·  "
