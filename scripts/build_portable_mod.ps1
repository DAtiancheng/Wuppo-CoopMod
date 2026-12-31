param(
    [string]$GameDir = "",
    [switch]$RebuildGml,
    [switch]$UseCache,
    [switch]$EnableDebugHotkeys
)

$ErrorActionPreference = "Stop"
$ModRoot      = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path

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
    return $ExplicitDir
}

$GameDir      = Resolve-WuppoGameDir $GameDir
$VanillaWin   = Join-Path $ModRoot "backup\data.win.vanilla"
$VanillaShaF  = Join-Path $ModRoot "backup\data.win.sha256"
$LauncherSrc  = Join-Path $ModRoot "src\launcher"
$Phase2SrcDir = Join-Path $ModRoot "src\phase2"
$DevSrcDir    = Join-Path $ModRoot "src\dev"
$BuildDir     = Join-Path $ModRoot "build"
$ReleaseRoot  = Join-Path $ModRoot "release"
$PkgName      = "Wuppo联机MOD_免安装绿色版"
$PkgDir       = Join-Path $ReleaseRoot $PkgName
$ZipPath      = Join-Path $ReleaseRoot ($PkgName + ".zip")
$CscExe       = "C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe"

if (-not (Test-Path $CscExe)) {
    $CscExe = "C:\Windows\Microsoft.NET\Framework\v4.0.30319\csc.exe"
}
if (-not (Test-Path $CscExe)) {
    throw "未找到 Windows 内置 .NET Framework 编译器 csc.exe"
}
if (-not (Test-Path $VanillaWin)) {
    throw "未找到原版备份文件: $VanillaWin"
}

$ExpectedVanillaSha = (Get-Content $VanillaShaF -Raw).Trim().ToUpperInvariant()
$ActualVanillaSha   = (Get-FileHash $VanillaWin -Algorithm SHA256).Hash.ToUpperInvariant()
if ($ActualVanillaSha -ne $ExpectedVanillaSha) {
    throw "backup\data.win.vanilla SHA256 校验异常！期望 $ExpectedVanillaSha，实际 $ActualVanillaSha"
}

New-Item -ItemType Directory -Path $BuildDir -Force | Out-Null
New-Item -ItemType Directory -Path $ReleaseRoot -Force | Out-Null
if (Test-Path $PkgDir) { Remove-Item -Path $PkgDir -Recurse -Force }
New-Item -ItemType Directory -Path $PkgDir -Force | Out-Null

# 0. 编译 32 位 (x86) Steam 大厅与 P2P 穿透桥接扩展 wuppo_steam.dll
$SteamC      = Join-Path $ModRoot "src\steam\wuppo_steam.c"
$SteamDll    = Join-Path $BuildDir "wuppo_steam.dll"
$ZigExeObj   = Get-ChildItem -Path (Join-Path $ModRoot "tools\zig") -Filter "zig.exe" -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
if ($ZigExeObj) {
    Write-Host "[0/5] 正在使用便携版 Zig 编译 32 位 Steam 联机扩展 wuppo_steam.dll..." -ForegroundColor Cyan
    & $ZigExeObj.FullName cc -target x86-windows-gnu -shared -O2 -s -Wall -Wextra $SteamC -o $SteamDll -lws2_32 -lkernel32 -ladvapi32
    if ($LASTEXITCODE -ne 0) { throw "编译 wuppo_steam.dll 失败 (ExitCode=$LASTEXITCODE)" }
} elseif (-not (Test-Path $SteamDll)) {
    throw "未找到便携编译器 tools\zig\...\zig.exe 且不存在预编译的 $SteamDll"
}

# 1. 从 src/phase2 编译最新联机版 data.win 到 build\patched_data.win
#    绝不依赖或复用游戏安装目录中的旧 data.win；默认每次重新编译，传 -UseCache 时校验全量源码联合 SHA256
$PatchedWin   = Join-Path $BuildDir "patched_data.win"
$CacheMeta    = Join-Path $BuildDir "patched_data.cache"
$PatchCsx     = Join-Path $ModRoot "scripts\patch_phase2.csx"
$DebugFlagStr = if ($EnableDebugHotkeys.IsPresent) { "1" } else { "0" }
$env:WUPPO_COOP_DEBUG_HOTKEYS = $DebugFlagStr

