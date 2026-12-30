<#
  Wuppo 20-Boss Unattended Dual-Instance PATROL Runner
  Supported -Boss targets (room name, comma-separated list, 1..20 index, or "ALL"):
    1  = rm_9_13      (#4  Blafknoft / 巨岩怪)
    2  = rm_15_12     (#1  Fishyboss / 沼跃鱼)
    3  = rm_18_9      (#2  SpierBlione / 花狮王)
    4  = rm_19_12     (#3  Blendbjick / 巨灵板)
    5  = rm_13_12     (#5  KingCone / 甜筒怪)
    6  = rm_11_8      (#6  Dustboss / 污妖王)
    7  = rm_2_12      (#7  Stoplight / 红绿灯)
    8  = rm_8_205     (#8  Murk / 大锅怪)
    9  = rm_24_399    (#9  Vermin / 虫灾)
    10 = rm_18_404    (#10 Breevis / 海底克涅维斯)
    11 = rm_44_395    (#14 FnakFriends / 友人团)
    12 = rm_42_402    (#11 BibFnakkers / 双煞)
    13 = rm_45_398    (#12 ChurchFnak / 教堂鼓圈)
    14 = rm_43_394    (#13 Chefnaquer / 大厨)
    15 = rm_39_402    (#15 Bankkrent P1 / 班克伦特1)
    16 = rm_1002_8    (#16 Bankkrent P2 / 最终Boss)
    17 = rm_22_12     (#17 FishybossEast / 东侧沼跃鱼)
    18 = rm_38_402    (#18 BibFnakkersAlt / 主厨后石板双煞)
    19 = rm_11_8_bram (#19 BramFight / 布拉姆切磋战)
    20 = rm_dream     (#20 Harft / 梦境哈夫特)
#>
param(
    [string]$Boss = "rm_9_13",
    [int]$TimeoutSec = 90,
    [int]$Port = 25777,
    [switch]$Unmute,
    [int]$HostSave = 1,
    [int]$ClientSave = 2,
    [string]$GameDir = "E:\SteamLibrary\steamapps\common\Wuppo"
)

$ErrorActionPreference = "Stop"
$exePath = Join-Path $GameDir "Wuppo.exe"
if (-not (Test-Path $exePath)) {
    throw "Wuppo.exe not found at: $exePath"
}

$appIdFile = Join-Path $GameDir "steam_appid.txt"
if (-not (Test-Path $appIdFile)) {
    Set-Content -Path $appIdFile -Value "400630" -Encoding ASCII -NoNewline
}

$logDir = Join-Path $env:LOCALAPPDATA "Wuppo"
if (-not (Test-Path $logDir)) {
    New-Item -ItemType Directory -Path $logDir -Force | Out-Null
}

# Stop any lingering Wuppo instances before unattended patrol
$existingProcs = Get-Process -Name "Wuppo" -ErrorAction SilentlyContinue
if ($existingProcs) {
    Write-Host "[AutoTest] Stopping $($existingProcs.Count) existing Wuppo.exe process(es)..." -ForegroundColor Yellow
    $existingProcs | Stop-Process -Force -ErrorAction SilentlyContinue
    Start-Sleep -Milliseconds 800
}

$reportMain   = Join-Path $logDir "coop_autotest_report.log"
$reportHost   = Join-Path $logDir "coop_autotest_report_HOST.log"
$reportClient = Join-Path $logDir "coop_autotest_report_CLIENT.log"
$hostLog      = Join-Path $logDir "coop_debug_P1_host.log"
$clientLog    = Join-Path $logDir "coop_debug_P2_client.log"

foreach ($rf in @($reportMain, $reportHost, $reportClient)) {
    if (Test-Path $rf) {
        Remove-Item $rf -Force -ErrorAction SilentlyContinue
    }
}

$muteVal = if ($Unmute) { "0" } else { "1" }
Write-Host "========================================================================" -ForegroundColor Cyan
Write-Host "[Wuppo Dual-Instance PATROL] Boss=$Boss | Port=$Port | Mute=$muteVal | Timeout=${TimeoutSec}s" -ForegroundColor Cyan
Write-Host "========================================================================" -ForegroundColor Cyan

function Start-WuppoAutoInstance {
    param(
        [string]$Role,
        [int]$SaveSlot
    )
    $prevRole = $env:WUPPO_AUTOTEST_ROLE
    $prevMode = $env:WUPPO_AUTOTEST_MODE
    $prevBoss = $env:WUPPO_AUTOTEST_BOSS
    $prevSave = $env:WUPPO_AUTOTEST_SAVE
    $prevPort = $env:WUPPO_AUTOTEST_PORT
    $prevMute = $env:WUPPO_AUTOTEST_MUTE
    try {
        $env:WUPPO_AUTOTEST_ROLE = $Role
        $env:WUPPO_AUTOTEST_MODE = "PATROL"
        $env:WUPPO_AUTOTEST_BOSS = $Boss
        $env:WUPPO_AUTOTEST_SAVE = "$SaveSlot"
        $env:WUPPO_AUTOTEST_PORT = "$Port"
        $env:WUPPO_AUTOTEST_MUTE = $muteVal
        # IMPORTANT: Never use -WindowStyle Minimized so GMS2 Step/Draw/Audio loop ticks normally
        return Start-Process -FilePath $exePath -WorkingDirectory $GameDir -PassThru
    }
    finally {
        $env:WUPPO_AUTOTEST_ROLE = $prevRole
        $env:WUPPO_AUTOTEST_MODE = $prevMode
        $env:WUPPO_AUTOTEST_BOSS = $prevBoss
        $env:WUPPO_AUTOTEST_SAVE = $prevSave
        $env:WUPPO_AUTOTEST_PORT = $prevPort
        $env:WUPPO_AUTOTEST_MUTE = $prevMute
    }
}

$hostProc = Start-WuppoAutoInstance -Role "HOST" -SaveSlot $HostSave
Write-Host "[AutoTest] Launched HOST   (PID=$($hostProc.Id), Save=$HostSave)" -ForegroundColor Green
Start-Sleep -Milliseconds 1500
$clientProc = Start-WuppoAutoInstance -Role "CLIENT" -SaveSlot $ClientSave
Write-Host "[AutoTest] Launched CLIENT (PID=$($clientProc.Id), Save=$ClientSave)" -ForegroundColor Green

$sw = [System.Diagnostics.Stopwatch]::StartNew()
$timedOut = $false
while (-not $hostProc.HasExited -or -not $clientProc.HasExited) {
    if ($sw.Elapsed.TotalSeconds -ge $TimeoutSec) {
        $timedOut = $true
        break
    }
    Start-Sleep -Milliseconds 500
}
$sw.Stop()

if ($timedOut) {
    Write-Host "[AutoTest] TIMEOUT after ${TimeoutSec}s! Killing remaining Wuppo processes..." -ForegroundColor Red
    foreach ($p in @($hostProc, $clientProc)) {
        if (-not $p.HasExited) {
            Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue
        }
    }
    Start-Sleep -Milliseconds 400
}

# Consolidate role-specific reports into coop_autotest_report.log (eliminates any concurrent append race)
$mergedLines = New-Object System.Collections.Generic.List[string]
$seenSet = New-Object System.Collections.Generic.HashSet[string]
foreach ($rf in @($reportMain, $reportHost, $reportClient)) {
    if (Test-Path $rf) {
        foreach ($ln in (Get-Content -Path $rf -Encoding UTF8)) {
            $trimLn = $ln.Trim()
            if ($trimLn.Length -gt 0 -and $seenSet.Add($trimLn)) {
                $mergedLines.Add($trimLn)
            }
        }
    }
}
if ($mergedLines.Count -gt 0) {
    Set-Content -Path $reportMain -Value $mergedLines -Encoding UTF8
}

Write-Host ""
Write-Host "--- Consolidated Patrol Report ($reportMain) ---" -ForegroundColor Cyan
$resultRows = @()
foreach ($ln in $mergedLines) {
    $color = if ($ln -match "status=FAIL") { "Red" } elseif ($ln -match "status=PASS") { "Green" } else { "Gray" }
    Write-Host "  $ln" -ForegroundColor $color
    if ($ln -match "\[AUTOTEST_BOSS_RESULT\]\s+rm=(\S+)\s+role=(\S+)\s+status=(\S+)\s+wake_ok=(\d+)\s+bosshp_ok=(\d+)\s+dmg_sync_ok=(\d+)\s+clear_ok=(\d+)\s+bgm_ok=(\d+)\s+buzz_cnt=(\d+)\s+bgm_restart_cnt=(\d+)\s+exc_cnt=(\d+)") {
        $resultRows += [PSCustomObject]@{
            Room       = $Matches[1]
            Role       = $Matches[2]
            Status     = $Matches[3]
            Wake       = [int]$Matches[4]
            BossHP     = [int]$Matches[5]
            DmgSync    = [int]$Matches[6]
            Clear      = [int]$Matches[7]
            BGM        = [int]$Matches[8]
            BuzzCnt    = [int]$Matches[9]
            BgmRestart = [int]$Matches[10]
            ExcCnt     = [int]$Matches[11]
        }
    }
}

if ($resultRows.Count -gt 0) {
    Write-Host ""
    Write-Host "--- Summary Table ---" -ForegroundColor Cyan
    $resultRows | Format-Table -AutoSize | Out-String | Write-Host
}

$logIssues = New-Object System.Collections.Generic.List[string]
foreach ($pair in @(
    @{ Label = "HOST(P1)"; Path = $hostLog },
    @{ Label = "CLIENT(P2)"; Path = $clientLog }
)) {
    $lp = $pair.Path
    $lbl = $pair.Label
    if (-not (Test-Path $lp)) {
        $logIssues.Add("${lbl}: session log file missing ($lp)")
        continue
    }
    $lines = Get-Content -Path $lp -Encoding UTF8
    $excLines  = @($lines | Where-Object { $_ -match "\[UNHANDLED_EXCEPTION\]" })
    $buzzLines = @($lines | Where-Object { $_ -match "\[AUDIO_RADAR_BUZZ\]" })
    $rstLines  = @($lines | Where-Object { $_ -match "RESTART_DETECTED=1" })
    $hbLines   = @($lines | Where-Object { $_ -match "\[AUDIO_RADAR_HB\]" })

    Write-Host "[LogAudit] $lbl | HB=$($hbLines.Count) | BUZZ=$($buzzLines.Count) | BGM_RESTART=$($rstLines.Count) | EXC=$($excLines.Count)" -ForegroundColor $(if (($excLines.Count + $buzzLines.Count + $rstLines.Count) -eq 0) { "Green" } else { "Red" })
    foreach ($hb in ($hbLines | Select-Object -Last 3)) {
        Write-Host "    $hb" -ForegroundColor DarkGray
    }
    foreach ($bad in ($excLines + $buzzLines + $rstLines)) {
        $logIssues.Add("${lbl}: $bad")
    }
}

$hasHostResult   = @($resultRows | Where-Object { $_.Role -eq "HOST" }).Count -gt 0
$hasClientResult = @($resultRows | Where-Object { $_.Role -eq "CLIENT" }).Count -gt 0
$anyRowFailed    = @($resultRows | Where-Object { $_.Status -ne "PASS" }).Count -gt 0
$hasDoneHost     = @($mergedLines | Where-Object { $_ -match "\[AUTOTEST_DONE\]\s+role=HOST" }).Count -gt 0
$hasDoneClient   = @($mergedLines | Where-Object { $_ -match "\[AUTOTEST_DONE\]\s+role=CLIENT" }).Count -gt 0

$overallPass = (-not $timedOut) -and $hasHostResult -and $hasClientResult -and $hasDoneHost -and $hasDoneClient -and (-not $anyRowFailed) -and ($logIssues.Count -eq 0)

Write-Host ""
if ($overallPass) {
    Write-Host ("========================================================================") -ForegroundColor Green
    Write-Host ("[PATROL VERDICT] PASS ({0:N1}s) - Dual-instance sync & audio clean!" -f $sw.Elapsed.TotalSeconds) -ForegroundColor Green
    Write-Host ("========================================================================") -ForegroundColor Green
    exit 0
}
else {
    Write-Host ("========================================================================") -ForegroundColor Red
    Write-Host ("[PATROL VERDICT] FAIL ({0:N1}s)" -f $sw.Elapsed.TotalSeconds) -ForegroundColor Red
    if ($timedOut) { Write-Host "  - Timed out after ${TimeoutSec}s" -ForegroundColor Red }
    if (-not $hasHostResult -or -not $hasDoneHost) { Write-Host "  - Missing HOST completion/result row" -ForegroundColor Red }
    if (-not $hasClientResult -or -not $hasDoneClient) { Write-Host "  - Missing CLIENT completion/result row" -ForegroundColor Red }
    foreach ($iss in $logIssues) {
        Write-Host "  - $iss" -ForegroundColor Red
    }
    Write-Host ("========================================================================") -ForegroundColor Red
    exit 1
}
