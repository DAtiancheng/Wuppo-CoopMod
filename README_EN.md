# Wuppo: Definitive Edition Online Co-op Mod (Wuppo-CoopMod)

**[简体中文文档](README.md)** | **English**

An open-source **2–4 Player Online Co-op Mod** and **zero-dependency single-file delta launcher** for ***Wuppo: Definitive Edition*** (`v1.0.65`).  
Supports both the **official Steam version** and **clean `v1.0.65` DRM-free/portable builds** (including **same-lobby cross-play** between Steam P2P and LAN / Virtual LAN `IP:25777`), with **automatic localization for all 10 official in-game languages** and an **auto-detecting English / Chinese launcher UI**.

> **Author's Note (AI-Assisted Project):** This co-op mod and portable launcher were built with the assistance of AI coding tools. I am not a professional programmer and my personal technical & coding ability is limited—while we have tested 2–4P co-op sessions and all 20 boss encounters as thoroughly as possible before release, rough edges or unexpected edge-case bugs may still exist. If you run into any issues, feel free to open a report in GitHub [Issues](../../issues) (attaching `%LOCALAPPDATA%\Wuppo\coop_debug.log` helps a lot). Thanks for your understanding and patience!

---

## Quick Start for Players (2 Steps)

> Regular players **do not need to download the source code or set up a build toolchain**. Simply visit the **[Releases](../../releases)** page on the right sidebar and download **`Wuppo联机MOD_免安装绿色版.zip`** (~1.08 MB).

1. **Extract & Run the Portable Launcher**  
   Extract `Wuppo联机MOD_免安装绿色版.zip` anywhere (Desktop, Downloads, or your game folder) and run **`Wuppo联机启动器.exe`** (Steam players: please keep your Steam client logged in).  
   *The launcher automatically switches to **English** based on your game `config.ini` or Windows display language (you can also click **`简 / 繁 / [EN]`** in the top-right corner anytime).*
2. **Install or Launch Co-op**  
   The launcher automatically locates your *Wuppo* folder (or click **`Browse...`** to select `Wuppo.exe`). Choose either mode:
   - **Option 1 — Install to Game Root (Recommended)**: Click the green main button **`Install Co-op Patch to Game Root`**. It automatically backs up your clean vanilla `data.win` (SHA-256 verified). Afterwards, clicking **Play** in Steam, cold-booting via a Steam friend invite, or running `Wuppo.exe` launches Online Co-op directly.
   - **Option 2 — Zero-Overwrite Mode**: Click **`▶ Launch (Zero-Overwrite)`** on the bottom-left. It synthesizes a standalone `data_coop.win` cache and launches Online Co-op without modifying your original `data.win`.

### How to Play Together (2–4 Players)

- **Method A: Steam Native Lobby (No Port Forwarding / No VPN Needed)**
  - **Host (1P)**: Click **`Online Co-op`** on the title screen or press **`F8`** in-game (also accessible via `Esc` -> `Online Co-op`) -> click **`Host`** -> click **`Invite`** to open the Steam overlay (`Shift+Tab`) and invite friends.
  - **Clients (2P–4P)**: Accept the Steam invite popup, right-click the host in your Steam Friends list -> **Join Game**, or press `F8` in-game and click **`Steam List`** to browse and join lobbies. *(Note: In Zero-Overwrite mode, launch the game via the launcher first before accepting an invite.)*
- **Method B: LAN / Virtual LAN Direct IP (Default Port `25777`, Cross-Play Ready)**
  - Works over local Wi-Fi/LAN or Virtual LAN tools (**Radmin LAN / Tailscale / ZeroTier**):
  - **Host (1P)**: Open the `F8` menu and click **`Host`**. Steam hosts automatically listen on both Steam P2P and TCP/UDP port `25777`, allowing Steam friends and Direct IP friends to play together in the same room.
  - **Clients (2P–4P)**: Open the `F8` menu, enter `Host_IP:25777`, and click **`Join`**.