$SrcManifestLines = New-Object System.Collections.Generic.List[string]
$SrcManifestLines.Add("VANILLA:" + $ExpectedVanillaSha)
$SrcManifestLines.Add("DEBUG_HOTKEYS:" + $DebugFlagStr)
$SrcManifestLines.Add("PATCH_CSX:" + (Get-FileHash $PatchCsx -Algorithm SHA256).Hash.ToUpperInvariant())
$SrcManifestLines.Add("STEAM_C:" + (Get-FileHash $SteamC -Algorithm SHA256).Hash.ToUpperInvariant())
Get-ChildItem -Path $Phase2SrcDir -Filter "*.gml" | Sort-Object Name | ForEach-Object {
    $SrcManifestLines.Add($_.Name + ":" + (Get-FileHash $_.FullName -Algorithm SHA256).Hash.ToUpperInvariant())
}
if ($EnableDebugHotkeys.IsPresent -or (Test-Path $DevSrcDir)) {
    if (Test-Path $DevSrcDir) {
        Get-ChildItem -Path $DevSrcDir -Filter "*.gml" | Sort-Object Name | ForEach-Object {
            $SrcManifestLines.Add("DEV:" + $_.Name + ":" + (Get-FileHash $_.FullName -Algorithm SHA256).Hash.ToUpperInvariant())
        }
    }
}
$ShaAlg = [System.Security.Cryptography.SHA256]::Create()
$ManifestBytes = [System.Text.Encoding]::UTF8.GetBytes(($SrcManifestLines -join "`n"))
$SourceBundleSha = ([System.BitConverter]::ToString($ShaAlg.ComputeHash($ManifestBytes)) -replace "-", "").ToUpperInvariant()
$ShaAlg.Dispose()

$NeedBuildGml = $true
if ($UseCache.IsPresent -and (-not $RebuildGml.IsPresent) -and (Test-Path $PatchedWin) -and (Test-Path $CacheMeta)) {
    $CachedLines = Get-Content $CacheMeta -ErrorAction SilentlyContinue
    if ($CachedLines.Count -ge 2 -and $CachedLines[0].Trim() -eq $SourceBundleSha) {
        $ExistingPatchedSha = (Get-FileHash $PatchedWin -Algorithm SHA256).Hash.ToUpperInvariant()
        if ($ExistingPatchedSha -eq $CachedLines[1].Trim()) {
            $NeedBuildGml = $false
        }
    }
}

if ($NeedBuildGml) {
    Write-Host "[1/5] 正在从 src/phase2 全量编译最新联机版 data.win 到 build\patched_data.win (DebugHotkeys=$DebugFlagStr)..." -ForegroundColor Cyan
    $CliExe   = Join-Path $ModRoot "tools\utmt-cli\UndertaleModCli.exe"
    $LogFile  = Join-Path $BuildDir "build_patch.log"
    $cmdArgs  = '/c ""' + $CliExe + '" load "' + $VanillaWin + '" --scripts "' + $PatchCsx + '" --output "' + $PatchedWin + '" --overwrite --verbose > "' + $LogFile + '" 2>&1"'
    $proc = Start-Process -FilePath "cmd.exe" -ArgumentList $cmdArgs -WindowStyle Hidden -PassThru
    $proc.WaitForExit()
    if ($proc.ExitCode -ne 0) {
        Get-Content $LogFile -Tail 60
        throw "编译联机版 data.win 失败 (ExitCode=$($proc.ExitCode))"
    }
    $BuildLogText = Get-Content $LogFile -Raw
    if ($BuildLogText -match "Script execution failed|Code import unsuccessful|CompilationErrorException") {
        Get-Content $LogFile -Tail 80
        throw "编译联机版 data.win 时检测到 GML 编译错误，已中止打包！"
    }
    $PatchedSha = (Get-FileHash $PatchedWin -Algorithm SHA256).Hash.ToUpperInvariant()
    Set-Content -Path $CacheMeta -Value @($SourceBundleSha, $PatchedSha) -Encoding ASCII
} else {
    $PatchedSha = (Get-FileHash $PatchedWin -Algorithm SHA256).Hash.ToUpperInvariant()
    Write-Host "[1/5] 源码联合哈希完全匹配 ($SourceBundleSha)，复用缓存: $PatchedWin" -ForegroundColor Cyan
}

