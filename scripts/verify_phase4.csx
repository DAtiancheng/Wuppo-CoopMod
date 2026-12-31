using System;
using System.IO;
using System.Linq;
using UndertaleModLib;
using UndertaleModLib.Models;
using UndertaleModLib.Decompiler;

EnsureDataLoaded();

string ResolveModRoot([System.Runtime.CompilerServices.CallerFilePath] string scriptFile = "")
{
    string envRoot = Environment.GetEnvironmentVariable("WUPPO_COOP_MOD_ROOT");
    if (!string.IsNullOrWhiteSpace(envRoot) && Directory.Exists(envRoot))
        return Path.GetFullPath(envRoot);
    if (!string.IsNullOrWhiteSpace(scriptFile))
    {
        string fullScript = Path.GetFullPath(scriptFile);
        string scriptDir = Path.GetDirectoryName(fullScript);
        if (!string.IsNullOrEmpty(scriptDir))
        {
            string parentDir = Directory.GetParent(scriptDir)?.FullName;
            if (!string.IsNullOrEmpty(parentDir) && Directory.Exists(Path.Combine(parentDir, "src", "phase2")))
                return parentDir;
            if (Directory.Exists(Path.Combine(scriptDir, "src", "phase2")))
                return scriptDir;
        }
    }
    string cwd = Directory.GetCurrentDirectory();
    if (Directory.Exists(Path.Combine(cwd, "src", "phase2")))
        return Path.GetFullPath(cwd);
    string cwdParent = Directory.GetParent(cwd)?.FullName;
    if (!string.IsNullOrEmpty(cwdParent) && Directory.Exists(Path.Combine(cwdParent, "src", "phase2")))
        return Path.GetFullPath(cwdParent);
    throw new DirectoryNotFoundException("Cannot resolve Wuppo-CoopMod root directory from script path or working directory.");
}

string modRootResolved = ResolveModRoot();

GlobalDecompileContext globalCtx = new(Data);
var settings = Data.ToolInfo.DecompilerSettings;

string[] checkObjects = { "objCoopManager", "objCoopMenu", "obj_remote_wum", "obj_coop_atk_dummy" };
foreach (var oname in checkObjects)
{
    var obj = Data.GameObjects.ByName(oname);
    if (obj is null) throw new Exception("Missing object: " + oname);
    int totalEvents = obj.Events.Sum(evList => evList.Count);
    string parentName = obj.ParentId?.Name?.Content ?? "none";
    Console.WriteLine($"[Verify-P4] Object {oname} (ID={Data.GameObjects.IndexOf(obj)}, Persist={obj.Persistent}, Vis={obj.Visible}, Parent={parentName}, Spr={obj.Sprite?.Name?.Content ?? "none"}) -> {totalEvents} events");
}

string[] coopGlobalScripts = {
    "gml_GlobalScript_scrCoopLocale",
    "gml_GlobalScript_scrCoopCore",
    "gml_GlobalScript_scrCoopMenuDraw",
    "gml_GlobalScript_scrCoopMinimap",
    "gml_GlobalScript_scrCoopDebug",
    "gml_GlobalScript_scrCoopCombat",
    "gml_GlobalScript_scrCoopEnemies",
    "gml_GlobalScript_scrCoopBossRegistry",
    "gml_GlobalScript_scrCoopBossKernel",
    "gml_GlobalScript_scrCoopBossDrvSimple",
    "gml_GlobalScript_scrCoopBossDrvMedium",
    "gml_GlobalScript_scrCoopBossDrvHeavy",
    "gml_GlobalScript_scrCoopBossSync",
    "gml_GlobalScript_scrCoopBossDeathRevive",
    "gml_GlobalScript_scrCoopBossAdapters"
};
foreach (var gsName in coopGlobalScripts)
{
    var gsCode = Data.Code.ByName(gsName);
    if (gsCode is null) throw new Exception("Missing GlobalScript code: " + gsName);
    if (!Data.GlobalInitScripts.Any(gi => gi.Code == gsCode))
    {
        throw new Exception("GlobalScript not registered in GlobalInitScripts: " + gsName);
    }
    Console.WriteLine($"[Verify-P4] Verified GlobalInitScript: {gsName}");
}

string[] checkCodes = {
    "gml_GlobalScript_scrCoopLocale",
    "gml_GlobalScript_scrCoopCore",
    "gml_GlobalScript_scrCoopMenuDraw",
    "gml_GlobalScript_scrCoopMinimap",
    "gml_GlobalScript_scrCoopDebug",
    "gml_GlobalScript_scrCoopCombat",
    "gml_GlobalScript_scrCoopEnemies",
    "gml_GlobalScript_scrCoopBossRegistry",
    "gml_GlobalScript_scrCoopBossKernel",
    "gml_GlobalScript_scrCoopBossDrvSimple",
    "gml_GlobalScript_scrCoopBossDrvMedium",
    "gml_GlobalScript_scrCoopBossDrvHeavy",
    "gml_GlobalScript_scrCoopBossSync",
    "gml_GlobalScript_scrCoopBossDeathRevive",
    "gml_GlobalScript_scrCoopBossAdapters",
    "gml_GlobalScript_scrDrawGui",
    "gml_GlobalScript_scrDrawGui2",
    "gml_GlobalScript_scrLightNshaderDrawLogosAndUTR",
    "gml_GlobalScript_scrMinimapDrawArea",
    "gml_GlobalScript_scrBoboDraw",
    "gml_GlobalScript_scrEnemyGetHit",
    "gml_GlobalScript_scrEnemyDie",
    "gml_GlobalScript_scrBossHPupdate",
    "gml_GlobalScript_scrBossInitialize",
    "gml_GlobalScript_scrBosskill",
    "gml_GlobalScript_scrAddItemToInventory",
    "gml_GlobalScript_scrLoadGame2",
    "gml_GlobalScript_scrRestartToTitleScreen",
    "gml_GlobalScript_scrRoomChange",
    "gml_GlobalScript_scrCancelAllDialoguesAndChoices",
    "gml_GlobalScript_scrGotTalkMouth",
    "gml_GlobalScript_scrTalkMouthImg",
    "gml_GlobalScript_scrDialogueAllDraw2",
    "gml_Object_objDialogueAll_Alarm_1",
    "gml_Object_objDialogueAll_Alarm_2",
    "gml_Object_objDialogueAll_Step_0",
    "gml_Object_objDialogueChoice_Step_0",
    "gml_Object_objTheLift_Step_0",
    "gml_GlobalScript_scrBoboDontLeaveMapOnAccident",
    "gml_GlobalScript_scrBoboDead",
    "gml_Object_objBobo_Other_1",
    "gml_Object_objFG18_9_Create_0",
    "gml_Object_objFG18_9_Alarm_0",
    "gml_Object_objCamera_Step_2",
    "gml_Object_objBossCameraMini_Step_0",
    "gml_Object_objBossCameraV2_Step_1",
    "gml_Object_objPause_Create_0",
    "gml_Object_objPause_Step_0",
    "gml_Object_objPause_Alarm_0",
    "gml_Object_objPause_Draw_0",
    "gml_Object_objDSloadgame_Alarm_0",
    "gml_Object_objFishyboss_Create_0",
    "gml_Object_objFishyboss_Step_0",
    "gml_Object_objFishyboss_Alarm_0",
    "gml_Object_objFishyboss_Alarm_1",
    "gml_Object_objFishyboss_Alarm_2",
    "gml_Object_objWehaPickup_Collision_parPlayer",
    "gml_Object_objDustbossatk2_Create_0",
    "gml_Object_objBlendbjick_Create_0",
    "gml_Object_objBlendbjick_Step_0",
    "gml_Object_objBlendbjick_Alarm_0",
    "gml_Object_objBlendbjick_Destroy_0",
    "gml_Object_objBlendbjickMask_Step_1",
    "gml_Object_objBlendbjickMask_Step_2",
    "gml_Object_objMiniBlendbjick_Create_0",
    "gml_Object_objMiniBlendbjick_Step_0",
    "gml_GlobalScript_scrBKhpDown",
    "gml_Object_objBlafknoft_Create_0",
    "gml_Object_objBlafknoftFoot_Create_0",
    "gml_Object_objBlafknoft_Step_0",
    "gml_Object_objBlafknoft_Alarm_0",
    "gml_Object_objBlafknoft_Alarm_1",
    "gml_Object_objBlafknoft_Alarm_4",
    "gml_Object_objBlafknoft_Destroy_0",
    "gml_Object_objBlafknoftFoot_Step_0",
    "gml_Object_objBKrock_Collision_parBoboAtk",
    "gml_Object_objBKrock_Collision_objBlioneSlash",
    "gml_Object_objBossHP_Step_0",
    "gml_Object_objDSblafknoftImplode_Create_0",
    "gml_Object_objDSblafknoftImplode_Step_0",
    "gml_Object_objSpierBlione2_blafknoft_Step_0",
    "gml_Object_objSpierBlione2_blafknoft_Alarm_11",
    "gml_Object_objMurk_Step_0",
    "gml_Object_objMurk_Alarm_11",
    "gml_GlobalScript_scrDayOne4_objKingCone_Alarm5_1",
    "gml_Object_objTLWFfist_Step_0",
    "gml_Object_objSpierBlione_Step_0",
    "gml_Object_objSpierBlione_Alarm_1",
    "gml_Object_objSpierBlione_Alarm_2",
    "gml_Object_objSpierBlione_Alarm_11",
    "gml_Object_objSpierBlioneHuis1_Step_0",
    "gml_Object_objDefinitiveSpierBlioneBossBattle_Step_0",
    "gml_Object_objSpierBlioneThrowStick_Create_0",
    "gml_Object_objBlioneSlash_Collision_objBobo",
    "gml_Object_objSpierBlioneThrowStick_Collision_parPlayer",
    "gml_Object_objDustboss_Create_0",
    "gml_Object_objDUSTBALL_Collision_parBoboAtk",
    "gml_Object_objDustboss_Step_0",
    "gml_Object_objDustboss_Alarm_6",
    "gml_Object_objKingCone_Create_0",
    "gml_Object_objLightNshader_KeyPress_116",
    "gml_Object_objLightNshader_KeyPress_117",
    "gml_Object_objLightNshader_Step_2",
    "gml_Object_objCoopManager_Other_4",
    "gml_Object_objKingCone_Step_0",
    "gml_Object_objKingCone_Alarm_5",
    "gml_Object_objKingCone_Destroy_0",
    "gml_Object_objKC_tongue_Collision_objBobo",
    "gml_Object_objKC_tongue_Destroy_0",
    "gml_Object_objBulga_Create_0",
    "gml_Object_objWaterKneft_Create_0",
    "gml_Object_objTLWF_Step_0",
    "gml_Object_objTLWF_Alarm_1",
    "gml_Object_objTLWF_Alarm_3",
    "gml_Object_objTLWFfist_Step_0",
    "gml_Object_objMurk_Step_0",
    "gml_Object_objMurk_Alarm_5",
    "gml_Object_objMurk_Alarm_10",
    "gml_Object_objMurk_Alarm_11",
    "gml_GlobalScript_scrBossCameraZoomOut",
    "gml_Object_objKnevisCreator_Collision_objBobo",
    "gml_Object_objKnevis_Step_0",
    "gml_Object_objKnevis_Destroy_0",
    "gml_Object_objKnevis_Alarm_0",
    "gml_Object_objKnevis_Alarm_1",
    "gml_Object_objKnevis_Alarm_2",
    "gml_Object_objKnevis_Alarm_4",
    "gml_Object_objKnevis_Alarm_5",
    "gml_Object_objKnevis_Alarm_11",
    "gml_Object_objKnevisSuckin_Step_0",
    "gml_Object_objKnevisSuckin_Collision_objBoboGumball",
    "gml_Object_objKnevisUltraSuck_Step_0",
    "gml_Object_objChefnaquer_Step_0",
    "gml_Object_objAllFnakkersAreAMiniBossController_Create_0",
    "gml_Object_objAllFnakkersAreAMiniBossController_Step_0",
    "gml_Object_objFnakker1_Step_0",
    "gml_Object_objFnakFrank1_Step_0",
    "gml_Object_objFnakker1_Alarm_0",
    "gml_Object_objBlione1_Step_0",
    "gml_Object_objBlione1_Alarm_0",
    "gml_GlobalScript_scrBlioneHurt",
    "gml_Object_objBlioneHp1_Step_0",
    "gml_Object_objBlione1_Draw_0",
    "gml_Object_objSpierBlione_Draw_0",
    "gml_Object_objBlione2_blafknoft_Draw_0",
    "gml_Object_objSpierBlione2_blafknoft_Draw_0",
    "gml_Object_objKnijp_Step_0",
    "gml_Object_objKnef_Step_0",
    "gml_Object_objKregp_Step_0",
    "gml_Object_objBulga_Step_0",
    "gml_Object_objMuilkruip_Step_0",
    "gml_Object_objOldTwnKneft1_Step_0",
    "gml_Object_objWaterKneft_Step_0",
    "gml_Object_objWorm1_Step_0",
    "gml_Object_objSpom_Step_0",
    "gml_Object_objVerminCreator_Alarm_0",
    "gml_GlobalScript_scrEnemyHP",
    "gml_Object_parSewerVermin_Collision_parBoboAtk",
    "gml_Object_parSewerVermin_Destroy_0",
    "gml_Object_objBulga_Destroy_0",
    "gml_Object_objBulgaSelfdestruct_Step_0",
    "gml_Object_objBulgaSelfdestruct_Destroy_0",
    "gml_Object_objHarft_Create_0",
    "gml_Object_objHarft_Step_0",
    "gml_Object_objDreamBoboGumball_Step_0",
    "gml_Object_objFnakRock_Alarm_0",
    "gml_Object_objBankkrent_Step_0",
    "gml_Object_objBankkrent_Alarm_11",
    "gml_GlobalScript_scrBankkrent2Warp",
    "gml_GlobalScript_scrDayOne5_objBankkrentBossController_EndStep",
    "gml_Object_objBankkrentBossController_Step_0",
    "gml_Object_objBankkrentDefinitivePhase1Controller_Step_0",
    "gml_Object_objBankkrentDefinitiveController_Step_0",
    "gml_Object_objBramFight_Step_2",
    "gml_Object_objBramFight_Destroy_0",
    "gml_Object_objVerminCreator_Destroy_0",
    "gml_Object_objTubias_Alarm_5",
    "gml_Object_objChefnaquer_Destroy_0",
    "gml_Object_objChefnaquerController_Step_0"
};

string verifyDir = Path.Combine(modRootResolved, "decompiled", "verified_phase4");
Directory.CreateDirectory(verifyDir);

foreach (var cn in checkCodes)
{
    var code = Data.Code.ByName(cn);
    if (code is null) throw new Exception("Missing code: " + cn);
    string gml = new Underanalyzer.Decompiler.DecompileContext(globalCtx, code, settings).DecompileToString();
    File.WriteAllText(Path.Combine(verifyDir, cn + ".gml"), gml);
    Console.WriteLine($"[Verify-P4] Decompiled {cn} OK ({gml.Length} chars)");
}

string DecompileSingle(string cn)
{
    var c = Data.Code.ByName(cn) ?? throw new Exception("Missing code: " + cn);
    return new Underanalyzer.Decompiler.DecompileContext(globalCtx, c, settings).DecompileToString();
}

string gmlRemoteWumCreate = DecompileSingle("gml_Object_obj_remote_wum_Create_0");
if (!gmlRemoteWumCreate.Contains("FRwear = 0"))
    throw new Exception("Regression: obj_remote_wum_Create_0 missing FRwear = 0!");

string gmlCoopCore = DecompileSingle("gml_GlobalScript_scrCoopCore");
if (!gmlCoopCore.Contains("slot_udp_verified") || !gmlCoopCore.Contains("scrCoopPushHostStateTcpNow") || !gmlCoopCore.Contains("host_last_seq = 0"))
    throw new Exception("Regression: scrCoopCore missing bidirectional UDP verification or host_last_seq reset!");
if (!gmlCoopCore.Contains("scrCoopWriteActorStatePayload") || !gmlCoopCore.Contains("scrCoopBuildHostStatePacket") || !gmlCoopCore.Contains("scrCoopLogLevel"))
    throw new Exception("Regression: scrCoopCore missing deduplicated serializer/pkt11 builder or tiered logging!");
if (!gmlCoopCore.Contains("scrCoopProtocolVersion") || !gmlCoopCore.Contains("scrCoopEncodeAngleS16") || !gmlCoopCore.Contains("slot_proto_ok") || !gmlCoopCore.Contains("bsize != 76"))
    throw new Exception("Regression: scrCoopCore missing protocol v2 handshake check or 64-byte quantized pkt=10/11 frame guard!");

string gmlCoopDebug = DecompileSingle("gml_GlobalScript_scrCoopDebug");
bool expectDbgHotkeys = string.Equals(Environment.GetEnvironmentVariable("WUPPO_COOP_DEBUG_HOTKEYS"), "1", StringComparison.OrdinalIgnoreCase);
if (expectDbgHotkeys)
{
    if (!gmlCoopDebug.Contains("COOP_DEBUG_HOTKEYS = 1") && !gmlCoopDebug.Contains("COOP_DEBUG_HOTKEYS = true"))
        throw new Exception("Regression: dev build WUPPO_COOP_DEBUG_HOTKEYS=1 failed to enable COOP_DEBUG_HOTKEYS!");
    int idxHandlePkt40 = gmlCoopDebug.IndexOf("function scrCoopHandleDebugInstaKillPacket");
    int idxTriggerF3   = gmlCoopDebug.IndexOf("function scrCoopTriggerDebugInstantKill");
    if (idxHandlePkt40 < 0 || idxTriggerF3 <= idxHandlePkt40)
        throw new Exception("Regression: missing scrCoopHandleDebugInstaKillPacket in dev scrCoopDebug!");
    string bodyPkt40 = gmlCoopDebug.Substring(idxHandlePkt40, idxTriggerF3 - idxHandlePkt40);
    if (!bodyPkt40.Contains("coop_debug_hotkeys"))
        throw new Exception("Regression: scrCoopHandleDebugInstaKillPacket missing local coop_debug_hotkeys guard!");
}
else
{
    if (!gmlCoopDebug.Contains("COOP_DEBUG_HOTKEYS = 0") && !gmlCoopDebug.Contains("COOP_DEBUG_HOTKEYS = false"))
        throw new Exception("Regression: scrCoopDebug release default COOP_DEBUG_HOTKEYS must be false/0!");
    string[] requiredReleaseStubs = {
        "function scrCoopIsDebugHotkeysAllowed",
        "function scrCoopAutoTestEnsureInit",
        "function scrCoopClearDarkRoomDebugGlow",
        "function scrCoopApplyPostBossWarpSetup",
        "function scrCoopUpdateDebugHotkeys",
        "function scrCoopTickAudioRadarHeartbeat",
        "function scrCoopSyncDebugWindowCaption",
        "function scrCoopAutoTestTick",
        "function scrCoopDebugHudDraw",
        "function scrCoopFindPrimaryTeleportPeer",
        "function scrCoopDebugMenuOverlayDraw",
        "function scrCoopDebugMenuTeleportStep",
        "function scrCoopHandleDebugInstaKillPacket"
    };
    foreach (string reqStub in requiredReleaseStubs)
    {
        if (!gmlCoopDebug.Contains(reqStub))
            throw new Exception($"Regression: official release scrCoopDebug missing stub '{reqStub}'!");
    }
    string[] forbiddenReleaseSymbols = {
        "scrCoopAutoTestTickCoreMode",
        "scrCoopAutoTestTickQuadMode",
        "[AUTOTEST_BOSS_RESULT]",
        "scrCoopTriggerDebugInstantKill",
        "scrCoopGrantBossTestLoadout"
    };
    foreach (string forbiddenSym in forbiddenReleaseSymbols)
    {
        if (gmlCoopDebug.Contains(forbiddenSym))
            throw new Exception($"Release Purity Violation: official release gml_GlobalScript_scrCoopDebug leaked dev symbol '{forbiddenSym}'!");
    }
}

string gmlMgrStep0 = DecompileSingle("gml_Object_objCoopManager_Step_0");
if (!gmlMgrStep0.Contains("boss_diag_tick"))
    throw new Exception("Regression: objCoopManager_Step_0 missing boss_diag_tick throttled single loop!");

string gmlCoopEnemies = DecompileSingle("gml_GlobalScript_scrCoopEnemies");
if (!gmlCoopEnemies.Contains("slot_udp_verified"))
    throw new Exception("Regression: scrCoopEnemies missing slot_udp_verified gate!");
if (!gmlCoopEnemies.Contains("objFnakKnarf1") || !gmlCoopEnemies.Contains("objFnakPelvin1") || !gmlCoopEnemies.Contains("objFnakFrank1") || !gmlCoopEnemies.Contains("objFnakGnurk1") || !gmlCoopEnemies.Contains("scrCoopOnParFnakDied"))
    throw new Exception("Regression: scrCoopEnemies missing named gang Fnakker sync or scrCoopOnParFnakDied!");

string gmlFrankStep = DecompileSingle("gml_Object_objFnakFrank1_Step_0");
if (!gmlFrankStep.Contains("scrCoopIsEnemyPuppet"))
    throw new Exception("Regression: objFnakFrank1_Step_0 missing scrCoopIsEnemyPuppet guard!");

