[CmdletBinding()]
param(
  [Parameter(Mandatory=$true)][string]$EngineRoot,
  [string]$ProjectRoot = (Resolve-Path "$PSScriptRoot/..").Path,
  [string]$Output = "$PSScriptRoot/../Artifacts",
  [ValidateSet("release","debug")][string]$Configuration = "release",
  [switch]$RenderTest
)
$ErrorActionPreference = 'Stop'
$Tool = Join-Path $EngineRoot 'Godot_v4.7.2-stable_win64_console.exe'
$Version = (& $Tool --version | Out-String).Trim()
if ($LASTEXITCODE -ne 0 -or $Version -notlike "4.7.2.stable.official.ed1daf0bf*") { throw "Unexpected Godot build $Version" }
$Root = (New-Item -ItemType Directory -Force $Output).FullName
$Scratch = (New-Item -ItemType Directory -Force "$Root/test $([guid]::NewGuid())").FullName
$Player = (New-Item -ItemType Directory -Force "$Scratch/SuburbanWarfare").FullName
$Out = (New-Item -ItemType Directory -Force "$Root/out").FullName
$ZipName = "SuburbanWarfare-Win64-v0.2.0"
if ($Configuration -eq 'debug') { $ZipName += '-debug' }
$Zip = "$Out/$ZipName.zip"
function Assert-Log($File, $Token) {
    if (!(Test-Path $File)) { throw "Missing log $File" }
    Get-Content $File | Write-Host
    if ((Select-String -Path $File -Pattern 'SCRIPT ERROR|^ERROR:' -Quiet) -or !(Select-String -Path $File -SimpleMatch $Token -Quiet)) { throw "Check failed. See $File" }
}
function Test-Game($Dir, $Flags, $Test, $Token) {
    $Log = "$Scratch/$Test.log"
    $Params = "$Flags --log-file `"$Log`" -- --$Test"
    $Process = Start-Process -FilePath "$Dir/SuburbanWarfare.exe" -WorkingDirectory $Dir -ArgumentList $Params -PassThru
    if (!$Process.WaitForExit(240000)) { $Process.Kill(); throw "Test timed out" }
    Assert-Log $Log $Token
    if ($Process.ExitCode -ne 0) { throw "Game exit $($Process.ExitCode)" }
}
& $Tool --headless --path $ProjectRoot --import 2>&1 | Tee-Object "$Scratch/import.log"
if ($LASTEXITCODE) { throw 'Project import failed' }
& $Tool --headless --path $ProjectRoot "--export-$Configuration" "Windows Desktop" "$Player/SuburbanWarfare.exe" 2>&1 | Tee-Object "$Scratch/export.log"
if ($LASTEXITCODE -or !(Test-Path "$Player/SuburbanWarfare.pck")) { throw "Package failed" }
foreach ($Log in "import","export") {
    if (Select-String -Path "$Scratch/$Log.log" -Pattern 'SCRIPT ERROR|^ERROR:' -Quiet) { throw "$Log errors" }
}
Copy-Item "$ProjectRoot/Docs" -Destination "$Player/Docs" -Recurse
Copy-Item "$ProjectRoot/PLAY.txt" $Player
Compress-Archive -Path $Player -DestinationPath $Zip -CompressionLevel Optimal -Force
$Hash = (Get-FileHash $Zip -Algorithm SHA256).Hash.ToLower()
"$Hash  $ZipName.zip" | Set-Content "$Zip.sha256" -Encoding ascii
Write-Host "SHA256 $Hash"
Expand-Archive $Zip -DestinationPath "$Scratch/Fresh install"
$Dir = "$Scratch/Fresh install/SuburbanWarfare"
Test-Game $Dir '--headless --fixed-fps 60' 'trials' 'CHECKS_DONE errors=0'
if ($RenderTest) {
    # CI workers lack a desktop graphics card. Use software GL in a separate test copy only.
    $Mesa = "$Scratch/mesa.7z"
    curl.exe -fsSL --retry 3 "https://github.com/pal1000/mesa-dist-win/releases/download/26.3.1/mesa3d-26.3.1-release-msvc.7z" -o $Mesa
    if ($LASTEXITCODE -or (Get-FileHash $Mesa).Hash -ne '64e84cf13d67dd354640bf443ed0445e6a83afd06a5729f0750b3744d633b3f1') { throw "Mesa verification failed" }
    7z x $Mesa "-o$Scratch/Mesa" -y 'x64/*' | Out-Null
    if ($LASTEXITCODE -or !(Test-Path "$Scratch/Mesa/x64/opengl32.dll")) { throw "Mesa setup failed" }
    Copy-Item "$Scratch/Mesa/x64/*.dll" $Dir
    $env:SW_CAPTURE_DIR = (New-Item -ItemType Directory -Force "$Root/review").FullName
    Test-Game $Dir '--audio-driver Dummy --rendering-driver opengl3' 'captures' 'CAPTURES_DONE'
    if (!(Test-Path "$env:SW_CAPTURE_DIR/Street.png")) { throw "Missing review frame" }
}
