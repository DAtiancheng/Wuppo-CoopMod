# Wuppo-CoopMod (v1.6)

《Wuppo: Definitive Edition》（v1.0.65）2~4 人在线联机 MOD 与免覆盖单文件差分启动器工程（同时支持 **Steam 正版**与**同版本 v1.0.65 免安装版**，支持正版与免安装版跨端混合联机）。

## 核心特性

- **Steam 正版原生大厅穿透 + 非 Steam / 模拟器环境自动直连降级**：
  - 集成 32 位原生扩展 `wuppo_steam.dll`（动态绑定游戏已初始化的 `steam_api.dll`，绝不抢占 `SteamAPI_RunCallbacks` 原版成就/排行榜回调），支持 **Shift+Tab 邀请好友**、**Steam 好友列表右键【加入游戏】**（含未启动游戏冷启动 `+connect_lobby` 自动进房）以及联机面板 **【搜 Steam 房】**（同时检索正在游玩的好友私密房与全球公开大厅）。
  - **非 Steam / Steam 模拟器环境自动识别**：内置 Valve 原生 `steamclient.dll` 模块路径与注册表 `ActiveProcess` 双重真伪校验，遇到免 Steam 模拟器 `steam_api.dll`（如 Goldberg / Codex / SmartSteamEmu）时零回调注册、零假大厅创建并无缝切换纯 `IP:Port`（默认 `25777`）直连建房。
  - 采用 `127.0.0.1` 本地环回 TCP/UDP 透明代理桥接 Steam P2P（Channel 0 可靠流 + Channel 1 低延迟数据报 + Channel 2 会话控制），零侵入复用现有 `pkt=1..40` 协议，支持**同一房间内 Steam 正版好友与同版本免安装版局域网/虚拟局域网 `IP:25777` 玩家混合联机**。
- **2~4 人 TCP + UDP 双通道联机**：协议 `v2` 双向版本握手校验；64 字节量化角色状态块（`pkt=10` 76B / `pkt=11` `8 + 65*N` B）；UDP 双向连通探活与自动 TCP 回退；1.5s 应用层心跳与 18s 死连接幽灵槽位自动清理。
- **全流程 Boss 与小怪协同（17/17 套 V2 微内核驱动 · 20 场战斗全覆盖）**：
  - 基于 Strangler Fig V2 微内核架构（`scrCoopBossKernel` + `Simple` / `Medium` / `Heavy` 共 `17/17` 套专用 V2 驱动，旧 V1 分支已净删），覆盖全部 **16 场主线 Boss**（含最终 Boss 班克伦特一、二阶段 `rm_39_402` / `rm_1002_8`、弗纳克友人团 `rm_44_395` 与教堂鼓圈波次战 `rm_45_398`）+ **东侧副战场沼跃鱼 (`rm_22_12`)** + **主厨后分支石板双煞 (`rm_38_402`)** + **布拉姆切磋战 (`rm_11_8` / `objBramFight`)** + **梦境哈夫特 (`rm_dream` / `objHarft`)** 共 **20 场战斗**。
  - 按房间进入顺位自动选举并动态移交 `RoomAuthority` / `BossAuthority`；支持同房 Boss 动态血量倍率（中途第 3/4 人进出实时重算）、3~4 人星型拓扑跨房间无损中继（房主不在场时纯客机协同控怪/控 Boss）、跨存档击败同步（`pkt=39`）、Boss 战倒地观战（倒地、离房或掉线均按进房顺位无缝接力移交控怪权）、存活队友击败 Boss 自动 45% 血起身与全队阵亡统一回档；内置零白名单实时音频并发限流与声音雷达护耳保护。
- **沉浸式 UI 与菜单输入隔离**：
  - 联机下 `ESC` 为不冻结世界实时暂停；右上角联机状态栏仅在 `ESC` 地图主界面显示，平时零常驻遮挡，进退房与断线提供 3 秒右上角轻提示。
  - 打开 `ESC` / `F8` 菜单期间自动隐藏底层 NPC 对话气泡/选项框并施加关闭后 3 帧输入冷却锁，杜绝点击穿透。
- **免覆盖绿色分发与文件安全保护**：二进制差分补丁（`DeltaCodec`）内嵌至零依赖单文件 `Wuppo联机启动器.exe`，自动检索本机 Steam 库与常见免安装解压目录，默认合成 `data_coop.win` 免覆盖启动（亦可选写入默认直启模式）；通过 `wuppo_coop_appid.marker` 标记严格区分启动器创建的临时 `steam_appid.txt` 与免安装版自带的 `steam_appid.txt`，一键还原清理绝不误删玩家原有文件。