string gmlAfcCreate = DecompileSingle("gml_Object_objAllFnakkersAreAMiniBossController_Create_0");
if (!gmlAfcCreate.Contains("instance_number(objAllFnakkersAreAMiniBossController) > 1"))
    throw new Exception("Regression: objAllFnakkersAreAMiniBossController_Create_0 missing singleton guard!");

string gmlAfcStep = DecompileSingle("gml_Object_objAllFnakkersAreAMiniBossController_Step_0");
if (!gmlAfcStep.Contains("scrCoopAmIBossAuthority") || !gmlAfcStep.Contains("scrCoopSendBossHpSyncNow"))
    throw new Exception("Regression: objAllFnakkersAreAMiniBossController_Step_0 missing authority-only HP bar drive!");

string gmlCoopCombat = DecompileSingle("gml_GlobalScript_scrCoopCombat");
if (!gmlCoopCombat.Contains("coop_hp_scaled") || !gmlCoopCombat.Contains("scrCoopSendBossHpSyncNow") || !gmlCoopCombat.Contains("scrCoopIsNamedGangFnakObj"))
    throw new Exception("Regression: scrCoopCombat missing coop_hp_scaled guard, scrCoopSendBossHpSyncNow, or named leader distance relaxation!");

string gmlCoopBossSync = DecompileSingle("gml_GlobalScript_scrCoopBossSync");
string gmlBossKernel = DecompileSingle("gml_GlobalScript_scrCoopBossKernel");
string gmlBossDrvSimple = DecompileSingle("gml_GlobalScript_scrCoopBossDrvSimple");
string gmlBossDrvMedium = DecompileSingle("gml_GlobalScript_scrCoopBossDrvMedium");
string gmlBossDrvHeavy = DecompileSingle("gml_GlobalScript_scrCoopBossDrvHeavy");
if (gmlBossDrvSimple.Contains(".CheckAlarm(") || gmlBossDrvSimple.Contains(".alarmSet(") ||
    gmlBossDrvMedium.Contains(".CheckAlarm(") || gmlBossDrvMedium.Contains(".alarmSet(") ||
    gmlBossDrvHeavy.Contains(".CheckAlarm(") || gmlBossDrvHeavy.Contains(".alarmSet("))
    throw new Exception("Regression: Boss V2 driver scripts (Simple/Medium/Heavy) must NOT contain instance dot-calls '.CheckAlarm(' or '.alarmSet('!");
if (!gmlBossDrvSimple.Contains("pkt35_fnak_gang") || !gmlBossDrvSimple.Contains("alarm[1] = -1") || !gmlBossDrvSimple.Contains("scrCoopForceClearNonSlabParFnaks") || !gmlBossDrvSimple.Contains("pkt22_fnak_gang"))
    throw new Exception("Regression: scrCoopBossDrvSimple missing pkt=35/pkt=22 gang wake, scrCoopForceClearNonSlabParFnaks, or Pelvin alarm[1] cleanup!");

string gmlCancelDia = DecompileSingle("gml_GlobalScript_scrCancelAllDialoguesAndChoices");
string gmlGotTalkMouth = DecompileSingle("gml_GlobalScript_scrGotTalkMouth");
string gmlTalkMouth = DecompileSingle("gml_GlobalScript_scrTalkMouthImg");
string gmlDiaAlarm2 = DecompileSingle("gml_Object_objDialogueAll_Alarm_2");
if (!gmlGotTalkMouth.TrimStart().StartsWith("function ") || !gmlTalkMouth.TrimStart().StartsWith("function "))
    throw new Exception("Regression: gml_GlobalScript_scrGotTalkMouth / scrTalkMouthImg has top-level code outside function wrapper!");
if (!gmlCancelDia.Contains("alarm[2] = -1") || !gmlGotTalkMouth.Contains("whostalking >= 0") || !gmlTalkMouth.Contains("whostalking >= 0") || !gmlDiaAlarm2.Contains("whostalking < 0"))
    throw new Exception("Regression: missing whostalking >= 0 / alarm[2] = -1 dialogue cancel crash protection!");

string gmlBoboDraw = DecompileSingle("gml_GlobalScript_scrBoboDraw");
string gmlMenuDraw = DecompileSingle("gml_GlobalScript_scrCoopMenuDraw");
if (!gmlBoboDraw.Contains("scrCoopDrawRemoteCarriedItem") || !gmlMenuDraw.Contains("scrCoopDrawRemoteCarriedItem"))
    throw new Exception("Regression: missing scrCoopDrawRemoteCarriedItem for remote Bliek/MiniFnak/KnevisHat rendering!");
if (!gmlCoopCombat.Contains("variable_instance_exists(best_inst, \"Hp\")") || !gmlBossDrvHeavy.Contains("scrCoopWakeUpBankkrentPhase1"))
    throw new Exception("Regression: missing scrCoopWakeUpBankkrentPhase1 in V2 driver & Hp existence guard!");

// Final Boss Bankkrent Phase 1 & Phase 2 V2 microkernel 4-point sync checks
string gmlCoopBossReg = DecompileSingle("gml_GlobalScript_scrCoopBossRegistry");
if (!gmlBossKernel.Contains("scrCoopBossDrv_BankkrentP2") || !gmlBossKernel.Contains("scrCoopBossDrv_BankkrentP1"))
    throw new Exception("Regression: scrCoopBossKernel missing bkind=12/13 V2 dispatch for Bankkrent Phase 1/2!");

if (!gmlBossDrvHeavy.Contains("scrCoopFinalizeBankkrentPhase1") || !gmlBossDrvHeavy.Contains("scrCoopFinalizeBankkrentPhase2") || !gmlBossDrvHeavy.Contains("scrCoopWakeUpBankkrentPhase2") || !gmlBossDrvHeavy.Contains("coop_remote_init_wake") || !gmlBossDrvHeavy.Contains("scrCoopSyncRemoteBankkrentBody"))
    throw new Exception("Regression: scrCoopBossDrvHeavy missing Bankkrent Phase 1/2 finalize, wake, re-entrancy guard, or body sync!");
if (expectDbgHotkeys && !gmlCoopDebug.Contains("scrCoopBossKernelExecuteInstantKill"))
    throw new Exception("Regression: scrCoopDebug F3 missing scrCoopBossKernelExecuteInstantKill unified V2 handler!");

if (gmlCoopCombat.Contains("LightHP = max(1, round(LightHP *"))
    throw new Exception("Regression: scrCoopApplyBossInitScaling must NOT multiply LightHP survival timer by co-op multiplier!");
if (!gmlBossDrvHeavy.Contains("HEAL_bonus_bar") || !gmlBossDrvHeavy.Contains("state = 12"))
    throw new Exception("Regression: scrCoopBossDrvHeavy missing Bankkrent remote eye-hit heart threshold or state=12 stun trigger!");

string gmlDayOne5EndStep = DecompileSingle("gml_GlobalScript_scrDayOne5_objBankkrentBossController_EndStep");
if (!gmlDayOne5EndStep.TrimStart().StartsWith("function ") || !gmlDayOne5EndStep.Contains("scrCoopShouldSuppressBankkrentP1Ai"))
    throw new Exception("Regression: scrDayOne5_objBankkrentBossController_EndStep wrapper broken or missing P1 AI suppression!");

string gmlBkDefP1Step = DecompileSingle("gml_Object_objBankkrentDefinitivePhase1Controller_Step_0");
string gmlBkDefP2Step = DecompileSingle("gml_Object_objBankkrentDefinitiveController_Step_0");
if (!gmlBkDefP1Step.Contains("scrCoopSyncRemoteBankkrentBody") || !gmlBkDefP2Step.Contains("scrCoopIsBankkrent2Puppet") || !gmlBkDefP2Step.Contains("coop_auth_light_hp") || !gmlBkDefP2Step.Contains("scrCoopSyncRemoteBankkrentBody"))
    throw new Exception("Regression: Bankkrent Definitive Phase 1/2 Step_0 missing puppet authority gate or body sync!");

string gmlBk2Warp = DecompileSingle("gml_GlobalScript_scrBankkrent2Warp");
if (!gmlBk2Warp.TrimStart().StartsWith("function ") || !gmlBk2Warp.Contains("scrCoopIsBankkrent2Puppet"))
    throw new Exception("Regression: gml_GlobalScript_scrBankkrent2Warp wrapper broken or missing puppet warp short-circuit!");

if (!gmlBossDrvHeavy.Contains("scrBankkrentAppearence") || !gmlBossDrvHeavy.Contains("scrCoopClearBankkrentPrePhase2Cutscene") || !gmlBossDrvHeavy.Contains("attacked_times"))
    throw new Exception("Regression: scrCoopBossDrvHeavy missing Bankkrent face variant sync, PrePhase2 cleanup helper, or attacked_times sync!");

string gmlDeathRevive = DecompileSingle("gml_GlobalScript_scrCoopBossDeathRevive");
int bkDefP2ObjId_v = Data.GameObjects.IndexOf(Data.GameObjects.ByName("objBankkrentDefinitiveController"));
int bkSpiritBombObjId_v = Data.GameObjects.IndexOf(Data.GameObjects.ByName("objBankkrentSpiritBomb"));
int bkFredrickObjId_v = Data.GameObjects.IndexOf(Data.GameObjects.ByName("objBankkrentFredrick"));
if (!gmlDeathRevive.Contains("scrCoopBossKernelSilentClearForWipe") || (!gmlBossDrvHeavy.Contains("objBankkrentDefinitiveController") && !gmlBossDrvHeavy.Contains($"({bkDefP2ObjId_v})")) || (!gmlBossDrvHeavy.Contains("objBankkrentSpiritBomb") && !gmlBossDrvHeavy.Contains($"({bkSpiritBombObjId_v})")) || (!gmlBossDrvHeavy.Contains("objBankkrentFredrick") && !gmlBossDrvHeavy.Contains($"({bkFredrickObjId_v})")))
    throw new Exception("Regression: scrCoopBossDeathRevive / scrCoopBossDrvHeavy missing Bankkrent Phase 1/2 V2 silent wipe cleanup!");

if (!gmlCoopCombat.Contains("_cur_dmg * (_target_max / _cur_max)"))
    throw new Exception("Regression: scrCoopApplyBossInitScaling missing pre-damaged wake HP preservation!");

if (!gmlMenuDraw.Contains("scrCoopIsEscMapMenuOpen") || (expectDbgHotkeys && !gmlCoopDebug.Contains("scrCoopIsEscMapMenuOpen")))
    throw new Exception("Regression: scrCoopMenuDraw / scrCoopDebug missing scrCoopIsEscMapMenuOpen gate!");

string gmlMgrCreate0 = DecompileSingle("gml_Object_objCoopManager_Create_0");
if (!gmlCoopCore.Contains("scrCoopIsMenuHidingDialogue") || !gmlCoopCore.Contains("scrCoopIsDialogueInputBlocked") || !gmlMgrCreate0.Contains("dialogue_block_cd") || !gmlMgrStep0.Contains("dialogue_block_cd"))
    throw new Exception("Regression: missing scrCoopIsMenuHidingDialogue / scrCoopIsDialogueInputBlocked / dialogue_block_cd 3-frame lock!");

string gmlDrawGui = DecompileSingle("gml_GlobalScript_scrDrawGui");
string gmlDrawGui2 = DecompileSingle("gml_GlobalScript_scrDrawGui2");
string gmlDrawLogosUtr = DecompileSingle("gml_GlobalScript_scrLightNshaderDrawLogosAndUTR");
if (!gmlDrawGui.TrimStart().StartsWith("function ") || !gmlDrawGui2.TrimStart().StartsWith("function ") || !gmlDrawLogosUtr.TrimStart().StartsWith("function "))
    throw new Exception("Regression: scrDrawGui / scrDrawGui2 / scrLightNshaderDrawLogosAndUTR function wrapper broken!");
if (!gmlDrawGui.Contains("scrCoopIsMenuHidingDialogue") || !gmlDrawGui2.Contains("scrCoopIsMenuHidingDialogue") || !gmlDrawLogosUtr.Contains("scrCoopIsMenuHidingDialogue"))
    throw new Exception("Regression: scrDrawGui / scrDrawGui2 / scrLightNshaderDrawLogosAndUTR missing scrCoopIsMenuHidingDialogue guard!");

string gmlDiaChoiceStep = DecompileSingle("gml_Object_objDialogueChoice_Step_0");
string gmlDiaAllStep = DecompileSingle("gml_Object_objDialogueAll_Step_0");
if (!gmlDiaChoiceStep.Contains("scrCoopIsDialogueInputBlocked") || !gmlDiaAllStep.Contains("scrCoopIsDialogueInputBlocked"))
    throw new Exception("Regression: objDialogueChoice_Step_0 / objDialogueAll_Step_0 missing scrCoopIsDialogueInputBlocked guard!");

if (!gmlCoopCore.Contains("coop_debug.prev.log") || !gmlCoopCore.Contains("scrCoopShowNetToast") || !gmlMgrStep0.Contains("host_last_seen") || !gmlMgrStep0.Contains("18000") || !gmlMenuDraw.Contains("net_toast_timer"))
    throw new Exception("Regression: missing 18s ghost-slot heartbeat timeout, 3s critical net toast, or 512KB coop_debug.log startup rotation!");

if (!gmlBossDrvMedium.Contains("objSpierBlione") || !gmlBossDrvSimple.Contains("objChefnaquerRock") || !gmlBossDrvSimple.Contains("objHarft") || !gmlBossDrvSimple.Contains("objBramFight"))
    throw new Exception("Regression: wipe cleanup missing SpierBlione (scrCoopBossDrvMedium) or Chefnaquer / Harft / BramFight (scrCoopBossDrvSimple)!");

string gmlBramStep2 = DecompileSingle("gml_Object_objBramFight_Step_2");
string gmlBramDestroy = DecompileSingle("gml_Object_objBramFight_Destroy_0");
if (!gmlBossDrvSimple.Contains("scrCoopBossDrv_BramFight") || !gmlBramStep2.Contains("scrCoopHasStandingBramPeer") || !gmlBramStep2.Contains("objEnemyGumball") || !gmlBramDestroy.Contains("coop_silent_boss_cleanup"))
    throw new Exception("Regression: objBramFight bkind=14 V2 driver or silent wipe guard missing!");

string gmlEnemyHP = DecompileSingle("gml_GlobalScript_scrEnemyHP");
string gmlEnemyGotHit = DecompileSingle("gml_GlobalScript_scrEnemyGotHit");
string gmlVerminAlarm0 = DecompileSingle("gml_Object_objVerminCreator_Alarm_0");
string gmlVerminCol = DecompileSingle("gml_Object_parSewerVermin_Collision_parBoboAtk");
string gmlBulgaSdStep = DecompileSingle("gml_Object_objBulgaSelfdestruct_Step_0");
if (!gmlEnemyHP.TrimStart().StartsWith("function ") || !gmlEnemyHP.Contains("scrCoopScaleVerminWaveMobHp") || !gmlEnemyGotHit.TrimStart().StartsWith("function ") || !gmlEnemyGotHit.Contains("objBulgaSelfdestruct"))
    throw new Exception("Regression: gml_GlobalScript_scrEnemyHP / scrEnemyGotHit wrapper broken or missing Sewer Vermin / BulgaSelfdestruct guard!");
if (!gmlCoopCombat.Contains("_is_sewer_vermin") || !gmlCoopCombat.Contains("_dif_vhp") || !gmlCoopCombat.Contains("scrCoopScaleVerminWaveMobHp") || !gmlVerminAlarm0.Contains("coop_last_sent_hp1") || !gmlVerminAlarm0.Contains("scrCoopSendBossHpSyncNow") || !gmlVerminCol.Contains("scrCoopAmIBossAuthority") || !gmlBulgaSdStep.Contains("scrCoopIsEnemyPuppet") || !gmlCoopEnemies.Contains("kind = 9"))
    throw new Exception("Regression: Sewer Vermin Boss remote damage deduction / pkt=22 authority HP sync / BulgaSelfdestruct kind=9 sync missing!");

string gmlHarftCreate = DecompileSingle("gml_Object_objHarft_Create_0");
string gmlHarftStep = DecompileSingle("gml_Object_objHarft_Step_0");
string gmlDreamGumStep = DecompileSingle("gml_Object_objDreamBoboGumball_Step_0");
if (!gmlCoopCombat.Contains("coop_base_buik_max") || !gmlCoopCombat.Contains("scrCoopScaleSpierBlioneGuards") || !gmlCoopCombat.Contains("scrCoopScaleHarftHpTick") || !gmlCoopCombat.Contains("_dsum_slab") || !gmlHarftCreate.Contains("scrCoopScaleHarftHpTick") || !gmlHarftStep.Contains("scrCoopScaleHarftHpTick") || !gmlDreamGumStep.Contains("scrCoopOnLocalEnemyDamaged"))
    throw new Exception("Regression: missing Knevis buik_max/waste scaling, Harft Create/Step HP scaling, SpierBlione guard scaling, or SlabFnakker/Vermin dynamic scaling!");

// Part 1 regressions: objVerminCreator_Alarm_0 top BossAuthority guard + zero with(all) in dynamic Boss scaling
if (gmlVerminAlarm0.Contains("scrCoopAmIRoomAuthority"))
    throw new Exception("Regression: objVerminCreator_Alarm_0 still uses scrCoopAmIRoomAuthority instead of scrCoopAmIBossAuthority!");
int idxVerminAuth = gmlVerminAlarm0.IndexOf("scrCoopAmIBossAuthority");
int idxVerminKill = gmlVerminAlarm0.IndexOf("scrBosskill");
if (idxVerminAuth < 0 || idxVerminKill < 0 || idxVerminAuth > idxVerminKill)
    throw new Exception("Regression: objVerminCreator_Alarm_0 scrCoopAmIBossAuthority guard must run BEFORE scrBosskill()!");
if (gmlCoopCombat.Contains("with (all)") || gmlCoopBossReg.Contains("with (all)"))
    throw new Exception("Regression: scrCoopCombat or scrCoopBossRegistry still contains full-room with (all) scan!");

// Part 2 checks: wuppo_steam.dll UndertaleExtension + EXTN productIdData + Steam Lobby/Invite/P2P GML integration
var steamExt = Data.Extensions.FirstOrDefault(e => e.Name?.Content == "wuppo_steam");
if (steamExt == null || steamExt.Files.Count != 1 || steamExt.Files[0].Filename?.Content != "wuppo_steam.dll" || steamExt.Files[0].Functions.Count != 20)
    throw new Exception("Regression: wuppo_steam.dll UndertaleExtension missing or function count != 20!");
if (Data.FORM.Chunks.ContainsKey("EXTN") && Data.FORM.Chunks["EXTN"] is UndertaleChunkEXTN verifyExtn && verifyExtn.productIdData != null)
{
    if (verifyExtn.productIdData.Count != Data.Extensions.Count)
        throw new Exception($"Regression: EXTN productIdData count ({verifyExtn.productIdData.Count}) != Extensions count ({Data.Extensions.Count})!");
}
if (!gmlCoopCore.Contains("wuppo_steam_host_start") || !gmlCoopCore.Contains("wuppo_steam_get_host_state") || !gmlCoopCore.Contains("steam_host_timer") || !gmlCoopCore.Contains("scrCoopGetActiveHostPort") || !gmlCoopCore.Contains("coop_actual_host_port") || !gmlCoopCore.Contains("wuppo_steam_join_start") || !gmlCoopCore.Contains("wuppo_steam_pop_invite") || !gmlCoopCore.Contains("scrCoopSteamTick") || !gmlCoopCore.Contains("via_steam ? 10000 : 4500") || !gmlCoopCore.Contains("via_steam ? 660 : 330") || !gmlMgrStep0.Contains("scrCoopSteamTick") || !gmlMenuDraw.Contains("scrCoopParseSteamLobbiesSnapshot") || !gmlMenuDraw.Contains("wuppo_steam_search_lobbies") || !gmlMenuDraw.Contains("sel_sub = hover_part") || !gmlMenuDraw.Contains("lobby_port_arr") || !gmlMenuDraw.Contains("tag_local"))
    throw new Exception("Regression: Steam Lobby / CreateLobby fallback / Port auto-probe / Connect timeout 10s / Invite guard / Lobby Browser / Local Dual-Box loopback join hooks missing from GML!");

// Blafknoft (rm_9_13) 4-point fix checks: CurrentWorld=98 reset, darkness support lights & glow restore, Authority gait watchdog, Puppet 4-foot stepping
string gmlMgrOther4 = DecompileSingle("gml_Object_objCoopManager_Other_4");
string gmlLightStep2 = DecompileSingle("gml_Object_objLightNshader_Step_2");
string gmlCoopDeathRevive = DecompileSingle("gml_GlobalScript_scrCoopBossDeathRevive");
string gmlCoopAdapters = DecompileSingle("gml_GlobalScript_scrCoopBossAdapters");
if ((!gmlCoopDebug.Contains("global.CurrentWorld = 3") && !gmlCoopDebug.Contains("_explicit_cw = 3")) || gmlCoopDebug.Contains("var_shader_brightness = 0") || !gmlMgrOther4.Contains("global.CurrentWorld == 98") || !gmlBossDrvHeavy.Contains("global.CurrentWorld == 98"))
    throw new Exception("Regression: rm_9_13 CurrentWorld=98 warp pollution reset or neutral var_shader_brightness guard missing!");