### Gameplay Highlights

- **All 10 Official Game Languages Supported Automatically**: Every in-game co-op menu entry, `F8` panel control, `Esc` status bar, and toast notification adapts dynamically to your active in-game language (**English**, **Simplified Chinese**, **Traditional Chinese**, **Japanese**, **Korean**, **German**, **Brazilian Portuguese**, **Polish**, **Russian**, and **Turkish**), complete with custom bitmap-font glyph sanitization so zero characters ever go missing.
- **Full-Campaign Co-op Across All 20 Boss Encounters**: Covers all 16 main story bosses (including both phases of the final boss) plus 4 optional/sparring fights (Eastern Mudkipper `rm_22_12`, Twin Slates `rm_38_402`, Bram Sparring `rm_11_8`, and Dreamworld Harft `rm_dream`). Features dynamic boss HP scaling based on players in the room, downed spectator mode with seamless Boss Authority handover, automatic 45% HP revival when surviving teammates clear the boss, and unified checkpoint rollback only on a full party wipe.
- **Distinct 1P–4P Player Colors & Minimap Tracking**: Defaults to high-contrast Mint Green (P1 Host), Sakura Pink (P2), Sky Blue (P3), and Lemon Yellow (P4) with automatic color-collision deduplication. Press **`Esc`** to view real-time ping, player count, authority status, and color-coded teammate icons on the area minimap—with zero permanent HUD clutter while exploring.
- **Client Save Difficulty Protection**: Clients automatically sync to the host's world difficulty in memory during co-op sessions, while restoring their own original save difficulty upon disconnecting or saving locally.
- **One-Click Pure Vanilla Restore**: Open the launcher anytime and click **`Restore Pure Vanilla`** to revert cleanly to 100% original files with zero registry residue.

---

## Technical Architecture & Engineering Features

