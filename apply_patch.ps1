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