if ((expectDbgHotkeys && !gmlCoopDebug.Contains("scrCoopEnsureDarkRoomDebugGlow")) || !gmlCoopDeathRevive.Contains("saved_glow_item") || !gmlLightStep2.Contains("scrCoopDrawDarknessSupportLights") || !gmlCoopAdapters.Contains("scrCoopDrawDarknessSupportLights") || (!gmlCoopAdapters.Contains("sprHelmetLight") && !gmlCoopAdapters.Contains("scrDrawLightExt(940,")) || !gmlCoopAdapters.Contains("SPITOUTBOBO"))
    throw new Exception("Regression: dark-room F10/revive glow preservation, swallowed/downed fallback light, or remote Miner Hat/glow illumination missing!");
if (!gmlBossDrvHeavy.Contains("scrCoopSnapBlafknoftMode") || !gmlBossDrvHeavy.Contains("coop_bk_foot_stall"))
    throw new Exception("Regression: Authority objBlafknoft mode snap / 4-foot gait stall watchdog missing!");
if (!gmlBossDrvHeavy.Contains("coop_bk_to_fx") || !gmlBossDrvHeavy.Contains("coop_net_step_fid") || !gmlBossDrvHeavy.Contains("coop_bk_interp_t") || !gmlBossDrvHeavy.Contains("scrCoopSnapBlafknoftMode"))
    throw new Exception("Regression: Puppet objBlafknoft 1P 4-foot direct pixel coord sync & dual-frame linear interpolation missing!");

// Cross-WAN First-4-Bosses 6-point verification checks
string gmlBlioneHurt = DecompileSingle("gml_GlobalScript_scrBlioneHurt");
string gmlBlioneHp1Step = DecompileSingle("gml_Object_objBlioneHp1_Step_0");
string gmlBlione1Draw = DecompileSingle("gml_Object_objBlione1_Draw_0");
string gmlSpierDraw = DecompileSingle("gml_Object_objSpierBlione_Draw_0");
string gmlBlione1Step = DecompileSingle("gml_Object_objBlione1_Step_0");
string gmlBkCreate = DecompileSingle("gml_Object_objBlafknoft_Create_0");
string gmlBkFootCreate = DecompileSingle("gml_Object_objBlafknoftFoot_Create_0");
string gmlFishyCreate = DecompileSingle("gml_Object_objFishyboss_Create_0");
string gmlMiniBbCreate = DecompileSingle("gml_Object_objMiniBlendbjick_Create_0");
string gmlEnemyGetHit = DecompileSingle("gml_GlobalScript_scrEnemyGetHit");

if (!gmlBlioneHurt.Contains("clamp(") || !gmlBlioneHp1Step.Contains("clamp(10 - target.HPdisp, 0, 9)") || !gmlBlione1Draw.Contains("min(10,") || !gmlSpierDraw.Contains("min(10,") || gmlCoopCombat.Contains("boss_flag && post_hp2 > Hp[2]") || !gmlCoopEnemies.Contains("scrCoopIsRm18_9CombatActive") || !gmlCoopEnemies.Contains("scrCoopPickBlioneTarget") || !gmlCoopEnemies.Contains("eid_init_count") || !gmlBlione1Step.Contains("scrCoopPickBlioneTarget"))
    throw new Exception("Regression: Point 1 (Blione leafcol[10] OOB clamp, non-Boss post_hp2 sync, or rm_18_9 guard activation/targeting) missing!");
if (!gmlBkCreate.Contains("barfspd = 0") || !gmlBkFootCreate.Contains("flPdst = 80") || !gmlBossDrvHeavy.Contains("pathOrient") || !gmlBossDrvHeavy.Contains("0.45") || !gmlBossDrvHeavy.Contains("coop_bk_interp_t") || (!gmlBossDrvHeavy.Contains("objBKhurtfoot") && !gmlBossDrvHeavy.Contains("573")))
    throw new Exception("Regression: Point 2 (objBlafknoft barfspd/flPdst init or 2P dual-frame linear interp/stomp hurtbox/FX) missing!");
if (!gmlFishyCreate.Contains("depth = -5") || !gmlBossDrvSimple.Contains("depth = -5"))
    throw new Exception("Regression: Point 3 (objFishyboss depth = -5 underwater visibility) missing!");
if (!gmlBossDrvMedium.Contains("objBlendbjickDeath") || !gmlBossDrvMedium.Contains("scrCoopTriggerBlendbjickDeath"))
    throw new Exception("Regression: Point 4 (objBlendbjick death crumble animation preservation & pkt=39 trigger in scrCoopBossDrvMedium) missing!");
if (gmlEnemyGetHit.Contains("error#392") || !gmlEnemyGetHit.Contains("_py493") || !gmlMiniBbCreate.Contains("instance_exists"))
    throw new Exception("Regression: Point 5 (scrEnemyGetHit null-instance guard / error#392 suppression / MiniBlendbjick guard) missing!");

// Post-Boss Dialogue/Death Finalization (5 Bosses) + DRY Helpers verification
string gmlEnemyDie = DecompileSingle("gml_GlobalScript_scrEnemyDie");
string gmlSpierStep = DecompileSingle("gml_Object_objSpierBlione_Step_0");
string gmlVerminDestroy = DecompileSingle("gml_Object_objVerminCreator_Destroy_0");
string gmlTubiasAlarm5 = DecompileSingle("gml_Object_objTubias_Alarm_5");
string gmlChefDestroy = DecompileSingle("gml_Object_objChefnaquer_Destroy_0");
string gmlChefCtrlStep = DecompileSingle("gml_Object_objChefnaquerController_Step_0");

if (!gmlCoopCore.Contains("scrCoopSendTxBufToRoomPeers") || !gmlCoopCore.Contains("scrCoopCollectRoomLivingPlayers") || !gmlCoopAdapters.Contains("scrCoopCollectRoomLivingPlayers") || !gmlCoopEnemies.Contains("scrCoopCollectRoomLivingPlayers") || !gmlCoopCombat.Contains("scrCoopSendTxBufToRoomPeers") || !gmlCoopBossSync.Contains("scrCoopSendTxBufToRoomPeers"))
    throw new Exception("Regression: DRY helpers scrCoopSendTxBufToRoomPeers / scrCoopCollectRoomLivingPlayers missing or not wired!");
if (!gmlBossDrvMedium.Contains("scrCoopTriggerRemoteSpierBlioneMercy") || !gmlBossDrvMedium.Contains("scrCoopTickSpierBlionePostFight") || !gmlSpierStep.Contains("scrCoopTickSpierBlionePostFight") || !gmlEnemyDie.Contains("scrCoopOnLocalSpierBlioneMercy") || !gmlBossDrvMedium.Contains("coop_destroy_after_talk"))
    throw new Exception("Regression: SpierBlione post-fight mercy dialogue / destroy-after-talk door guard missing!");
if (!gmlBossDrvSimple.Contains("scrForceBoboFnakHat") || !gmlBossDrvSimple.Contains("coop_remote_vrienden_done"))
    throw new Exception("Regression: FnakkerVriendenCreator V2 pkt=39 dialogue protection / scrForceBoboFnakHat missing!");
if (!gmlDreamGumStep.Contains("scrCoopSendBossSnapshotNow") || !gmlBossDrvSimple.Contains("ATTACK != 99") || !gmlBossDrvSimple.Contains("with (objHarft)") || !gmlBossDrvSimple.Contains("objDreamReward"))
    throw new Exception("Regression: Harft V2 ATTACK=99 immediate reliable snapshot or pkt=39 objDreamReward fallback missing!");
if (!gmlVerminDestroy.Contains("boss9 = 1") || !gmlTubiasAlarm5.Contains("720") || !gmlBossDrvSimple.Contains("boss9 = 1"))
    throw new Exception("Regression: VerminCreator / Tubias boss9=1 sync or 720px DONE1 distance relaxation missing!");
if (!gmlChefDestroy.Contains("instance_exists(objBobo)") || !gmlChefCtrlStep.Contains("coop_post_chef_ticks") || !gmlBossDrvMedium.Contains("TALK_AFTER") || !gmlBossKernel.Contains("prev_rbk_hp"))
    throw new Exception("Regression: Chefnaquer Destroy/Controller post-cutscene fallback or pkt=22/33 remote_bosskill / KingCone TALK_AFTER guard missing!");

// Blafknoft negative rock frame clamp + 4-foot cohesion & Fishyboss X-eyes 360f death animation verification
string gmlBkHpDown = DecompileSingle("gml_GlobalScript_scrBKhpDown");
string gmlBkRockStep = DecompileSingle("gml_Object_objBKrock_Step_0");
string gmlDrawBkHead = DecompileSingle("gml_GlobalScript_scrDrawBKhead");
string gmlBkStep = DecompileSingle("gml_Object_objBlafknoft_Step_0");
string gmlFishyAlarm0 = DecompileSingle("gml_Object_objFishyboss_Alarm_0");
if (!gmlBkHpDown.Contains("clamp(") || !gmlBkRockStep.Contains("clamp(") || !gmlDrawBkHead.TrimStart().StartsWith("function ") || !gmlDrawBkHead.Contains("clamp("))
    throw new Exception("Regression: objBKrock / scrBKhpDown / scrDrawBKhead missing [0, 4] negative image_index wrap guard!");
if (!gmlBkStep.Contains("scrCoopSnapBlafknoftFeetCohesive") || !gmlBossDrvHeavy.Contains("scrCoopSnapBlafknoftFeetCohesive") || !gmlBossDrvHeavy.Contains("620") || !gmlBossDrvHeavy.Contains("0.34") || !gmlBossDrvHeavy.Contains("TARGET.path_position = _t_pp") || !gmlBossDrvHeavy.Contains("520"))
    throw new Exception("Regression: objBlafknoft 4-foot cohesive path snap / 620px+0.34arc ceiling-floor split self-heal / Puppet TARGET.path_position camera zoom-out missing!");
if (gmlCoopBossReg.Contains("coop_fishy_dying_ticks") || !gmlCoopBossReg.Contains("coop_boss_loot_done") || !gmlBossDrvSimple.Contains("abs(d_hspeed) < 0.5") || !gmlBossDrvSimple.Contains("coop_kboss_net_vx") || !gmlFishyAlarm0.Contains("185") || !gmlFishyAlarm0.Contains("515") || !gmlBossDrvSimple.Contains("_fishy_dying_done") || !gmlBossDrvSimple.Contains("move != 2") || !gmlBossDrvSimple.Contains("sprSuperFishySpew2"))
    throw new Exception("Regression: objFishyboss V2 driver mid-air kill water return / 360f X-eyes death protection / TAKEOVER net_vx / removal of legacy coop_fishy_dying_ticks missing!");

string gmlDmgStep = DecompileSingle("gml_Object_objDmg_Step_0");
if (!gmlDmgStep.Contains("_dmg_dt") || !gmlDmgStep.Contains("1.25"))
    throw new Exception("Regression: gml_Object_objDmg_Step_0 low-FPS DELTA clamp / oversized hurt icon guard missing!");
if (!gmlCoopBossSync.Contains("slot_room[req_pid] = rm_id") || !gmlCoopBossSync.Contains("use_tcp ? 1 : 0") || !gmlBossDrvSimple.Contains("_spawn_fy") || !gmlBossKernel.Contains("!allow_spawn"))
    throw new Exception("Regression: objFishyboss ReqRoomSync slot_room race fix / periodic TCP allow_spawn / water-surface ystart spawn missing!");
string gmlDefSpierStep = DecompileSingle("gml_Object_objDefinitiveSpierBlioneBossBattle_Step_0");
string gmlSpierAlarm11 = DecompileSingle("gml_Object_objSpierBlione_Alarm_11");
if (!gmlCoopCombat.Contains("found_act_alive") || !gmlCoopCore.Contains("scrCoopNoteSlotEnteredBoss") || !gmlCoopBossSync.Contains("scrCoopCachePendingBossState") || !gmlBossDrvMedium.Contains("scrCoopShouldSkipSpierBlioneFightToMercy") || !gmlDefSpierStep.Contains("_dsb_mode") || !gmlSpierAlarm11.Contains("scrCoopShouldSkipSpierBlioneFightToMercy"))
    throw new Exception("Regression: Two-Tier active-combat BossAuthority / SpierBlione pre-fight dialogue desync catch-up / Definitive controller Puppet guard missing!");

string gmlBossHpStep = DecompileSingle("gml_Object_objBossHP_Step_0");
if (!gmlBossHpStep.Contains("scrCoopApplyBlafknoftDeathLighting") || !gmlBossDrvHeavy.Contains("coop_bk_dead_start_ms") || !gmlBossDrvMedium.Contains("scrCoopCleanupKingConeIntroAndDoor") || !gmlCoopBossReg.Contains("scrCoopCleanupKingConeIntroAndDoor"))
    throw new Exception("Regression: Blafknoft 3s death flash gentle decay or KingCone late-join chef/door cleanup guard missing!");

// Phase 0 + Phase 1A + Phase 1B Strangler Fig Boss V2 Microkernel & Dual-Routing Gate Checks
int drumCheckerObjId = Data.GameObjects.IndexOf(Data.GameObjects.ByName("objDSFnakkerDrumcirkelChecker"));
if (!gmlBossKernel.Contains("scrCoopBossKernelInit") || !gmlBossKernel.Contains("coop_bdrv_count = 17") || !gmlBossKernel.Contains("scrCoopBossResolveKindByObject") || !gmlBossKernel.Contains("scrCoopBossKernelTryGetAuthorityPid") || !gmlBossKernel.Contains("scrCoopBossDrvDispatch") || !gmlBossKernel.Contains("scrCoopBossKernelCleanupClearedHUD") || !gmlBossKernel.Contains("drv_inst == -2") || !gmlBossKernel.Contains("alarmSet(a_idx, 60)") || !gmlBossKernel.Contains("coop_bdrv_protect_intro") || !gmlBossKernel.Contains("coop_bdrv_hit_triggers_die") || !gmlBossKernel.Contains("scrCoopGetBossAggroTarget") || !gmlBossKernel.Contains("scrEnemyGotHit") || !gmlBossKernel.Contains("scrCoopBossDrvDispatch(bkind, 14") || (!gmlBossKernel.Contains("objDSFnakkerDrumcirkelChecker") && !gmlBossKernel.Contains($"case {drumCheckerObjId}:")))
    throw new Exception("Regression: gml_GlobalScript_scrCoopBossKernel missing core V2 microkernel functions, 5 Phase 0 guards, or 3 Phase 1A seam fixes!");
if (!gmlBossDrvSimple.Contains("scrCoopBossDrv_Fishyboss") || !gmlBossDrvSimple.Contains("scrCoopBossDrv_Dustboss") || !gmlBossDrvSimple.Contains("scrCoopBossDrv_TLWF") || !gmlBossDrvSimple.Contains("scrCoopBossDrv_Chefnaquer") || !gmlBossDrvSimple.Contains("scrCoopBossDrv_Harft") || !gmlBossDrvSimple.Contains("scrCoopBossDrv_BramFight") || !gmlBossDrvSimple.Contains("scrCoopBossDrv_VerminCreator") || !gmlBossDrvSimple.Contains("scrCoopBossDrv_SlabFnakkerBoss") || !gmlBossDrvSimple.Contains("scrCoopBossDrv_FnakkerMiniBoss") || !gmlBossDrvSimple.Contains("scrCoopSpawnFishyBossLoot") || !gmlBossDrvSimple.Contains("scrCoopWakeUpStoplightBoss") || !gmlBossDrvSimple.Contains("scrCoopPickStoplightTarget") || !gmlBossDrvSimple.Contains("scrCoopForceClearNonSlabParFnaks") || !gmlBossDrvSimple.Contains("scrCoopOnAllFnakkersMiniBossCleared") || !gmlBossDrvSimple.Contains("scrCoopWakeOrSpawnBramFight") || !gmlBossDrvSimple.Contains("return -2;"))
    throw new Exception("Regression: gml_GlobalScript_scrCoopBossDrvSimple missing Phase 1A/1B drivers (1, 3, 5, 6, 8, 14, 15, 16, 17) or helpers!");
if (!gmlBossDrvMedium.Contains("scrCoopBossDrv_Blendbjick") || !gmlBossDrvMedium.Contains("scrCoopBossDrv_KingCone") || !gmlBossDrvMedium.Contains("scrCoopBossDrv_SpierBlione") || !gmlBossDrvMedium.Contains("scrCoopTriggerBlendbjickDeath") || !gmlBossDrvMedium.Contains("scrCoopEnsureKingConeDrawVars") || !gmlBossDrvMedium.Contains("scrCoopCleanupKingConeIntroAndDoor") || !gmlBossDrvMedium.Contains("scrCoopFinalizeKingConeVictory") || !gmlBossDrvMedium.Contains("scrCoopSpitOutKingConeBobo") || !gmlBossDrvMedium.Contains("scrCoopTickKingConeSwallow") || !gmlBossDrvMedium.Contains("scrCoopShouldSkipSpierBlioneFightToMercy") || !gmlBossDrvMedium.Contains("scrCoopTriggerRemoteSpierBlioneMercy") || !gmlBossDrvMedium.Contains("scrCoopTickSpierBlionePostFight") || !gmlBossDrvMedium.Contains("objMiniBlendbjick") || !gmlBossDrvMedium.Contains("return -2;"))
    throw new Exception("Regression: gml_GlobalScript_scrCoopBossDrvMedium missing Phase 2A drivers (2, 4, 7) or helpers!");
string gmlKnevisCreatorCol_v = DecompileSingle("gml_Object_objKnevisCreator_Collision_objBobo");
string gmlKnevisSuckGum_v = DecompileSingle("gml_Object_objKnevisSuckin_Collision_objBoboGumball");
string gmlKnevisSuckStep_v = DecompileSingle("gml_Object_objKnevisSuckin_Step_0");
string gmlKnevisDestroy_v = DecompileSingle("gml_Object_objKnevis_Destroy_0");
string gmlKnevisUltraStep_v = DecompileSingle("gml_Object_objKnevisUltraSuck_Step_0");
string gmlBkImplodeCreate_v = DecompileSingle("gml_Object_objDSblafknoftImplode_Create_0");
string gmlBkImplodeStep_v = DecompileSingle("gml_Object_objDSblafknoftImplode_Step_0");
if (!gmlBossDrvHeavy.Contains("scrCoopBossDrv_Blafknoft") || !gmlBossDrvHeavy.Contains("scrCoopBossDrv_Murk") || !gmlBossDrvHeavy.Contains("scrCoopBossDrv_Knevis") || !gmlBossDrvHeavy.Contains("scrCoopOnBlafknoftRockCracked") || !gmlBossDrvHeavy.Contains("scrCoopWakeUpMurkBoss") || !gmlBossDrvHeavy.Contains("scrCoopTriggerMurkDefeat") || !gmlBossDrvHeavy.Contains("scrCoopShouldBlockKnevisCreator") || !gmlBossDrvHeavy.Contains("scrCoopWakeUpKnevisArena") || !gmlBossDrvHeavy.Contains("scrCoopSyncKnevisLimbs") || !gmlBossDrvHeavy.Contains("scrCoopKnevisSuckinMouthTick") || !gmlBossDrvHeavy.Contains("scrCoopOnKnevisSwallowGumball") || !gmlBossDrvHeavy.Contains("return -2;") || !gmlBkHpDown.Contains("scrCoopOnBlafknoftRockCracked") || !gmlKnevisCreatorCol_v.Contains("scrCoopShouldBlockKnevisCreator") || !gmlKnevisSuckGum_v.Contains("scrCoopOnKnevisSwallowGumball"))
    throw new Exception("Regression: gml_GlobalScript_scrCoopBossDrvHeavy missing Phase 2B drivers (9, 10, 11) or thin hooks!");

// Phase 2B playtest 4-bug regression guards: Knevis 2P SFX/UltraSuck, Murk DorstStore anti-fly, Blafknoft real-time slow-mo, 2P perf/extrapolation
if (gmlKnevisSuckStep_v.Contains("headAng <= 0") || !gmlKnevisSuckStep_v.Contains("audio_sound_gain") || !gmlKnevisDestroy_v.Contains("scrSoundStop(3)") || !gmlBossDrvHeavy.Contains("scrSoundStop(3)") || !gmlBossDrvHeavy.Contains("coop_kn_prev_stage") || !gmlKnevisUltraStep_v.Contains("scrCoopOnKnevisUltraShockTrigger") || !gmlBossDrvHeavy.Contains("scrCoopOnKnevisUltraShockTrigger"))
    throw new Exception("Regression: Knevis 2P suckin sound fade-out, breevis_rochel scrSoundStop(3) cleanup, or UltraSuck puppet authority guard missing!");
int idxWakeMurk = gmlBossDrvHeavy.IndexOf("function scrCoopWakeUpMurkBoss");
int idxClampDorst = gmlBossDrvHeavy.IndexOf("function scrCoopClampDorstStoreInShop");
if (idxWakeMurk < 0 || idxClampDorst <= idxWakeMurk)
    throw new Exception("Regression: scrCoopWakeUpMurkBoss or scrCoopClampDorstStoreInShop missing in scrCoopBossDrvHeavy!");