Write-Host "      Source Bundle SHA256 : $SourceBundleSha"
Write-Host "      Vanilla SHA256       : $ActualVanillaSha"
Write-Host "      Patched SHA256       : $PatchedSha"

# 2. 编译并运行二进制差分生成器 DeltaBuilder.exe（内含 100% 字节级还原自检）
Write-Host "[2/5] 正在编译并生成高压缩二进制差分补丁 coop.patch..." -ForegroundColor Cyan
$DeltaBuilderExe = Join-Path $BuildDir "DeltaBuilder.exe"
$DeltaCodecCs    = Join-Path $LauncherSrc "DeltaCodec.cs"
$DeltaBuilderCs  = Join-Path $LauncherSrc "DeltaBuilderProgram.cs"
$PatchFile       = Join-Path $BuildDir "coop.patch"

& $CscExe /nologo /target:exe /optimize+ /out:$DeltaBuilderExe $DeltaCodecCs $DeltaBuilderCs
if ($LASTEXITCODE -ne 0) { throw "编译 DeltaBuilder.exe 失败" }

& $DeltaBuilderExe $VanillaWin $PatchedWin $PatchFile
if ($LASTEXITCODE -ne 0) { throw "生成或自检 coop.patch 失败" }

# 3. 生成高清 32 位透明通道图标 wuppo_coop.ico（提取 Wuppo 图标并叠加 2P+ 联机角标）
Write-Host "[3/5] 正在生成启动器高清图标..." -ForegroundColor Cyan
Add-Type -AssemblyName System.Drawing
$IcoPath = Join-Path $BuildDir "wuppo_coop.ico"
$BmpSize = 256
$Bmp = New-Object System.Drawing.Bitmap($BmpSize, $BmpSize, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$G = [System.Drawing.Graphics]::FromImage($Bmp)
$G.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
$G.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$G.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
$G.Clear([System.Drawing.Color]::Transparent)

$BgBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
    (New-Object System.Drawing.Point(0, 0)),
    (New-Object System.Drawing.Point($BmpSize, $BmpSize)),
    [System.Drawing.Color]::FromArgb(255, 28, 40, 62),
    [System.Drawing.Color]::FromArgb(255, 18, 25, 40)
)
$BorderPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255, 76, 195, 255), 8)
$G.FillEllipse($BgBrush, 10, 10, 236, 236)
$G.DrawEllipse($BorderPen, 10, 10, 236, 236)

$WuppoExePath = if (-not [string]::IsNullOrWhiteSpace($GameDir)) { Join-Path $GameDir "Wuppo.exe" } else { "" }
if ((-not [string]::IsNullOrWhiteSpace($WuppoExePath)) -and (Test-Path $WuppoExePath)) {
    try {
        $BaseIco = [System.Drawing.Icon]::ExtractAssociatedIcon($WuppoExePath)
        if ($BaseIco -ne $null) {
            $BaseBmp = $BaseIco.ToBitmap()
            $G.DrawImage($BaseBmp, (New-Object System.Drawing.Rectangle(38, 30, 180, 180)))
            $BaseBmp.Dispose()
            $BaseIco.Dispose()
        }
    } catch { }
}

# 右下角绘制醒目的绿色 2-4P 胶囊角标
$BadgeBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 38, 178, 122))
$BadgePen   = New-Object System.Drawing.Pen([System.Drawing.Color]::White, 5)
$G.FillRectangle($BadgeBrush, 108, 174, 134, 62)
$G.DrawRectangle($BadgePen, 108, 174, 134, 62)
$FontBadge  = New-Object System.Drawing.Font("Microsoft YaHei UI", 26, [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)
$TextBrush  = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)
$Sf = New-Object System.Drawing.StringFormat
$Sf.Alignment = [System.Drawing.StringAlignment]::Center
$Sf.LineAlignment = [System.Drawing.StringAlignment]::Center
$G.DrawString("COOP", $FontBadge, $TextBrush, (New-Object System.Drawing.RectangleF(108, 175, 134, 62)), $Sf)