## 目录结构

- `src/phase2/`：生产级模块化 GML 联机源码（14 个 `gml_GlobalScript_scrCoop*` 含 V2 Boss 微内核/三层驱动与音频并发限流护航，以及 `objCoopManager` / `objCoopMenu` / `obj_remote_wum` / `obj_coop_atk_dummy` 事件脚本）
- `src/dev/`：开发调试热键（`F3~F11`）与多实例自动化回归状态机（`PATROL` / `CORE` / `QUAD` / `STAGE`）专属模块 `gml_DevCoopAutoTestAndHotkeys.gml`（仅在 `WUPPO_COOP_DEBUG_HOTKEYS=1` 时编译注入，正式发布包物理剥离零死代码残留）
- `src/steam/wuppo_steam.c`：32 位 (x86) Steamworks 原生大厅、好友邀请与 `127.0.0.1` 环回 P2P 穿透桥接 DLL 源码（由 `tools/zig` 便携编译）
- `src/launcher/`：单文件绿色启动器（`WuppoCoopLauncher.cs`，内嵌 `coop.patch` 与 `wuppo_steam.dll`）与字节级差分编解码器（`DeltaCodec.cs` / `DeltaBuilderProgram.cs`）
- `scripts/patch_phase2.csx`：UndertaleModCli 自动化注入与原版钩子补丁脚本
- `scripts/verify_phase4.csx`：全量反编译语法、函数包裹与永久基建门禁校验脚本
- `scripts/build_portable_mod.ps1`：一键全量编译、差分自检、合成高清图标并打包 `release/Wuppo联机MOD_免安装绿色版.zip`
- `scripts/run_dual_autotest.ps1`：多实例无人值守自动化实机回归套件（支持 `-Mode PATROL` 20 场 Boss 双开巡检、`-Mode CORE` 10 大非 Boss 核心机制双开回归、`-Mode QUAD` 5 大 4 人星型拓扑跨端中继四开回归、`-Mode FULL` 35 项全工程总回归；全程存档只读隔离与声音雷达审计）
- `stage_dual_boss.ps1`：开发测试一键双开自动建房直连并就位指定 Boss 门前（`STAGE` 备战模式）
- `apply_patch.ps1`：开发期直接刷写本机 Steam 目录 `data.win`（支持 `-EnableDebugHotkeys` 开启调试热键）
- `backup/`：原版 `data.win.vanilla` 与 `data.win.sha256` 基准校验

## 常用构建与校验命令

```powershell
# 1. 编译发布版并生成免安装绿色版 ZIP（默认关闭调试热键，含 100% 字节级差分还原自检）
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\build_portable_mod.ps1 -RebuildGml

# 2. 对编译产物执行全量反编译与回归门禁校验
tools\utmt-cli\UndertaleModCli.exe load build\patched_data.win --scripts scripts\verify_phase4.csx

# 3. 刷入本机 Steam 目录进行双开开发测试（开启 F3/F4/F6/F7 调试热键与自动化总开关）
powershell -NoProfile -ExecutionPolicy Bypass -File apply_patch.ps1 -EnableDebugHotkeys

# 4. 无人值守多开实机回归（CORE 10 项双开 / QUAD 5 项四开星型中继 / PATROL 20 场 Boss 巡检 / FULL 35 项全量总回归，存档只读零写入）
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\run_dual_autotest.ps1 -Mode CORE -TimeoutSec 240
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\run_dual_autotest.ps1 -Mode QUAD -TimeoutSec 240
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\run_dual_autotest.ps1 -Mode PATROL -Boss "ALL" -TimeoutSec 780
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\run_dual_autotest.ps1 -Mode FULL

# 5. 一键双开自动组队并就位指定 Boss 面前进行人工试玩（如 rm_9_13 / rm_11_8_bram / rm_dream）
powershell -NoProfile -ExecutionPolicy Bypass -File stage_dual_boss.ps1 -Boss "rm_dream"
```

## 网络协议速查 (`scrCoopProtocolVersion() == 2`, Magic `0x5750` / `22352`)