string fnWakeMurk = gmlBossDrvHeavy.Substring(idxWakeMurk, idxClampDorst - idxWakeMurk);
int idxDorstInWake = fnWakeMurk.IndexOf("objDorstStore");
int idxWumInWake = fnWakeMurk.IndexOf("objWum1");
if (idxDorstInWake >= 0 && idxWumInWake > idxDorstInWake && fnWakeMurk.Substring(idxDorstInWake, idxWumInWake - idxDorstInWake).Contains("MOVE = -1"))
    throw new Exception("Regression: scrCoopWakeUpMurkBoss must NOT force objDorstStore MOVE = -1 into pneumatic tube!");
if (!gmlBossDrvHeavy.Contains("_need_murk_wake") || !gmlBossDrvHeavy.Contains("scrCoopClampDorstStoreInShop") || !gmlBossDrvHeavy.Contains("scrCoopResetDorstStorePostFight") || !gmlBossDrvHeavy.Contains("global.boss[8] = 1") || !gmlBossDrvHeavy.Contains("move == 6"))
    throw new Exception("Regression: Murk case 6 one-shot wake guard, objDorstStore bar safety fence, or post-fight xstart/boss[8]=1 reset missing!");
if (!gmlBkImplodeCreate_v.Contains("coop_implode_start_ms") || !gmlBkImplodeStep_v.Contains("scrCoopTickBlafknoftImplode") || !gmlBossDrvHeavy.Contains("scrCoopTickBlafknoftImplode") || !gmlBossDrvHeavy.Contains("scrCoopBurstBlafknoftRockBeforeCleanup") || !gmlBossDrvHeavy.Contains("2800") || !gmlCoopBossSync.Contains("global.game_speed = 1"))
    throw new Exception("Regression: Blafknoft real-time slow-mo recovery curve (2800ms cap), pre-cleanup rock burst, or CLEARED game_speed=1 fallback missing!");
int xprevVelCount = System.Text.RegularExpressions.Regex.Matches(gmlBossDrvHeavy, @"x\s*-\s*xprevious").Count;
if (xprevVelCount < 2 || !gmlBossDrvHeavy.Contains("coop_kn_limb_arr") || !gmlBossDrvHeavy.Contains("coop_kn_limbs_valid") || !gmlBossDrvHeavy.Contains("coop_bk_to_fang") || !gmlBossDrvHeavy.Contains("coop_bk_interp_t") || !gmlBossKernel.Contains("coop_kboss_extrap_f") || !gmlBossKernel.Contains("coop_kboss_pkt_fresh"))
    throw new Exception($"Regression: Phase 2B 2P perf optimization (Knevis O(1) limb cache, Blafknoft direct 4-foot angle/coord interp, x-xprevious count={xprevVelCount}, or kernel inter-packet extrapolation) missing!");

// Phase 2B round-3 playtest fixes: Blafknoft 1P real 4-foot path_position sync + vanilla 1.73 parabola, 38s/AVOID_BOOST death walk & M=7 real-y sink, DorstStore staircase bounce, Murk post-death lock
string gmlMurkStep_v = DecompileSingle("gml_Object_objMurk_Step_0");
string gmlSpierBkStep_v = DecompileSingle("gml_Object_objSpierBlione2_blafknoft_Step_0");
string gmlSpierBkAlarm11_v = DecompileSingle("gml_Object_objSpierBlione2_blafknoft_Alarm_11");
string gmlBkAlarm4_v = DecompileSingle("gml_Object_objBlafknoft_Alarm_4");
if (gmlBossDrvHeavy.Contains("coop_plant_x") || !gmlBossDrvHeavy.Contains("coop_bk_to_fx") || !gmlBossDrvHeavy.Contains("coop_net_step_fid") || !gmlBossDrvHeavy.Contains("coop_net_step_prog") || !gmlBossDrvHeavy.Contains("coop_bk_interp_t") || !gmlBossDrvHeavy.Contains("4096") || !gmlBossDrvHeavy.Contains("2500"))
    throw new Exception("Regression: Blafknoft fake 2P gait not removed or 1P 4-foot direct pixel coordinate + dual-frame linear interpolation sync missing!");
int idxBkCase9 = gmlBossDrvHeavy.IndexOf("case 9:");
int idxBkCase10 = idxBkCase9 >= 0 ? gmlBossDrvHeavy.IndexOf("case 10:", idxBkCase9) : -1;
string fnBkCase9 = (idxBkCase9 >= 0 && idxBkCase10 > idxBkCase9) ? gmlBossDrvHeavy.Substring(idxBkCase9, idxBkCase10 - idxBkCase9) : "";
int idxBkCase13 = gmlBossDrvHeavy.IndexOf("case 13:");
int idxBkDefault = idxBkCase13 >= 0 ? gmlBossDrvHeavy.IndexOf("default:", idxBkCase13) : -1;
string fnBkCase13 = (idxBkCase13 >= 0 && idxBkDefault > idxBkCase13) ? gmlBossDrvHeavy.Substring(idxBkCase13, idxBkDefault - idxBkCase13) : "";
if (!gmlBkHpDown.Contains(">= 9") || !gmlBkHpDown.Contains("scrCoopOnBlafknoftLethalTransition") || !gmlBossDrvHeavy.Contains("scrCoopOnBlafknoftLethalTransition") || !gmlBossDrvHeavy.Contains("1200") || !gmlBossDrvHeavy.Contains("38000") || !gmlBossDrvHeavy.Contains("AVOID_BOOST") || !gmlBossDrvHeavy.Contains("coop_bk_finishing_sink") || !gmlBossDrvHeavy.Contains("coop_sink_foot_y - UPPP") || !gmlBossKernel.Contains("coop_kboss_lock_pos") || fnBkCase9.Contains("M = 7.1") || !gmlBkAlarm4_v.Contains("!DEAD") || fnBkCase13.Contains("scrCoopFinalizeBlafknoftVictory") || !gmlSpierBkStep_v.Contains("scrCoopTickSpierBlionePostBlafknoft") || !gmlSpierBkAlarm11_v.Contains("scrCoopDeferSpierBlionePostBlafknoftTalk"))
    throw new Exception("Regression: Blafknoft 38000ms/AVOID_BOOST death walk, Alarm_4 !DEAD guard, M=7 real-y coop_sink_foot_y - UPPP burrow catch-up, or SpierBlione2 approach guard missing!");
if (!gmlBossDrvHeavy.Contains("228") || !gmlBossDrvHeavy.Contains("230") || !gmlBossDrvHeavy.Contains("520") || !gmlBossDrvHeavy.Contains("518"))
    throw new Exception("Regression: DorstStore [228, 520] flat-floor turnaround guard against staircase jitter missing!");
if (!gmlMurkStep_v.Contains("scrCoopLockDeadMurkMotion") || !gmlBossDrvHeavy.Contains("scrCoopLockDeadMurkMotion") || !gmlBossDrvHeavy.Contains("_local_mk_dead && !mk_dead_flag") || !gmlBossDrvHeavy.Contains("stretchmouthPlus = 0"))
    throw new Exception("Regression: Murk post-death motion zeroing, Step_0 sink lock, or stale-UDP resurrection guard missing!");
if (gmlCoopBossReg.Contains("bkind = 1;") || gmlCoopBossReg.Contains("bkind = 2;") || gmlCoopBossReg.Contains("bkind = 3;") || gmlCoopBossReg.Contains("bkind = 4;") || gmlCoopBossReg.Contains("bkind = 5;") || gmlCoopBossReg.Contains("bkind = 6;") || gmlCoopBossReg.Contains("bkind = 7;") || gmlCoopBossReg.Contains("bkind = 8;") || gmlCoopBossReg.Contains("bkind = 9;") || gmlCoopBossReg.Contains("bkind = 10;") || gmlCoopBossReg.Contains("bkind = 11;") || gmlCoopBossReg.Contains("bkind = 12;") || gmlCoopBossReg.Contains("bkind = 13;") || gmlCoopBossReg.Contains("bkind = 14;") || gmlCoopBossSync.Contains("scrCoopOnAllFnakkersMiniBossCleared") || gmlCoopBossSync.Contains("scrCoopTriggerBlendbjickDeath") || gmlCoopBossSync.Contains("scrCoopWakeUpMurkBoss") || gmlCoopBossSync.Contains("scrCoopSyncKnevisLimbs") || gmlCoopBossSync.Contains("scrCoopWakeUpBankkrentPhase1") || gmlCoopBossSync.Contains("scrCoopFinalizeBankkrentPhase2") || gmlCoopBossSync.Contains("_is_bankkrent_ctrl") || gmlCoopCombat.Contains("objBankkrentDefinitivePhase1Controller") || gmlCoopDeathRevive.Contains("objBankkrentSpiritBomb") || gmlCoopAdapters.Contains("scrCoopFinalizeKingConeVictory") || gmlCoopAdapters.Contains("scrCoopTriggerRemoteSpierBlioneMercy") || gmlCoopAdapters.Contains("scrCoopSnapBlafknoftFeetCohesive") || gmlCoopAdapters.Contains("scrCoopWakeUpMurkBoss") || gmlCoopAdapters.Contains("scrCoopSyncKnevisLimbs") || gmlCoopBossReg.Contains("scrCoopEnsureBlafknoftBossHP"))
    throw new Exception("Regression: legacy V1 branches for all 17 Bosses were not net-deleted from scrCoopBossRegistry / scrCoopBossSync / scrCoopCombat / scrCoopBossDeathRevive / scrCoopBossAdapters!");
int idxMetaFn = gmlBossKernel.IndexOf("function scrCoopBossRegisterMeta");
int idxEnsureFn = gmlBossKernel.IndexOf("function scrCoopBossEnsureKernelInited");
if (idxMetaFn < 0 || idxEnsureFn <= idxMetaFn)
    throw new Exception("Regression: scrCoopBossKernel meta registration functions malformed!");
string metaBody = gmlBossKernel.Substring(idxMetaFn, idxEnsureFn - idxMetaFn);
if (metaBody.Contains("coop_bdrv_v2[k] = 1") || metaBody.Contains("coop_bdrv_v2[k] = true"))
    throw new Exception("Regression: scrCoopBossRegisterMeta must default coop_bdrv_v2[k] = false!");
for (int bk = 1; bk <= 17; bk++)
{
    bool hasEnable = gmlBossKernel.Contains($"coop_bdrv_v2[{bk}] = 1") || gmlBossKernel.Contains($"coop_bdrv_v2[{bk}] = true");
    if (!hasEnable)
        throw new Exception($"Regression: Phase 2C finale must enable global.coop_bdrv_v2[{bk}] = true (17/17 full V2 activation)!");
}
int idxAfterResolve = gmlBossKernel.IndexOf("function scrCoopBossKernelOnRoomStart");
int idxSetPhase = gmlBossKernel.IndexOf("function scrCoopBossKernelSetPhase");
if (idxAfterResolve <= 0 || idxSetPhase <= idxAfterResolve || gmlBossKernel.Substring(idxAfterResolve).Contains("object_index =="))
    throw new Exception("Architecture Redline Violation: scrCoopBossKernel general flow functions contain specific Boss 'object_index ==' checks!");
if (gmlBossKernel.Substring(idxAfterResolve, idxSetPhase - idxAfterResolve).Contains("coop_kboss_room != cur_rm"))
    throw new Exception("Regression: scrCoopBossKernelOnRoomStart must unconditionally reset room kernel state on same-room reload (Shift+F11)!");

string gmlInvItemsStep = DecompileSingle("gml_Object_objINVitems_Step_0");
string gmlInvItemsDestroy = DecompileSingle("gml_Object_objINVitems_Destroy_0");
string gmlQuickslotStep = DecompileSingle("gml_Object_objQuickslotWindow_Step_0");
if (!gmlInvItemsStep.Contains("coop_mode == 0") || !gmlInvItemsDestroy.Contains("coop_mode == 0") || !gmlInvItemsDestroy.Contains("game_speed <= 0") || !gmlQuickslotStep.Contains("coop_mode == 0") || !gmlQuickslotStep.Contains("0.11"))
    throw new Exception("Regression: objINVitems / objQuickslotWindow missing co-op bypass for Boss-fight game_speed time-stop / 0.1x slow-mo!");

string gmlTlwfStep = DecompileSingle("gml_Object_objTLWF_Step_0");
if (!gmlCoopCombat.Contains("scrCoopParkAtkDummy") || !gmlCoopCombat.Contains("instance_deactivate_object(") || !gmlCoopCombat.Contains("instance_activate_object(") || !gmlBossKernel.Contains("scrCoopParkAtkDummy") || !gmlMgrStep0.Contains("scrCoopParkAtkDummy"))
    throw new Exception("Regression: scrCoopParkAtkDummy / instance_deactivate_object(obj_coop_atk_dummy) idle parking guard missing!");
if (!gmlTlwfStep.Contains("GO_SWIPE || AI_swiping > 0") && !gmlTlwfStep.Contains("GO_SWIPE || (AI_swiping > 0)"))
    throw new Exception("Regression: gml_Object_objTLWF_Step_0 missing (GO_SWIPE || AI_swiping > 0) guard around light = 1 / hand = 1!");
if (!gmlMgrOther4.Contains("scrCoopRefreshRoomLightingBaseline") || !gmlCoopDebug.Contains("-0.2") || !gmlCoopDebug.Contains("var_shader_curve = 0") || !gmlCoopDebug.Contains("RGB_r2"))
    throw new Exception("Regression: objCoopManager_Other_4 / scrCoopRefreshRoomLightingBaseline missing cross-room objLightNshader RGB_r2 / shader exposure reset!");

string gmlDrumStep = DecompileSingle("gml_Object_objFnakkerDrumcirkelController_Step_0");
string gmlSlabCreate = DecompileSingle("gml_Object_objSlabFnakkerBoss_Create_0");
string gmlSlabStep = DecompileSingle("gml_Object_objSlabFnakkerBoss_Step_0");
string gmlChefIntroStep2 = DecompileSingle("gml_Object_objChefnaquerIntroController_Step_2");
string gmlCrowdOther4 = DecompileSingle("gml_Object_objDSManageFnakkerCrowd_Other_4");
string gmlFnakAlarm0 = DecompileSingle("gml_Object_objFnakker1_Alarm_0");
int slabBossObjId = Data.GameObjects.IndexOf(Data.GameObjects.ByName("objSlabFnakkerBoss"));
if ((expectDbgHotkeys && !gmlCoopDebug.Contains("event_perform(ev_other, ev_room_start)")) || !gmlDrumStep.Contains("Hp[1] < fnak[t].Hp[2]") || !gmlBossDrvSimple.Contains("objDSFnakkerDrumcirkelChecker"))
    throw new Exception("Regression: rm_45_398 ChurchFnak missing explicit ev_room_start bootstrap, drum-hit aggro trigger, or Checker fallback spawn!");
if ((expectDbgHotkeys && (!gmlCoopDebug.Contains("global.RVAR[46] = 1") || !gmlCoopDebug.Contains("global.RVAR[47] = 1") || !gmlCoopDebug.Contains("global.RVAR[49] = 1") || (!gmlCoopDebug.Contains("STAGE = 20") && !gmlCoopDebug.Contains("scrCoopCleanupChefnaquerIntroForCombat")))) || !gmlChefIntroStep2.Contains("objBobo.y < 280") || !gmlChefIntroStep2.Contains("0.05") || !gmlChefIntroStep2.Contains("coop_stage11_ticks") || !gmlBossDrvSimple.Contains("scrCoopCleanupChefnaquerIntroForCombat") || !gmlBossDrvSimple.Contains("DJBLOCK") || !gmlCoopBossReg.Contains("coop_mode == 0"))
    throw new Exception("Regression: rm_43_394 Chefnaquer missing STAGE=20 warp setup, Step_2 height/wspeed/120f-timeout guards, basket RVAR[46/47/49]=1, or late-join IntroController cleanup!");
if (!gmlSlabCreate.Contains("coop_force_spawning_boss") || !gmlSlabCreate.Contains("instance_find(") || !gmlSlabCreate.Contains("_slab_scale") || !gmlSlabStep.Contains("scrCoopSendBossHpSyncNow") || (!gmlCrowdOther4.Contains("objSlabFnakkerBoss") && !gmlCrowdOther4.Contains($"({slabBossObjId})")) || (!gmlFnakAlarm0.Contains("objSlabFnakkerBoss") && !gmlFnakAlarm0.Contains($"({slabBossObjId})")) || (expectDbgHotkeys && (!gmlCoopDebug.Contains("RVAR[94]") || !gmlCoopDebug.Contains("scrCoopTeleportToPeer") || !gmlCoopDebug.Contains("scrCoopNeedsBossTestBootstrap"))))
    throw new Exception("Regression: rm_42_402 objSlabFnakkerBoss missing crowd-cleanup/fnakhat exemption, _slab_scale individual HP scaling, RVAR[94], or F8 peer-teleport auto-bootstrap!");

string gmlMiniFnakCreate = DecompileSingle("gml_Object_objMiniFnak_Create_0");
string gmlMiniFnakOther4 = DecompileSingle("gml_Object_objMiniFnak_Other_4");
int fnakSlab1ObjId = Data.GameObjects.IndexOf(Data.GameObjects.ByName("objFnakSlab1"));
int fnakSlab2ObjId = Data.GameObjects.IndexOf(Data.GameObjects.ByName("objFnakSlab2"));
if (!gmlMiniFnakCreate.Contains("rm_42_402") || !gmlMiniFnakCreate.Contains("global.boss[11]") || (!gmlMiniFnakOther4.Contains("objFnakSlab1") && !gmlMiniFnakOther4.Contains($"{fnakSlab1ObjId}")) || (!gmlMiniFnakOther4.Contains("objFnakSlab2") && !gmlMiniFnakOther4.Contains($"{fnakSlab2ObjId}")) || (expectDbgHotkeys && !gmlCoopDebug.Contains("CANCEL_ME = true") && !gmlCoopDebug.Contains("CANCEL_ME = 1")))
    throw new Exception("Regression: objMiniFnak_Create_0 / Other_4 missing rm_42_402 BibFnakkers self-cancel or objFnakSlab1/2 destroy exemption!");
if (!gmlCoopAdapters.Contains("_is_true_dark_room") || !gmlCoopAdapters.Contains("rm_24_402") || !gmlCoopAdapters.Contains("darknessALPHA > 0.75") || gmlCoopAdapters.Contains("colour_get_saturation"))
    throw new Exception("Regression: scrCoopDrawDarknessSupportLights missing true-dark-room / darknessALPHA > 0.75 scope restriction or still contains skin-color saturation light guessing!");

string gmlFnakAI_v = DecompileSingle("gml_GlobalScript_scrFnakkerAI");
string gmlTlwfFistStep_v = DecompileSingle("gml_Object_objTLWFfist_Step_0");
string gmlBossInit_v = DecompileSingle("gml_GlobalScript_scrBossInitialize");
if (!gmlCoopEnemies.Contains("scrCoopPickFnakkerTarget") || !gmlFnakAI_v.Contains("scrCoopPickFnakkerTarget") || !gmlFnakAI_v.Contains("_fnak_has_vis_tgt") || !gmlFnakAlarm0.Contains("scrCoopPickFnakkerTarget") || !gmlFnakAlarm0.Contains("_fnak_ax"))
    throw new Exception("Regression: scrFnakkerAI / objFnakker1_Alarm_0 missing scrCoopPickFnakkerTarget downed-authority living-target switch!");
if (!gmlTlwfStep.Contains("coop_punish_tgt") || !gmlTlwfStep.Contains("coop_punish_pid") || !gmlTlwfStep.Contains("_punish_pid") || !gmlTlwfFistStep_v.Contains("coop_target_inst") || !gmlCoopBossSync.Contains("slot_avatar[_t_pid]") || !gmlCoopBossSync.Contains("coop_target_inst"))
    throw new Exception("Regression: objTLWF / objTLWFfist / scrCoopHandleBossProjPacket missing locked punish target PID & live coop_target_inst tracking!");
if ((expectDbgHotkeys && !gmlCoopDebug.Contains("coop_pre_debug_glow_col1")) || !gmlCoopDebug.Contains("scrCoopClearDarkRoomDebugGlow") || !gmlMgrOther4.Contains("scrCoopClearDarkRoomDebugGlow") || !gmlBossInit_v.Contains("rm_45_398") || (!gmlBossInit_v.Contains("LightChanges = false") && !gmlBossInit_v.Contains("LightChanges = 0")) || !gmlCoopBossReg.Contains("rm_45_398") || (!gmlCoopBossReg.Contains("LightChanges = false") && !gmlCoopBossReg.Contains("LightChanges = 0")))
    throw new Exception("Regression: Dark-room debug glow restoration (coop_pre_debug_glow_col1 / scrCoopClearDarkRoomDebugGlow) or rm_45_398 Church LightChanges=false suppression missing!");

if (!gmlCoopDebug.Contains("scrCoopRefreshRoomLightingBaseline") || !gmlMgrOther4.Contains("scrCoopRefreshRoomLightingBaseline") || gmlCoopDebug.Contains("? 0.4 : 0") || gmlMgrOther4.Contains("? 0.4 : 0"))
    throw new Exception("Regression: scrCoopRefreshRoomLightingBaseline missing or blanket var_shader_contrast zeroing (? 0.4 : 0) still present!");
