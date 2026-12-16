param([string]$EngineRoot = "$env:RUNNER_TEMP/godot")
$ErrorActionPreference = 'Stop'
New-Item -ItemType Directory -Force $EngineRoot | Out-Null
function Get-VerifiedFile($Name, $Digest) {
    $Path = Join-Path $EngineRoot $Name
    curl.exe -fsSL --retry 3 "https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable/$Name" -o $Path
    if ($LASTEXITCODE -ne 0 -or (Get-FileHash $Path).Hash -ne $Digest) { throw "Download or digest failed for $Name" }
    return $Path
}
$Editor = Get-VerifiedFile 'Godot_v4.7.2-stable_win64.exe.zip' '731980f9608d61333e5baf54a2ef17210acc7a538446c0cb9969f002aca1e953'
Expand-Archive $Editor -DestinationPath $EngineRoot -Force
$Templates = Get-VerifiedFile 'Godot_v4.7.2-stable_export_templates.tpz' 'f298490b8d44d934be425a5a65a51bf15f422428b229a06a6e11d9ffea248011'
$Dest = "$env:APPDATA/Godot/export_templates/4.7.2.stable"
New-Item -ItemType Directory -Force $Dest | Out-Null
tar.exe -xf $Templates -C $Dest --strip-components 1 templates/windows_release_x86_64.exe templates/windows_debug_x86_64.exe templates/version.txt templates/libEGL.x86_64.dll templates/libGLESv2.x86_64.dll
if ($LASTEXITCODE) { throw "Template extraction failed" }
