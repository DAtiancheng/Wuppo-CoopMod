# 《Wuppo: Definitive Edition》2-4 人联机 Mod — 阶段一逆向调研报告

## 1. 环境、字节码与原生网络能力确认

| 检查项 | 实测结果 | 说明 |
| :--- | :--- | :--- |
| 可执行程序 | `E:\SteamLibrary\steamapps\common\Wuppo\Wuppo.exe` | 32-bit x86 PE，版本 `1.0.65.0`（GameMaker Studio 2.3+ VM Runner） |
| 资源文件 | `E:\SteamLibrary\steamapps\common\Wuppo\data.win` | `99,636,692` 字节，SHA-256: `9953289DB3D910B1CE233DE33BB01DAF261780D1B95E534119D49B3D609DBED4` |
| 字节码版本 | `BytecodeVersion = 17` (`0x11`), `IsYYC = False` | 纯 VM 字节码（共 `9,224` 个 `CODE` 条目，`8,028` 个根脚本/事件），**0 错误完整反编译**，支持 UTMT `CodeImportGroup` 直接编译注入 GML |
| 同机双开条件 | 原版目录自带 `steam_appid.txt` | 直接多次运行 `Wuppo.exe` 即可同机双开/多开测试 |
| 原生网络函数 | 完整内置 **17 个 `network_*` 函数** + **64 个 `buffer_*` 函数** | 支持 `network_create_server(_raw)`、`network_create_socket(_ext)`、`network_connect(_raw/_async)`、`network_send_packet`、`network_send_udp(_raw)`、`network_set_config` 及 `Async - Networking` (`async_load`) |