if (!gmlCoopDebug.Contains("scrCoopInferRoomWorldFallback") || !gmlCoopDebug.Contains("rm_m1_14") || !gmlCoopDebug.Contains("rm_26_396") || !gmlCoopDebug.Contains("rm_24_13") || !gmlMgrOther4.Contains("scrCoopInferRoomWorldFallback"))
    throw new Exception("Regression: scrCoopInferRoomWorldFallback missing fallthrough room world inference or Other_4 integration!");
if (!gmlCoopBossSync.Contains("scrCoopBroadcastHostEnvLighting") || !gmlCoopBossSync.Contains("angle_difference") || !gmlCoopBossSync.Contains("it_is_raining") || !gmlCoopBossSync.Contains("RKlight") || !gmlCoopBossSync.Contains("lightsavings") || !gmlMgrStep0.Contains("scrCoopBroadcastHostEnvLighting"))
    throw new Exception("Regression: Host environment lighting sync (Time / it_is_raining / RKlight / lightsavings) missing!");
int lightMaskBkObjId = Data.GameObjects.IndexOf(Data.GameObjects.ByName("objLightMaskBlafknoft"));
if ((!gmlCoopDebug.Contains("objLightMaskBlafknoft") && !gmlCoopDebug.Contains($"({lightMaskBkObjId})")) || !gmlCoopDebug.Contains("5314096"))
    throw new Exception("Regression: scrCoopRefreshRoomLightingBaseline missing rm_9_13 / objLightMaskBlafknoft guard against overwriting Blafknoft purple darknessCOLOR!");
int idxFnakCase11 = gmlBossDrvSimple.IndexOf("case 11:");
if (idxFnakCase11 < 0 || !gmlBossDrvSimple.Substring(idxFnakCase11).Contains("pkt22_fnak_gang") || !gmlBossDrvSimple.Substring(idxFnakCase11).Contains("STAGE < 4"))
    throw new Exception("Regression: scrCoopBossDrv_FnakkerMiniBoss case 11 (op=11) missing rm_44_395 late-join / F11 STAGE < 4 intro fast-forward cleanup!");
if (!gmlBossDrvHeavy.Contains("coop_p1_sky_cleared") || !gmlBossDrvHeavy.Contains("LightHP_percentage = LightHP / max(1, LightHP_max)") || !gmlBossDrvMedium.Contains("MASK.BLIKSEM = BLIKSEM") || !gmlBossDrvHeavy.Contains("!kn_ultra && instance_exists("))
    throw new Exception("Regression: Boss puppet lighting sync (Bankkrent P1 coop_p1_sky_cleared, Bankkrent P2 LightHP_percentage, Blendbjick BLIKSEM/FLOAT, or Knevis UltraSuck cleanup) missing!");

string gmlBlendDestroy_v = DecompileSingle("gml_Object_objBlendbjick_Destroy_0");
string gmlDlgAlarm1_v = DecompileSingle("gml_Object_objDialogueAll_Alarm_1");
string gmlDlgStep0_v = DecompileSingle("gml_Object_objDialogueAll_Step_0");
string gmlSpierHuisStep_v = DecompileSingle("gml_Object_objSpierBlioneHuis1_Step_0");
int spierHuisObjId = Data.GameObjects.IndexOf(Data.GameObjects.ByName("objSpierBlioneHuis1"));
if (!gmlBossDrvMedium.Contains("scrCoopOnBlendbjickDestroyed") || !gmlBlendDestroy_v.Contains("scrCoopOnBlendbjickDestroyed") || !gmlBossDrvMedium.Contains("coop_bb_dying_synced") || !gmlBossDrvMedium.Contains("coop_bb_dying_ticks >= 150") || !gmlBossDrvMedium.Contains("f3_instakill_bb"))
    throw new Exception("Regression: Blendbjick (bkind=2) missing F3 scrCoopTriggerBlendbjickDeath, AUTH_STEP dying TCP snapshot, 24px/150f puppet fallback, or Destroy_0 fallback pkt=39 hook!");
if (!gmlBossDrvMedium.Contains("scrCoopGuardDialogueFollowupTarget") || !gmlDlgAlarm1_v.Contains("scrCoopGuardDialogueFollowupTarget") || !gmlDlgStep0_v.Contains("collision_rectangle") || !gmlDlgStep0_v.Contains("instance_exists(whostalking) && collision_rectangle") || !gmlBossDrvMedium.Contains("scrCoopCancelDialogueForInstance"))
    throw new Exception("Regression: objDialogueAll_Alarm_1 / Step_0 missing scrCoopGuardDialogueFollowupTarget or destroyed-whostalking crash guard!");
if ((!gmlCoopBossReg.Contains("objSpierBlioneHuis1") && !gmlCoopBossReg.Contains($"({spierHuisObjId})")) || gmlCoopBossReg.Contains("INTRO <= 1"))
    throw new Exception("Regression: scrCoopBossRegistry rm_18_9 co-op prereq bypass (objSpierBlioneHuis1) missing or false idle INTRO<=1 cutscene block still present!");
if (!gmlBossDrvMedium.Contains("scrCoopEnsureSpierBlioneOutOfHouse") || !gmlBossDrvMedium.Contains("pending_spierblione") || !gmlBossDrvMedium.Contains("scrCoopOnLocalSpierBlioneMercy") || !gmlBossDrvMedium.Contains("coop_spier_mercy_tx") || !gmlBossDrvMedium.Contains("scrCoopOnLocalSpierBlioneFledHome") || !gmlSpierHuisStep_v.Contains("scrCoopOnLocalSpierBlioneFledHome") || gmlDefSpierStep.Contains("objBobo.x"))
    throw new Exception("Regression: SpierBlione (bkind=7) missing out-of-house spawn, pending_boss catch-up, mercy TX flag, fled-home pkt=39 hook, or Definitive controller still has raw objBobo.x!");
string gmlEnemyGotHit_v = DecompileSingle("gml_GlobalScript_scrEnemyGotHit");
int protectIntroLockCount = System.Text.RegularExpressions.Regex.Matches(gmlBossKernel, @"scrCoopBossKernelSetPhase\(rm_id,\s*bkind,\s*1\)").Count;
if (protectIntroLockCount < 3)
    throw new Exception($"Regression: scrCoopBossKernel protect_intro sticky owner_pid pre-lock (SetPhase(..., 1)) expected >= 3 handlers, got {protectIntroLockCount}!");
if (!gmlBossDrvMedium.Contains("scrCoopIsSpierBlionePostFightPeace") || !gmlEnemyGotHit_v.Contains("scrCoopIsSpierBlionePostFightPeace") || !gmlBossDrvMedium.Contains("scrCoopPacifySpierBlioneGuards") || !gmlBossDrvMedium.Contains("scrCoopBossKernelSlideOutBossHP") || !gmlBossDrvMedium.Contains("coop_spier_mercy_pos_synced") || !gmlBossDrvMedium.Contains("scrCoopBossKernelSetPhase(room, 7, 2)"))
    throw new Exception("Regression: SpierBlione missing post-fight guard pacification, scrEnemyGotHit peace guard, SlideOutBossHP on mercy, stop-pos sync, or pending_spierblione phase=2 promotion!");
if (!gmlBossKernel.Contains("scrCoopBossKernelSyncSessionBinding") || !gmlBossKernel.Contains("coop_kboss_bound_mode") || !gmlBossKernel.Contains("coop_kboss_bound_pid") || !gmlBossKernel.Contains("!peer_already_in_boss") || !gmlBossKernel.Contains("180000"))
    throw new Exception("Regression: scrCoopBossKernel missing SyncSessionBinding, dormant AuthorityStep guard, first-triggerer owner_pid claim, or 180000ms pending window!");
if (!gmlCoopAdapters.Contains("scrCoopFilterActiveBossTargets") || !gmlCoopEnemies.Contains("scrCoopFilterActiveBossTargets") || !gmlCoopEnemies.Contains("_blione_in_boss") || !gmlBossDrvMedium.Contains("_sb_combat_on") || !gmlBossDrvMedium.Contains("180000") || !gmlBossDrvMedium.Contains("alarmSet(11, -1)"))
    throw new Exception("Regression: Active Boss target filter (scrCoopFilterActiveBossTargets) or SpierBlione 180000ms / _sb_combat_on / alarmSet(11, -1) guard missing!");
string gmlSpierCreate_v = DecompileSingle("gml_Object_objSpierBlione_Create_0");
string gmlSpierStep2_v = DecompileSingle("gml_Object_objSpierBlione_Step_2");
string gmlSpierAlarm2_v = DecompileSingle("gml_Object_objSpierBlione_Alarm_2");
string gmlSpierAlarm5_v = DecompileSingle("gml_Object_objSpierBlione_Alarm_5");
string gmlSpierJumpBr_v = DecompileSingle("gml_Object_objSpierBlione_Collision_objJumpBR2");
string gmlBlioneAlarm2_v = DecompileSingle("gml_Object_objBlione1_Alarm_2");
string gmlBlioneAlarm5_v = DecompileSingle("gml_Object_objBlione1_Alarm_5");
string gmlBlioneJumpBr_v = DecompileSingle("gml_Object_objBlione1_Collision_objJumpBR2");
int blioneSlashObjId = Data.GameObjects.IndexOf(Data.GameObjects.ByName("objBlioneSlash"));
if (!gmlBossKernel.Contains("3183") || !gmlSpierCreate_v.Contains("TARGET = -1") || !gmlSpierAlarm2_v.Contains("scrCoopIsBossPuppet") || !gmlSpierAlarm5_v.Contains("scrCoopIsBossPuppet") || !gmlSpierAlarm5_v.Contains("_sb_a5_t") || !gmlSpierJumpBr_v.Contains("scrCoopIsBossPuppet") || !gmlSpierStep2_v.Contains("instance_exists(") || !gmlBlioneJumpBr_v.Contains("scrCoopIsEnemyPuppet") || !gmlBlioneAlarm5_v.Contains("scrCoopIsEnemyPuppet") || !gmlBlioneAlarm5_v.Contains("TARGET == -1 ||"))
    throw new Exception("Regression: objSpierBlione / objBlione1 missing TARGET=-1 init, alarm_mask=3183, JumpBR2/BL2 or Alarm_5 Puppet/TARGET safety guards!");
if (!gmlBlioneAlarm2_v.Contains("scrCoopSendEnemyProj") || (!gmlCoopEnemies.Contains("obj_idx == objBlioneSlash") && !gmlCoopEnemies.Contains($"obj_idx == {blioneSlashObjId}")) || !gmlCoopEnemies.Contains("coop_last_net_bmv") || !gmlBossDrvMedium.Contains("coop_last_net_sbmv"))
    throw new Exception("Regression: objBlione1_Alarm_2 missing scrCoopSendEnemyProj(objBlioneSlash) or scrCoopEnemies missing objBlioneSlash handler / coop_last_net_bmv swing pose sync!");

int idxBossProj = gmlCoopBossSync.IndexOf("function scrCoopHandleBossProjPacket");
int idxBossProjEnd = idxBossProj >= 0 ? gmlCoopBossSync.IndexOf("function ", idxBossProj + 30) : -1;
string fnBossProj = idxBossProj >= 0 ? (idxBossProjEnd > idxBossProj ? gmlCoopBossSync.Substring(idxBossProj, idxBossProjEnd - idxBossProj) : gmlCoopBossSync.Substring(idxBossProj)) : "";
if (!fnBossProj.Contains("scrCoopIsLocalInDialogueOrCutscene") || !fnBossProj.Contains("scrCoopIsSpierBlionePostFightPeace"))
    throw new Exception("Regression: scrCoopHandleBossProjPacket missing scrCoopIsLocalInDialogueOrCutscene or scrCoopIsSpierBlionePostFightPeace guard!");

int idxAuthStep = gmlBossKernel.IndexOf("function scrCoopBossKernelAuthorityStep");
int idxAuthStepEnd = idxAuthStep >= 0 ? gmlBossKernel.IndexOf("function ", idxAuthStep + 30) : -1;
string fnAuthStep = idxAuthStep >= 0 ? (idxAuthStepEnd > idxAuthStep ? gmlBossKernel.Substring(idxAuthStep, idxAuthStepEnd - idxAuthStep) : gmlBossKernel.Substring(idxAuthStep)) : "";
if (!fnAuthStep.Contains("scrCoopAmIBossAuthority"))
    throw new Exception("Regression: scrCoopBossKernelAuthorityStep missing scrCoopAmIBossAuthority guard!");

int dlgChoiceObjId = Data.GameObjects.IndexOf(Data.GameObjects.ByName("objDialogueChoice"));
if (!gmlBossDrvMedium.Contains("scrCoopIsSpierBlionePostTalkBusy") || (!gmlBossDrvMedium.Contains("objDialogueChoice") && !gmlBossDrvMedium.Contains($"({dlgChoiceObjId})")))
    throw new Exception("Regression: scrCoopBossDrvMedium missing scrCoopIsSpierBlionePostTalkBusy or objDialogueChoice protection!");

string gmlBlioneSlashCol_v = DecompileSingle("gml_Object_objBlioneSlash_Collision_objBobo");
string gmlStickCol_v = DecompileSingle("gml_Object_objSpierBlioneThrowStick_Collision_parPlayer");
if (!gmlSpierHuisStep_v.Contains("scrCoopAmIRoomAuthority") || !gmlSpierHuisStep_v.Contains("scrCoopOnSpierBlioneHuisSpawnGuard") || !gmlDefSpierStep.Contains("scrCoopAmIBossAuthority") || !gmlSpierStep.Contains("scrCoopAmIBossAuthority") || !gmlBlioneSlashCol_v.Contains("scrCoopShouldIgnoreRm18_9SlashHit") || !gmlStickCol_v.Contains("scrCoopIsSpierBlionePostFightPeace"))
    throw new Exception("Regression: objSpierBlioneHuis1_Step_0 missing scrCoopAmIRoomAuthority guard, or Definitive/SpierBlione/Slash/ThrowStick missing authority & dialogue/peace guards!");
if (!gmlBossDrvMedium.Contains("scrCoopShouldIgnoreRm18_9SlashHit") || !gmlBossDrvMedium.Contains("coop_from_spier_boss") || !gmlSpierAlarm2_v.Contains("coop_from_spier_boss") || !fnBossProj.Contains("coop_from_spier_boss") || !gmlBlioneAlarm2_v.Contains("scrCoopEnemyGetSyncKind(id) > 0") || gmlCoopEnemies.Contains("(global.RVAR[4] || global.boss[4]) &&") || !gmlCoopEnemies.Contains("!scrCoopIsSpierBlionePostFightPeace()"))
    throw new Exception("Regression: Post-reconciliation Birdukus objBlione1 local aggro / scrCoopShouldIgnoreRm18_9SlashHit / scrCoopEnemyGetSyncKind(id) > 0 slash guard missing!");

string gmlSpierAlarm1_v = DecompileSingle("gml_Object_objSpierBlione_Alarm_1");
string gmlSpierAlarm11_v = DecompileSingle("gml_Object_objSpierBlione_Alarm_11");
if (!gmlBossDrvMedium.Contains("WEAPTO") || !gmlBossDrvMedium.Contains("CarryMoney") || !gmlBossDrvMedium.Contains("GiveToID") || !gmlSpierAlarm11_v.Contains("CarryMoney = 0") || !gmlSpierAlarm1_v.Contains("fix_stuckendsceneboss_check = 0"))
    throw new Exception("Regression: SpierBlione PayMoney WEAPTO/CarryMoney/GiveToID hold protection or INTRO==100 / Alarm_1 reset missing!");

string gmlFnakRockAlarm0_v = DecompileSingle("gml_Object_objFnakRock_Alarm_0");
string gmlChefRockAlarm0_v = DecompileSingle("gml_Object_objChefnaquerRock_Alarm_0");
string gmlChefRockStep0_v = DecompileSingle("gml_Object_objChefnaquerRock_Step_0");
string gmlFnakAni_v = DecompileSingle("gml_GlobalScript_scrFnakkerAnimations");
string gmlSlabRockAlarm0_v = DecompileSingle("gml_Object_objFnakSlabRock_Alarm_0");
string gmlEnemyProjCreate_v = DecompileSingle("gml_Object_objEnemyProjectileMain_Create_0");
string gmlEnemyProjAlarm0_v = DecompileSingle("gml_Object_objEnemyProjectileMain_Alarm_0");
string gmlKnefAlarm1_v = DecompileSingle("gml_Object_objKnef_Alarm_1");
string gmlWaterKneftAlarm1_v = DecompileSingle("gml_Object_objWaterKneft_Alarm_1");
string gmlOldKneftAlarm6_v = DecompileSingle("gml_Object_objOldTwnKneft1_Alarm_6");
string gmlBulgaAlarm4_v = DecompileSingle("gml_Object_objBulga_Alarm_4");
int chefRockObjId = Data.GameObjects.IndexOf(Data.GameObjects.ByName("objChefnaquerRock"));
int slabRockObjId = Data.GameObjects.IndexOf(Data.GameObjects.ByName("objFnakSlabRock"));
int enemyProjObjId = Data.GameObjects.IndexOf(Data.GameObjects.ByName("objEnemyProjectileMain"));
int verminBlopObjId = Data.GameObjects.IndexOf(Data.GameObjects.ByName("objVerminBlopBounce"));
int bulgaWaveObjId = Data.GameObjects.IndexOf(Data.GameObjects.ByName("objBulgaWave"));
bool hasChefRockRx = gmlCoopEnemies.Contains("obj_idx == objChefnaquerRock") || gmlCoopEnemies.Contains($"obj_idx == {chefRockObjId}");
bool hasSlabRockRx = gmlCoopEnemies.Contains("obj_idx == objFnakSlabRock") || gmlCoopEnemies.Contains($"obj_idx == {slabRockObjId}");
bool hasEnemyProjRx = gmlCoopEnemies.Contains("obj_idx == objEnemyProjectileMain") || gmlCoopEnemies.Contains($"obj_idx == {enemyProjObjId}");
bool hasVerminBlopRx = gmlCoopEnemies.Contains("obj_idx == objVerminBlopBounce") || gmlCoopEnemies.Contains($"obj_idx == {verminBlopObjId}");
bool hasBulgaWaveRx = gmlCoopEnemies.Contains("obj_idx == objBulgaWave") || gmlCoopEnemies.Contains($"obj_idx == {bulgaWaveObjId}");
if ((!gmlFnakRockAlarm0_v.Contains("!= objChefnaquerRock") && !gmlFnakRockAlarm0_v.Contains($"!= {chefRockObjId}")) || !gmlChefRockAlarm0_v.Contains("scrCoopSendEnemyProj") || !gmlChefRockAlarm0_v.Contains("scrCoopBossTgtX") || !gmlChefRockStep0_v.Contains("instance_exists(") || !hasChefRockRx)
    throw new Exception("Regression: objChefnaquerRock cross-peer hsp/vsp projectile sync or Step_0 null-guard missing!");
if (!gmlFnakAni_v.Contains("scrCoopSendEnemyProj") || (!gmlSlabRockAlarm0_v.Contains("cluster = false") && !gmlSlabRockAlarm0_v.Contains("cluster = 0")) || !hasSlabRockRx)
    throw new Exception("Regression: objFnakSlabRock mother-rock cross-peer projectile sync or remote cluster=false suppression missing!");
if (!gmlEnemyProjCreate_v.Contains("scrCoopAnyLivingTargetX") || !gmlEnemyProjAlarm0_v.Contains("scrCoopSendEnemyProj") || !gmlEnemyProjAlarm0_v.Contains("d_hspeed") || !gmlKnefAlarm1_v.Contains("scrCoopAnyLivingTargetX") || !gmlWaterKneftAlarm1_v.Contains("scrCoopAnyLivingTargetX") || !gmlOldKneftAlarm6_v.Contains("scrCoopSendEnemyProj") || !gmlBulgaAlarm4_v.Contains("scrCoopSendEnemyProj") || !hasEnemyProjRx || !hasVerminBlopRx || !hasBulgaWaveRx)
    throw new Exception("Regression: Sewer Vermin wave / overworld projectile sync (objEnemyProjectileMain / objVerminBlopBounce / objBulgaWave) missing!");

// Phase 2B edge-case guards + Phase 2C Final Dual-Stage Bosses (Bankkrent P1 bkind=13 & P2 bkind=12) V2 migration checks
string gmlBkP1DefStep_v = DecompileSingle("gml_Object_objBankkrentDefinitivePhase1Controller_Step_0");
string gmlBkP2DefStep_v = DecompileSingle("gml_Object_objBankkrentDefinitiveController_Step_0");
string gmlBkOldStep_v = DecompileSingle("gml_Object_objBankkrentBossController_Step_0");
string gmlBkOldEye_v = DecompileSingle("gml_GlobalScript_scrDayOne2_objBankkrentBossController_Step_3");
int dsEndgameObjId = Data.GameObjects.IndexOf(Data.GameObjects.ByName("objDSendgameController"));
int spiritBombObjId = Data.GameObjects.IndexOf(Data.GameObjects.ByName("objBankkrentSpiritBomb"));
if (!gmlBossDrvHeavy.Contains("scrBKhpDown()") || !gmlBossDrvHeavy.Contains("pot_vsp = 0") || !gmlBossDrvHeavy.Contains("(_kn_buik & 63) << 8") || !gmlBossDrvHeavy.Contains("(form_flags >> 8) & 63"))
    throw new Exception("Regression: Phase 2B edge-case patches (Blafknoft 0-HP swallow spit-out, Murk wipe-clear zeroing, or Knevis ballen_in_mijn_buik bitpack sync) missing!");
