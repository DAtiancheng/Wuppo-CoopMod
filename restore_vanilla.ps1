$ErrorActionPreference = "Stop"

$Proj   = "c:\Antigravity\Wuppo-CoopMod"
$BakWin = "$Proj\backup\data.win.vanilla"
$DstWin = "E:\SteamLibrary\steamapps\common\Wuppo\data.win"
$ShaTxt = "$Proj\backup\data.win.sha256"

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