$PngMs = New-Object System.IO.MemoryStream
$Bmp.Save($PngMs, [System.Drawing.Imaging.ImageFormat]::Png)
$PngBytes = $PngMs.ToArray()
$PngMs.Dispose()
$G.Dispose()
$Bmp.Dispose()

$IcoFs = [System.IO.File]::Create($IcoPath)
$IcoBw = New-Object System.IO.BinaryWriter($IcoFs)
$IcoBw.Write([uint16]0)     # Reserved
$IcoBw.Write([uint16]1)     # Type = ICO
$IcoBw.Write([uint16]1)     # Count = 1
$IcoBw.Write([byte]0)       # Width 0 = 256
$IcoBw.Write([byte]0)       # Height 0 = 256
$IcoBw.Write([byte]0)       # ColorCount
$IcoBw.Write([byte]0)       # Reserved
$IcoBw.Write([uint16]1)     # Planes
$IcoBw.Write([uint16]32)    # BitCount
$IcoBw.Write([uint32]$PngBytes.Length)
$IcoBw.Write([uint32]22)    # Offset
$IcoBw.Write($PngBytes)
$IcoBw.Close()
$IcoFs.Close()

# 4. 编译单文件免安装绿色启动器 Wuppo联机启动器.exe
Write-Host "[4/5] 正在编译单文件绿色启动器 Wuppo联机启动器.exe (内嵌差分补丁 + Steam P2P 扩展)..." -ForegroundColor Cyan
$LauncherExe = Join-Path $PkgDir "Wuppo联机启动器.exe"
$LauncherCs  = Join-Path $LauncherSrc "WuppoCoopLauncher.cs"
$ResArg      = "/resource:$PatchFile,WuppoCoop.Patch"
$SteamResArg = "/resource:$SteamDll,WuppoCoop.SteamDll"
$IconArg     = "/win32icon:$IcoPath"

& $CscExe /nologo /target:winexe /optimize+ /platform:anycpu `
    /r:System.dll /r:System.Core.dll /r:System.Drawing.dll /r:System.Windows.Forms.dll `
    $IconArg $ResArg $SteamResArg /out:$LauncherExe $DeltaCodecCs $LauncherCs
if ($LASTEXITCODE -ne 0) { throw "编译 Wuppo联机启动器.exe 失败" }

# 生成配套中文说明文档（UTF-8 with BOM，兼容所有 Windows 记事本）
$ReadmePath = Join-Path $PkgDir "联机使用说明.txt"
$ReadmeText = @"
========================================================================
   Wuppo: Definitive Edition（乌姆 / 巫波：决定版）2~4人在线联机 MOD
                      【免安装绿色分享版 使用说明】
========================================================================

一、版本要求
  • 支持《Wuppo: Definitive Edition》(v1.0.65) —— Steam 正版与同版本免安装版
    均可使用，且支持正版与免安装版跨端混合联机（只要双方底包均为纯净 v1.0.65）。
  • 免安装、零运行库依赖（支持所有 Windows 10 / Windows 11 电脑）。
  • 默认采用【免覆盖启动】技术：不会修改你原有的 data.win 文件，
    不破坏 Steam 文件完整性；平时直接从 Steam 启动或直接双击 Wuppo.exe 依然是原版！