if (!gmlBossKernel.Contains("coop_bdrv_allow_hp_revive") || !gmlBossKernel.Contains("scrCoopBossDrv_BankkrentP2") || !gmlBossKernel.Contains("scrCoopBossDrv_BankkrentP1") || (!gmlBossKernel.Contains("objDSendgameController") && !gmlBossKernel.Contains($"case {dsEndgameObjId}:")) || (!gmlBossKernel.Contains("objBankkrentSpiritBomb") && !gmlBossKernel.Contains($"case {spiritBombObjId}:")))
    throw new Exception("Regression: scrCoopBossKernel missing coop_bdrv_allow_hp_revive or Bankkrent P1/P2 (bkind=13/12) dispatch & auxiliary object resolution!");
if (!gmlBossDrvHeavy.Contains("scrCoopBossDrv_BankkrentP1") || !gmlBossDrvHeavy.Contains("scrCoopBossDrv_BankkrentP2") || !gmlBossDrvHeavy.Contains("scrCoopFilterBankkrentEyeAtk") || !gmlBossDrvHeavy.Contains("scrCoopEnsureBankkrentP1BorderBlocks") || !gmlBossDrvHeavy.Contains("scrCoopTickBankkrentPuppetBody") || !gmlBossDrvHeavy.Contains("coop_bk_extrap_f") || !gmlBossDrvHeavy.Contains("coop_kboss_io_bossid = 16"))
    throw new Exception("Regression: scrCoopBossDrvHeavy missing Bankkrent P1/P2 drivers, eye anti-double-hit filter, border blocks helper, body extrapolation, or P2 bossid=16 pkt=39 dedup!");
if (!gmlBkP1DefStep_v.Contains("scrCoopPuppetStepBoss") || !gmlBkP1DefStep_v.Contains("scrCoopOnBossAuthorityStep") || !gmlBkP1DefStep_v.Contains("scrCoopFilterBankkrentEyeAtk") || !gmlBkP2DefStep_v.Contains("scrCoopPuppetStepBoss") || !gmlBkP2DefStep_v.Contains("scrCoopOnBossAuthorityStep") || !gmlBkP2DefStep_v.Contains("scrCoopFilterBankkrentEyeAtk") || !gmlBkOldStep_v.Contains("scrCoopPuppetStepBoss") || !gmlBkOldEye_v.Contains("scrCoopFilterBankkrentEyeAtk"))
    throw new Exception("Regression: Bankkrent P1/P2/Classic Step_0 missing V2 kernel hooks or parBoboAtk eye anti-double-hit filter!");
if (!gmlBkP2DefStep_v.Contains("scrCoopBossTgtX") || !gmlBkP2DefStep_v.Contains("scrCoopBossTgtY") || gmlBkP2DefStep_v.Contains("point_direction(x, y, objBobo.x, objBobo.y)"))
    throw new Exception("Regression: objBankkrentDefinitiveController_Step_0 missing multi-player scrCoopBossTgtX/Y targeting or still contains hardcoded point_direction to objBobo!");

// Phase 2C playtest patch checks: deterministic living-player fire-splitting, cross-peer projectile trajectory sync, and downed corpse protection
string gmlMinikrentStep_v = DecompileSingle("gml_Object_objMinikrentBash_Step_0");
string gmlSpiritBombStep_v = DecompileSingle("gml_Object_objBankkrentSpiritBomb_Step_0");
string gmlBkBulletCreate_v = DecompileSingle("gml_Object_objBankkrentBullet_Create_0");
string gmlBkBulletAlarm0_v = DecompileSingle("gml_Object_objBankkrentBullet_Alarm_0");
string gmlBkHyperCrackStep_v = DecompileSingle("gml_Object_objBankkrentHyperCrack_Step_0");
int bkFredrickObjId = Data.GameObjects.IndexOf(Data.GameObjects.ByName("objBankkrentFredrick"));
int bkBulletObjId = Data.GameObjects.IndexOf(Data.GameObjects.ByName("objBankkrentBullet"));
if (!gmlCoopAdapters.Contains("scrCoopIsTargetPlayerAlive") || !gmlCoopAdapters.Contains("scrCoopResolveLivingPlayerByPid") || !gmlCoopAdapters.Contains("scrCoopPickDeterministicLivingPlayer"))
    throw new Exception("Regression: scrCoopBossAdapters missing scrCoopIsTargetPlayerAlive, scrCoopResolveLivingPlayerByPid, or scrCoopPickDeterministicLivingPlayer!");
if (gmlMinikrentStep_v.Contains("objBobo.x") || gmlSpiritBombStep_v.Contains("objBobo.x") || gmlBkBulletCreate_v.Contains("objBobo.x") || gmlBkBulletAlarm0_v.Contains("objBobo.x") || gmlBkHyperCrackStep_v.Contains("objBobo.x"))
    throw new Exception("Regression: Bankkrent sub-projectiles (MinikrentBash / SpiritBomb / Bullet / HyperCrack) still contain hardcoded objBobo.x targeting!");
bool hasFredrickProjRx = fnBossProj.Contains("objBankkrentFredrick") || fnBossProj.Contains($"obj_idx == {bkFredrickObjId}");
bool hasBkBulletProjRx = fnBossProj.Contains("objBankkrentBullet") || fnBossProj.Contains($"obj_idx == {bkBulletObjId}");
if (!hasFredrickProjRx || !hasBkBulletProjRx)
    throw new Exception("Regression: scrCoopHandleBossProjPacket (pkt=34) missing objBankkrentFredrick or objBankkrentBullet receiver branch!");
if (!gmlBkP2DefStep_v.Contains("coop_downed") || !gmlBkP2DefStep_v.Contains("scrCoopPickDeterministicLivingPlayer") || !gmlBossDrvHeavy.Contains("coop_net_tgt_pid") || !gmlBossDrvHeavy.Contains("(_mwave_code & 31) << 2"))
    throw new Exception("Regression: objBankkrentDefinitiveController_Step_0 / scrCoopBossDrvHeavy missing downed-corpse burn/vortex guard, deterministic fire-splitting, or tgt_pid/bomb_side/missile_wave_at sync!");

// Phase 2C advanced dynamic barrage scaling checks: locked io_spr bit 7..9 pairs, 45ms SFX throttle, P1 ShootAmmo scaling & WallAmmo=20 safety
string gmlBkMove_v = DecompileSingle("gml_GlobalScript_scrBankkrentMove");
string gmlBkAlarm3_v = DecompileSingle("gml_Object_objBankkrentBossController_Alarm_3");
if (!gmlCoopAdapters.Contains("scrCoopCountBankkrentLivingPlayers") || !gmlCoopAdapters.Contains("scrCoopCalcBankkrentMinikrentPairs"))
    throw new Exception("Regression: scrCoopBossAdapters missing scrCoopCountBankkrentLivingPlayers or scrCoopCalcBankkrentMinikrentPairs!");
if (!gmlCoopBossSync.Contains("scrCoopPlayBossProjSfx"))
    throw new Exception("Regression: scrCoopBossSync missing scrCoopPlayBossProjSfx 45ms anti-burst audio throttle!");
if (!gmlBossDrvHeavy.Contains("coop_s3_pairs") || !gmlBossDrvHeavy.Contains("<< 7") || !gmlBossDrvHeavy.Contains(">> 7") || gmlBossDrvHeavy.Contains("2 * _waves_s3") || gmlBossDrvHeavy.Contains("2 * _net_mwave"))
    throw new Exception("Regression: scrCoopBossDrvHeavy missing coop_s3_pairs io_spr bit 7..9 sync or still contains hardcoded '2 * _waves_s3' / '2 * _net_mwave'!");
if (!gmlBkP2DefStep_v.Contains("coop_s3_pairs") || !gmlBkP2DefStep_v.Contains("scrCoopCountBankkrentLivingPlayers"))
    throw new Exception("Regression: objBankkrentDefinitiveController_Step_0 missing coop_s3_pairs lock or scrCoopCountBankkrentLivingPlayers dynamic barrage scaling!");
if (!gmlBkMove_v.TrimStart().StartsWith("function ") || !gmlBkMove_v.Contains("scrCoopCountBankkrentLivingPlayers") || !gmlBkMove_v.Contains("WallAmmo = 20") || !gmlBkAlarm3_v.Contains("scrCoopShouldSuppressBankkrentP1Ai") || !gmlBkAlarm3_v.Contains("scrCoopCountBankkrentLivingPlayers"))
    throw new Exception("Regression: scrBankkrentMove / objBankkrentBossController_Alarm_3 missing P1 ShootAmmo dynamic scaling, puppet spawn suppression, or WallAmmo = 20 terrain safety!");

// Phase 2C-FinaleFix checks: RedavBringsLight / RedavLightFriend cross-peer sync, spectator living-target follow, and final_cutscene in_boss exit
string gmlCoopBossRegistry = gmlCoopBossReg;
string gmlBkP2DefStep2_v = DecompileSingle("gml_Object_objBankkrentDefinitiveController_Step_2");
string gmlRedavBringStep_v = DecompileSingle("gml_Object_objRedavBringsLight_Step_0");
string gmlRedavFriendStep_v = DecompileSingle("gml_Object_objRedavLightFriend_Step_0");
string gmlRedavDestroyProj_v = DecompileSingle("gml_GlobalScript_scrRedavDestroysProjectiles");
int redavBringObjId = Data.GameObjects.IndexOf(Data.GameObjects.ByName("objRedavBringsLight"));
bool hasRedavBringRx = fnBossProj.Contains("objRedavBringsLight") || fnBossProj.Contains($"obj_idx == {redavBringObjId}");
if (!hasRedavBringRx || !gmlBkP2DefStep2_v.Contains("scrCoopIsBankkrent2Puppet") || !gmlBkP2DefStep2_v.Contains("scrCoopSendBossProj") || gmlRedavFriendStep_v.Contains("objBobo.visible") || !gmlRedavFriendStep_v.Contains("scrCoopIsTargetPlayerAlive") || !gmlRedavBringStep_v.Contains("coop_target_pid") || !gmlRedavDestroyProj_v.Contains("scrCoopIsTargetPlayerAlive"))
    throw new Exception("Regression: Bankkrent P2 RedavBringsLight / RedavLightFriend cross-peer light sync or spectator living-target follow missing!");
if (!gmlCoopBossRegistry.Contains("final_cutscene") || (!gmlCoopBossRegistry.Contains("objDSendgameController") && !gmlCoopBossRegistry.Contains($"{dsEndgameObjId}")))
    throw new Exception("Regression: scrCoopIsLocalInActiveBossFight missing objDSendgameController / final_cutscene exit guard!");

string gmlCtrlStep2_v = DecompileSingle("gml_Object_objController_Step_2");
int sprLight6Id = Data.Sprites.IndexOf(Data.Sprites.ByName("sprLight6"));
int sprSwimSuitLightId = Data.Sprites.IndexOf(Data.Sprites.ByName("sprBoboSwimSuitLight"));
if (!gmlCtrlStep2_v.Contains("if (window_get_fullscreen())") || gmlCoopAdapters.Contains("curItem == 169") || gmlCoopAdapters.Contains("curItem == 83") || (!gmlCoopAdapters.Contains("sprLight6") && !gmlCoopAdapters.Contains($"({sprLight6Id},") && !gmlCoopAdapters.Contains($"({sprLight6Id})")) || !gmlCoopAdapters.Contains("_exp_damp") || !gmlCoopAdapters.Contains("_tunnel_unmasked_dark") || (!gmlCoopAdapters.Contains("sprBoboSwimSuitLight") && !gmlCoopAdapters.Contains($"({sprSwimSuitLightId},")))
    throw new Exception("Regression: Windowed focus surface_free guard, dynamic shader _exp_damp, CurrentWorld 1.7/3 tunnel scope, SwimSuit light, or remote candle sprLight6 overexposure fix missing!");
if (!gmlMgrStep0.Contains("_endgame_peace") || !gmlCoopBossRegistry.Contains("LightHP <= 0") || (!gmlBossDrvHeavy.Contains("scrCoopBossKernelSetPhase(rm_1002_8, 12, 3)") && !gmlBossDrvHeavy.Contains(", 12, 3)")))
    throw new Exception("Regression: Bankkrent P2 LightHP <= 0 endgame watchdog exclusion or scrCoopFinalizeBankkrentPhase2 phase=3 settlement missing!");

// 7-point comprehensive fix checks: Blafknoft y>820 upright burrow & 88f scaled BossHP wait, dialogue_grace_ticks, KingCone Cook escape, op=1 -2 dormant return, phase==4 sticky release, branch Boss rooms & HELLO toast dedup
string gmlBkAlarm6_v = DecompileSingle("gml_Object_objBlafknoft_Alarm_6");
string gmlBkColBlock1_v = DecompileSingle("gml_Object_objBlafknoft_Collision_objBlock1");
string gmlBossDrvSimple_v = DecompileSingle("gml_GlobalScript_scrCoopBossDrvSimple");
if (!gmlBkStep.Contains("y > 820") || !gmlBkStep.Contains("angle_difference") || !gmlBkAlarm6_v.Contains("y > 820") || !gmlBkAlarm6_v.Contains("y = 878") || !gmlBkColBlock1_v.Contains("y < 680") || !gmlBossDrvHeavy.Contains("max(700, 944 - UPPP)"))
    throw new Exception("Regression: Blafknoft upright y>820 burrow guard, Collision_objBlock1 y<680 filter, or M=7..8 y<680 ceiling clamp missing!");
if (!gmlMgrCreate0.Contains("dialogue_grace_ticks") || !gmlMgrStep0.Contains("dialogue_grace_ticks") || !gmlCoopBossRegistry.Contains("dialogue_grace_ticks") || (!gmlCoopBossRegistry.Contains("objDSKCintro") && !gmlCoopBossRegistry.Contains($"{Data.GameObjects.IndexOf(Data.GameObjects.ByName("objDSKCintro"))}")))
    throw new Exception("Regression: dialogue_grace_ticks multi-bubble page-turn protection or rm_13_12 objDSKCintro cutscene guard missing!");
if (!gmlBossDrvMedium.Contains("scrCoopTickKingConeIntroAndCook") || !gmlBossDrvMedium.Contains("coop_kc_cook_spawned") || !gmlBossDrvMedium.Contains("scrCreateDialogueBGsmall") || gmlBossDrvMedium.Contains("with (wum)\n            {\n                instance_destroy();\n            }"))
    throw new Exception("Regression: KingCone Cook escape preservation or late-join scrCreateDialogueBGsmall fallback missing!");
int rm38_402Id = Data.Rooms.IndexOf(Data.Rooms.ByName("rm_38_402"));
int rm22_12Id = Data.Rooms.IndexOf(Data.Rooms.ByName("rm_22_12"));
if (!gmlBossDrvSimple_v.Contains("return -2") || !gmlBossKernel.Contains("new_phase == 4") || (!gmlCoopCombat.Contains("rm_38_402") && !gmlCoopCombat.Contains($"== {rm38_402Id}")) || (!gmlCoopCombat.Contains("rm_22_12") && !gmlCoopCombat.Contains($"== {rm22_12Id}")) || !gmlCoopEnemies.Contains("_slab_rm38_boss") || !gmlCoopCore.Contains("_was_proto_ok"))
    throw new Exception("Regression: Fishyboss/Murk/BankkrentP1 op=1 -2 return, phase==4 sticky owner release, branch Boss room authority routing, rm_38_402 Slab sync, or HELLO _was_proto_ok toast dedup missing!");
if (!gmlBossDrvHeavy.Contains("scrCoopSyncBlafknoftRockPose") || !gmlDrawBkHead.Contains("scrCoopSyncBlafknoftRockPose") || !gmlBossDrvHeavy.Contains("coop_bk_interp_t") || !gmlBossDrvHeavy.Contains("coop_bk_to_fx") || !gmlBossDrvHeavy.Contains("coop_bk_net_dir") || !gmlBossDrvHeavy.Contains("max(700, 944 - UPPP)"))
    throw new Exception("Regression: Blafknoft 2P direct 4-foot world-coord sync (coop_bk_to_fx / coop_bk_interp_t), coop_bk_net_dir, max(700, 944 - UPPP), or scrCoopSyncBlafknoftRockPose missing!");
string gmlGumballFireStep0_v = DecompileSingle("gml_Object_objGumballFire_Step_0");
string gmlGumballFireStep2_v = DecompileSingle("gml_Object_objGumballFire_Step_2");
int remoteWumObjId = Data.GameObjects.IndexOf(Data.GameObjects.ByName("obj_remote_wum"));
if (!gmlGumballFireStep0_v.Contains("coop_owner") || (!gmlGumballFireStep0_v.Contains("obj_remote_wum") && !gmlGumballFireStep0_v.Contains($"case {remoteWumObjId}:")) || !gmlGumballFireStep2_v.Contains("coop_owner") || !gmlCoopCombat.Contains("mf.coop_owner = rw") || !gmlCoopCombat.Contains("mf_baz.coop_owner = rw"))
    throw new Exception("Regression: objGumballFire coop_owner / obj_remote_wum binding hook or scrCoopCombat pkt=20 remote muzzle flash rw binding missing!");
string gmlFnak1Create_v = DecompileSingle("gml_Object_objFnakker1_Create_0");
string gmlPelvinAlarm1_v = DecompileSingle("gml_Object_objFnakPelvin1_Alarm_1");
string gmlVriendenStep_v = DecompileSingle("gml_Object_objFnakkerVriendenCreator_Step_0");
string gmlAfcStep_v = DecompileSingle("gml_Object_objAllFnakkersAreAMiniBossController_Step_0");
string gmlChefCtrlCreate_v = DecompileSingle("gml_Object_objChefnaquerController_Create_0");
string gmlChefCtrlAlarm0_v = DecompileSingle("gml_Object_objChefnaquerController_Alarm_0");
string gmlChefCtrlAlarm1_v = DecompileSingle("gml_Object_objChefnaquerController_Alarm_1");
string gmlChefStep_v = DecompileSingle("gml_Object_objChefnaquer_Step_0");
string gmlChefDoorStep_v = DecompileSingle("gml_Object_objChefnaquerDoor_Step_0");
string gmlBoboAlarm0_v = DecompileSingle("gml_Object_objBobo_Alarm_0");
string gmlDeathRevive_v = DecompileSingle("gml_GlobalScript_scrCoopBossDeathRevive");
string gmlAllSounds_v = DecompileSingle("gml_GlobalScript_scrAllSounds");
if (!gmlFnak1Create_v.Contains("A = 0") || !gmlFnak1Create_v.Contains("holdup = 0") || !gmlBossDrvSimple_v.Contains("A = 15") || !gmlBossDrvSimple_v.Contains("cmv == 33") || !gmlBossDrvSimple_v.Contains("cmv == 2") || gmlBossDrvSimple_v.Contains("img[1] = round(global.coop_kboss_io_sub)"))
    throw new Exception("Regression: objFnakker1_Create_0 A=0/holdup=0 init or scrCoopBossDrv_Chefnaquer case 6 cmv==2/33 & img[1] guard missing!");
if (!gmlPelvinAlarm1_v.Contains("STAGE >= 4") || !gmlVriendenStep_v.Contains("STAGE = 4") || !gmlAfcStep_v.Contains("667") || !gmlBossDrvSimple_v.Contains("music_event_song_playing != 667") || !gmlBossDrvSimple_v.Contains("return 5;"))
    throw new Exception("Regression: rm_44_395 Fnakker Friends Pelvin Alarm_1 / STAGE>=4 rollback guard, case 9 return 5 post-fight dialogue music 667 retention, or track 667 recovery missing!");
if (!gmlChefCtrlCreate_v.Contains("sprite_height") || !gmlChefCtrlCreate_v.Contains("- 2") || !gmlChefCtrlAlarm0_v.Contains("scrCoopAmIBossAuthority") || !gmlChefCtrlAlarm1_v.Contains("scrCoopAmIBossAuthority") || !gmlChefCtrlStep.Contains("scrCoopAmIBossAuthority") || !gmlChefCtrlStep.Contains("scrCoopHasChefUpperPlatformPlayer") || !gmlChefStep_v.Contains("violent") || !gmlChefStep_v.Contains("TARGET.y") || (!gmlChefDoorStep_v.Contains("106") && !gmlChefDoorStep_v.Contains("sndSchuif1")) || (!gmlBoboAlarm0_v.Contains("270") && !gmlBoboAlarm0_v.Contains("sndBaking1")) || gmlBoboAlarm0_v.Contains("scrCoopSendPlayerHurt") || !gmlFnakAni_v.Contains("coop_fnak_step_ms") || gmlBossDrvSimple_v.Contains("alarm[0] = 15") || !gmlCoopBossRegistry.Contains("wx = 275") || !gmlBossDrvSimple_v.Contains("violent = scrCoopHasChefUpperPlatformPlayer(0)") || !gmlCoopDebug.Contains("scrCoopStopResidualRoomLoopSounds") || (expectDbgHotkeys && !gmlCoopDebug.Contains("audio_stop_all()")))
    throw new Exception("Regression: ChefnaquerController co-op authority/door/upper-platform/warp-275/audio_stop_sound(106/270)/DoT-no-hurt-pkt/coop_fnak_step_ms/audio_stop_all guards missing!");
