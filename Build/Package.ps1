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
$ZipName = "SuburbanWarfare-Win64-v0.14.0"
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
    $Elapsed = [Diagnostics.Stopwatch]::StartNew()
    while (!$Process.WaitForExit(3000)) {
        if (Test-Path $Log) {
            $Last = Get-Content $Log -Tail 2
            Write-Host $Last
            if (Select-String -Path $Log -Pattern 'ERROR: Failed to create|ERROR: Unable to initialize|^SCRIPT ERROR' -Quiet) {
                $Process.Kill()
                Get-Content $Log | Write-Host
                throw "Runtime error in $Test"
            }
        }
        if ($Elapsed.Elapsed.TotalSeconds -gt 480) { $Process.Kill(); throw "Test timed out" }
    }
    Assert-Log $Log $Token
    if ($Process.ExitCode -ne 0) { throw "Game exit $($Process.ExitCode)" }
}
& $Tool --headless --path $ProjectRoot --import 2>&1 | Tee-Object "$Scratch/import.log"
if ($LASTEXITCODE) { throw 'Project import failed' }
& $Tool --headless --path $ProjectRoot --fixed-fps 60 --script Build/InputTests.gd 2>&1 | Tee-Object "$Scratch/input.log"
if ($LASTEXITCODE) { throw 'Input tests failed' }
Assert-Log "$Scratch/input.log" 'INTEGRATION_ERRORS 0'
& $Tool --headless --path $ProjectRoot --fixed-fps 60 --script Build/MotionTests.gd 2>&1 | Tee-Object "$Scratch/motion.log"
if ($LASTEXITCODE) { throw 'Movement tests failed' }
Assert-Log "$Scratch/motion.log" 'MOTION_CHECKS 27 errors=0'
& $Tool --headless --path $ProjectRoot --fixed-fps 60 --script Build/FeedbackTests.gd 2>&1 | Tee-Object "$Scratch/feedback.log"
if ($LASTEXITCODE) { throw 'Combat feedback tests failed' }
Assert-Log "$Scratch/feedback.log" 'FEEDBACK_CHECKS 47 errors=0'
& $Tool --headless --path $ProjectRoot --fixed-fps 60 --script Build/GameplayTests.gd 2>&1 | Tee-Object "$Scratch/gameplay.log"
if ($LASTEXITCODE) { throw 'Gameplay checks failed' }
Assert-Log "$Scratch/gameplay.log" 'GAMEPLAY_CHECKS 76 errors=0'
& $Tool --headless --path $ProjectRoot --fixed-fps 60 --script Build/AgentTests.gd 2>&1 | Tee-Object "$Scratch/agents.log"
if ($LASTEXITCODE) { throw 'Agent tests failed' }
Assert-Log "$Scratch/agents.log" 'AGENT_CHECKS 35 errors=0'
& $Tool --headless --path $ProjectRoot --fixed-fps 60 --script Build/PolishTests.gd 2>&1 | Tee-Object "$Scratch/polish.log"
if ($LASTEXITCODE) { throw 'Polish tests failed' }
Assert-Log "$Scratch/polish.log" 'POLISH errors=0'
& $Tool --headless --path $ProjectRoot --fixed-fps 60 --script Build/TuningBench.gd 2>&1 | Tee-Object "$Scratch/tuning.log"
if ($LASTEXITCODE) { throw 'Tuning bench failed' }
Assert-Log "$Scratch/tuning.log" 'BENCH errors=0'
& $Tool --headless --path $ProjectRoot --fixed-fps 60 --script Build/ViewTests.gd 2>&1 | Tee-Object "$Scratch/view.log"
if ($LASTEXITCODE) { throw 'First person pose tests failed' }
Assert-Log "$Scratch/view.log" 'VIEW_SAMPLES 17800 errors=0'
& $Tool --headless --path $ProjectRoot --fixed-fps 60 --script Build/CareerTests.gd 2>&1 | Tee-Object "$Scratch/career.log"
if ($LASTEXITCODE -ne 0) { throw "Career tests failed" }
Assert-Log "$Scratch/career.log" 'CAREER_CHECKS 21 errors=0'
& $Tool --headless --path $ProjectRoot --fixed-fps 60 --script Build/RifleTests.gd 2>&1 | Tee-Object "$Scratch/rig.log"
if ($LASTEXITCODE) { throw "Rifle preview tests failed" }
Assert-Log "$Scratch/rig.log" 'RIFLE_CHECKS 34 errors=0'
& $Tool --headless --path $ProjectRoot --fixed-fps 60 --script Build/DistrictTests.gd 2>&1 | Tee-Object "$Scratch/district.log"
if ($LASTEXITCODE) { throw 'District traversal failed' }
Assert-Log "$Scratch/district.log" 'passed / 0 failed'
& $Tool --headless --path $ProjectRoot "--export-$Configuration" "Windows Desktop" "$Player/SuburbanWarfare.exe" 2>&1 | Tee-Object "$Scratch/export.log"
if ($LASTEXITCODE -or !(Test-Path "$Player/SuburbanWarfare.pck")) { throw "Package failed" }
foreach ($Log in "import","export") {
    if (Select-String -Path "$Scratch/$Log.log" -Pattern 'SCRIPT ERROR|^ERROR:' -Quiet) { throw "$Log errors" }
}
Copy-Item "$ProjectRoot/Docs" -Destination "$Player/Docs" -Recurse
Get-ChildItem "$Player/Docs" -Recurse -Force -Filter .gdignore | Remove-Item
Copy-Item "$ProjectRoot/PLAY.txt" $Player
Compress-Archive -Path $Player -DestinationPath $Zip -CompressionLevel Optimal -Force
$Hash = (Get-FileHash $Zip -Algorithm SHA256).Hash.ToLower()
"$Hash  $ZipName.zip" | Set-Content "$Zip.sha256" -Encoding ascii
Write-Host "SHA256 $Hash"
Expand-Archive $Zip -DestinationPath "$Scratch/Fresh install"
$Dir = "$Scratch/Fresh install/SuburbanWarfare"
Test-Game $Dir '--headless --fixed-fps 60' 'trials' 'CHECKS_DONE errors=0'
if ($RenderTest) {
    # Use the packaged ANGLE driver on the GPU-less runner.
    $env:SW_CAPTURE_DIR = (New-Item -ItemType Directory -Force "$Root/review").FullName
    Test-Game $Dir '--audio-driver Dummy --rendering-driver opengl3_angle' 'captures' 'CAPTURES_DONE'
    foreach ($Scene in "Main","Career","Selector","Radio","Preview","Lobby","FreeRoam","Camera","Footwork","Running","Slide","Vault","Lake","Roster","Portrait","Sprint","Classes","Materials","Settings","Intro","Street","Inspect","Aim","SightKick","Lethal","Observer","Feedback","Release","Exchange","Return","Reach","SlideBack","SlideReturn","Kick","Flinch","Critical","Kitchen","Lots","Grove","Sunbreak","Workshop","Porch","Library","Landing","Pause","Results") {
        if (!(Test-Path "$env:SW_CAPTURE_DIR/$Scene.png")) { throw "Missing review frame $Scene" }
    }
}