------------------------------------------------------------------------
二、快速开始（只需 2 步）
  1. 解压本压缩包到任意位置（放桌面、下载文件夹或游戏目录均可），
     双击运行【Wuppo联机启动器.exe】（Steam 正版玩家请保持 Steam 客户端已登录）。
  2. 启动器会自动定位本机 Steam 库或常见免安装解压目录下的 Wuppo（也可手动浏览选择）：
     • 方式一（推荐常玩）：点击绿色大按钮【解压到游戏根目录】（自动备份原版），之后直接从 Steam
       点开始游戏、未开游戏点好友邀请，或免安装版直接双击 Wuppo.exe 均可直接进入联机版！
     • 方式二（免改原文件）：点击左下角【▶ 启动免解压覆盖版】，不改动原有 data.win 直接启动联机版！

------------------------------------------------------------------------
三、如何和朋友联机（支持 2 ~ 4 人，支持正版 + 免安装版混合联机）
  【方式 A：Steam 正版好友直连（免组网穿透）】
    1. 房主建房（1P）：
       • 在标题画面点击【在线联机】，或在游戏内按【F8】（或 Esc -> 在线联机）；
       • 点击【创建房间】（默认开启 Steam 仅好友大厅，也可切换为公开大厅）；
       • 点击【邀请好友】直接呼出 Steam (Shift+Tab) 邀请列表发送邀请！
    2. 好友加入（2P ~ 4P）：
       • 重要提醒：若采用“启动免解压覆盖版”，被邀请的好友请先通过本启动器打开
         联机版游戏后再接受邀请或点【搜 Steam 房】（若想未开游戏直接点 Steam 邀请
         冷启动进房，请先在启动器点一次绿色主按钮【解压到游戏根目录】）。
       • 进房方式：接受 Steam 弹窗邀请、在 Steam 好友列表右键房主 ->【加入游戏】，
         或打开游戏内【在线联机】面板点击【搜 Steam 房】一键进房！

  【方式 B：局域网 / 虚拟局域网 IP 直连（支持免安装版 & 正版与免安装版混联，默认端口 25777）】
    • 免安装版建房时会自动识别非 Steam 环境并启用 25777 端口直连；正版房主建房时
      也会同时监听 25777 端口，可同时接待 Steam P2P 好友与 IP 直连好友在同一房间游玩！
    • 同一路由器局域网、本机双开 (127.0.0.1:25777) 或跨外网联机（双方打开 Radmin LAN /
      Tailscale / ZeroTier 等虚拟局域网）环境下：
      1) 房主点击【创建房间】（默认端口 25777）；
      2) 客机在【在线联机】面板输入房主局域网或虚拟局域网 IP:25777，点击【加入房间】即可。

------------------------------------------------------------------------
四、联机特色功能与快捷键
  • 沉浸式无遮挡画面：平时跑图与战斗零常驻文字遮挡；队友加入/离开或意外断线时
    右上角会自动弹出 3 秒轻提示。
  • 状态栏与小地图队友定位：按【Esc】打开暂停地图主界面，可在右上角查看当前联机
    人数、延迟、控怪状态与 Boss 血量倍率，并在区域小地图上实时看到队友位置。
  • 全主线与支线 Boss 联机：覆盖全部 16 场主线 Boss（含最终 Boss 一/二阶段）及
    东侧沼跃鱼、分支石板双煞、布拉姆切磋战、梦境哈夫特共 20 场战斗；Boss 战死亡进入
    倒地观战并自动将控怪权移交存活队友，击败 Boss 后自动恢复 45% 血量起身，全队阵亡才会统一回档。
  • 返回主菜单不断联：联机中途选择【返回标题画面】切换存档不会退出联机房间。
  • 呼出联机面板快捷键：游戏内随时按【F8】（或按 Esc -> 在线联机）可管理房间、
    邀请 Steam 好友、调整 Boss 血量动态倍率与自定义角色配色。

------------------------------------------------------------------------
五、如何彻底卸载 / 还原
  • 方式 A：打开【Wuppo联机启动器.exe】，点击【还原纯原版并清理】，
    即可一键清除临时联机缓存与辅助扩展文件（仅清理启动器自身标记生成的临时文件，
    绝不会误删免安装版原有的 steam_appid.txt；若曾解压到游戏根目录也会自动恢复原版）。
  • 方式 B：直接删除本启动器文件夹，以及游戏目录下的 data_coop.win、wuppo_steam.dll
    与 wuppo_coop_appid.marker 即可（免安装版请保留原有的 steam_appid.txt），无任何注册表残留。