if (gmlCoopDebug.Contains("[RM43_AUDIO_ACTIVE]") || gmlCoopDebug.Contains("[RM43_SFX_FIRE]") || gmlCoopDebug.Contains("scrCoopRecordRm43SfxFire") || gmlAllSounds_v.Contains("coop_rm43_last_allsnd_str"))
    throw new Exception("Regression: temporary rm_43_394 audio radar hooks were not cleaned up!");
if (!gmlCoopCombat.Contains("scrCoopPlayRemoteWeaponFireSfx") || gmlCoopCombat.Contains("scrSound(13)") || gmlCoopCombat.Contains("scrSound(sndButton1Out)") || gmlCoopEnemies.Contains("scrSound(3)") || !gmlCoopEnemies.Contains("scrSoundSpec(") || !gmlDeathRevive_v.Contains("scrSoundSpec("))
    throw new Exception("Regression: bare scrSound(13)/scrSound(9)/scrSound(3) in objCoopManager packet handlers not replaced with proper weapon/bobo_dood/slash SFX!");
string snd149AssetName = (Data.Sounds.Count > 149 && Data.Sounds[149]?.Name?.Content != null) ? Data.Sounds[149].Name.Content : "149";
int idxBkImplode = gmlBossDrvHeavy.IndexOf("function scrCoopTriggerBlafknoftImplodeLoot");
int idxBkImplodeEnd = idxBkImplode >= 0 ? gmlBossDrvHeavy.IndexOf("function ", idxBkImplode + 35) : -1;
string fnBkImplode = idxBkImplode >= 0 ? (idxBkImplodeEnd > idxBkImplode ? gmlBossDrvHeavy.Substring(idxBkImplode, idxBkImplodeEnd - idxBkImplode) : gmlBossDrvHeavy.Substring(idxBkImplode)) : "";
if (gmlCoopBossSync.Contains("scrSound(149)") || gmlCoopBossSync.Contains($"scrSound({snd149AssetName})") || !fnBkImplode.Contains("instance_find(") || gmlCoopCombat.Split("scrCoopPlayRemoteWeaponFireSfx").Length - 1 < 6 || !gmlCoopCombat.Contains("bobo_gooiitem") || gmlCoopCombat.Contains("item_trap1"))
    throw new Exception("Regression: Blafknoft implode SFX instance scope, scrCoopBossSync scrSoundSpec(149), or Popo hat (ptype=6) / Gum trap throw (ptype=7 without #264 double-play) remote SFX check failed!");

if (!gmlMgrCreate0.Contains("scrCoopBossKernelInit") || !gmlMgrOther4.Contains("scrCoopBossKernelOnRoomStart") || !gmlCoopCombat.Contains("scrCoopBossKernelTryGetAuthorityPid") || !gmlCoopBossSync.Contains("buffer_peek(buf, 4") || !gmlCoopBossSync.Contains("buffer_peek(buf, 10") || !gmlCoopBossSync.Contains("buffer_peek(buf, 6"))
    throw new Exception("Regression: Dual-routing early-exit probes or buffer_peek non-consuming guards missing!");
if (!gmlCoopCore.Contains("scrCoopVerifyPeerPacketOrigin") || !gmlCoopCore.Contains("client_host_udp_ip") || !gmlCoopCore.Contains("steam_idle_poll_tick") || !gmlCoopCore.Contains("30000") || gmlCoopCore.Contains("(local_seq mod 2) == 0"))
    throw new Exception("Regression: scrCoopCore missing scrCoopVerifyPeerPacketOrigin, client_host_udp_ip, idle Steam poll throttle, random UDP port fallback, or still has 15Hz TCP fallback!");
if (!gmlCoopEnemies.Contains("12 + (batch_cnt * 32)") || !gmlCoopEnemies.Contains("scrCoopVerifyPeerPacketOrigin") || !gmlCoopEnemies.Contains("object_is_ancestor"))
    throw new Exception("Regression: scrCoopEnemies pkt=30 missing exact 12+batch_cnt*32 length guard, origin auth, or parEnemy spawn whitelist!");
if (!gmlCoopBossSync.Contains("bsize != 93") || !gmlCoopBossSync.Contains("scrCoopVerifyPeerPacketOrigin") || !gmlBossKernel.Contains("bsize != 93"))
    throw new Exception("Regression: scrCoopBossSync / scrCoopBossKernel pkt=33 missing exact 93-byte length guard or origin auth!");
if (!gmlMenuDraw.Contains("lobby_scroll") || !gmlMenuDraw.Contains("mouse_wheel_down") || !gmlMenuDraw.Contains("mouse_wheel_up"))
    throw new Exception("Regression: scrCoopMenuDraw Steam Lobby Browser missing lobby_scroll or mouse wheel pagination!");
if (!gmlCoopCore.Contains("return 2;") || Data.GameObjects.ByName("objCoopManager").Events.Sum(e => e.Count) != 6 || Data.GameObjects.ByName("objCoopMenu").Events.Sum(e => e.Count) != 4 || Data.GameObjects.ByName("obj_remote_wum").Events.Sum(e => e.Count) != 4 || Data.GameObjects.ByName("obj_coop_atk_dummy").Events.Sum(e => e.Count) != 1)
    throw new Exception("Regression: Core isolation invariant broken (protocol v2 or core object event counts changed)!");

string gmlLoadGame2_diff_v = DecompileSingle("gml_GlobalScript_scrLoadGame2");
string gmlSaveGame_diff_v = DecompileSingle("gml_GlobalScript_scrSaveGame");
string gmlSaveProg_diff_v = DecompileSingle("gml_GlobalScript_scrSaveGameProgress");
string gmlDiffWinStep_v = DecompileSingle("gml_Object_objDifficultyWindow_Step_0");
if (!gmlCoopCore.Contains("scrCoopApplyHostDifficulty") || !gmlCoopCore.Contains("scrCoopRestoreLocalDifficulty") || !gmlCoopCore.Contains("scrCoopOnLocalDifficultyLoaded") || !gmlCoopCore.Contains("scrCoopGetSaveDifficultyStyle") || !gmlCoopCore.Contains("scrCoopGetSaveDifficulty"))
    throw new Exception("Regression: scrCoopCore missing Host difficulty sync or Client local difficulty backup/restore helpers!");
if (!gmlMgrCreate0.Contains("has_saved_local_diff") || !gmlMgrStep0.Contains("scrCoopApplyHostDifficulty") || !gmlMenuDraw.Contains("scrCoopGetDifficultyName"))
    throw new Exception("Regression: objCoopManager / scrCoopMenuDraw missing difficulty sync state, live guard, or F8 difficulty label!");
if (!gmlLoadGame2_diff_v.Contains("scrCoopOnLocalDifficultyLoaded") || !gmlDiffWinStep_v.Contains("scrCoopOnLocalDifficultyLoaded") || !gmlSaveGame_diff_v.Contains("scrCoopGetSaveDifficulty") || !gmlSaveGame_diff_v.Contains("scrCoopGetSaveDifficultyStyle") || gmlSaveGame_diff_v.Contains("\"pleec\", global.difficulty_style") || !gmlSaveProg_diff_v.Contains("scrCoopGetSaveDifficultyStyle"))
    throw new Exception("Regression: scrLoadGame2 / objDifficultyWindow / scrSaveGame / scrSaveGameProgress missing client save difficulty protection hooks!");

string gmlMenuStep0_v = DecompileSingle("gml_Object_objCoopMenu_Step_0");
string gmlKeyPress116_v = DecompileSingle("gml_Object_objLightNshader_KeyPress_116");
string gmlBossHPUpdate_v = DecompileSingle("gml_GlobalScript_scrBossHPupdate");
if (gmlMenuStep0_v.IndexOf("scrCoopDebugMenuTeleportStep") < 0 || gmlMenuStep0_v.IndexOf("scrCoopDebugMenuTeleportStep") > gmlMenuStep0_v.IndexOf("scrCoopMenuStep") || (expectDbgHotkeys && !gmlCoopDebug.Contains("mouse_check_button_pressed")) || !gmlMenuDraw.Contains("m_hit_form"))
    throw new Exception("Regression: F8 teleport click priority / mouse_check_button_pressed / m_hit_form form-bounds guard missing!");
if (!gmlKeyPress116_v.Contains("scrCoopIsDebugHotkeysAllowed") || !gmlKeyPress116_v.Contains("coop_mode") || (expectDbgHotkeys && !gmlCoopDebug.Contains("keyboard_clear")))
    throw new Exception("Regression: F5 KeyPress_116 window-resize suppression guard or keyboard_clear(vk_f5) missing!");
if (!gmlBossHPUpdate_v.TrimStart().StartsWith("function ") || !gmlBossHPUpdate_v.Contains("HPdisplay.HpMax = Hp[2]") || !gmlBossHPUpdate_v.Contains("LightHP_max") || !gmlBossHPUpdate_v.Contains("clamp(HpCur, 0, max(1, HpMax))") || !gmlBossHPUpdate_v.Contains("_coop_active_hpat") || !gmlBossHPUpdate_v.Contains("_coop_active_hpat2") || !gmlCoopBossReg.Contains("_lhp_max") || !gmlBossDrvHeavy.Contains("else if (_r_pstate == 15)") || !gmlBossDrvHeavy.Contains("objBossHP.HpMax = max(1, inst.Hp[2])"))
    throw new Exception("Regression: Bankkrent P2 top HP bar HpMax/HpMax2/clamp/left-segment-refill sync, state==12 progstate sync, or LightHP_max late-join ensure fix missing!");

string gmlBk2CtrlCreate_v = DecompileSingle("gml_Object_objBankkrentDefinitiveController_Create_0");
string gmlBk2CtrlStep_v = DecompileSingle("gml_Object_objBankkrentDefinitiveController_Step_0");
if (!gmlLoadGame2_diff_v.Contains("objBobo.hitable = 1") || !gmlCoopCore.Contains("hitable = 1") || !gmlMgrOther4.Contains("objBobo.hitable = 1") || !gmlMgrStep0.Contains("bobo_hitable_heal_ticks") || !gmlBossDrvMedium.Contains("_has_active_sb") || !gmlBossDrvHeavy.Contains("scrCoopEnsureBlafknoftBattleBgm") || gmlBk2CtrlStep_v.Split("scrCoopSendBossHpSyncNow").Length - 1 < 4)
    throw new Exception("Regression: 2P objBobo.hitable recovery/watchdog, SpierBlione active-fight priority (_has_active_sb), Bankkrent P2 authority Hp[1] sync, or Blafknoft BGM guardian missing!");
if (!gmlBk2CtrlCreate_v.Contains("coop_orig_single_hp2") || !gmlCoopCore.Contains("coop_orig_single_hp2") || !gmlCoopCombat.Contains("coop_orig_single_hp2") || !gmlCoopCombat.Contains("else if (am_auth &&") || !gmlCoopDebug.Contains("rm_1002_8_undefinitive") || !gmlCoopBossReg.Contains("double_bar") || !gmlBk2CtrlStep_v.Contains("CurrentWorld = 98") || !gmlBossDrvHeavy.Contains("762") || !gmlBossDrvHeavy.Contains("763") || gmlBossDrvHeavy.Contains("scrMusic(764, true)") || gmlBossDrvHeavy.Contains("scrMusic(764, 1)") || !gmlBossDrvHeavy.Contains("_mode_jump_snap") || !gmlBossDrvHeavy.Contains("540") || !gmlBossDrvHeavy.Contains("420") || !gmlBossDrvHeavy.Contains("scrCoopCanPlayBlafknoftSfx") || !gmlBossDrvHeavy.Contains("scrSound(9)") || !gmlBossDrvHeavy.Contains("scrSound(14)") || !gmlCoopBossSync.Contains("coop_bpsfx_ms_bk_blaf"))
    throw new Exception("Regression: Bankkrent P2 coop_orig_single_hp2 / am_auth scaling / CurrentWorld=98 double_bar guard, Blafknoft 764->762->763 music chain, or Blafknoft stepping-aware anti-leg-stretch & puppet 8-SFX restoration missing!");

string gmlBkAlarm0_ar_v = DecompileSingle("gml_Object_objBlafknoft_Alarm_0");
string gmlBkAlarm1_ar_v = DecompileSingle("gml_Object_objBlafknoft_Alarm_1");
string gmlBkAlarm3_ar_v = DecompileSingle("gml_Object_objBlafknoft_Alarm_3");
string gmlBkWaveCol_ar_v = DecompileSingle("gml_GlobalScript_scrDayOne4_objBlafknoftWave_objBlafknoftWaveCollider2_1");
string gmlScrSound_ar_v = DecompileSingle("gml_GlobalScript_scrSound");
string gmlScrSoundSpec_ar_v = DecompileSingle("gml_GlobalScript_scrSoundSpec");
string gmlScrSoundDist_ar_v = DecompileSingle("gml_GlobalScript_scrSoundDist");
string gmlScrSoundSpecDist_ar_v = DecompileSingle("gml_GlobalScript_scrSoundSpecDist");
string gmlScrSoundSpecPitch_ar_v = DecompileSingle("gml_GlobalScript_scrSoundSpecPitch");
string gmlScrSoundSpecPitch1_ar_v = DecompileSingle("gml_GlobalScript_scrSoundSpecPitch1");
string gmlScrSoundSpecCtrl_ar_v = DecompileSingle("gml_GlobalScript_scrSoundSpecControlled");
string gmlScrMusic_ar_v = DecompileSingle("gml_GlobalScript_scrMusic");
string gmlScrMusicEvent_ar_v = DecompileSingle("gml_GlobalScript_scrMusicEvent");
foreach (var gsTuple in new[] {
    ("scrDayOne4_objBlafknoftWave_objBlafknoftWaveCollider2_1", gmlBkWaveCol_ar_v),
    ("scrSound", gmlScrSound_ar_v),
    ("scrSoundSpec", gmlScrSoundSpec_ar_v),
    ("scrSoundDist", gmlScrSoundDist_ar_v),
    ("scrSoundSpecDist", gmlScrSoundSpecDist_ar_v),
    ("scrSoundSpecPitch", gmlScrSoundSpecPitch_ar_v),
    ("scrSoundSpecPitch1", gmlScrSoundSpecPitch1_ar_v),
    ("scrSoundSpecControlled", gmlScrSoundSpecCtrl_ar_v),
    ("scrMusic", gmlScrMusic_ar_v),
    ("scrMusicEvent", gmlScrMusicEvent_ar_v)
})
{
    if (!gsTuple.Item2.TrimStart().StartsWith("function "))
        throw new Exception($"Architecture Redline Violation: gml_GlobalScript_{gsTuple.Item1} has bare code outside top-level function wrapper!");
}
// [PERMANENT INFRASTRUCTURE GATE - DO NOT REMOVE]: F4 Audio Radar HUD, 500ms >=11 Buzz Auto-Mute, Boss 3s Heartbeat Log & Blafknoft Alarm_3 762 Idempotency
if (!gmlBkAlarm1_ar_v.Contains("coop_bk_intro_played") || !gmlBkAlarm3_ar_v.Contains("music_event_song_playing != 762") || !gmlBossDrvHeavy.Contains("6800") || !gmlBossDrvHeavy.Contains("5950") || !gmlBossDrvHeavy.Contains("coop_bk_intro_played"))
    throw new Exception("Regression: Blafknoft Alarm_3 idempotent 762 guard or authority 6800ms / puppet 5950ms intro completion timing missing!");
if (!gmlBkAlarm0_ar_v.Contains("mouthAng1 > 20") || !gmlBkWaveCol_ar_v.Contains("_coop_bk_wave_pup") || !gmlBkWaveCol_ar_v.Contains("scrCoopAllowWaveWallSfx14") || !gmlCoopDebug.Contains("523") || !gmlCoopDebug.Contains("101"))
    throw new Exception("Regression: Blafknoft puppet wave mouthAng1>20 window, wave big-rock suppression, wave sfx14 180ms throttle, or objRolbrokje 523/101 35ms debris throttle missing!");
if (!gmlCoopDebug.Contains("coop_audio_radar_hud") || !gmlCoopDebug.Contains("scrCoopAudioRadarAllowSfx") || !gmlCoopDebug.Contains("scrCoopAudioRadarOnSfx") || !gmlCoopDebug.Contains("scrCoopAudioRadarOnBgm") || !gmlCoopDebug.Contains("scrCoopTickAudioRadarHeartbeat") || !gmlCoopDebug.Contains("coop_ar_cnt500[_sl] >= 10") || !gmlCoopDebug.Contains("[AUDIO_RADAR_BUZZ]") || !gmlCoopDebug.Contains("[AUDIO_RADAR_BGM]") || (expectDbgHotkeys && !gmlCoopDebug.Contains("[AUDIO_RADAR_HB]")) || !gmlCoopDebug.Contains("RESTART_DETECTED=1") || !gmlMgrStep0.Contains("scrCoopTickAudioRadarHeartbeat"))
    throw new Exception("Regression: Permanent Audio Radar infrastructure (AllowSfx 500ms >=11 auto-mute, OnSfx, OnBgm, 3s [AUDIO_RADAR_HB] heartbeat in Step_0, or [AUDIO_RADAR_BUZZ]/[AUDIO_RADAR_BGM]) missing!");
if (!gmlScrSound_ar_v.Contains("scrCoopAudioRadarAllowSfx") || !gmlScrSound_ar_v.Contains("scrCoopAudioRadarOnSfx") || !gmlScrSoundSpec_ar_v.Contains("scrCoopAudioRadarAllowSfx") || !gmlScrSoundSpec_ar_v.Contains("scrCoopAudioRadarOnSfx") || !gmlScrSoundSpecDist_ar_v.Contains("scrCoopAudioRadarAllowSfx") || !gmlScrSoundSpecDist_ar_v.Contains("scrCoopAudioRadarOnSfx") || !gmlScrSoundSpecPitch_ar_v.Contains("scrCoopAudioRadarAllowSfx") || !gmlScrSoundSpecPitch_ar_v.Contains("scrCoopAudioRadarOnSfx") || !gmlScrSoundSpecPitch1_ar_v.Contains("scrCoopAudioRadarAllowSfx") || !gmlScrSoundSpecPitch1_ar_v.Contains("scrCoopAudioRadarOnSfx") || !gmlScrSoundSpecCtrl_ar_v.Contains("scrCoopAudioRadarAllowSfx") || !gmlScrSoundSpecCtrl_ar_v.Contains("scrCoopAudioRadarOnSfx") || gmlScrSoundDist_ar_v.Contains("scrCoopAudioRadarOnSfx") || !gmlScrMusic_ar_v.Contains("scrCoopAudioRadarOnBgm") || !gmlScrMusicEvent_ar_v.Contains("scrCoopAudioRadarOnBgm"))
    throw new Exception("Regression: scrSound*/scrMusic* GlobalScript Audio Radar pre-allow or post-record hooks missing (or scrSoundDist double-counted)!");

// [PERMANENT INFRASTRUCTURE GATE - DO NOT REMOVE]: Dev Dual-Instance PATROL/STAGE AutoTest State Machine, Window Caption & Read-Only Save Isolation
string gmlSaveAutoSave_at_v = DecompileSingle("gml_GlobalScript_scrSaveAutoSave");
string gmlSaveGlobals_at_v = DecompileSingle("gml_GlobalScript_scrSaveGlobals");
string gmlCtrlStep2_at_v = DecompileSingle("gml_Object_objController_Step_2");
foreach (var saveTuple in new[] {
    ("scrSaveGame", gmlSaveGame_diff_v),
    ("scrSaveAutoSave", gmlSaveAutoSave_at_v),
    ("scrSaveGameProgress", gmlSaveProg_diff_v),
    ("scrSaveGlobals", gmlSaveGlobals_at_v)
})
{
    if (!saveTuple.Item2.TrimStart().StartsWith("function ") || !saveTuple.Item2.Contains("coop_autotest_patrol_active"))
        throw new Exception($"Regression: gml_GlobalScript_{saveTuple.Item1} missing function wrapper or coop_autotest_patrol_active read-only guard!");
}
if (!gmlCoopDebug.Contains("scrCoopSyncDebugWindowCaption") || !gmlCoopDebug.Contains("scrCoopAutoTestEnsureInit") || !gmlCoopDebug.Contains("scrCoopAutoTestTick") || (expectDbgHotkeys && (!gmlCoopDebug.Contains("[AUTOTEST_BOSS_RESULT]") || !gmlCoopDebug.Contains("WUPPO_AUTOTEST_ROLE"))) || !gmlMgrStep0.Contains("scrCoopSyncDebugWindowCaption") || !gmlMgrStep0.Contains("scrCoopAutoTestTick") || !gmlCoopCore.Contains("coop_autotest_force_lan") || !gmlCtrlStep2_at_v.Contains("coop_autotest_mute"))
    throw new Exception("Regression: Dev Dual-Instance PATROL/STAGE AutoTest state machine, window caption sync, LAN-only host guard, or mute hook missing!");
