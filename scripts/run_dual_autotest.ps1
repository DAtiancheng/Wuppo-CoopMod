<#
  Wuppo Unattended Dual-Instance Automated Regression Suite (PATROL / CORE / FULL)
  -Mode PATROL : 20-Boss & side-fight wake / damage-sync / clear / audio-radar patrol
  -Mode CORE   : 10 non-Boss & cross-module core mechanism tests (CORE_01..CORE_10) + port-shift & legacy-pver precheck
  -Mode FULL   : Runs CORE (10 items) + PATROL -Boss ALL (20 fights) = 30-item end-to-end regression
#>
param(
    [ValidateSet("PATROL", "CORE", "FULL")]
    [string]$Mode = "PATROL",
    [string]$Boss = "rm_9_13",
    [int]$TimeoutSec = 90,
    [int]$Port = 25777,
    [switch]$Unmute,
    [int]$HostSave = 1,
    [int]$ClientSave = 2,
    [string]$GameDir = "E:\SteamLibrary\steamapps\common\Wuppo"
)

$ErrorActionPreference = "Stop"
$script:BoundBossExplicit = $PSBoundParameters.ContainsKey("Boss")
$script:BoundTimeoutExplicit = $PSBoundParameters.ContainsKey("TimeoutSec")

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

$muteVal = if ($Unmute) { "0" } else { "1" }

function Stop-AllWuppoInstances {
    $existingProcs = Get-Process -Name "Wuppo" -ErrorAction SilentlyContinue
    if ($existingProcs) {
        Write-Host "[AutoTest] Stopping $($existingProcs.Count) existing Wuppo.exe process(es)..." -ForegroundColor Yellow
        $existingProcs | Stop-Process -Force -ErrorAction SilentlyContinue
        Start-Sleep -Milliseconds 800
    }
}