- **Native Steamworks Lobby P2P + Non-Steam / Emulator Auto-Fallback**:
  - Ships with a 32-bit native C extension `wuppo_steam.dll` (dynamically binds to the game's initialized `steam_api.dll` without hijacking `SteamAPI_RunCallbacks`, preserving vanilla Steam achievements and leaderboards). Supports `Shift+Tab` friend invites, cold-boot `+connect_lobby` joins, and in-game lobby discovery.
  - **Dual Steam Authenticity Guard**: Verifies Valve's genuine `steamclient.dll` module path and Windows registry `ActiveProcess` state. When running under non-Steam builds or Steam emulators (Goldberg / Codex / SmartSteamEmu), it registers zero Steam callbacks, creates zero fake lobbies, and falls back cleanly to pure `IP:Port` (`25777`) hosting.
  - Bridges Steam P2P (Channel 0 reliable stream + Channel 1 low-latency datagrams + Channel 2 session control) over a `127.0.0.1` loopback TCP/UDP transparent proxy, reusing the `pkt=1..40` protocol unmodified and enabling mixed Steam + Direct IP lobbies.
- **Dual-Channel 2–4P Networking (TCP + UDP)**: Bidirectional protocol `v2` handshake validation; quantized 64-byte Actor State Blocks (`pkt=10` 76B / `pkt=11` `8 + 65*N` B); bidirectional UDP reachability probing with automatic TCP fallback; 1.5s heartbeat and 18s dead-peer ghost slot cleanup.
- **V2 Boss Microkernel (17/17 Drivers · 20 Encounters)**:
  - Built on a Strangler Fig V2 microkernel (`scrCoopBossKernel` + `Simple` / `Medium` / `Heavy` drivers across `17/17` boss families, zero legacy V1 branches remaining).
  - Automatic room-entry-ordered `RoomAuthority` / `BossAuthority` election and live handover; real-time mid-fight HP rescaling on player join/leave; lossless 3–4P star-topology cross-room relay (clients fight and sync bosses together even when the host is in another room); cross-save boss clear sync (`pkt=39`); and zero-whitelist real-time audio concurrency throttling.
- **10-Language Font-Safe Pipeline & Input Isolation**:
  - `scrCoopLocale` maps all UI strings across `ENG`, `CHI`/`CHIwg`, `TRA`, `JAP`, `KOR`, `GER`, `PTBR`, `POL`, `RUS`, and `TUR`, paired with `scrCoopSanitizeForFont` (handling missing ASCII punctuation in `sprFontMainWhite` and Cyrillic `sprFontMainWhiteRussian`) and `>= 0x2E80` CJK visual-width truncation.
  - Non-freezing real-time `ESC` pause during co-op; 3-second toast notifications on join/leave/disconnect; automatic suppression of background NPC dialogue bubbles while `ESC` / `F8` menus are open with a 3-frame post-close input lock to prevent click-through.
- **Binary Delta Distribution & File Safety**: Embeds a custom byte-level delta patch (`DeltaCodec`) inside a standalone trilingual (`EN` / `简体` / `繁體`) WinForms launcher (`WuppoCoopLauncher.cs`, decoding vanilla *Definitive Edition* sprites directly from local `data.win` for native-themed UI). Tracks launcher-created `steam_appid.txt` via `wuppo_coop_appid.marker` so cleanup never deletes pre-existing files in portable builds.

## Repository Layout

- `src/phase2/`: Modular production GML co-op scripts (15 `gml_GlobalScript_scrCoop*` modules including 10-language `scrCoopLocale`, V2 Boss microkernel, 3-tier drivers, audio throttling, and `objCoopManager` / `objCoopMenu` / `obj_remote_wum` / `obj_coop_atk_dummy` events)
- `src/dev/`: Dev-only debug hotkeys (`F3~F11`) and multi-instance automated regression state machine (`PATROL` / `CORE` / `QUAD` / `STAGE`) in `gml_DevCoopAutoTestAndHotkeys.gml` (compiled only when `WUPPO_COOP_DEBUG_HOTKEYS=1`; physically stripped from release builds)
- `src/steam/wuppo_steam.c`: 32-bit (x86) Steamworks lobby, invite, and `127.0.0.1` loopback P2P bridge DLL source (compiled via portable `tools/zig`)
- `src/launcher/`: Trilingual single-file launcher (`WuppoCoopLauncher.cs`) and binary delta codec (`DeltaCodec.cs` / `DeltaBuilderProgram.cs`)
- `scripts/patch_phase2.csx`: UndertaleModCli automated GML injection & vanilla hook script
- `scripts/verify_phase4.csx`: Full decompilation syntax, function-wrapping, 10-language localization, and regression gate verifier
- `scripts/build_portable_mod.ps1`: End-to-end release builder, sandbox SHA256 delta verifier, icon synthesizer, and ZIP packager
- `scripts/run_dual_autotest.ps1`: Unattended multi-instance live regression harness (`CORE` / `QUAD` / `PATROL` / `FULL` modes with read-only save isolation and audio radar auditing)

## Building from Source

> Building from source requires a clean vanilla *Wuppo: Definitive Edition* (`v1.0.65`) `data.win` placed at `backup/data.win.vanilla` (SHA256: `9953289DB3D910B1CE233DE33BB01DAF261780D1B95E534119D49B3D609DBED4`), along with UndertaleModCli in `tools/utmt-cli/` and portable Zig in `tools/zig/`.

```powershell
# 1. Build clean production release & package portable ZIP (strips dev/autotest code & runs byte-exact delta verification)
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\build_portable_mod.ps1 -RebuildGml

# 2. Run full decompilation & static gate verification on patched data.win
tools\utmt-cli\UndertaleModCli.exe load build\patched_data.win --scripts scripts\verify_phase4.csx

# 3. Patch local Steam directory with F3~F11 debug hotkeys enabled for local testing
powershell -NoProfile -ExecutionPolicy Bypass -File apply_patch.ps1 -EnableDebugHotkeys

# 4. Run unattended multi-instance live regression suite (35 total suites across CORE + QUAD + PATROL)
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\run_dual_autotest.ps1 -Mode FULL
```

## Network Protocol Reference (`scrCoopProtocolVersion() == 2`, Magic `0x5750` / `22352`)

| Packet | Direction / Channel | Purpose |
| :--- | :--- | :--- |
| `pkt=1` | Client -> Host (TCP) | `ClientHello` handshake (protocol version, nickname, color, current room) |
| `pkt=2` | Host -> Client (TCP) | `Welcome` response (assigned `PID`, session token, Boss HP scale mode, protocol version, world difficulty) |
| `pkt=3` | Host -> All (TCP) | `Roster` broadcast (active slots, room IDs, ping, room entry sequence `slot_room_seq`, difficulty sync) |
| `pkt=4` | Client -> Host (TCP) | `RoomChange` notification |
| `pkt=5 / 6` | Bidirectional (TCP) | 1.5s `Ping / Pong` latency measurement & 18s dead-peer keepalive |
| `pkt=7` | Bidirectional (TCP) | Graceful leave / Room full (`255`) / Protocol mismatch kick (`254`) |
| `pkt=10` | Client -> Host (UDP/TCP) | 76-byte client frame state (64-byte quantized Actor State Block) |
| `pkt=11` | Host -> All (UDP/TCP) | Aggregated host frame state (`8 + 65 * active_cnt` bytes) |
| `pkt=20` | Same-Room Relay (TCP) | Player weapon projectiles (Gumgum gun, Bazooka, Bucket, Zap gun, Newspaper, Hat, Trap) |
| `pkt=21` | Same-Room Relay (TCP) | Remote enemy / Boss hit damage & phase hit feedback |
| `pkt=22` | Authority -> Room (TCP) | Authoritative Boss HP sync (`BossHpSync`) |
| `pkt=23` | Same-Room Relay (TCP) | Player damage floating number sync |
| `pkt=30 / 31` | RoomAuth -> Room (UDP/TCP) | Regular enemy state snapshot (`EnemySnapshot`) & enemy projectiles (`EnemyProj`) |
| `pkt=32` | Peer -> Auth (TCP) | Request full room enemy & Boss state resync (`ReqRoomSync`; `req_pid == 250` broadcasts Host time/weather/lighting) |
| `pkt=33 / 34` | BossAuth -> Room (UDP/TCP) | Boss V2 authoritative snapshot (`BossSnapshot`, `bkind 1..17`) & Boss projectiles (`BossProj`) |
| `pkt=35` | Same-Room Relay (TCP) | Boss aggro wake-up & arena door lock sync (`BossTrigger`) |
| `pkt=36 / 37 / 38` | Same-Room Relay (TCP) | Boss fight downed spectating (`Downed` w/ authority handover & 45% HP post-clear revive), `Revive`, and full-team `PartyWipe` rollback |
| `pkt=39` | Same-Room Relay (TCP) | Cross-save Boss clear settlement (`BossDefeated`; `bossid == -2` for Bram sparring loss) |
| `pkt=40` | Same-Room Relay (TCP) | Dev-only `F3` instant-kill sync (physically stripped in production builds) |

## License & Disclaimer

- Source code is licensed under the [MIT License](LICENSE).
- **Copyright & Disclaimer**: This repository is an unofficial community co-op mod and binary delta launcher project. It **does not contain or distribute** any copyrighted game assets from *Wuppo* or *Wuppo: Definitive Edition* (`Wuppo.exe`, `data.win`, audio, or sprites). Players must own a copy of *Wuppo: Definitive Edition* (`v1.0.65`) to use this mod. *Wuppo* trademarks and game content belong to Knuist & Perzik and SOEDESCO.
