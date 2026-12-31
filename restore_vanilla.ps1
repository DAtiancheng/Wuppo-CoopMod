param(
    [string]$GameDir = ""
)

$ErrorActionPreference = "Stop"
$Proj = $PSScriptRoot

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
        if ((-not [string]::IsNullOrWhiteSpace($c)) -and (Test-Path (Join-Path $c "Wuppo.exe"))) {
            return (Resolve-Path -LiteralPath $c).Path
        }
    }
    throw "未能自动定位 Wuppo 游戏目录，请设置环境变量 WUPPO_GAME_DIR 或传入 -GameDir <路径>。"
}

$GameDir = Resolve-WuppoGameDir $GameDir
$BakWin  = Join-Path $Proj "backup\data.win.vanilla"
$DstWin  = Join-Path $GameDir "data.win"
$ShaTxt  = Join-Path $Proj "backup\data.win.sha256"

if (-not (Test-Path $BakWin)) {
    throw "Backup file not found: $BakWin"
}

Copy-Item -Path $BakWin -Destination $DstWin -Force
$ActualHash = (Get-FileHash $DstWin -Algorithm SHA256).Hash
$ExpectHash = (Get-Content $ShaTxt -Raw).Trim()

if ($ActualHash -ne $ExpectHash) {
    throw "SHA256 mismatch after restore! Expected $ExpectHash, got $ActualHash"
}

Write-Host "Successfully restored vanilla data.win (SHA256 verified: $ActualHash)"
foreach ($extra in @("data_coop.win", "data_coop.win.tmp", "data.win.vanilla_bak", "wuppo_steam.dll", "wuppo_steam.dll.tmp")) {
    $ep = Join-Path $GameDir $extra
    if (Test-Path $ep) {
        Remove-Item -Path $ep -Force
        Write-Host "Cleaned up mod file: $ep"
    }
}

$markerPath = Join-Path $GameDir "wuppo_coop_appid.marker"
if (Test-Path $markerPath) {
    $appIdPath = Join-Path $GameDir "steam_appid.txt"
    if (Test-Path $appIdPath) {
        Remove-Item -Path $appIdPath -Force
        Write-Host "Cleaned up launcher-created file: $appIdPath"
    }
    Remove-Item -Path $markerPath -Force
    Write-Host "Cleaned up mod file: $markerPath"
}
