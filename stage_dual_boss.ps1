param(
    [string]$Boss = "rm_9_13",
    [int]$Port = 25777,
    [int]$HostSave = 1,
    [int]$ClientSave = 2,
    [string]$GameDir = ""
)

$ErrorActionPreference = "Stop"

function Resolve-WuppoGameDir([string]$ExplicitDir) {
    $cands = New-Object System.Collections.Generic.List[string]
    if (-not [string]::IsNullOrWhiteSpace($ExplicitDir)) { $cands.Add($ExplicitDir) }
    if (-not [string]::IsNullOrWhiteSpace($env:WUPPO_GAME_DIR)) { $cands.Add($env:WUPPO_GAME_DIR) }
    foreach ($rp in @("HKCU:\Software\Valve\Steam", "HKLM:\SOFTWARE\WOW6432Node\Valve\Steam", "HKLM:\SOFTWARE\Valve\Steam")) {
        try {
            if (Test-Path $rp) {
                $props = Get-ItemProperty -Path $rp -ErrorAction SilentlyContinue
                foreach ($pn in @("SteamPath", "InstallPath")) {
                    $sv = $props.$pn
                    if (-not [string]::IsNullOrWhiteSpace($sv)) {
                        $sr = $sv.Replace('/', '\').TrimEnd('\')
                        $cands.Add((Join-Path $sr "steamapps\common\Wuppo"))
                        $vdf = Join-Path $sr "steamapps\libraryfolders.vdf"
                        if (Test-Path $vdf) {
                            $rawVdf = Get-Content -LiteralPath $vdf -Raw -ErrorAction SilentlyContinue
                            foreach ($m in [regex]::Matches($rawVdf, '"path"\s+"([^"]+)"')) {
                                $lp = $m.Groups[1].Value.Replace('\\', '\')
                                $cands.Add((Join-Path $lp "steamapps\common\Wuppo"))
                            }
                        }
                    }
                }
            }
        } catch {}
    }
    foreach ($drv in [System.IO.DriveInfo]::GetDrives()) {
        if (-not $drv.IsReady) { continue }
        if ($drv.DriveType -ne [System.IO.DriveType]::Fixed -and $drv.DriveType -ne [System.IO.DriveType]::Removable) { continue }
        $r = $drv.RootDirectory.FullName
        foreach ($sub in @("SteamLibrary\steamapps\common\Wuppo", "Steam\steamapps\common\Wuppo", "Program Files (x86)\Steam\steamapps\common\Wuppo", "Wuppo", "Wuppo Definitive Edition", "Games\Wuppo", "Games\Wuppo Definitive Edition")) {
            $cands.Add((Join-Path $r $sub))
        }
    }
    foreach ($c in $cands) {
        if ((-not [string]::IsNullOrWhiteSpace($c)) -and (Test-Path (Join-Path $c "Wuppo.exe")) -and (Test-Path (Join-Path $c "data.win"))) {
            return (Resolve-Path -LiteralPath $c).Path
        }
    }
    throw "未能自动定位 Wuppo 游戏目录，请设置环境变量 WUPPO_GAME_DIR 或传入 -GameDir <路径>。"
}

$GameDir = Resolve-WuppoGameDir $GameDir
$exePath = Join-Path $GameDir "Wuppo.exe"
if (-not (Test-Path $exePath)) {
    throw "Wuppo.exe not found at: $exePath"
}

$appIdFile = Join-Path $GameDir "steam_appid.txt"
$appIdMarker = Join-Path $GameDir "wuppo_coop_appid.marker"
if (-not (Test-Path $appIdFile)) {
    Set-Content -Path $appIdFile -Value "400630" -Encoding ASCII -NoNewline
    Set-Content -Path $appIdMarker -Value "400630" -Encoding ASCII -NoNewline
}

$bossLegend = @{
    "1"  = "rm_9_13 (#4 Blafknoft / 巨岩怪)"
    "2"  = "rm_15_12 (#1 Fishyboss / 水怪鱼)"
    "3"  = "rm_18_9 (#2 SpierBlione / 花狮王)"
    "4"  = "rm_19_12 (#3 Blendbjick / 石头雕像)"
    "5"  = "rm_13_12 (#5 KingCone / 甜筒国王)"
    "6"  = "rm_11_8 (#6 Dustboss / 灰尘怪)"
    "7"  = "rm_2_12 (#7 Stoplight / 红绿灯)"
    "8"  = "rm_8_205 (#8 Murk / 熔炉默克)"
    "9"  = "rm_24_399 (#9 Vermin / 害虫潮)"
    "10" = "rm_18_404 (#10 Knevis / 水下克涅维斯)"
    "11" = "rm_44_395 (#14 FnakkerFriends / 弗纳克伙伴)"
    "12" = "rm_42_402 (#11 SlabFnakkers / 围兜双煞)"
    "13" = "rm_45_398 (#12 ChurchFnak / 教堂鼓圈)"
    "14" = "rm_43_394 (#13 Chefnaquer / 主厨)"
    "15" = "rm_39_402 (#15 Bankkrent P1 / 班克伦特1)"
    "16" = "rm_1002_8 (#16 Bankkrent P2 / 最终Boss)"
    "17" = "rm_22_12 (#17 FishybossEast / 东侧沼跃鱼)"
    "18" = "rm_38_402 (#18 BibFnakkersAlt / 主厨后石板双煞)"
    "19" = "rm_11_8_bram (#19 BramFight / 布拉姆切磋战)"
    "20" = "rm_dream (#20 Harft / 梦境哈夫特)"
}
$dispBoss = if ($bossLegend.ContainsKey($Boss)) { $bossLegend[$Boss] } else { $Boss }

Write-Host "========================================================================" -ForegroundColor Cyan
Write-Host "[Wuppo Dual-Instance STAGE] Target=$dispBoss | Port=127.0.0.1:$Port" -ForegroundColor Cyan
Write-Host "Both windows will auto-load saves, direct-connect, warp to Boss, and hand over control!" -ForegroundColor Cyan
Write-Host "Window titles: [P1-HOST] & [P2-CLIENT] | Press F4 for Audio Radar, F3 for InstaKill." -ForegroundColor Gray
Write-Host "========================================================================" -ForegroundColor Cyan

function Start-WuppoStageInstance {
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
        $env:WUPPO_AUTOTEST_MODE = "STAGE"
        $env:WUPPO_AUTOTEST_BOSS = $Boss
        $env:WUPPO_AUTOTEST_SAVE = "$SaveSlot"
        $env:WUPPO_AUTOTEST_PORT = "$Port"
        $env:WUPPO_AUTOTEST_MUTE = "0"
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

$p1 = Start-WuppoStageInstance -Role "HOST" -SaveSlot $HostSave
Write-Host "[STAGE] Launched P1-HOST   (PID=$($p1.Id), Save=$HostSave)" -ForegroundColor Green
Start-Sleep -Milliseconds 1500
$p2 = Start-WuppoStageInstance -Role "CLIENT" -SaveSlot $ClientSave
Write-Host "[STAGE] Launched P2-CLIENT (PID=$($p2.Id), Save=$ClientSave)" -ForegroundColor Green
