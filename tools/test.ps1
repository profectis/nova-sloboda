# Checks the Godot version, then runs all headless tests. Exit code 0 = all passed.
$root = Split-Path -Parent $PSScriptRoot
& "$PSScriptRoot/check-godot.ps1"
if (-not $?) { exit 1 }
$bin = if ($env:GODOT) { $env:GODOT } else { "godot" }
# Piping makes PowerShell wait for the windowed Godot binary and show its output.
& $bin --headless --path $root --script res://tests/run.gd | Out-Host
exit $LASTEXITCODE