string gmlBoboStep2_at_v = DecompileSingle("gml_Object_objBobo_Step_2");
if (!gmlCoopEnemies.Contains("coop_last_raw_fnak_mv") || !gmlBossDrvMedium.Contains("scrCoopEnsureBlendbjickBattleBgm") || !gmlBoboStep2_at_v.Contains("abs(vsp) < 0.25") || !gmlCoopDebug.Contains("coop_ar_t56_ms") || gmlCoopDebug.Contains("_is_dia_voice") || (expectDbgHotkeys && (!gmlCoopDebug.Contains("objDSLayeredMusicEvent") || !gmlCoopDebug.Contains("LEFT_EYE_X") || !gmlCoopDebug.Contains("20000"))))
    throw new Exception("Regression: 16-Boss full patrol audio/multiplayer fixes (Fnak jump 2.1 edge, Blendbjick 326 BGM, Bobo idle swim sound loop fix, 60ms multi-instance burst throttle with zero radar whitelist, or PATROL layered-BGM/target/20s-wake) missing!");

// [PERMANENT INFRASTRUCTURE GATE - DO NOT REMOVE]: 20-Boss Full Registry/PATROL/STAGE Expansion (rm_22_12, rm_38_402, rm_11_8_bram, rm_dream) & Harft ATTACK=99 Exit Sync
int objDreamExplosionId_v = Data.GameObjects.IndexOf(Data.GameObjects.ByName("objDreamExplosion"));
int objDreamCtrlId_v = Data.GameObjects.IndexOf(Data.GameObjects.ByName("objDreamBossController"));
int objDreamBoboId_v = Data.GameObjects.IndexOf(Data.GameObjects.ByName("objDreamBobo"));
int objDreamGumId_v = Data.GameObjects.IndexOf(Data.GameObjects.ByName("objDreamBoboGumball"));
int objDreamRewardId_v = Data.GameObjects.IndexOf(Data.GameObjects.ByName("objDreamReward"));
int rm2212Id_v = Data.Rooms.IndexOf(Data.Rooms.ByName("rm_22_12"));
int rm38402Id_v = Data.Rooms.IndexOf(Data.Rooms.ByName("rm_38_402"));
int rmDreamId_v = Data.Rooms.IndexOf(Data.Rooms.ByName("rm_dream"));
if (!gmlBossDrvSimple.Contains("coop_kboss_lock_pos") || !gmlBossDrvSimple.Contains("max(2, hp") || (!gmlBossDrvSimple.Contains("objDreamExplosion") && !gmlBossDrvSimple.Contains($"{objDreamExplosionId_v}")) || !gmlBossDrvSimple.Contains("coop_harft_dying ="))
    throw new Exception("Regression: scrCoopBossDrv_Harft case 3 Puppet ATTACK=99 shake/objDreamExplosion/max(2,hp) sync or case 9 immediate pkt=39 destroy missing!");
if ((!gmlCoopBossReg.Contains("rm_22_12") && !gmlCoopBossReg.Contains($"{rm2212Id_v}")) || (!gmlCoopBossReg.Contains("rm_38_402") && !gmlCoopBossReg.Contains($"{rm38402Id_v}")) || !gmlCoopBossReg.Contains("rm_11_8_bram") || (!gmlCoopBossReg.Contains("rm_dream") && !gmlCoopBossReg.Contains($"{rmDreamId_v}")) || (expectDbgHotkeys && (!gmlCoopDebug.Contains("scrCoopResolveBossWarpRoomAsset") || !gmlCoopDebug.Contains("scrCoopIsBramWarpSubmode") || !gmlCoopDebug.Contains("rm_11_8_bram") || (!gmlCoopDebug.Contains("objDreamBoboGumball") && !gmlCoopDebug.Contains($"{objDreamGumId_v}")))) || (!gmlCoopDebug.Contains("objDreamBossController") && !gmlCoopDebug.Contains($"{objDreamCtrlId_v}")) || (!gmlCoopDebug.Contains("objDreamBobo") && !gmlCoopDebug.Contains($"{objDreamBoboId_v}")) || (!gmlCoopDebug.Contains("objDreamReward") && !gmlCoopDebug.Contains($"{objDreamRewardId_v}")) || (!gmlCoopDebug.Contains("436") && !gmlCoopDebug.Contains("SOUNDLOOP")) || !gmlCoopDebug.Contains("562"))
    throw new Exception("Regression: 20-Boss warp registry / PATROL / STAGE support (rm_22_12, rm_38_402, rm_11_8_bram, rm_dream, DreamBobo/Gumball/Reward, 436/437/654 loop cleanup, or 562 burst throttle) missing!");
int objDSstartDreamId_v = Data.GameObjects.IndexOf(Data.GameObjects.ByName("objDSstartDream"));
if ((!gmlMgrOther4.Contains("rm_dream") && !gmlMgrOther4.Contains($"{rmDreamId_v}")) || (!gmlMgrOther4.Contains("objDreamBossController") && !gmlMgrOther4.Contains($"{objDreamCtrlId_v}")) || (!gmlMgrOther4.Contains("objDSstartDream") && !gmlMgrOther4.Contains($"{objDSstartDreamId_v}")) || !gmlMgrOther4.Contains("camera_set_view_pos"))
    throw new Exception("Regression: objCoopManager_Other_4 official release rm_dream teleport initialization fallback (view0=(0,0), hidden objBobo, objDreamBossController auto-spawn) missing!");

// [PERMANENT INFRASTRUCTURE GATE - DO NOT REMOVE]: CORE 10-Suite Non-Boss Automated Regression & Doc Accuracy Gate
if ((expectDbgHotkeys && (!gmlCoopDebug.Contains("scrCoopAutoTestTickCoreMode") || !gmlCoopDebug.Contains("[AUTOTEST_CORE_RESULT]") || !gmlCoopDebug.Contains("CORE_01") || !gmlCoopDebug.Contains("CORE_10"))) || !gmlCoopCore.Contains("coop_autotest_suppress_udp"))
    throw new Exception("Regression: CORE 10-suite non-Boss dual-instance autotest state machine (scrCoopAutoTestTickCoreMode / CORE_01..CORE_10 / coop_autotest_suppress_udp) missing!");
string modRootVerify = modRootResolved;
string readmeDocText = File.ReadAllText(Path.Combine(modRootVerify, "README.md"));
string buildPs1Text = File.ReadAllText(Path.Combine(modRootVerify, "scripts", "build_portable_mod.ps1"));
string launcherCsText = File.ReadAllText(Path.Combine(modRootVerify, "src", "launcher", "WuppoCoopLauncher.cs"));
string autotestPs1Text = File.ReadAllText(Path.Combine(modRootVerify, "scripts", "run_dual_autotest.ps1"));
if (readmeDocText.Contains("贴身救援") || buildPs1Text.Contains("贴身可救援") || buildPs1Text.Contains("贴身救援") || launcherCsText.Contains("贴身救援") || !readmeDocText.Contains("预留"))
    throw new Exception("Regression: stale '贴身救援' text returned in README.md / build_portable_mod.ps1 / WuppoCoopLauncher.cs or pkt=37 reserved note missing!");
if (!autotestPs1Text.Contains("\"PATROL\"") || !autotestPs1Text.Contains("\"CORE\"") || !autotestPs1Text.Contains("\"QUAD\"") || !autotestPs1Text.Contains("\"FULL\"") || !autotestPs1Text.Contains("[AUTOTEST_PRECHECK]") || !autotestPs1Text.Contains("AUTOTEST_QUAD_RESULT"))
    throw new Exception("Regression: scripts/run_dual_autotest.ps1 missing -Mode PATROL/CORE/QUAD/FULL, [AUTOTEST_PRECHECK], or AUTOTEST_QUAD_RESULT 4-peer star-topology parsing!");

// [PERMANENT INFRASTRUCTURE GATE - DO NOT REMOVE]: 3-4 Player Star-Topology Relay, Downed BossAuthority Handover, Same-Room BossHP Scaling & QUAD 5-Suite Gate
int originVerifyCoreCnt = gmlCoopCore.Split("scrCoopVerifyPeerPacketOrigin").Length - 1;
int originVerifySyncCnt = gmlCoopBossSync.Split("scrCoopVerifyPeerPacketOrigin").Length - 1;
int originVerifyDeathCnt = gmlDeathRevive_v.Split("scrCoopVerifyPeerPacketOrigin").Length - 1;
int originVerifyEnemCnt = gmlCoopEnemies.Split("scrCoopVerifyPeerPacketOrigin").Length - 1;
if (originVerifyCoreCnt < 6 || originVerifySyncCnt < 6 || originVerifyDeathCnt < 3 || originVerifyEnemCnt < 2 || (expectDbgHotkeys && !gmlCoopDebug.Contains("scrCoopVerifyPeerPacketOrigin")))
    throw new Exception($"Regression: Star-topology packet origin auth missing across pkt=6/20..23/30..40 (core={originVerifyCoreCnt}, sync={originVerifySyncCnt}, death={originVerifyDeathCnt}, enem={originVerifyEnemCnt})!");
if (!gmlBossKernel.Contains("scrCoopBossKernelIsSlotDead") || !gmlBossKernel.Contains("scrCoopBossKernelHasLivingSlotInRoom") || !gmlBossKernel.Contains("_allow_spawn_pkt") || !gmlBossKernel.Contains("_force_tcp_b33") || !gmlCoopEnemies.Contains("_force_tcp_e30") || !gmlCoopBossReg.Contains("!variable_instance_exists(id, \"coop_base_hp2\") || coop_base_hp2 <= 0"))
    throw new Exception("Regression: scrCoopBossKernel / scrCoopEnemies / scrCoopBossRegistry missing downed BossAuthority handover, off-room Host TCP/spawn star-relay preservation, or late-joiner coop_base_hp2 preservation!");
int idxBossMult = gmlCoopCombat.IndexOf("function scrCoopGetBossHpMultiplier");
int idxBossMultEnd = idxBossMult >= 0 ? gmlCoopCombat.IndexOf("function ", idxBossMult + 30) : -1;
string fnBossMult = idxBossMult >= 0 ? (idxBossMultEnd > idxBossMult ? gmlCoopCombat.Substring(idxBossMult, idxBossMultEnd - idxBossMult) : gmlCoopCombat.Substring(idxBossMult)) : "";
if (!fnBossMult.Contains("slot_room[i] == my_rm && (slot_in_boss[i] || slot_boss_ready[i])") || fnBossMult.Contains("!slot_in_boss[i] && !slot_boss_ready[i]"))
    throw new Exception("Regression: scrCoopGetBossHpMultiplier must count only same-room eligible peers (slot_room[i] == my_rm) and never count off-room/TitleScreen peers!");
if ((expectDbgHotkeys && (!gmlCoopDebug.Contains("scrCoopAutoTestTickQuadMode") || !gmlCoopDebug.Contains("[AUTOTEST_QUAD_RESULT]") || !gmlCoopDebug.Contains("QUAD_01") || !gmlCoopDebug.Contains("QUAD_05"))) || !gmlCoopCore.Contains("coop_autotest_suppress_all_tx"))
    throw new Exception("Regression: QUAD 5-suite 4-instance star-topology autotest state machine (scrCoopAutoTestTickQuadMode / QUAD_01..QUAD_05) missing!");

string devGmlDiskPath = Path.Combine(modRootVerify, "src", "dev", "gml_DevCoopAutoTestAndHotkeys.gml");
if (!File.Exists(devGmlDiskPath) || !File.Exists(Path.Combine(modRootVerify, "LICENSE")))
    throw new Exception("Regression: src/dev/gml_DevCoopAutoTestAndHotkeys.gml or root MIT LICENSE file missing on disk!");
string devGmlDiskText = File.ReadAllText(devGmlDiskPath);
if (!devGmlDiskText.Contains("scrCoopAutoTestTickCoreMode") || !devGmlDiskText.Contains("scrCoopAutoTestTickQuadMode") || !devGmlDiskText.Contains("[AUTOTEST_BOSS_RESULT]") || !devGmlDiskText.Contains("scrCoopTriggerDebugInstantKill") || !devGmlDiskText.Contains("scrCoopGrantBossTestLoadout"))
    throw new Exception("Regression: src/dev/gml_DevCoopAutoTestAndHotkeys.gml missing migrated AutoTest or debug hotkey functions!");

// [PERMANENT INFRASTRUCTURE GATE - DO NOT REMOVE]: True Valve Steam Client Verification, Steam Emulator Interception & steam_appid.txt Marker Protection Gate
string steamCVerifyText = File.ReadAllText(Path.Combine(modRootVerify, "src", "steam", "wuppo_steam.c"));
string deltaCsVerifyText = File.ReadAllText(Path.Combine(modRootVerify, "src", "launcher", "DeltaCodec.cs"));
string applyPs1VerifyText = File.ReadAllText(Path.Combine(modRootVerify, "apply_patch.ps1"));
if (!steamCVerifyText.Contains("is_real_valve_steam_client_active") || !steamCVerifyText.Contains("steamclient.dll") || !steamCVerifyText.Contains("ActiveProcess") || !steamCVerifyText.Contains("steam_emu_or_no_client") || !steamCVerifyText.Contains("5000"))
    throw new Exception("Regression: wuppo_steam.c missing is_real_valve_steam_client_active(), steamclient.dll/ActiveProcess check, steam_emu_or_no_client error code, or 5000ms retry backoff!");
if (!launcherCsText.Contains("wuppo_coop_appid.marker") || !launcherCsText.Contains("v1.0.65 免安装版") || !deltaCsVerifyText.Contains("免安装版请确保底包为纯净 v1.0.65"))
    throw new Exception("Regression: WuppoCoopLauncher.cs / DeltaCodec.cs missing wuppo_coop_appid.marker protection or mixed Steam + v1.0.65 portable UI/error copy!");
if (!buildPs1Text.Contains("-ladvapi32") || !applyPs1VerifyText.Contains("-ladvapi32"))
    throw new Exception("Regression: build_portable_mod.ps1 or apply_patch.ps1 missing -ladvapi32 link flag for wuppo_steam.dll Registry check!");

// [PERMANENT INFRASTRUCTURE GATE - DO NOT REMOVE]: High-Hz scrUpdate60 + BankkrentP2 HeathCloud/SpiritBomb21 + Chefnaquer Onion Throw + BramFight Full-HP Scaling Gate
string gmlDeltaStep2_v = DecompileSingle("gml_Object_obj_deltatime_Step_2");
string gmlFnakFood2Alarm0_v = DecompileSingle("gml_Object_objFnakFood2_Alarm_0");
string gmlChangeToWum1_v = DecompileSingle("gml_GlobalScript_scrChangeToWum1");
string gmlWumHurt_v = DecompileSingle("gml_GlobalScript_scrWumHurt");
int heathCloudObjId_v = Data.GameObjects.IndexOf(Data.GameObjects.ByName("objHeathCloud"));
int fnakFood2ObjId_v = Data.GameObjects.IndexOf(Data.GameObjects.ByName("objFnakFood2"));
int bramFightObjId_v = Data.GameObjects.IndexOf(Data.GameObjects.ByName("objBramFight"));
int waterBlockObjId_v = Data.GameObjects.IndexOf(Data.GameObjects.ByName("objWaterBlock"));
if (!gmlChangeToWum1_v.TrimStart().StartsWith("function ") || !gmlWumHurt_v.TrimStart().StartsWith("function "))
    throw new Exception("Architecture Redline Violation: gml_GlobalScript_scrChangeToWum1 or scrWumHurt has bare code outside top-level function wrapper!");
if (!gmlDeltaStep2_v.Contains("floor(prevstep)") || gmlDeltaStep2_v.Contains("round(step - prevstep)"))
    throw new Exception("Regression: gml_Object_obj_deltatime_Step_2 high-refresh (>120FPS) update60 floor(prevstep) fix missing!");
bool hasHeathCloudRx = fnBossProj.Contains("objHeathCloud") || fnBossProj.Contains($"obj_idx == {heathCloudObjId_v}");
bool hasFnakFood2Rx = fnBossProj.Contains("objFnakFood2") || fnBossProj.Contains($"obj_idx == {fnakFood2ObjId_v}");
bool hasChefWaterGuard = gmlChefCtrlStep.Contains("scrCoopEnsureChefWaterBlock()")
    && gmlBossDrvSimple.Contains("function scrCoopEnsureChefWaterBlock()")
    && (gmlBossDrvSimple.Contains("instance_activate_object(objWaterBlock)") || gmlBossDrvSimple.Contains($"instance_activate_object({waterBlockObjId_v})"))
    && (gmlBossDrvSimple.Contains("instance_exists(objWaterBlock)") || gmlBossDrvSimple.Contains($"instance_exists({waterBlockObjId_v})"));
if (!hasHeathCloudRx || !gmlBkP2DefStep_v.Contains("!scrCoopIsBankkrent2Puppet() && scrUpdate60()") || !gmlBossDrvHeavy.Contains("progstate >= 13 && progstate != 20") || !gmlBossDrvHeavy.Contains("progstate == 21"))
    throw new Exception("Regression: Bankkrent P2 state==2 objHeathCloud authority spawn / pkt=34 sync / progstate!=20 rollback guard / state==5 progstate==21 SpiritBomb cleanup missing!");
if (!hasFnakFood2Rx || !hasChefWaterGuard || !gmlFnakFood2Alarm0_v.Contains("coop_is_remote") || !gmlFnakFood2Alarm0_v.Contains("scrCoopSendBossProj") || !gmlBossDrvSimple.Contains("cmv == 10 || cmv == 10.1") || !gmlBossDrvSimple.Contains("A > 1"))
    throw new Exception("Regression: Chefnaquer non-violent objFnakFood2 onion throw pkt=34 sync, move=10/10.1 throw animation protection, or objWaterBlock off-screen/null guard missing!");
if ((!gmlChangeToWum1_v.Contains("objBramFight") && !gmlChangeToWum1_v.Contains($"{bramFightObjId_v}")) || !gmlChangeToWum1_v.Contains("wum.Hp[2]") || (!gmlWumHurt_v.Contains("objBramFight") && !gmlWumHurt_v.Contains($"{bramFightObjId_v}")) || !gmlWumHurt_v.Contains("scrCoopSendBossHpSyncNow"))
    throw new Exception("Regression: scrChangeToWum1 / scrWumHurt objBramFight scaled Hp[2] preservation or immediate BossHP sync on hit missing!");

// [PERMANENT INFRASTRUCTURE GATE - DO NOT REMOVE]: 10-Language Official Localization, Bitmap Font Sanitizer, CJK >= 11904 & Launcher 3-Lang Auto/Toggle Gate
string gmlCoopLocale = DecompileSingle("gml_GlobalScript_scrCoopLocale");
if (!gmlCoopLocale.TrimStart().StartsWith("function ") || !gmlCoopLocale.Contains("function scrCoopGetLangId") || !gmlCoopLocale.Contains("function scrCoopSanitizeForFont") || !gmlCoopLocale.Contains("function scrCoopPick10") || !gmlCoopLocale.Contains("function scrCoopTr") || !gmlCoopLocale.Contains("function scrCoopFormatHudHost") || !gmlCoopLocale.Contains("function scrCoopFormatHudClient") || !gmlCoopLocale.Contains("CHIwg") || !gmlCoopLocale.Contains("PTBR") || !gmlCoopLocale.Contains("【本机】"))
    throw new Exception("Regression: gml_GlobalScript_scrCoopLocale 10-language module missing required functions, language branches, or function-only top-level structure!");
if (!gmlCoopCore.Contains("scrCoopSanitizeForFont") || gmlCoopCore.Contains("\"rm#\"") || !gmlMenuDraw.Contains("11904") || gmlMenuDraw.Contains(">= 128"))
    throw new Exception("Regression: bitmap font sanitizer scrCoopSanitizeForFont, rm# removal, or CJK >= 11904 visual width truncation fix missing!");
int coreLegacyTextRefs = gmlCoopCore.Split("scrCoopText(").Length - 1;
if (coreLegacyTextRefs != 1 || gmlMenuDraw.Contains("scrCoopText(") || gmlMgrCreate0.Contains("scrCoopText(") || gmlMgrStep0.Contains("scrCoopText("))
    throw new Exception($"Regression: production UI GML still calls legacy 2-language scrCoopText() (coreRefs={coreLegacyTextRefs}) instead of 10-language scrCoopTr*!");
if (!gmlMgrCreate0.Contains("last_ui_lang") || !gmlMgrCreate0.Contains("coop_status_is_idle") || !gmlMgrStep0.Contains("last_ui_lang") || !gmlMgrStep0.Contains("status_ready"))
    throw new Exception("Regression: objCoopManager live language-switch status_ready refresh (last_ui_lang / coop_status_is_idle) missing!");
if (!launcherCsText.Contains("LauncherLang") || !launcherCsText.Contains("config.ini") || !launcherCsText.Contains("CurrentUICulture") || !launcherCsText.Contains("_btnLang") || !launcherCsText.Contains("Segoe UI") || !launcherCsText.Contains("線上聯機") || !launcherCsText.Contains("Online Co-op"))
    throw new Exception("Regression: WuppoCoopLauncher.cs missing zh-CN / zh-TW / EN config.ini + CurrentUICulture auto-detection or live language toggle button!");

Console.WriteLine("[Verify-P4] Verified Phase 2C Finale BossKernel + BossDrvSimple + BossDrvMedium + BossDrvHeavy (17/17 Bosses V2=true, V1 Boss branches net-deleted, zero object_index== in kernel flow, core & Steam 20-fn isolation) OK!");
Console.WriteLine("[Verify-P4] ALL PHASE 4 CHECKS PASSED!");