========================================================================
"@
[System.IO.File]::WriteAllText($ReadmePath, $ReadmeText, (New-Object System.Text.UTF8Encoding($true)))

# 5. 沙盒端到端实测校验（模拟全新玩家的原版目录，验证编译出的启动器单文件能否独立合成 100% 一致的 data_coop.win 与 wuppo_steam.dll）
Write-Host "[5/5] 正在执行沙盒端到端实测校验并打包 ZIP..." -ForegroundColor Cyan
$SandboxDir = Join-Path $BuildDir "sandbox_verify"
if (Test-Path $SandboxDir) { Remove-Item -Path $SandboxDir -Recurse -Force }
New-Item -ItemType Directory -Path $SandboxDir -Force | Out-Null
Copy-Item -Path $VanillaWin -Destination (Join-Path $SandboxDir "data.win") -Force
[System.IO.File]::WriteAllBytes((Join-Path $SandboxDir "Wuppo.exe"), [byte[]](0x4D, 0x5A))

$vProc = Start-Process -FilePath $LauncherExe -ArgumentList ('--verify-only "' + $SandboxDir + '"') -Wait -PassThru
if ($vProc.ExitCode -ne 0) {
    throw "沙盒端到端校验失败 (ExitCode=$($vProc.ExitCode))！启动器未能从原版 data.win 合成正确的 data_coop.win / wuppo_steam.dll"
}
$SandboxCoopSha = (Get-FileHash (Join-Path $SandboxDir "data_coop.win") -Algorithm SHA256).Hash.ToUpperInvariant()
if ($SandboxCoopSha -ne $PatchedSha) {
    throw "沙盒合成文件 SHA256 不一致！期望 $PatchedSha，实际 $SandboxCoopSha"
}
$ExpectedDllSha = (Get-FileHash $SteamDll -Algorithm SHA256).Hash.ToUpperInvariant()
$SandboxDllSha  = (Get-FileHash (Join-Path $SandboxDir "wuppo_steam.dll") -Algorithm SHA256).Hash.ToUpperInvariant()
if ($SandboxDllSha -ne $ExpectedDllSha) {
    throw "沙盒提取 wuppo_steam.dll SHA256 不一致！期望 $ExpectedDllSha，实际 $SandboxDllSha"
}
Remove-Item -Path $SandboxDir -Recurse -Force

$ZipUpdated = $false
try {
    if (Test-Path $ZipPath) { Remove-Item -Path $ZipPath -Force -ErrorAction Stop }
    Compress-Archive -Path $PkgDir -DestinationPath $ZipPath -CompressionLevel Optimal -ErrorAction Stop
    $ZipUpdated = $true
} catch {
    Write-Warning ("无法覆盖 ZIP 压缩包（可能正被 Bandizip 等解压软件打开占用），已更新目录内全部文件: " + $PkgDir)
}

$ExeSizeKB = [Math]::Round((Get-Item $LauncherExe).Length / 1KB, 1)
$ZipSizeKB = if (Test-Path $ZipPath) { [Math]::Round((Get-Item $ZipPath).Length / 1KB, 1) } else { 0 }
$ZipSizeMB = if (Test-Path $ZipPath) { [Math]::Round((Get-Item $ZipPath).Length / 1MB, 2) } else { 0 }

Write-Host ""
Write-Host "==========================================================" -ForegroundColor Green
Write-Host " 免安装绿色分享版 MOD 打包与沙盒实测校验全部通过！" -ForegroundColor Green
Write-Host " 启动器单文件 : $LauncherExe ($ExeSizeKB KB)" -ForegroundColor Green
if ($ZipUpdated) {
    Write-Host " 分享压缩包   : $ZipPath ($ZipSizeKB KB / $ZipSizeMB MB)" -ForegroundColor Green
} else {
    Write-Host " 分享压缩包   : $ZipPath (待关闭占用程序后重打刷新)" -ForegroundColor Yellow
}
Write-Host "==========================================================" -ForegroundColor Green