function Start-WuppoAutoInstance {
    param(
        [string]$Role,
        [string]$RunMode,
        [string]$RunBoss,
        [int]$SaveSlot,
        [int]$ConnectPort
    )
    $prevRole = $env:WUPPO_AUTOTEST_ROLE
    $prevMode = $env:WUPPO_AUTOTEST_MODE
    $prevBoss = $env:WUPPO_AUTOTEST_BOSS
    $prevSave = $env:WUPPO_AUTOTEST_SAVE
    $prevPort = $env:WUPPO_AUTOTEST_PORT
    $prevMute = $env:WUPPO_AUTOTEST_MUTE
    try {
        $env:WUPPO_AUTOTEST_ROLE = $Role
        $env:WUPPO_AUTOTEST_MODE = $RunMode
        $env:WUPPO_AUTOTEST_BOSS = $RunBoss
        $env:WUPPO_AUTOTEST_SAVE = "$SaveSlot"
        $env:WUPPO_AUTOTEST_PORT = "$ConnectPort"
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

function Find-BytePattern {
    param(
        [byte[]]$Data,
        [int]$Count,
        [byte[]]$Pattern
    )
    $limit = $Count - $Pattern.Length
    for ($i = 0; $i -le $limit; $i++) {
        $ok = $true
        for ($j = 0; $j -lt $Pattern.Length; $j++) {
            if ($Data[$i + $j] -ne $Pattern[$j]) {
                $ok = $false
                break
            }
        }
        if ($ok) { return $i }
    }
    return -1
}

function Invoke-DualAutotestSingleMode {
    param(
        [string]$RunMode,
        [string]$RunBoss,
        [int]$RunTimeoutSec
    )

    Stop-AllWuppoInstances

    $reportMain   = Join-Path $logDir "coop_autotest_report.log"
    $reportHost   = Join-Path $logDir "coop_autotest_report_HOST.log"
    $reportClient = Join-Path $logDir "coop_autotest_report_CLIENT.log"
    $syncHost     = Join-Path $logDir "coop_autotest_sync_HOST.tmp"
    $syncClient   = Join-Path $logDir "coop_autotest_sync_CLIENT.tmp"
    $hostLog      = Join-Path $logDir "coop_debug_P1_host.log"
    $clientLog    = Join-Path $logDir "coop_debug_P2_client.log"

    foreach ($rf in @($reportMain, $reportHost, $reportClient, $syncHost, $syncClient, $hostLog, $clientLog)) {
        if (Test-Path $rf) {
            Remove-Item $rf -Force -ErrorAction SilentlyContinue
        }
    }

    Write-Host "========================================================================" -ForegroundColor Cyan
    if ($RunMode -eq "CORE") {
        Write-Host "[Wuppo Dual-Instance CORE] 10 Core Suites + Net Precheck | BasePort=$Port | Mute=$muteVal | Timeout=${RunTimeoutSec}s" -ForegroundColor Cyan
    }
    else {
        Write-Host "[Wuppo Dual-Instance PATROL] Boss=$RunBoss | Port=$Port | Mute=$muteVal | Timeout=${RunTimeoutSec}s" -ForegroundColor Cyan
    }
    Write-Host "========================================================================" -ForegroundColor Cyan

    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $clientConnectPort = $Port
    $precheckLine = ""
    $precheckOk = $true
    $hostProc = $null
    $clientProc = $null

    if ($RunMode -eq "CORE") {
        $tcpBlocker = $null
        $udpBlocker = $null
        $boundPort = -1
        $cfgPort = -1
        $portShiftOk = $false
        $gotKick254 = $false
        $hostRejectedLogOk = $false
        try {
            $tcpBlocker = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Any, $Port)
            $tcpBlocker.Server.ExclusiveAddressUse = $true
            $tcpBlocker.Start()

            $udpBlocker = New-Object System.Net.Sockets.UdpClient
            $udpBlocker.Client.ExclusiveAddressUse = $true
            $udpBlocker.Client.Bind((New-Object System.Net.IPEndPoint([System.Net.IPAddress]::Any, $Port)))
            Write-Host "[PreCheck] Temporarily occupied TCP+UDP port $Port to test HOST auto-shift -> $($Port + 1)..." -ForegroundColor Yellow

            $hostProc = Start-WuppoAutoInstance -Role "HOST" -RunMode "CORE" -RunBoss $RunBoss -SaveSlot $HostSave -ConnectPort $Port
            Write-Host "[AutoTest] Launched HOST   (PID=$($hostProc.Id), Save=$HostSave, PreferredPort=$Port)" -ForegroundColor Green

            $waitHostSw = [System.Diagnostics.Stopwatch]::StartNew()
            while ($waitHostSw.Elapsed.TotalSeconds -lt 30 -and (-not $hostProc.HasExited)) {
                if (Test-Path $hostLog) {
                    $rawH = Get-Content -Path $hostLog -Raw -Encoding UTF8 -ErrorAction SilentlyContinue
                    if ($rawH -match "\[Host\] Hosting started on port (\d+) \(cfg=(\d+)\)") {
                        $boundPort = [int]$Matches[1]
                        $cfgPort = [int]$Matches[2]
                        break
                    }
                }
                Start-Sleep -Milliseconds 200
            }
        }
        finally {
            if ($null -ne $tcpBlocker) {
                try { $tcpBlocker.Stop() } catch {}
            }
            if ($null -ne $udpBlocker) {
                try { $udpBlocker.Close() } catch {}
            }
        }

        if ($boundPort -eq ($Port + 1) -and $cfgPort -eq $Port) {
            $portShiftOk = $true
            $clientConnectPort = $boundPort
            Write-Host "[PreCheck] PASS: HOST detected busy port $Port and auto-bound port $boundPort!" -ForegroundColor Green
        }
        else {
            $precheckOk = $false
            if ($boundPort -gt 0) { $clientConnectPort = $boundPort }
            Write-Host "[PreCheck] FAIL: Expected HOST port auto-shift $Port -> $($Port + 1), actual bound=$boundPort cfg=$cfgPort" -ForegroundColor Red
        }

        if ($boundPort -le 0 -or $hostProc.HasExited) {
            $precheckOk = $false
        }

        $clientProc = Start-WuppoAutoInstance -Role "CLIENT" -RunMode "CORE" -RunBoss $RunBoss -SaveSlot $ClientSave -ConnectPort $clientConnectPort
        Write-Host "[AutoTest] Launched CLIENT (PID=$($clientProc.Id), Save=$ClientSave, ConnectPort=$clientConnectPort; runs native OldV1 pver=1 -> pkt=7,who=254 kick probe before P2 join)" -ForegroundColor Green
    }
    else {
        $hostProc = Start-WuppoAutoInstance -Role "HOST" -RunMode "PATROL" -RunBoss $RunBoss -SaveSlot $HostSave -ConnectPort $Port
        Write-Host "[AutoTest] Launched HOST   (PID=$($hostProc.Id), Save=$HostSave)" -ForegroundColor Green
        Start-Sleep -Milliseconds 1500
        $clientProc = Start-WuppoAutoInstance -Role "CLIENT" -RunMode "PATROL" -RunBoss $RunBoss -SaveSlot $ClientSave -ConnectPort $Port
        Write-Host "[AutoTest] Launched CLIENT (PID=$($clientProc.Id), Save=$ClientSave)" -ForegroundColor Green
    }

    $timedOut = $false
    while (-not $hostProc.HasExited -or -not $clientProc.HasExited) {
        if ($sw.Elapsed.TotalSeconds -ge $RunTimeoutSec) {
            $timedOut = $true
            break
        }
        Start-Sleep -Milliseconds 500
    }
    $sw.Stop()

    if ($timedOut) {
        Write-Host "[AutoTest] TIMEOUT after ${RunTimeoutSec}s! Killing remaining Wuppo processes..." -ForegroundColor Red
        foreach ($p in @($hostProc, $clientProc)) {
            if ($null -ne $p -and (-not $p.HasExited)) {
                Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue
            }
        }
        Start-Sleep -Milliseconds 400
    }

    foreach ($sf in @($syncHost, $syncClient)) {
        if (Test-Path $sf) {
            Remove-Item $sf -Force -ErrorAction SilentlyContinue
        }
    }

    $mergedLines = New-Object System.Collections.Generic.List[string]
    $seenSet = New-Object System.Collections.Generic.HashSet[string]

    if ($RunMode -eq "CORE") {
        $rawHostEnd = if (Test-Path $hostLog) { Get-Content -Path $hostLog -Raw -Encoding UTF8 -ErrorAction SilentlyContinue } else { "" }
        $rawCliEnd  = if (Test-Path $clientLog) { Get-Content -Path $clientLog -Raw -Encoding UTF8 -ErrorAction SilentlyContinue } else { "" }
        $hostRejectedLogOk = ($rawHostEnd -match "Rejected client on P2 \(OldV1\): protocol v1 != v2")
        $clientKickRxOk    = ($rawCliEnd -match "legacy_kick_254_rx=1")
        $gotKick254        = ($hostRejectedLogOk -and $clientKickRxOk)
        $slot2Recycled     = ($rawHostEnd -match "Client P2 \(AutoP2\) joined") -and ($rawCliEnd -match "role=CLIENT joined_as_P2")
        if ((-not $portShiftOk) -or (-not $gotKick254) -or (-not $slot2Recycled)) {
            $precheckOk = $false
        }
        $preStatus = if ($precheckOk) { "PASS" } else { "FAIL" }
        $precheckLine = "[AUTOTEST_PRECHECK] status=$preStatus port_shift=${Port}->${clientConnectPort} port_shift_ok=$([int]$portShiftOk) legacy_kick_pkt7_254=$([int]$gotKick254) slot2_recycled=$([int]$slot2Recycled)"
        [void]$seenSet.Add($precheckLine)
        $mergedLines.Add($precheckLine)
    }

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
    Write-Host "--- Consolidated $RunMode Report ($reportMain) ---" -ForegroundColor Cyan
    $bossRows = @()
    $coreRows = @()
    foreach ($ln in $mergedLines) {
        $color = if ($ln -match "status=FAIL") { "Red" } elseif ($ln -match "status=PASS") { "Green" } else { "Gray" }
        Write-Host "  $ln" -ForegroundColor $color
        if ($ln -match "\[AUTOTEST_BOSS_RESULT\]\s+rm=(\S+)\s+role=(\S+)\s+status=(\S+)\s+wake_ok=(\d+)\s+bosshp_ok=(\d+)\s+dmg_sync_ok=(\d+)\s+clear_ok=(\d+)\s+bgm_ok=(\d+)\s+buzz_cnt=(\d+)\s+bgm_restart_cnt=(\d+)\s+exc_cnt=(\d+)") {
            $bossRows += [PSCustomObject]@{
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
        elseif ($ln -match "\[AUTOTEST_CORE_RESULT\]\s+case=(\S+)\s+role=(\S+)\s+status=(\S+)\s+detail=(.+)$") {
            $coreRows += [PSCustomObject]@{
                Case   = $Matches[1]
                Role   = $Matches[2]
                Status = $Matches[3]
                Detail = $Matches[4].Trim()
            }
        }
    }

    if ($RunMode -eq "CORE" -and $coreRows.Count -gt 0) {
        Write-Host ""
        Write-Host "--- CORE 10-Suite Summary Table ---" -ForegroundColor Cyan
        ($coreRows | Sort-Object Case, @{ Expression = { if ($_.Role -eq "HOST") { 0 } else { 1 } } } | Format-Table -AutoSize | Out-String) | Write-Host
    }
    elseif ($bossRows.Count -gt 0) {
        Write-Host ""
        Write-Host "--- Summary Table ---" -ForegroundColor Cyan
        $bossRows | Format-Table -AutoSize | Out-String | Write-Host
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

    $activeRows = if ($RunMode -eq "CORE") { $coreRows } else { $bossRows }
    $hostRows   = @($activeRows | Where-Object { $_.Role -eq "HOST" })
    $clientRows = @($activeRows | Where-Object { $_.Role -eq "CLIENT" })
    $expectedMinCount = if ($RunMode -eq "CORE") { 10 } else { 1 }
    $hasHostResult   = $hostRows.Count -ge $expectedMinCount
    $hasClientResult = $clientRows.Count -ge $expectedMinCount
    $anyRowFailed    = @($activeRows | Where-Object { $_.Status -ne "PASS" }).Count -gt 0
    $hasDoneHost     = @($mergedLines | Where-Object { $_ -match "\[AUTOTEST_DONE\]\s+role=HOST" }).Count -gt 0
    $hasDoneClient   = @($mergedLines | Where-Object { $_ -match "\[AUTOTEST_DONE\]\s+role=CLIENT" }).Count -gt 0

    $overallPass = (-not $timedOut) -and $precheckOk -and $hasHostResult -and $hasClientResult -and $hasDoneHost -and $hasDoneClient -and (-not $anyRowFailed) -and ($logIssues.Count -eq 0)

    Write-Host ""
    if ($overallPass) {
        Write-Host ("========================================================================") -ForegroundColor Green
        Write-Host ("[$RunMode VERDICT] PASS ({0:N1}s) - Dual-instance sync & audio clean!" -f $sw.Elapsed.TotalSeconds) -ForegroundColor Green
        Write-Host ("========================================================================") -ForegroundColor Green
        return $true
    }
    else {
        Write-Host ("========================================================================") -ForegroundColor Red
        Write-Host ("[$RunMode VERDICT] FAIL ({0:N1}s)" -f $sw.Elapsed.TotalSeconds) -ForegroundColor Red
        if ($timedOut) { Write-Host "  - Timed out after ${RunTimeoutSec}s" -ForegroundColor Red }
        if (-not $precheckOk) { Write-Host "  - External network boundary precheck failed ($precheckLine)" -ForegroundColor Red }
        if (-not $hasHostResult -or -not $hasDoneHost) { Write-Host "  - Missing HOST completion/result rows (count=$($hostRows.Count))" -ForegroundColor Red }
        if (-not $hasClientResult -or -not $hasDoneClient) { Write-Host "  - Missing CLIENT completion/result rows (count=$($clientRows.Count))" -ForegroundColor Red }
        foreach ($iss in $logIssues) {
            Write-Host "  - $iss" -ForegroundColor Red
        }
        Write-Host ("========================================================================") -ForegroundColor Red
        return $false
    }
}

if ($Mode -eq "FULL") {
    $coreTmo = if ($script:BoundTimeoutExplicit) { [Math]::Max($TimeoutSec, 240) } else { 240 }
    $patrolBoss = if ($script:BoundBossExplicit) { $Boss } else { "ALL" }
    $patrolTmo = if ($script:BoundTimeoutExplicit) { [Math]::Max($TimeoutSec, 780) } else { 780 }

    $okCore = Invoke-DualAutotestSingleMode -RunMode "CORE" -RunBoss $Boss -RunTimeoutSec $coreTmo
    if (-not $okCore) { exit 1 }

    $okPatrol = Invoke-DualAutotestSingleMode -RunMode "PATROL" -RunBoss $patrolBoss -RunTimeoutSec $patrolTmo
    if (-not $okPatrol) { exit 1 }

    Write-Host ""
    Write-Host "========================================================================" -ForegroundColor Green
    Write-Host "[FULL 30-SUITE VERDICT] PASS - CORE (10/10) + PATROL ($patrolBoss) ALL GREEN!" -ForegroundColor Green
    Write-Host "========================================================================" -ForegroundColor Green
    exit 0
}
elseif ($Mode -eq "CORE") {
    $coreTmo = if ($script:BoundTimeoutExplicit) { $TimeoutSec } else { 240 }
    $ok = Invoke-DualAutotestSingleMode -RunMode "CORE" -RunBoss $Boss -RunTimeoutSec $coreTmo
    if ($ok) { exit 0 } else { exit 1 }
}
else {
    $ok = Invoke-DualAutotestSingleMode -RunMode "PATROL" -RunBoss $Boss -RunTimeoutSec $TimeoutSec
    if ($ok) { exit 0 } else { exit 1 }
}