| 包号 | 方向 / 通道 | 用途 |
| :--- | :--- | :--- |
| `pkt=1` | Client -> Host (TCP) | 客户端握手 `ClientHello`（协议版本、昵称、配色、当前房间） |
| `pkt=2` | Host -> Client (TCP) | 房主欢迎包 `Welcome`（分配 `PID`、会话 Token、Boss 倍率模式、协议版本） |
| `pkt=3` | Host -> All (TCP) | 房间名册广播 `Roster`（在线槽位、房间号、延迟、进房序号 `slot_room_seq`） |
| `pkt=4` | Client -> Host (TCP) | 客户端切房通知 `RoomChange` |
| `pkt=5 / 6` | 双向 (TCP) | 1.5s 周期 `Ping / Pong` 测速与 18s 死连接存活心跳 |
| `pkt=7` | 双向 (TCP) | 主动离开 / 房间已满(`255`) / 协议版本不兼容踢除(`254`) |
| `pkt=10` | Client -> Host (UDP/TCP) | 客户端 76 字节帧状态（含 64 字节量化 Actor State Block） |
| `pkt=11` | Host -> All (UDP/TCP) | 房主聚合帧状态（`8 + 65 * active_cnt` 字节） |
| `pkt=20` | 同房转发 (TCP) | 玩家武器弹体同步（胶胶枪、火箭筒、水桶、电击枪、报纸、帽子、陷阱） |
| `pkt=21` | 同房转发 (TCP) | 远程敌怪/Boss 受击扣血与阶段受击反馈 |
| `pkt=22` | Authority -> 同房 (TCP) | Boss 权威血量同步 `BossHpSync` |
| `pkt=23` | 同房转发 (TCP) | 玩家受伤跳字同步 |
| `pkt=30 / 31` | RoomAuth -> 同房 (UDP/TCP) | 普通敌怪快照 `EnemySnapshot` 与敌怪投掷物 `EnemyProj` |
| `pkt=32` | Peer -> Auth (TCP) | 请求当前房间完整敌怪与 Boss 状态补推 `ReqRoomSync` |
| `pkt=33 / 34` | BossAuth -> 同房 (UDP/TCP) | Boss V2 权威状态快照 `BossSnapshot`（`bkind 1..17`）与 Boss 弹幕 `BossProj` |
| `pkt=35` | 同房转发 (TCP) | Boss 开战唤醒与封门同步 `BossTrigger` |
| `pkt=36 / 37 / 38` | 同房转发 (TCP) | Boss 战倒地观战 `Downed`（`pkt=36`，自动移交控怪权且击败 Boss 自动 45% 血起身）、预留复活包 `Revive`（`pkt=37`）、全员团灭统一回档 `PartyWipe`（`pkt=38`） |
| `pkt=39` | 同房转发 (TCP) | Boss 击败跨存档结算 `BossDefeated`（`bossid == -2` 表示布拉姆切磋战败收场） |
| `pkt=40` | 同房转发 (TCP) | 开发构建调试热键 `F3` 秒杀同步（受本地 `coop_debug_hotkeys` 双重门控） |

## GMS 2.3+ / UTMT 补丁维护铁律

1. **严禁对 `gml_GlobalScript_*` 使用 `QueuePrepend` 或 `QueueAppend`**：GMS 2.3+ 全局脚本均包裹在 `function scrName() { ... }` 内，函数体外顶层代码会在启动 `GlobalInit` 阶段以 `<undefined>` 实例上下文执行并直接崩溃；所有原版全局脚本钩子必须使用 `QueueTrimmedLinesFindReplace` 注入函数体内部。
2. **严禁在 `QueueTrimmedLinesFindReplace` 搜索锚点中包含 `true` / `false` 或 `UnknownEnum.Value_*`**：UTMT 反编译器在不同配置下可能将布尔与枚举字面量反编译为 `1` / `0` 或原始数值，导致匹配失败。
3. **警惕 GML 负实例 ID 陷阱**：在 GML 中 `-1` 代表 `self`（`-2` 代表 `other`），`instance_exists(-1)` 恒返回 `true`；对可能为 `-1` 的实例引用（如 `whostalking`）必须先判 `>= 0` 再调 `instance_exists()`。
4. **日志与配置文件路径**：运行期位于 `%LOCALAPPDATA%\Wuppo\`（`coop_debug.log`，超过 512 KB 启动自动轮转为 `coop_debug.prev.log`；联机配置位于 `savedata\coop_config.ini`）。

## 开源协议与免责声明

- 本项目源码采用 [MIT License](LICENSE) 开源协议发布。
- **版权与免责声明**：本仓库为非官方社区联机 MOD 源码与二进制差分启动器工程，不包含、亦不分发任何《Wuppo》/《Wuppo: Definitive Edition》原版受版权保护的游戏资产文件（如 `Wuppo.exe`、`data.win`、音画资源等）。使用本 MOD 需玩家自行拥有《Wuppo: Definitive Edition》(v1.0.65) 游戏本体；《Wuppo》相关商标与游戏内容版权归原作者 Knuist & Perzik 及发行商 SOEDESCO 所有。
