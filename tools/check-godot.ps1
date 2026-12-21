$root = Split-Path -Parent $PSScriptRoot
$want = (Get-Content "$root/.godot-version" -Raw).Trim()
$bin  = if ($env:GODOT) { $env:GODOT } else { "godot" }
$have = (& $bin --version 2>$null | Select-Object -First 1)
if ($have -and $have.StartsWith($want)) { "Godot OK: $have" }
else { Write-Error "WRONG GODOT VERSION: need $want, found '$have' ($bin)."; exit 1 }
