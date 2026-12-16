param([string]$EngineRoot)
$ErrorActionPreference = 'Stop'
$Tool = Join-Path $EngineRoot 'Godot_v4.7.2-stable_win64_console.exe'
$Output = New-Item -ItemType Directory -Force "$PSScriptRoot/../Artifacts/out"
& $Tool --version | Tee-Object "$Output/version.txt"
if ($LASTEXITCODE) { throw "Windows engine failed to launch" }
Copy-Item "$env:APPDATA/Godot/export_templates/4.7.2.stable/windows_release_x86_64.exe" $Output
