$GameDir = "E:\SteamLibrary\steamapps\common\Wuppo"
$ExePath = Join-Path $GameDir "Wuppo.exe"

Write-Host "正在启动第 1 个 Wuppo 窗口 (建议做房主, 读取存档槽 1)..." -ForegroundColor Cyan
Start-Process -FilePath $ExePath -WorkingDirectory $GameDir
Start-Sleep -Seconds 3
Write-Host "正在启动第 2 个 Wuppo 窗口 (建议做客机, 读取存档槽 2)..." -ForegroundColor Green
Start-Process -FilePath $ExePath -WorkingDirectory $GameDir