### 备份与自动化工具链（已就绪，无需手动下载）
- **原版 `data.win` 备份**：`c:\Antigravity\Wuppo-CoopMod\backup\data.win.vanilla`（原游戏目录 `data.win` 在阶段一保持 100% 未修改原版状态）
- **本地存档备份**：`c:\Antigravity\Wuppo-CoopMod\backup\savedata_20261210_213311\`
- **一键还原脚本**：`c:\Antigravity\Wuppo-CoopMod\restore_vanilla.ps1`
- **自动化补丁工具**：`c:\Antigravity\Wuppo-CoopMod\tools\utmt-cli\UndertaleModCli.exe`（官方 UTMT CLI `v0.9.2.0`）
- **全量反编译源码**：`c:\Antigravity\Wuppo-CoopMod\decompiled\code\*.gml`（由 `scripts\export_phase1.csx` 导出，共 8,028 个 `.gml` 文件）

---

## 2. 核心 GML 对象、脚本与变量定位（100% 基于反编译实测）

### 2.1 启动流程与全局单例注入点
- **首房间 (`Room [0]`)**：`rm_startgame`（初始仅放置 `objSYSTEM` 与 `obj_gmlive`）。
- **核心初始化 (`gml_Object_objSYSTEM_Step_0`)**：当 `state == 3` 切入 `state == 4` 时，初始化所有全局字体（如 `global.font_main_n`、`global.font_small_n_white`），调用 `scrNewGameAllVariables()`，并一次性创建全局持久化对象：`obj_deltatime`、`objDialogueAll`、`objMusic`、`objBobo`、`objCamera`、`objLightNshader`、`objItemdisp`、`objTrainController`、`objMinimap` 等。
- **注入点结论**：在 `gml_Object_objSYSTEM_Step_0` 创建 `objBobo` 之后追加 `instance_create(0, 0, objCoopManager)`（设为 `persistent = true`），可确保所有全局字体、输入、Delta 时间与主角对象均已就绪。

### 2.2 主角 (`objBobo`) 移动、状态与多层程序化外观绘制
- **对象属性**：`objBobo`（ID `121`，父对象 `parPlayer` ID `120`，`persistent = true`，碰撞遮罩 `sprite_index = sprBoboMask`）。
- **坐标与运动变量**：
  - 位置与朝向：`x`, `y`, `dir`（`-1` 左 / `1` 右）, `pd`（准星瞄准角度，由 `objPctrl` 控制）。
  - 速度与物理：`wspeed`（水平移动速度）, `vsp`（垂直速度）, `fhsp`, `fvsp`, `free`（浮空标志）, `on_slope`, `move`（状态机：`0` 地面、`1` 跳跃/空中、`2` 蹲伏、`6` 管道滑行、`7.x` 特殊动作/睡觉、`9.x` 游泳）, `swimming`。
  - 生命值：`Hp[1]`（当前血量）、`Hp[2]`（最大血量）、`DEAD`。
- **外观、表情与帽子/装备绘制机制 (`gml_Object_objBobo_Draw_0` -> `scrBoboDraw`)**：
  - `objBobo` **不直接绘制自身 `sprite_index`**（其 `sprite_index` 是隐形碰撞框 `sprBoboMask`），而是通过 `scrBoboDrawStep()` 计算姿态偏移后，在 `Draw_0` 中调用 `scrBoboDraw()` 分层绘制：
    1. **脚部**：`sprBoboFeet` / `sprBoboFeetSwim`，帧号由 `img[3]` 与 `vsp` 控制。
    2. **身体与污渍**：`body`（默认 `7` 即 `sprBoboBody`）、`col[1]`（身体颜色）、`bod_fat` / `bod_h` / `bod_faceh`、帧号 `img[1]`、倾斜角 `ang[1..4]`、挤压弹性偏移 `UD[0..4]`。
    3. **面部表情**：`face`（默认 `176` 即 `sprBoboFace`）、表情帧 `img[2]`。
    4. **帽子与手持物品统一机制 (`curItem`)**：Wuppo 中**所有帽子、装扮与武器均统一由 `curItem` 表示**！配合 `curItemCol`（染色）、`curItemQ`（数量）、`wepscale`、`wepup`、`img[4]`（武器动画帧）、`gotGumgumgun`、`gotBazooka`、`gotUltrabucket` 在 `scrBoboDraw()` 的 `switch (curItem)` 中完成头顶帽子和手持武器的绘制。
  - **远程替身 (`obj_remote_wum`) 复用策略**：`scrBoboDraw()` 原生支持非 `objBobo` 实例调用（内部已有 `if (object_index == objBobo)` 保护），只需在 `obj_remote_wum` 的 `Create_0` 中调用 `scrBoboAppearenceIni()` 初始化默认外观变量（并将依赖附属实体 `wepAdObj` 置为 `-1`、`dirt_number = 0`），即可直接复用 `scrBoboDraw()` 完美还原队友的身体弹性、表情、全部帽子和手持武器外观，再在头顶叠加绘制 `P2/P3/P4` 标识。

### 2.3 泡泡枪（Gumgumgun）与武器发射逻辑
- **输入触发**：`gml_GlobalScript_scrBoboInput` 检测 `global.CursorHold` / `global.CursorClick` 后设置 `alarmSet(1, 1)`。
- **发射执行 (`gml_Object_objBobo_Alarm_1`)**：在枪口坐标 `(newBulletX, newBulletY)` 生成枪口闪光 `objGumballFire` 及对应弹体（继承自 `parBoboAtk` -> `parBoboAtkProjectile`）：
  - **Gumgumgun**（`curItem` 为 `1, 42, 158..163`，升级等级 `global.powerup[1]` = `0..3`）：生成 `objBoboGumball`，设置 `image_blend = gumball_color`、`Tx = global.CursorX`、`Ty = global.CursorY`、`dmg`、`thin`、`plusdist`、`amped`；随后在 `objBoboGumball_Alarm_0` 中通过 `scrBulletAngled(...)` 解算初速度 `Xspd`, `Yspd` 与重力 `cGRAV`。
  - **Bazooka**（`curItem` 为 `15, 164..168`）：生成 `objBoboBazGumball`。
  - **水桶 / Ultrabucket**（`curItem` 为 `2, 78, 182`）：生成 `objBoboBluswaterShot3`。
  - **电击枪**（`curItem == 11`）：生成 `objBoboShockball`。
- **阶段三同步切入点**：由于弹道初速度 `(Xspd, Yspd)` 含有随机散布（`off`, `spdoff`），在弹体生成并完成初速度计算时通过 TCP 广播 `(proj_type, x, y, Xspd, Yspd, cGRAV, image_blend, image_xscale, dmg, is_remote=true)`，远端生成标记为 `is_remote = true` 的纯视觉/碰撞表现弹体，避免随机散布导致两端弹道不一致，同时防止伤害双倍结算。

### 2.4 房间切换机制
- **房间命名与坐标**：共 `287` 个房间，大世界房间按网格坐标命名（如 `rm_1_12`, `rm_m1_11`），配合全局变量 `global.room_x`、`global.room_y` 与 `global.titlescreen`。
- **切房入口**：
  1. 走出房间边界：`gml_Object_objBobo_Other_1` -> `gml_GlobalScript_scrRoomChange(1..4)`（共 43 处 `room_goto`）。
  2. 门/电梯/电车/梦境/传送点：`scrPatchBoboToPositionRoom`、`objDStoTussen`、`objDarkChamber` 等约 25 处 `room_goto`。
- **通用监听方案**：利用持久化对象 `objCoopManager` 的 `Other_4`（`Room Start` 事件，任何 `room_goto` 均必然触发）发送 TCP `PKT_ROOM_CHANGE`，并在高频 UDP 包中携带当前 `uint16 room` ID。仅当 `remote.room_id == room && !global.titlescreen` 时显示并插值更新同房间的 `obj_remote_wum`。

### 2.5 怪物/Boss 血量与受击结算管线
- **统一受击入口**：`gml_Object_parEnemy_Collision_parBoboAtk` 仅有一行核心调用：
  ```gml
  scrEnemyGetHit(id, other.id, true, other.x, other.y, other.dmg);
  ```
  内部进一步调用 `gml_GlobalScript_scrEnemyGotHit(...)` 扣除 `Hp[1] -= ZeDamage` 并弹出伤害数字 `scrDmg(...)`。
- **原版自带无弹体直伤接口**：`scrEnemyGetHit` 第 100 行原生支持 `arg[1] == -2`（即不依赖物理子弹实例直接对目标结算伤害与受击特效），天然适配阶段三的 TCP 远程伤害转发！
- **统一血量结构与 Boss 列表**：
  - 所有继承自 `parEnemy` 的小怪及 Boss 均使用 **`Hp[1]`（当前血量）** 与 **`Hp[2]`（最大血量）**。
  - `gml_GlobalScript_is_boss()` 明确定义了全游戏 Boss 对象清单：`objKnevis`、`objBlendbjick`、`objMiniBlendbjick`、`objFishyboss`、`objSpierBlione`、`objKingCone`、`objDustboss`、`objTLWF`、`objChefnaquer`、`objBankkrentBossController`、`objBankkrentDefinitivePhase1Controller`、`objMurkMask`、`objBKrock`（`objBlafknoft` 战）。
  - Boss 受击后统一调用 `scrBossHPupdate()` 将 `Hp[1]` / `Hp[2]` 刷新至血条 UI 对象 `objBossHP`（`HpCur` / `HpMax`）。

---

## 3. 主菜单、局内暂停菜单与原生 UI 渲染管线定位（补充调研）

为实现类似《终焉之莉莉》LiliesTogether 的原生双入口菜单集成，已完整反编译并核实以下 UI 对象与底层陷阱：

### 3.1 顶层 GUI 渲染管线 (`scrDrawGui` + `objLightNshader`)
- Wuppo 的所有菜单窗口（`parChoiceWindow`、`objOptionsDE` 等）在其自身 `Draw_0` 事件第一行均为 `exit;`，**真实绘制统一由 `gml_GlobalScript_scrDrawGui` 在光照/模糊后处理（`objLightNshader`）之后集中调用**（坐标系为 `640x360` GUI 空间，鼠标坐标使用 `global.CursorXgui` / `global.CursorYgui`）。
- **结论**：自定义联机面板 `objCoopMenu` 必须同样将 `Draw_0` 置为 `exit;`，并在 `scrDrawGui()` 中挂载 `with (objCoopMenu) { scrCoopMenuDraw(); }`，这样既不会被房间黑暗光照/暂停高斯模糊遮挡，又能完整复用 `objOptionsDE` 的原生圆角面板精灵（`sprOpDE_window`、`sprOpDE_header`、`sprOpDE_tile`、`sprOpDE_button`、`sprOpDE_boolean`、`sprOpDE_arrows`、`sprWindowIcons`）与高亮着色器 `scrShaderHighlight`。

### 3.2 主菜单（标题界面：`objTitleScreen` + `objMenuWindow`）
- **菜单对象**：`objMenuWindow`（ID `33`，父对象 `parChoiceWindow` ID `65`），由 `objTitleScreen_Alarm_5` 创建。
- **选项构建与点击分发**：
  - `gml_Object_objMenuWindow_Create_0` 通过 `ActionStrng[i]`（内部动作名）与 `str[i]`（显示文本，经 `scrMenuTranslate` 读取）构建菜单项。
  - `gml_Object_objMenuWindow_Step_0` 选中后调用 `gml_GlobalScript_scrTitleScreenAction(string(ActionStrng[ACTION]))`。
  - 子窗口关闭回调：参考 `gml_Object_objOptionsDE_Destroy_0`，当 `instance_number(objTitleScreen) > 0` 时，关闭子面板必须重新 `instance_create(x, y, objMenuWindow)` 并将 `objIntroLogo2.Open = true`，否则主菜单不会自动弹回。
- **边框精灵高度上限与九宫格纵向扩展方案（关键防溢出细节）**：
  - 实测 `data.win` 精灵表：`sprMenuTitleScreen2` (`1241`, `156x91`) 至 `sprMenuTitleScreen2_4` (`1245`, `159x165`) **最高仅提供到 `choices = 7`（共 8 行，`1246` 已是 `sprProgressWindow`）**。
  - 当玩家本地已有存档、开启多语言选项且显示 Boss Run 时，主菜单原本就已占满 8 行（`Continue`, `Load Game`, `New Game`, `Bossrun`, `Options`, `Language`, `Credits`, `Exit`，即 `choices = 7`）。
  - **安全插入方案**：在 `New Game` 下方插入 `"在线联机"` / `"Online Co-op"`（`ActionStrng = "Online Coop"`）后 `choices` 变为 `8`（9 行）。同时在 `gml_GlobalScript_scrDrawChoiceWindow` 中对 `choices >= 8` 的菜单框采用三段式切片绘制（`draw_sprite_part_ext` 绘制 `sprMenuTitleScreen2_4` 顶部圆角 + 中间按 `(choices - 7) * cdist` 纵向延展 + 底部圆角，并将窗口 `y` 上移 `10px`），即可零违和感容纳 9 行且完整保留原版鼠标悬停、键盘/手柄上下导航与高亮条动画。

### 3.3 局内 Esc 暂停菜单（`objPause` + `objPauseGameWindow`）与冻结陷阱
- **暂停冻结机制（核心防断线发现！）**：
  - 按下 `Esc` 创建 `objPause`（ID `58`）时，`gml_Object_objPause_Create_0` 第 74 行会执行 **`instance_deactivate_all(true)`** 冻结全图所有对象，仅手动调用 `instance_activate_object(...)` 唤醒 `objLightNshader`、`objController`、`objMinimap` 等少数白名单对象！
  - **防断线必须处理**：必须在 `gml_Object_objPause_Create_0` 白名单中追加 `instance_activate_object(objCoopManager);`（以及 `objCoopMenu`），否则任意一方按 `Esc` 打开暂停菜单都会导致 `objCoopManager` 被冻结、TCP/UDP 心跳与收包中断！
- **暂停菜单项安全插入（参考原版 `Multiplayer` 写法）**：
  - `gml_Object_objPauseGameWindow_Create_0` 第 24–49 行正是原版插入本地双人 `Multiplayer` 选项的位置（在 `lastsave` 后把后续数组元素后移一位，`choices` 从 `5` 加到 `6`）。
  - 我们采用完全一致的写法，在 `Multiplayer` 下方（或常规模式第 3 项、Boss 模式 `options` 上方）插入 `"在线联机"` / `"Online Co-op"`，`choices` 由 `6` 增至 `7`（刚好对应原版现成的 `windowsprite = 1245`）。
  - 在 `gml_Object_objPauseGameWindow_Step_0` 选中该项时执行 `instance_create(x, y, objCoopMenu)`；并在 `gml_Object_objPause_Step_0`（第 84 行）与 `gml_Object_objPause_Alarm_0`（第 1 行）的子窗口存活判断中加入 `instance_number(objCoopMenu)`，实现关闭联机面板后自动退回暂停主菜单（与原版 `objOptionsDE` 行为 100% 一致）。

### 3.4 多语言字体安全与面板内原生输入体验
- **中英双语字体自适应**：当 `global.language` 为 `"CHI"` / `"CHIwg"` / `"CHIt"` 时，游戏已加载 `2593-UnDotum.ttf` 中文字体并通过 `draw_text_utr()` 渲染中文；若当前游戏语言为英文等点阵字体语言（`sprFontMainWhite` 不含中文字符），则自动回退显示 `"Online Co-op"` 英文文案，彻底杜绝缺字空白。
- **面板内原生编辑框 + `Ctrl+V` 粘贴**：利用 GameMaker 原生 `keyboard_string`、`vk_backspace` 与 `clipboard_has_text()` / `clipboard_get_text()`，直接在 `objCoopMenu` 面板内实现可点击/手柄选中的 `IP:Port`、监听端口、昵称输入框（带闪烁光标与 `Ctrl+V` 一键粘贴地址），无需弹出突兀的 Windows 系统旧式输入框，所有修改自动持久化至 `coop_config.ini`。

---

## 4. 同机双开存档防冲突说明
- `scrSaveFilePath()` 读写路径为 `%LOCALAPPDATA%\Wuppo\savedata\<global.save_file>\`（包含 `savefile.ini` 与 `autosave.ini`）。
- 检测到你本地已有 **存档槽 1 (`savedata\1`)** 和 **存档槽 2 (`savedata\2`)**（且均已备份至 `c:\Antigravity\Wuppo-CoopMod\backup\savedata_20261210_213311`）。
- **同机双开测试规范**：窗口 A（房主）读取 **存档 1**，窗口 B（客机）读取 **存档 2**，即可天然隔离自动存档，绝不互相覆盖。
