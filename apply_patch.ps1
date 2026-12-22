param(
    [string]$GameDir = "E:\SteamLibrary\steamapps\common\Wuppo",
    [switch]$EnableDebugHotkeys
)

$ErrorActionPreference = "Stop"
$env:WUPPO_COOP_DEBUG_HOTKEYS = if ($EnableDebugHotkeys.IsPresent) { "1" } else { "0" }
$ModRoot = "c:\Antigravity\Wuppo-CoopMod"
$VanillaBackup = Join-Path $ModRoot "backup\data.win.vanilla"
$TargetWin = Join-Path $GameDir "data.win"
$CliExe = Join-Path $ModRoot "tools\utmt-cli\UndertaleModCli.exe"
$PatchCsx = Join-Path $ModRoot "scripts\patch_phase2.csx"
$LogFile = Join-Path $ModRoot "patch_phase2.log"

if (-not (Test-Path $VanillaBackup)) {
    throw "未找到原版备份文件: $VanillaBackup"
}

$BuildDir = Join-Path $ModRoot "build"
New-Item -ItemType Directory -Path $BuildDir -Force | Out-Null
$SteamC   = Join-Path $ModRoot "src\steam\wuppo_steam.c"
$SteamDll = Join-Path $BuildDir "wuppo_steam.dll"
$ZigExeObj = Get-ChildItem -Path (Join-Path $ModRoot "tools\zig") -Filter "zig.exe" -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
if ($ZigExeObj) {
    Write-Host "[0/2] 正在编译 32 位 Steam 联机扩展 wuppo_steam.dll..." -ForegroundColor Cyan
    & $ZigExeObj.FullName cc -target x86-windows-gnu -shared -O2 -s -Wall -Wextra $SteamC -o $SteamDll -lws2_32 -lkernel32
    if ($LASTEXITCODE -ne 0) { throw "编译 wuppo_steam.dll 失败 (ExitCode=$LASTEXITCODE)" }
}
if (Test-Path $SteamDll) {
    Copy-Item -Path $SteamDll -Destination (Join-Path $GameDir "wuppo_steam.dll") -Force
    Write-Host "      已部署扩展: $(Join-Path $GameDir 'wuppo_steam.dll')" -ForegroundColor Green
}

Write-Host "[1/2] 正在基于原版备份 data.win.vanilla 编译注入阶段二联机补丁..." -ForegroundColor Cyan
$cmdArgs = '/c ""' + $CliExe + '" load "' + $VanillaBackup + '" --scripts "' + $PatchCsx + '" --output "' + $TargetWin + '" --overwrite --verbose > "' + $LogFile + '" 2>&1"'
$proc = Start-Process -FilePath "cmd.exe" -ArgumentList $cmdArgs -WindowStyle Hidden -PassThru
$proc.WaitForExit()

if ($proc.ExitCode -ne 0) {
    Write-Host "补丁执行失败 (ExitCode=$($proc.ExitCode))，错误日志如下：" -ForegroundColor Red
    Get-Content $LogFile -Tail 60
    exit $proc.ExitCode
}

$logContent = Get-Content $LogFile -Raw
if ($logContent -match "Script execution failed|Code import unsuccessful|CompilationErrorException") {
    Write-Host "检测到编译或脚本错误：" -ForegroundColor Red
    Get-Content $LogFile -Tail 80
    exit 1
}

Write-Host "[2/2] 联机补丁注入成功！输出文件: $TargetWin" -ForegroundColor Green
Get-Content $LogFile | Where-Object { $_ -match "WuppoCoop-Phase|Successfully wrote" }
