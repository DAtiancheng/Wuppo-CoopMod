using System;
using System.IO;
using System.Linq;
using System.Text;
using UndertaleModLib;
using UndertaleModLib.Models;
using UndertaleModLib.Util;
using UndertaleModLib.Compiler;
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

string modRoot = ResolveModRoot();
string srcDir = Path.Combine(modRoot, "src", "phase2");

string[] coopGlobalScripts = new[]
{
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

Console.WriteLine("[WuppoCoop-Phase4] Starting automated modular patch on " + Data.GeneralInfo?.DisplayName?.Content);

// ============================================================================
// Asset & Source Helpers
// ============================================================================

UndertaleGameObject EnsureObject(string name, bool persistent, bool visible, int depth, string spriteName = null, string parentName = null)
{
    var obj = Data.GameObjects.ByName(name);
    if (obj is null)
    {
        obj = new UndertaleGameObject()
        {
            Name = Data.Strings.MakeString(name),
            Persistent = persistent,
            Visible = visible,
            Depth = depth,
            Awake = true
        };
        if (!string.IsNullOrEmpty(spriteName))
        {
            var spr = Data.Sprites.ByName(spriteName);
            if (spr is not null)
            {
                obj.Sprite = spr;
            }
        }
        if (!string.IsNullOrEmpty(parentName))
        {
            var par = Data.GameObjects.ByName(parentName);
            if (par is not null)
            {
                obj.ParentId = par;
            }
        }
        Data.GameObjects.Add(obj);
        Console.WriteLine($"[WuppoCoop-Phase4] Created object '{name}' (ID={Data.GameObjects.IndexOf(obj)}, Persistent={persistent})");
    }
    else
    {
        obj.Persistent = persistent;
        obj.Visible = visible;
        obj.Depth = depth;
    }
    return obj;
}

bool enableDebugHotkeys = string.Equals(
    Environment.GetEnvironmentVariable("WUPPO_COOP_DEBUG_HOTKEYS"),
    "1",
    StringComparison.OrdinalIgnoreCase);

string ReadSrc(string fileName)
{
    string p = Path.Combine(srcDir, fileName);
    if (!File.Exists(p))
    {
        throw new FileNotFoundException("Missing GML source file: " + p);
    }
    string text = File.ReadAllText(p, Encoding.UTF8);
    if (string.Equals(fileName, "gml_GlobalScript_scrCoopDebug.gml", StringComparison.OrdinalIgnoreCase))
    {
        if (enableDebugHotkeys)
        {
            text = text.Replace("global.COOP_DEBUG_HOTKEYS = false;", "global.COOP_DEBUG_HOTKEYS = true;");
            const string stubBeginTag = "// [DEV_STUBS_BEGIN]";
            const string stubEndTag   = "// [DEV_STUBS_END]";
            int idxBegin = text.IndexOf(stubBeginTag, StringComparison.Ordinal);
            int idxEnd   = text.IndexOf(stubEndTag, StringComparison.Ordinal);
            if (idxBegin < 0 || idxEnd <= idxBegin)
            {
                throw new InvalidOperationException("gml_GlobalScript_scrCoopDebug.gml is missing [DEV_STUBS_BEGIN]/[DEV_STUBS_END] markers!");
            }
            text = text.Substring(0, idxBegin) + text.Substring(idxEnd + stubEndTag.Length);
            string devGmlPath = Path.Combine(modRoot, "src", "dev", "gml_DevCoopAutoTestAndHotkeys.gml");
            if (!File.Exists(devGmlPath))
            {
                throw new FileNotFoundException("Missing dev GML module for WUPPO_COOP_DEBUG_HOTKEYS=1 build: " + devGmlPath);
            }
            string devText = File.ReadAllText(devGmlPath, Encoding.UTF8);
            text = text.TrimEnd() + "\n\n" + devText + "\n";
            Console.WriteLine("[WuppoCoop-Phase4] Dev flag WUPPO_COOP_DEBUG_HOTKEYS=1 -> stripped release stubs & injected src/dev/gml_DevCoopAutoTestAndHotkeys.gml");
        }
        else
        {
            Console.WriteLine("[WuppoCoop-Phase4] Release build (WUPPO_COOP_DEBUG_HOTKEYS=0) -> compiling slim production scrCoopDebug + stubs only");
        }
    }
    return text;
}

// ============================================================================
// 1. Co-op GlobalScripts & Custom Objects Registration
// ============================================================================

void RegisterCoopScriptsAndObjects(CodeImportGroup group)
{
    var objCoopManager = EnsureObject("objCoopManager",     persistent: true, visible: false, depth: -1000);
    var objCoopMenu    = EnsureObject("objCoopMenu",        persistent: true, visible: true,  depth: -1500);
    var objRemoteWum   = EnsureObject("obj_remote_wum",     persistent: true, visible: true,  depth: 0, spriteName: "sprBoboMask");
    var objAtkDummy    = EnsureObject("obj_coop_atk_dummy", persistent: true, visible: false, depth: 0, spriteName: "sprNothing", parentName: "parBoboAtk");

    foreach (string gsName in coopGlobalScripts)
    {
        group.QueueReplace(gsName, ReadSrc(gsName + ".gml"));
    }

    // objCoopManager events
    group.QueueReplace(objCoopManager.EventHandlerFor(EventType.Create, Data), ReadSrc("objCoopManager_Create_0.gml"));
    group.QueueReplace(objCoopManager.EventHandlerFor(EventType.Step, (uint)EventSubtypeStep.Step, Data), ReadSrc("objCoopManager_Step_0.gml"));
    group.QueueReplace(objCoopManager.EventHandlerFor(EventType.Step, (uint)EventSubtypeStep.EndStep, Data), ReadSrc("objCoopManager_Step_2.gml"));
    group.QueueReplace(objCoopManager.EventHandlerFor(EventType.Other, (uint)EventSubtypeOther.RoomStart, Data), ReadSrc("objCoopManager_Other_4.gml"));
    group.QueueReplace(objCoopManager.EventHandlerFor(EventType.Other, (uint)EventSubtypeOther.AsyncNetworking, Data), ReadSrc("objCoopManager_Other_68.gml"));
    group.QueueReplace(objCoopManager.EventHandlerFor(EventType.CleanUp, Data), ReadSrc("objCoopManager_CleanUp_0.gml"));

    // objCoopMenu events
    group.QueueReplace(objCoopMenu.EventHandlerFor(EventType.Create, Data), ReadSrc("objCoopMenu_Create_0.gml"));
    group.QueueReplace(objCoopMenu.EventHandlerFor(EventType.Step, (uint)EventSubtypeStep.Step, Data), ReadSrc("objCoopMenu_Step_0.gml"));
    group.QueueReplace(objCoopMenu.EventHandlerFor(EventType.Draw, (uint)EventSubtypeDraw.Draw, Data), ReadSrc("objCoopMenu_Draw_0.gml"));
    group.QueueReplace(objCoopMenu.EventHandlerFor(EventType.Destroy, Data), ReadSrc("objCoopMenu_Destroy_0.gml"));

    // obj_remote_wum & obj_coop_atk_dummy events
    group.QueueReplace(objRemoteWum.EventHandlerFor(EventType.Create, Data), ReadSrc("obj_remote_wum_Create_0.gml"));
    group.QueueReplace(objRemoteWum.EventHandlerFor(EventType.Step, (uint)EventSubtypeStep.Step, Data), ReadSrc("obj_remote_wum_Step_0.gml"));
    group.QueueReplace(objRemoteWum.EventHandlerFor(EventType.Draw, (uint)EventSubtypeDraw.Draw, Data), ReadSrc("obj_remote_wum_Draw_0.gml"));
    group.QueueReplace(objRemoteWum.EventHandlerFor(EventType.CleanUp, Data), ReadSrc("obj_remote_wum_CleanUp_0.gml"));

    group.QueueReplace(objAtkDummy.EventHandlerFor(EventType.Create, Data), ReadSrc("obj_coop_atk_dummy_Create_0.gml"));
}

// ============================================================================
// 2. Core Lifecycle, Non-Pausing Esc System & Room/Lift Safety Hooks
// ============================================================================

void ApplyCoreHooks(CodeImportGroup group)
{
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objSYSTEM_Step_0",
        "instance_create(x, y, objControllerConnectionChecker);",
        "instance_create(x, y, objControllerConnectionChecker);\n    scrCoopLog(\"[objSYSTEM] Step_0 state 3->4 spawning objCoopManager\");\n    instance_create_depth(0, 0, -1000, objCoopManager);"
    );

    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objPause_Create_0",
        "instance_activate_object(objMinimap);",
        "instance_activate_object(objMinimap);\ninstance_activate_object(objCoopManager);\ninstance_activate_object(objCoopMenu);\ninstance_activate_object(obj_remote_wum);\ninstance_activate_object(obj_coop_atk_dummy);"
    );

    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objPause_Step_0",
        "else if (!obj_exists(79) && !obj_exists(96) && !obj_exists(65) && !obj_exists(71) && !obj_exists(1171) && !obj_exists(1178))",
        "else if (!obj_exists(79) && !obj_exists(96) && !obj_exists(65) && !obj_exists(71) && !obj_exists(1171) && !obj_exists(1178) && !instance_exists(objCoopMenu))"
    );

    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objPause_Alarm_0",
        "if ((instance_number(objPauseGameWindow) + instance_number(parChoiceWindow) + instance_number(objINVoptions) + instance_number(objProgressWindow) + instance_number(objOptionsDE) + obj_exists(1178)) == 0)",
        "if ((instance_number(objPauseGameWindow) + instance_number(parChoiceWindow) + instance_number(objINVoptions) + instance_number(objProgressWindow) + instance_number(objOptionsDE) + instance_number(objCoopMenu) + obj_exists(1178)) == 0)"
    );

    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objController_Step_0",
        "if (obj_exists(97) || obj_exists(95) || obj_exists(71) || obj_exists(96) || obj_exists(1171))",
        "if (obj_exists(97) || obj_exists(95) || obj_exists(71) || obj_exists(96) || obj_exists(1171) || instance_exists(objCoopMenu) || (variable_global_exists(\"coop_suppress_pause\") && global.coop_suppress_pause > 0))"
    );

    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objController_Step_2",
        "if (!window_has_focus())",
        "scrCoopZeroUnfocusedInput();\nif (!window_has_focus())"
    );

    // 修复高刷帧率 (>120FPS, DELTA <= 0.5) 下 update60 = round(DELTA) 恒为 0 导致 scrUpdate60() 失效
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_obj_deltatime_Step_2",
        "if (floor(step) > prevstep)\n    {\n        update60 = round(step - prevstep);\n    }",
        "if (floor(step) > floor(prevstep))\n    {\n        update60 = max(1, floor(step) - floor(prevstep));\n    }"
    );

    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objController_Step_2",
        "with (objLightNshader)\n        {\n            scrFreeViewSurfaces();\n            for (var i = 0; i < 10000; i += 1)\n            {\n                surface_free(i);\n            }\n            init_view();\n        }",
        "if (window_get_fullscreen())\n        {\n            with (objLightNshader)\n            {\n                scrFreeViewSurfaces();\n                for (var i = 0; i < 10000; i += 1)\n                {\n                    surface_free(i);\n                }\n                init_view();\n            }\n        }"
    );

    // Live Non-Pausing Esc Menu in Co-op
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objPause_Create_0",
        "vxv = global.view0_left;",
        "coop_live_pause = (variable_global_exists(\"coop_mode\") && global.coop_mode != 0);\nif (coop_live_pause)\n{\n    depth = -9999;\n    vxv = global.view0_left;\n    vyv = global.view0_top;\n    pauseSurf = -1;\n    resizePauseSurf = -1;\n    blur_surface = -1;\n    LASTFRAME = -1;\n    PREV_ROOM = room;\n    ResumeGame = false;\n    alarmSet(0, 1);\n    white_alpha = 0;\n    CAMX = global.view0_left;\n    CAMY = global.view0_top;\n    CAMW = global.view0_width;\n    CAMH = global.view0_height;\n    time = 0;\n    do_blur = false;\n    exit;\n}\nvxv = global.view0_left;"
    );

    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objPause_Create_0",
        "instance_activate_object(objLightNshader);",
        "instance_activate_object(objLightNshader);\ninstance_activate_object(objCoopManager);"
    );

    group.QueuePrepend(
        "gml_Object_objPause_Step_0",
        "if (variable_instance_exists(id, \"coop_live_pause\") && coop_live_pause)\n{\n    if (ResumeGame)\n    {\n        instance_destroy();\n        exit;\n    }\n    var _any_sub = instance_number(objPauseGameWindow) + instance_number(parChoiceWindow) + instance_number(objINVoptions) + instance_number(objProgressWindow) + instance_number(objOptionsDE) + instance_number(objMultiplayerSelectControllers) + instance_number(objSwitchMultiplayerControls) + instance_number(objCoopMenu);\n    if (_any_sub == 0)\n    {\n        if (time > 6 && (global.pressPause || global.pressCancelMenu || keyboard_check_pressed(vk_escape)))\n        {\n            instance_destroy();\n            exit;\n        }\n        if (CheckAlarm(0) == -1)\n        {\n            alarmSet(0, 1);\n        }\n    }\n    time += 1;\n    exit;\n}\n"
    );

    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objPause_Step_0",
        "if (CheckAlarm(0) == -1)\n    {\n        alarmSet(0, 1);\n    }",
        "if (!instance_exists(objCoopMenu) && CheckAlarm(0) == -1)\n    {\n        alarmSet(0, 1);\n    }"
    );

    group.QueuePrepend(
        "gml_Object_objPause_Alarm_0",
        "if (instance_exists(objCoopMenu)) { exit; }\nif (variable_instance_exists(id, \"coop_live_pause\") && coop_live_pause)\n{\n    if ((instance_number(objPauseGameWindow) + instance_number(parChoiceWindow) + instance_number(objINVoptions) + instance_number(objProgressWindow) + instance_number(objOptionsDE) + instance_number(objMultiplayerSelectControllers) + instance_number(objSwitchMultiplayerControls) + instance_number(objCoopMenu)) == 0)\n    {\n        instance_create(x, y, objPauseGameWindow);\n    }\n    exit;\n}\n"
    );

    group.QueuePrepend(
        "gml_Object_objPause_Draw_0",
        "if (variable_instance_exists(id, \"coop_live_pause\") && coop_live_pause)\n{\n    if (white_alpha < 0.32)\n    {\n        white_alpha += (global.DELTA * 0.02);\n    }\n    draw_set_kolor_optimalised(0);\n    draw_set_alpha_optimalised(white_alpha);\n    draw_rectangle(global.view0_left - 32, global.view0_top - 32, global.view0_right + 32, global.view0_bottom + 32, false);\n    draw_set_alpha_optimalised(1);\n    exit;\n}\n"
    );

    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objController_Step_2",
        "if (objPause.time < 600)",
        "if ((!variable_instance_exists(objPause, \"coop_live_pause\") || !objPause.coop_live_pause) && objPause.time < 600)"
    );

    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objController_Step_2",
        "audio_master_gain(tgain);",
        "if (variable_global_exists(\"coop_autotest_mute\") && global.coop_autotest_mute)\n    {\n        audio_master_gain(0);\n    }\n    else\n    {\n        audio_master_gain(tgain);\n    }"
    );

    // Read-only save file isolation during unattended PATROL runs (never overwrite player's savefile.ini on disk)
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrSaveGame",
        "if (global.bossmode_active)",
        "if (variable_global_exists(\"coop_autotest_patrol_active\") && global.coop_autotest_patrol_active)\n    {\n        exit;\n    }\n    if (global.bossmode_active)"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrSaveAutoSave",
        "var specific_check_save_situation = obj_exists(505);",
        "if (variable_global_exists(\"coop_autotest_patrol_active\") && global.coop_autotest_patrol_active)\n    {\n        exit;\n    }\n    var specific_check_save_situation = obj_exists(505);"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrSaveGameProgress",
        "show_debug_message(\"--- attempt saving progress variables ---\");",
        "if (variable_global_exists(\"coop_autotest_patrol_active\") && global.coop_autotest_patrol_active)\n    {\n        exit;\n    }\n    show_debug_message(\"--- attempt saving progress variables ---\");"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrSaveGlobals",
        "var globfile = scrGetFile_global();",
        "if (variable_global_exists(\"coop_autotest_patrol_active\") && global.coop_autotest_patrol_active)\n    {\n        exit;\n    }\n    var globfile = scrGetFile_global();"
    );

    group.QueuePrepend(
        "gml_Object_objDSloadgame_Alarm_0",
        "if (instance_exists(objPause) && variable_instance_exists(objPause, \"coop_live_pause\") && objPause.coop_live_pause)\n{\n    with (objPause) { ResumeGame = true; }\n}\n"
    );

    // Keep Co-op room alive on Return to Title Screen
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrRestartToTitleScreen",
        "audio_stop_sync_group(global.odio_group[0]);",
        "if (variable_global_exists(\"coop_mode\") && global.coop_mode != 0 && instance_exists(objCoopManager))\n    {\n        scrCoopSoftReturnToTitleScreen();\n        exit;\n    }\n    audio_stop_sync_group(global.odio_group[0]);"
    );

    // Wumhouse elevator shaft crush & #1337 room-change coordinate self-heal guards
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objTheLift_Step_0",
        "if (point_distance(0, lift_y, 0, lift_yto) < 100)",
        "scrCoopGuardLiftCrush(id, lift_vsp);\n    if (point_distance(0, lift_y, 0, lift_yto) < 100)"
    );

    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrRoomChange",
        "objCamera.ROOMSWAPDIRECTION = arg0;",
        "if (scrCoopPreRoomChangeGuard(arg0))\n    {\n        exit;\n    }\n    objCamera.ROOMSWAPDIRECTION = arg0;"
    );

    // Fix vanilla GML `whostalking = -1` (`self`) crash in scrTalkMouthImg / objDialogueAll when cancelling dialogues during Alarm_2 pauses
    // NOTE: GMS 2.3+ gml_GlobalScript_* entries wrap code in `function name() { ... }`, so NEVER use QueuePrepend/QueueAppend on gml_GlobalScript_*!
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrCancelAllDialoguesAndChoices",
        "alarm[1] = -1;",
        "alarm[1] = -1;\n        alarm[2] = -1;\n        alarm[3] = -1;\n        alarm[6] = -1;\n        visible = false;\n        pos = 0;\n        ds_queue_clear(message);"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrGotTalkMouth",
        "if (instance_exists(whostalking))",
        "if (whostalking >= 0 && instance_exists(whostalking))"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrTalkMouthImg",
        "if (instance_exists(whostalking))",
        "if (whostalking >= 0 && instance_exists(whostalking))"
    );
    group.QueuePrepend(
        "gml_Object_objDialogueAll_Alarm_1",
        "if (scrCoopGuardDialogueFollowupTarget()) { exit; }\n"
    );
    group.QueuePrepend(
        "gml_Object_objDialogueAll_Alarm_2",
        "if (whostalking < 0 || !instance_exists(whostalking) || !is_message()) { visible = false; exit; }\n"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrDialogueAllDraw2",
        "var GuiScale = gusc2 * global.guiScale;",
        "var GuiScale = gusc2 * global.guiScale;\n    if (visible && whostalking < 0)\n    {\n        visible = false;\n        if (is_message()) { message_clear_everything(); }\n        exit;\n    }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objDialogueAll_Step_0",
        "if (instance_exists(whostalking))",
        "if (whostalking >= 0 && instance_exists(whostalking))"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objDialogueAll_Step_0",
        "if (collision_rectangle(bbox_left, bbox_top, bbox_right, bbox_bottom, whostalking, 0, 1))",
        "if (whostalking >= 0 && instance_exists(whostalking) && collision_rectangle(bbox_left, bbox_top, bbox_right, bbox_bottom, whostalking, 0, 1))"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objDialogueAll_Step_0",
        "if (is_message())\n    {\n        if (pos < string_length(message_read()))",
        "if (!scrCoopIsDialogueInputBlocked() && is_message())\n    {\n        if (pos < string_length(message_read()))"
    );
    group.QueuePrepend(
        "gml_Object_objDialogueChoice_Step_0",
        "if (scrCoopIsDialogueInputBlocked()) { selected = -1; exit; }\n"
    );
}

// ============================================================================
// 3. Menu, HUD Status Bar, World Nametags & Bobo Avatar Rendering Hooks
// ============================================================================

void ApplyMenuAndHudHooks(CodeImportGroup group)
{
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objMenuWindow_Create_0",
        "y = (0.5 * global.view_height) + 38;",
        "scrCoopInsertMainMenu();\ny = (0.5 * global.view_height) + 38;"
    );

    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objMenuWindow_Create_0",
        "gotIcons = -1;",
        "scrCoopAdjustMainMenuLayout();\ngotIcons = -1;"
    );

    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrTitleScreenAction",
        "case \"Options\":",
        "case \"Online Coop\":\n            with (objTitleScreen)\n            {\n                instance_create_depth(0.5 * global.view0_width, 0.5 * global.view0_height, -1500, objCoopMenu);\n            }\n            break;\n        case \"Options\":"
    );

    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objPauseGameWindow_Create_0",
        "switch (choices)",
        "scrCoopInsertPauseMenu();\nswitch (choices)"
    );

    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objPauseGameWindow_Create_0",
        "gotIcons = -1;",
        "scrCoopAdjustPauseMenuLayout();\ngotIcons = -1;"
    );

    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objPauseGameWindow_Step_0",
        "if (ACTION >= 0)\n{",
        "if (ACTION >= 0)\n{\n    if (scrCoopHandlePauseAction())\n    {\n        exit;\n    }"
    );

    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrDrawChoiceWindow",
        "draw_sprite_ext(windowsprite, windowimg, X, Y, scale[1], scale[1], 0, c_white, 1);",
        "scrCoopDrawChoiceWindowBg(windowsprite, windowimg, X, Y, scale[1]);"
    );

    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrDrawGui",
        "var curxg = global.CursorXgui;\n    var curyg = global.CursorYgui;",
        "var curxg = global.CursorXgui;\n    var curyg = global.CursorYgui;\n    with (objCoopManager)\n    {\n        scrCoopWorldNametagsDraw();\n    }"
    );

    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrDrawGui",
        "with (objOptionsDE)\n    {\n        scrOpDE_draw();\n    }",
        "with (objOptionsDE)\n    {\n        scrOpDE_draw();\n    }\n    with (objCoopManager)\n    {\n        scrCoopHudDraw();\n    }\n    with (objCoopMenu)\n    {\n        scrCoopMenuDraw();\n        scrCoopDebugMenuOverlayDraw();\n    }"
    );

    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrDrawGui",
        "if (obj_exists(132))\n    {\n        with (objDialogueSmall)\n        {\n            scrDialogueSmallDraw(xad, yad);\n        }\n    }",
        "if (obj_exists(132) && !scrCoopIsMenuHidingDialogue())\n    {\n        with (objDialogueSmall)\n        {\n            scrDialogueSmallDraw(xad, yad);\n        }\n    }"
    );

    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrDrawGui",
        "if (obj_exists(130))\n    {\n        with (objDialogueClose)\n        {\n            draw_sprite_ext(sprite_index, image_index, gusc * (xad + x), gusc * (yad + y), image_xscale, image_yscale, image_angle, image_blend, image_alpha);\n        }\n    }\n    if (obj_exists(129))\n    {\n        with (objDialogueChoice)\n        {\n            scrDialogueChoiceDraw(xad, yad);\n        }\n    }",
        "if (!scrCoopIsMenuHidingDialogue())\n    {\n        if (obj_exists(130))\n        {\n            with (objDialogueClose)\n            {\n                draw_sprite_ext(sprite_index, image_index, gusc * (xad + x), gusc * (yad + y), image_xscale, image_yscale, image_angle, image_blend, image_alpha);\n            }\n        }\n        if (obj_exists(129))\n        {\n            with (objDialogueChoice)\n            {\n                scrDialogueChoiceDraw(xad, yad);\n            }\n        }\n    }"
    );

    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrDrawGui2",
        "with (objDialogueAll)\n    {\n        scrDialogueAllDraw2(xad, yad, gusc2);\n    }",
        "if (!scrCoopIsMenuHidingDialogue())\n    {\n        with (objDialogueAll)\n        {\n            scrDialogueAllDraw2(xad, yad, gusc2);\n        }\n    }"
    );

    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrLightNshaderDrawLogosAndUTR",
        "with (objDialogueAll)\n    {\n        scrDayOne_DialogueAll_DrawGuiEnd();\n    }",
        "if (!scrCoopIsMenuHidingDialogue())\n    {\n        with (objDialogueAll)\n        {\n            scrDayOne_DialogueAll_DrawGuiEnd();\n        }\n    }"
    );

    // Local & Remote Bobo Avatar / Hat / Cosmetic Color Rendering
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrGetItemPosition",
        "case objBobo:",
        "case objBobo:\n        case obj_remote_wum:"
    );

    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrBoboDraw",
        "var belAngle = (vsp * 10) + (wspeed * -10) + wepAdObj.angle;",
        "var belAngle = (vsp * 10) + (wspeed * -10) + (wepAdObjExists ? wepAdObj.angle : 0);"
    );

    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrBoboDraw",
        "if (obj_exists(229))\n            {\n                ipox = scrGetItemPosition(8, 1, arg[0], arg[1]);\n                with (objBoboBirdukus)\n                {\n                    scrDrawBoboBirdukus(ipox[0], ipox[1]);\n                }\n            }",
        "ipox = scrGetItemPosition(8, 1, arg[0], arg[1]);\n            scrCoopDrawBirdukus(id, ipox[0], ipox[1]);"
    );

    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrBoboDraw",
        "case 65:\n            if (wepAdObj != -1)\n            {\n                if (instance_exists(wepAdObj))\n                {\n                    ipox = scrGetItemPosition(10, 0, arg[0], arg[1]);\n                    with (wepAdObj)\n                    {\n                        scrMiniFnakDraw(1, ipox[0], ipox[1]);\n                    }\n                }\n            }\n            break;\n        case 75:\n        case 76:\n            if (wepAdObj != -1)\n            {\n                if (instance_exists(wepAdObj))\n                {\n                    with (wepAdObj)\n                    {\n                        scrBliekCarryDraw(drawX, drawY);\n                    }\n                }\n            }\n            break;",
        "case 65:\n            if (wepAdObj != -1 && instance_exists(wepAdObj))\n            {\n                ipox = scrGetItemPosition(10, 0, arg[0], arg[1]);\n                with (wepAdObj)\n                {\n                    scrMiniFnakDraw(1, ipox[0], ipox[1]);\n                }\n            }\n            else if (object_index == obj_remote_wum)\n            {\n                ipox = scrGetItemPosition(10, 0, arg[0], arg[1]);\n                scrCoopDrawRemoteCarriedItem(65, ipox[0], ipox[1], Ang124);\n            }\n            break;\n        case 75:\n        case 76:\n            if (wepAdObj != -1 && instance_exists(wepAdObj))\n            {\n                with (wepAdObj)\n                {\n                    scrBliekCarryDraw(drawX, drawY);\n                }\n            }\n            else if (object_index == obj_remote_wum)\n            {\n                scrCoopDrawRemoteCarriedItem(curItem, drawX, drawY, Ang124);\n            }\n            break;"
    );

    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrBoboDraw",
        "case 118:\n            if (wepAdObj != -1)\n            {\n                if (instance_exists(wepAdObj))\n                {\n                    ipox = scrGetItemPosition(8, 2, arg[0], arg[1]);\n                    wepAdObj.x = ipox[0];\n                    wepAdObj.y = ipox[1];\n                    draw_sprite_ext(sprBoboKnevisHat, wepAdObj.img, ipox[0], ipox[1], dir, 1, Ang124, c_white, 1);\n                }\n            }\n            break;",
        "case 118:\n            if (wepAdObj != -1 && instance_exists(wepAdObj))\n            {\n                ipox = scrGetItemPosition(8, 2, arg[0], arg[1]);\n                wepAdObj.x = ipox[0];\n                wepAdObj.y = ipox[1];\n                draw_sprite_ext(sprBoboKnevisHat, wepAdObj.img, ipox[0], ipox[1], dir, 1, Ang124, c_white, 1);\n            }\n            else if (object_index == obj_remote_wum)\n            {\n                ipox = scrGetItemPosition(8, 2, arg[0], arg[1]);\n                scrCoopDrawRemoteCarriedItem(118, ipox[0], ipox[1], Ang124);\n            }\n            break;"
    );

    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrBoboDraw",
        "var ttecelr = global.denksnavelcolor;",
        "var ttecelr = (object_index == obj_remote_wum) ? ((curItemCol > 0 && curItemCol != 16777215) ? curItemCol : 255) : global.denksnavelcolor;"
    );

    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrBoboDraw",
        "draw_sprite_ext(sprHalloweenGhost, ghost_img, drawX, drawY + UD012, tSCEL * dir, tSCEL - UD205, Ang124, col[1], 1);",
        "draw_sprite_ext(sprHalloweenGhost, ghost_img, drawX, drawY + UD012, tSCEL * dir, tSCEL - UD205, Ang124, (variable_global_exists(\"coop_mode\") && global.coop_mode != 0) ? 16777215 : col[1], 1);"
    );

    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrBoboDraw",
        "if (obj_exists(126))",
        "if (object_index == objBobo && obj_exists(126))"
    );

    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBobo_Draw_0",
        "scrBoboDraw();",
        "var _coop_saved_c1 = col[1];\n    if (variable_global_exists(\"coop_mode\") && global.coop_mode != 0 && global.coop_color_idx > 0)\n    {\n        col[1] = merge_colour(col[1], scrCoopGetColorValue(global.coop_color_idx), 0.65);\n    }\n    scrBoboDraw();\n    col[1] = _coop_saved_c1;"
    );

    // Bypass vanilla Definitive Edition Boss-fight inventory time-stop (game_speed=0) & quickslot slow-mo (game_speed=0.1) in co-op
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objINVitems_Step_0",
        "if (global.definitive_edition)\n{\n    if (obj_exists(491))\n    {\n        if (M == 0)\n        {\n            global.game_speed = 0;\n        }\n        else\n        {\n            global.game_speed = 1;\n        }\n    }\n}",
        "if (global.definitive_edition && (!variable_global_exists(\"coop_mode\") || global.coop_mode == 0))\n{\n    if (obj_exists(491))\n    {\n        if (M == 0)\n        {\n            global.game_speed = 0;\n        }\n        else\n        {\n            global.game_speed = 1;\n        }\n    }\n}"
    );

    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objINVitems_Destroy_0",
        "if (global.definitive_edition)\n{\n    global.game_speed = 1;\n}",
        "if (global.definitive_edition && (!variable_global_exists(\"coop_mode\") || global.coop_mode == 0 || global.game_speed <= 0))\n{\n    global.game_speed = 1;\n}"
    );

    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objQuickslotWindow_Step_0",
        "    global.game_speed = 1;\n    animation = -1;\n    exit;\n}\nelse if (instance_number(objBossHP))\n{\n    global.game_speed = 0.1;\n}",
        "    if (!variable_global_exists(\"coop_mode\") || global.coop_mode == 0 || (global.game_speed <= 0.11 && !instance_exists(objDSblafknoftImplode)))\n    {\n        global.game_speed = 1;\n    }\n    animation = -1;\n    exit;\n}\nelse if (instance_number(objBossHP) && (!variable_global_exists(\"coop_mode\") || global.coop_mode == 0))\n{\n    global.game_speed = 0.1;\n}"
    );
}

// ============================================================================
// 4. Area Minimap Teammate Icons Hook
// ============================================================================

void ApplyMinimapHooks(CodeImportGroup group)
{
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrMinimapDrawArea",
        "var al2 = array_length_1d(tarray_draw_pois2);",
        "scrCoopDrawMinimapPeers(drax, dray, width, height, getarea, area_colour, icon_color);\n    var al2 = array_length_1d(tarray_draw_pois2);"
    );
}

// ============================================================================
// 5. Debug Diagnostics & Release Mode Hook (Hotkeys controlled via COOP_DEBUG_HOTKEYS in scrCoopDebug)
// ============================================================================

void ApplyDebugHooks(CodeImportGroup group)
{
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objSYSTEM_Create_0",
        "global.last_loadgame_playtimeS = 0;",
        "global.last_loadgame_playtimeS = 0;\ngml_release_mode(false);\nscrCoopLog(\"[objSYSTEM] Create_0 finished! platform=\" + string(global.GAME_PLATFORM_STATE));"
    );
    group.QueuePrepend(
        "gml_Object_objLightNshader_KeyPress_116",
        "if (scrCoopIsDebugHotkeysAllowed() && variable_global_exists(\"coop_debug_hotkeys\") && global.coop_debug_hotkeys && variable_global_exists(\"coop_mode\") && global.coop_mode != 0 && !scrCoopIsInTitleScreen() && !scrCoopIsGameFrozenByPause()) { exit; }\n"
    );
    group.QueuePrepend(
        "gml_Object_objLightNshader_KeyPress_117",
        "if (scrCoopIsDebugHotkeysAllowed() && variable_global_exists(\"coop_debug_hotkeys\") && global.coop_debug_hotkeys) { exit; }\n"
    );
    group.QueueAppend(
        "gml_Object_objLightNshader_Step_2",
        "\nscrCoopDrawDarknessSupportLights();\n"
    );
}

// ============================================================================
// 6. Combat, Projectiles, Damage Forwarding & Unique Weapon Deduplication Hooks
// ============================================================================

void ApplyCombatAndLootHooks(CodeImportGroup group)
{
    // Remote visual projectiles pop on contact, block dummy/out-of-phase Boss hits, and enforce Boss projectile destruction
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrEnemyGetHit",
        "var isBoboBullet = false;",
        "if (!instance_exists(arg[0]) || (arg[1] != -2 && !instance_exists(arg[1])) || !scrCoopAllowLocalHitOnTarget(arg[0], arg[1]))\n    {\n        exit;\n    }\n    var isBoboBullet = false;"
    );

    // Guard against destroyed target/attacker instances & suppress vanilla modal error#392 dialog
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrEnemyGetHit",
        "else\n    {\n        objIndex = arg[0].object_index;\n    }\n    if (arg[1] == -1)\n    {\n        arg[1] = other.id;\n    }",
        "else\n    {\n        if (arg[0] <= 0 || !instance_exists(arg[0])) { exit; }\n        objIndex = arg[0].object_index;\n    }\n    if (arg[1] == -1)\n    {\n        arg[1] = other.id;\n    }\n    if (arg[1] != -2 && (arg[1] <= 0 || !instance_exists(arg[1])))\n    {\n        exit;\n    }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrEnemyGetHit",
        "show_message(\"error#392: object not destroyed.\");",
        "exit;"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrEnemyGetHit",
        "scrParticle(arg[0].x, arg[1].y, 0, 4);",
        "var _py493 = (arg[1] != -2 && instance_exists(arg[1])) ? arg[1].y : arg[0].y;\n                    scrParticle(arg[0].x, _py493, 0, 4);"
    );

    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrEnemyGetHit",
        "if (destroyOther)",
        "if (gotHit && isBoboBullet && instance_exists(arg[0]) && scrCoopIsBossInstance(arg[0]))\n    {\n        destroyOther = true;\n    }\n    if (destroyOther)"
    );

    // Forward authoritative local damage to all same-room peers over TCP
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrEnemyGotHit",
        "var tcan_die = object_index != objBankkrentDefinitiveController && object_index != objBankkrentDefinitivePhase1Controller;",
        "var tcan_die = object_index != objBankkrentDefinitiveController && object_index != objBankkrentDefinitivePhase1Controller && !(object_index == objBulgaSelfdestruct && scrCoopIsEnemyPuppet());"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrEnemyGotHit",
        "if (do_dmg)\n    {\n        if (arg[0] == id)\n        {\n            Hp[1] -= ZeDamage;\n        }\n        else\n        {\n            arg[0].Hp[1] -= ZeDamage;\n        }\n    }",
        "if (do_dmg)\n    {\n        if (arg[0] == id)\n        {\n            Hp[1] -= ZeDamage;\n        }\n        else\n        {\n            arg[0].Hp[1] -= ZeDamage;\n        }\n        scrCoopOnLocalEnemyDamaged(arg[0], arg[1], ZeDamage, arg[3], arg[4]);\n    }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrEnemyGotHit",
        "default:\n                    if (!angry)",
        "default:\n                    if (!angry && !scrCoopIsSpierBlionePostFightPeace())"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrEnemyDie",
        "instance_destroy();\n        global.totenemiesKilled += 1;",
        "instance_destroy();\n        global.totenemiesKilled += 1;\n        if (object_index == parFnak || object_is_ancestor(object_index, parFnak)) { scrCoopOnParFnakDied(); }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrEnemyDie",
        "INTRO = 2;\n            alarmSet(11, 10);",
        "INTRO = 2;\n            alarmSet(11, 10);\n            scrCoopOnLocalSpierBlioneMercy();"
    );

    // Gumgumgun & Shockgun projectiles (objBoboGumball & child objBoboShockball)
    group.QueuePrepend(
        "gml_Object_objBoboGumball_Alarm_0",
        "if (variable_instance_exists(id, \"coop_is_remote\") && coop_is_remote)\n{\n    if (glow) { scrLightBlast(x, y, 1, image_blend); }\n    if (fire) { scrSoundSpecPitch(223, false, 0.8 + random(0.2), 0.9 + random(0.2)); }\n    exit;\n}\n"
    );
    group.QueueAppend(
        "gml_Object_objBoboGumball_Alarm_0",
        "\nvar _coop_pf = (fire ? 1 : 0) | (glow ? 2 : 0) | (in_water ? 4 : 0);\nvar _coop_pt = (object_index == objBoboShockball) ? 4 : 1;\nscrCoopSendProjectile(_coop_pt, x, y, Xspd, Yspd, cGRAV, image_blend, sprite_index, image_xscale, _coop_pf);\n"
    );

    // Bazooka gumball (objBoboBazGumball) + prevent remote cluster AOE double damage
    group.QueuePrepend(
        "gml_Object_objBoboBazGumball_Alarm_0",
        "if (variable_instance_exists(id, \"coop_is_remote\") && coop_is_remote)\n{\n    if (glow) { scrLightBlast(x, y, 1, image_blend); }\n    if (fire) { scrSoundSpecPitch(223, false, 0.8 + random(0.2), 0.9 + random(0.2)); }\n    exit;\n}\n"
    );
    group.QueueAppend(
        "gml_Object_objBoboBazGumball_Alarm_0",
        "\nvar _coop_bf = (fire ? 1 : 0) | (glow ? 2 : 0) | (in_water ? 4 : 0) | (clamp(round(cluster), 0, 15) << 4);\nscrCoopSendProjectile(2, x, y, Xspd, Yspd, cGRAV, image_blend, sprite_index, image_xscale, _coop_bf);\n"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBoboBazGumball_Destroy_0",
        "var tras = scrCreateBoboAtkAllEnemiesOnce(3 + irandom(3) + round(1.5 * cluster), 15, 3);\n                    tras.image_blend = tcolllrrr;",
        "if (!variable_instance_exists(id, \"coop_is_remote\") || !coop_is_remote)\n                    {\n                        var tras = scrCreateBoboAtkAllEnemiesOnce(3 + irandom(3) + round(1.5 * cluster), 15, 3);\n                        tras.image_blend = tcolllrrr;\n                    }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBoboBazGumball_Destroy_0",
        "t = instance_create(x, y, objBoboGumball);\n                if (instance_exists(t))\n                {",
        "t = instance_create(x, y, objBoboGumball);\n                if (instance_exists(t))\n                {\n                    if (variable_instance_exists(id, \"coop_is_remote\") && coop_is_remote)\n                    {\n                        t.coop_is_remote = true;\n                    }"
    );

    // Muzzle flash (objGumballFire) host binding for remote co-op avatars (obj_remote_wum)
    group.QueueReplace(
        "gml_Object_objGumballFire_Step_0",
        "if (img < 4.4)\n{\n    img += imgspd;\n}\nif (img >= 4.5)\n{\n    instance_destroy();\n}\nvar _gf_host = variable_instance_exists(id, \"coop_owner\") ? coop_owner : BOBO;\nif (_gf_host != noone && instance_exists(_gf_host))\n{\n    switch (_gf_host.object_index)\n    {\n        case objBobo:\n            var heighergun = 4;\n            if (_gf_host.curItem == 42)\n            {\n                heighergun = 10;\n            }\n            x = _gf_host.newBulletX;\n            y = _gf_host.newBulletY;\n            break;\n        case obj_remote_wum:\n            if ((_gf_host.newBulletX != _gf_host.x || _gf_host.newBulletY != _gf_host.y) && point_distance(_gf_host.x, _gf_host.y, _gf_host.newBulletX, _gf_host.newBulletY) < 96)\n            {\n                x = _gf_host.newBulletX;\n                y = _gf_host.newBulletY;\n            }\n            else\n            {\n                x += (_gf_host.x - _gf_host.xprevious);\n                y += (_gf_host.y - _gf_host.yprevious);\n            }\n            break;\n        default:\n            x += (_gf_host.x - _gf_host.xprevious);\n            y += (_gf_host.y - _gf_host.yprevious);\n            break;\n    }\n    if (variable_instance_exists(_gf_host, \"pd\"))\n    {\n        ang = _gf_host.pd;\n    }\n}\n"
    );
    group.QueuePrepend(
        "gml_Object_objGumballFire_Step_2",
        "var _gf2_host = variable_instance_exists(id, \"coop_owner\") ? coop_owner : BOBO;\nif (_gf2_host != noone && instance_exists(_gf2_host) && _gf2_host.object_index == obj_remote_wum)\n{\n    if ((_gf2_host.newBulletX != _gf2_host.x || _gf2_host.newBulletY != _gf2_host.y) && point_distance(_gf2_host.x, _gf2_host.y, _gf2_host.newBulletX, _gf2_host.newBulletY) < 96)\n    {\n        x = _gf2_host.newBulletX + (_gf2_host.x - _gf2_host.xprevious);\n        y = _gf2_host.newBulletY + (_gf2_host.y - _gf2_host.yprevious);\n    }\n    else\n    {\n        x += (_gf2_host.x - _gf2_host.xprevious);\n        y += (_gf2_host.y - _gf2_host.yprevious);\n    }\n    if (variable_instance_exists(_gf2_host, \"pd\"))\n    {\n        ang = _gf2_host.pd;\n    }\n}\n"
    );

    // Bucket / Ultrabucket water shot (objBoboBluswaterShot3)
    group.QueuePrepend(
        "gml_Object_objBoboBluswaterShot3_Alarm_0",
        "if (variable_instance_exists(id, \"coop_is_remote\") && coop_is_remote)\n{\n    visible = true;\n    alarmSet(3, 2 + random(48));\n    exit;\n}\n"
    );
    group.QueueAppend(
        "gml_Object_objBoboBluswaterShot3_Alarm_0",
        "\nscrCoopSendProjectile(3, x, y, Xspd, Yspd, cGRAV, image_blend, sprite_index, image_xscale, 0);\n"
    );

    // Newspaper shot (objBoboKrantShot), Popo melee hat (objBoboPopoATK), Gum trap (objBoboTrap1)
    group.QueueAppend(
        "gml_Object_objBoboKrantShot_Alarm_0",
        "\nif (!variable_instance_exists(id, \"coop_is_remote\") || !coop_is_remote)\n{\n    scrCoopSendProjectile(5, x, y, Tx, Ty, 0.5, image_blend, sprite_index, image_xscale, 0);\n}\n"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBoboKrantShot_Step_0",
        "dmg = 2 + round(2 * image_index) + irandom(2);",
        "dmg = (variable_instance_exists(id, \"coop_is_remote\") && coop_is_remote) ? 0 : (2 + round(2 * image_index) + irandom(2));"
    );
    group.QueueAppend(
        "gml_Object_objBoboPopoATK_Create_0",
        "\nif (!variable_instance_exists(id, \"coop_is_remote\") || !coop_is_remote)\n{\n    scrCoopSendProjectile(6, x, y, image_angle, 0, 0, image_blend, sprite_index, image_xscale, 0);\n}\n"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBobo_Alarm_1",
        "var i = instance_create(x, y, objBoboTrap1);\n                        i.vsp = -3;",
        "var i = instance_create(x, y, objBoboTrap1);\n                        i.vsp = -3;\n                        scrCoopSendProjectile(7, i.x, i.y, 0, -3, 0.5, 16777215, sprBoboTrap1, 1, 0);"
    );

    // Teammate hurt floating damage numbers (scrBoboHurt, scrBoboHurtSmall, objBobo_Alarm_0 heat/poison)
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrBoboHurt",
        "Hp[1] -= damage;\n        scrDmg(damage, 1);",
        "Hp[1] -= damage;\n        scrDmg(damage, 1);\n        scrCoopSendPlayerHurt(damage, 1);"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrBoboHurtSmall",
        "var damage = arg0;\n            Hp[1] -= damage;",
        "var damage = arg0;\n            Hp[1] -= damage;\n            if (damage > 0) { scrCoopSendPlayerHurt(damage, 0); }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBobo_Alarm_0",
        "if (braad_sound_snd != -1)\n    {\n        scrSoundStop(braad_sound_snd);\n        braad_sound_snd = -1;\n    }",
        "if (braad_sound_snd != -1)\n    {\n        audio_stop_sound(braad_sound_snd);\n        audio_stop_sound(270);\n        scrSoundStop(braad_sound_snd);\n        braad_sound_snd = -1;\n    }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBobo_Step_0",
        "if (braad_sound_snd != -1)\n    {\n        scrSoundStop(braad_sound_snd);\n        braad_sound_snd = -1;\n    }",
        "if (braad_sound_snd != -1)\n    {\n        audio_stop_sound(braad_sound_snd);\n        audio_stop_sound(270);\n        scrSoundStop(braad_sound_snd);\n        braad_sound_snd = -1;\n    }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBobo_Step_2",
        "    if (wspeed == 0)\n    {\n        if (audio_is_playing(swim_sound1_id))\n        {\n            swimsnd_play_float = false;\n        }\n        if (audio_is_playing(swim_sound2_id))\n        {\n            if ((global.holdL + global.holdR + global.holdU + global.holdD) == 0)\n            {\n                swimsnd_play_under = false;\n            }\n        }\n    }",
        "    if (wspeed == 0)\n    {\n        swimsnd_play_float = false;\n        if ((global.holdL + global.holdR + global.holdU + global.holdD) == 0 && abs(vsp) < 0.25)\n        {\n            swimsnd_play_under = false;\n        }\n    }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objDmg_Step_0",
        "var mult = 1 - (global.DELTA * 0.5);\nvar scalemult = 0.5;\nif (image_single == 1 || image_single == 10 || damage >= 10)\n{\n    mult = 0.66;\n}\nswitch (AnimationStyle)\n{\n    case 0:\n        mult = 1 - (global.DELTA * 0.5);\n        scalemult = 0.15;\n        break;\n    default:\n        scalemult = mult * 0.5;\n        break;\n}\nswitch (m)\n{\n    case 1:\n        grav *= (global.DELTA * mult);\n        if (scale < (scalemult * 1))\n        {\n            scale *= (1 + (0.1 * global.DELTA));\n            scale += (global.DELTA * scalemult * (global.DELTA * grav));\n        }\n        if (grav <= (global.DELTA * 0.01))\n        {\n            m = 2;\n            grav = 0;\n        }\n        image_angle += (global.DELTA * B);\n        break;\n    case 2:\n        scale -= (global.DELTA * (0.02 * grav));\n        hsp *= (1 - (0.1 * global.DELTA));\n        grav += (global.DELTA * (1.5 * scalemult * 0.08));\n        vsp += (global.DELTA * grav);\n        if (scale < (global.DELTA * 0.04))\n        {\n            instance_destroy();\n        }\n        break;\n}\nvsp *= (1 - (0.1 * global.DELTA));\ny += (global.DELTA * vsp);\nx += (global.DELTA * hsp);",
        "var _dmg_dt = clamp(global.DELTA, 0.05, 1.2);\nvar mult = 1 - (_dmg_dt * 0.5);\nvar scalemult = 0.5;\nif (image_single == 1 || image_single == 10 || damage >= 10)\n{\n    mult = 0.66;\n}\nswitch (AnimationStyle)\n{\n    case 0:\n        mult = 1 - (_dmg_dt * 0.5);\n        scalemult = 0.15;\n        break;\n    default:\n        scalemult = mult * 0.5;\n        break;\n}\nswitch (m)\n{\n    case 1:\n        grav *= (_dmg_dt * mult);\n        if (scale < (scalemult * 1))\n        {\n            scale *= (1 + (0.1 * _dmg_dt));\n            scale += (_dmg_dt * scalemult * (_dmg_dt * grav));\n        }\n        scale = min(scale, scalemult * 1.25);\n        if (grav <= (_dmg_dt * 0.01))\n        {\n            m = 2;\n            grav = 0;\n        }\n        image_angle += (_dmg_dt * B);\n        break;\n    case 2:\n        scale -= (_dmg_dt * (0.02 * grav));\n        hsp *= (1 - (0.1 * _dmg_dt));\n        grav += (_dmg_dt * (1.5 * scalemult * 0.08));\n        vsp += (_dmg_dt * grav);\n        if (scale < (_dmg_dt * 0.04))\n        {\n            instance_destroy();\n        }\n        break;\n}\nvsp *= (1 - (0.1 * _dmg_dt));\ny += (_dmg_dt * vsp);\nx += (_dmg_dt * hsp);"
    );

    // Unique single-weapon pickup & save load deduplication
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objWehaPickup_Collision_parPlayer",
        "if (WEAPON != 500)",
        "if (variable_instance_exists(id, \"coop_picked_once\") && coop_picked_once)\n        {\n            instance_destroy();\n            exit;\n        }\n        if (WEAPON != 500)"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objWehaPickup_Collision_parPlayer",
        "scrAddItemToInventory(WEAPON, col2, quantity);",
        "coop_picked_once = true;\n            scrAddItemToInventory(WEAPON, col2, quantity);"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrAddItemToInventory",
        "var maxQ = 99;",
        "var maxQ = scrCoopIsUniqueSingleWeapon(arg[0]) ? 1 : 99;"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrAddItemToInventory",
        "if (!success)",
        "if (!success && maxQ == 1)\n    {\n        for (var _uqi = 0; _uqi <= global.totalweha; _uqi += 1)\n        {\n            if (objBobo.wep[_uqi] == arg[0] && objBobo.wepCol[_uqi] == arg[1])\n            {\n                objBobo.wepQ[_uqi] = 1;\n                if (objBobo.curItem == arg[0] && objBobo.curItemQ > 1) { objBobo.curItemQ = 1; }\n                scrBoboCheckGotItemVariables();\n                return _uqi;\n            }\n        }\n    }\n    if (!success)"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrLoadGame2",
        "BOBO.wepQ[i] = scrLoadVariableEncrypted(encrypt, 0, \"globalvars\", \"wehaQ\" + string(i), 1);",
        "BOBO.wepQ[i] = scrLoadVariableEncrypted(encrypt, 0, \"globalvars\", \"wehaQ\" + string(i), 1);\n        if (BOBO.wep[i] >= 0 && scrCoopIsUniqueSingleWeapon(BOBO.wep[i]) && BOBO.wepQ[i] > 1)\n        {\n            BOBO.wepQ[i] = 1;\n        }"
    );

    // Host difficulty sync & Client local save difficulty protection
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrLoadGame2",
        "objBobo.PARALYZED = 0;",
        "objBobo.PARALYZED = 0;\n    objBobo.hitable = 1;\n    objBobo.image_alpha = 1;\n    objBobo.alarm[5] = -1;"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrLoadGame2",
        "global.difficulty = scrLoadVariableEncrypted(encrypt, 0, \"globalvars\", \"difficulty\", 1);",
        "global.difficulty = scrLoadVariableEncrypted(encrypt, 0, \"globalvars\", \"difficulty\", 1);\n    scrCoopOnLocalDifficultyLoaded();"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objDifficultyWindow_Step_0",
        "scrDifficultyChanges();",
        "scrDifficultyChanges();\n    scrCoopOnLocalDifficultyLoaded();"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrSaveGame",
        "scrSaveVariableEncrypted(encrypt, 0, \"globalvars\", \"pleak\", global.difficulty);\n    scrSaveVariableEncrypted(encrypt, 0, \"globalvars\", \"pleec\", global.difficulty_style);",
        "scrSaveVariableEncrypted(encrypt, 0, \"globalvars\", \"pleak\", scrCoopGetSaveDifficulty());\n    scrSaveVariableEncrypted(encrypt, 0, \"globalvars\", \"pleec\", scrCoopGetSaveDifficultyStyle());"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrSaveGame",
        "scrSaveVariableEncrypted(encrypt, 0, \"globalvars\", \"difficulty\", global.difficulty);",
        "scrSaveVariableEncrypted(encrypt, 0, \"globalvars\", \"difficulty\", scrCoopGetSaveDifficulty());"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrSaveGameProgress",
        "scrSaveVariableEncrypted(encrypt, 0, \"ProgressSave\" + string(index), \"pleec\", global.difficulty_style);",
        "scrSaveVariableEncrypted(encrypt, 0, \"ProgressSave\" + string(index), \"pleec\", scrCoopGetSaveDifficultyStyle());"
    );
}

// ============================================================================
// 7. Room Authority & Regular Enemy Puppet Hooks
// ============================================================================

void ApplyRegularEnemyHooks(CodeImportGroup group)
{
    // Combat Fnakkers (objFnakker1, objFnakFrank1, objFnakiant1 via inheritance, objFnakled1, objFnakSlab1, objFnakSlab2)
    group.QueueAppend(
        "gml_Object_objFnakker1_Create_0",
        "\nA = 0;\nspecial_ani_prog = 0;\nholdup = 0;\n"
    );
    foreach (string fnakStep in new[] {
        "gml_Object_objFnakker1_Step_0",
        "gml_Object_objFnakFrank1_Step_0",
        "gml_Object_objFnakled1_Step_0",
        "gml_Object_objFnakSlab1_Step_0",
        "gml_Object_objFnakSlab2_Step_0"
    })
    {
        group.QueuePrepend(fnakStep, "if (scrCoopIsEnemyPuppet()) { scrCoopPuppetStepEnemy(); exit; }\n");
    }
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrFnakkerAI",
        "    if (!instance_exists(TARGET))\n    {\n        TARGET = -1;\n        violent = false;\n        RandomMovement = true;\n    }\n    if ((violent == true || move == 7) && objBobo.visible)",
        "    if (variable_global_exists(\"coop_mode\") && global.coop_mode != 0 && (violent || move == 7 || instance_exists(objSlabFnakkerBoss) || instance_exists(objAllFnakkersAreAMiniBossController)))\n    {\n        var _coop_ft = scrCoopPickFnakkerTarget();\n        if (_coop_ft != noone && instance_exists(_coop_ft))\n        {\n            TARGET = _coop_ft;\n        }\n    }\n    if (!instance_exists(TARGET))\n    {\n        TARGET = -1;\n        violent = false;\n        RandomMovement = true;\n    }\n    var _fnak_has_vis_tgt = (variable_global_exists(\"coop_mode\") && global.coop_mode != 0) ? (instance_exists(TARGET) && ((TARGET.object_index == objBobo) ? (TARGET.visible && TARGET.DEAD == 0 && (!variable_global_exists(\"coop_downed\") || !global.coop_downed)) : (!TARGET.DEAD))) : (instance_exists(objBobo) && objBobo.visible);\n    if ((violent == true || move == 7) && _fnak_has_vis_tgt)"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objFnakker1_Alarm_0",
        "    if (objBobo.DEAD == true || bobsafitem)\n    {\n        violent = false;\n    }\n    else if (!collision_line(x, y, objBobo.x, objBobo.y, parSolid, false, true) && !collision_line(x, y, objBobo.x, objBobo.y, objFnakkerSafe, false, true) && sign(objBobo.x - x) == dir && violent == false)\n    {\n        violent = true;\n    }\n    else if (collision_point(objBobo.x, objBobo.y, objFnakkerSafe, false, true) && !instance_number(objDSfnakkersStayViolent))\n    {\n        violent = false;\n    }",
        "    var _fnak_atgt = (variable_global_exists(\"coop_mode\") && global.coop_mode != 0) ? scrCoopPickFnakkerTarget() : (instance_exists(objBobo) ? objBobo.id : noone);\n    if (_fnak_atgt != noone && instance_exists(_fnak_atgt) && variable_global_exists(\"coop_mode\") && global.coop_mode != 0 && (violent || instance_exists(objSlabFnakkerBoss) || instance_exists(objAllFnakkersAreAMiniBossController)))\n    {\n        TARGET = _fnak_atgt;\n    }\n    var _fnak_no_alive = (variable_global_exists(\"coop_mode\") && global.coop_mode != 0) ? (_fnak_atgt == noone || !instance_exists(_fnak_atgt)) : (!instance_exists(objBobo) || objBobo.DEAD == true);\n    var _fnak_ax = (_fnak_atgt != noone && instance_exists(_fnak_atgt)) ? _fnak_atgt.x : (instance_exists(objBobo) ? objBobo.x : x);\n    var _fnak_ay = (_fnak_atgt != noone && instance_exists(_fnak_atgt)) ? _fnak_atgt.y : (instance_exists(objBobo) ? objBobo.y : y);\n    if (!instance_exists(objSlabFnakkerBoss) && !instance_exists(objAllFnakkersAreAMiniBossController) && (_fnak_no_alive || (instance_exists(objBobo) && _fnak_atgt == objBobo.id && bobsafitem)))\n    {\n        violent = false;\n    }\n    else if (!_fnak_no_alive && !collision_line(x, y, _fnak_ax, _fnak_ay, parSolid, false, true) && !collision_line(x, y, _fnak_ax, _fnak_ay, objFnakkerSafe, false, true) && sign(_fnak_ax - x) == dir && violent == false)\n    {\n        violent = true;\n        if (_fnak_atgt != noone && instance_exists(_fnak_atgt))\n        {\n            TARGET = _fnak_atgt;\n        }\n    }\n    else if (!_fnak_no_alive && collision_point(_fnak_ax, _fnak_ay, objFnakkerSafe, false, true) && !instance_number(objDSfnakkersStayViolent) && !instance_exists(objSlabFnakkerBoss) && !instance_exists(objAllFnakkersAreAMiniBossController))\n    {\n        violent = false;\n    }"
    );
    group.QueuePrepend(
        "gml_Object_objFnakker1_Alarm_0",
        "if (scrCoopIsEnemyPuppet()) { alarmSet(0, 10); if (img[1] < 3) { img[1] += 1; } else { img[1] = 0; } depth = 1 - (0.00001 * y); exit; }\n"
    );
    group.QueuePrepend("gml_Object_objFnakker1_Alarm_3", "if (scrCoopIsEnemyPuppet()) { alarmSet(3, 60); exit; }\n");
    foreach (string fnakAiAlarm in new[] {
        "gml_Object_objFnakker1_Alarm_1",
        "gml_Object_objFnakker1_Alarm_2",
        "gml_Object_objFnakker1_Alarm_5",
        "gml_Object_objFnakker1_Alarm_6"
    })
    {
        group.QueuePrepend(fnakAiAlarm, "if (scrCoopIsEnemyPuppet()) { exit; }\n");
    }

    // Combat/Wandering Bliones (objBlione1 when CONVERSATION == "") + leafcol[0..9] OOB clamp across all Blione variants
    group.QueuePrepend("gml_Object_objBlione1_Step_0", "if (variable_global_exists(\"coop_mode\") && global.coop_mode != 0 && room == rm_18_9 && !instance_exists(objBossHP) && scrCoopIsLocalInDialogueOrCutscene()) { angry = false; MOVE = 0; }\nif (scrCoopIsEnemyPuppet()) { scrCoopPuppetStepEnemy(); exit; }\n");
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBlione1_Step_0",
        "TARGET = instance_nearest(x, y, parPlayer);\n        if ((TARGET.y < (y - 100) || (TARGET.y > (y + 64) && !place_meeting(x, y + 1, objLeafplatform))) && (TARGET.x > (x - 32) && TARGET.x < (x + 32) && MOVE == 0) && TARGET.free == 0)",
        "TARGET = scrCoopPickBlioneTarget();\n        if (!instance_exists(TARGET)) { MOVE = 0; exit; }\n        var _bl_tfree = variable_instance_exists(TARGET, \"free\") ? TARGET.free : 0;\n        if (!(room == rm_18_9 && scrCoopIsRm18_9CombatActive()) && (TARGET.y < (y - 100) || (TARGET.y > (y + 64) && !place_meeting(x, y + 1, objLeafplatform))) && (TARGET.x > (x - 32) && TARGET.x < (x + 32) && MOVE == 0) && _bl_tfree == 0)"
    );
    group.QueuePrepend(
        "gml_Object_objBlione1_Alarm_0",
        "if (scrCoopIsEnemyPuppet()) { alarmSet(0, 10); if (img < 3) { img += 1; } else { img = 0; } HPdisp2 = HPdisp; HPdisp = clamp(10 - round(10 * (Hp[1] / max(1, Hp[2]))), 0, 10); exit; }\n"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrBlioneHurt",
        "HPdisp = 10 - round(10 * (Hp[1] / Hp[2]));",
        "HPdisp = clamp(10 - round(10 * (Hp[1] / max(1, Hp[2]))), 0, 10);"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBlioneHp1_Step_0",
        "target.leafcol[10 - target.HPdisp] = 255;",
        "target.leafcol[clamp(10 - target.HPdisp, 0, 9)] = 255;"
    );
    foreach (string blioneDraw in new[] {
        "gml_Object_objBlione1_Draw_0",
        "gml_Object_objSpierBlione_Draw_0",
        "gml_Object_objBlione2_blafknoft_Draw_0",
        "gml_Object_objSpierBlione2_blafknoft_Draw_0"
    })
    {
        group.QueueTrimmedLinesFindReplace(
            blioneDraw,
            "for (var i = 0; i < (10 - HPdisp); i += 1)",
            "for (var i = 0; i < min(10, 10 - HPdisp); i += 1)"
        );
    }
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBlione1_Alarm_2",
        "i.image_xscale = dir;\n    i.image_angle = 30 * dir;",
        "i.image_xscale = dir;\n    i.image_angle = 30 * dir;\n    if (scrCoopEnemyGetSyncKind(id) > 0) { scrCoopSendEnemyProj(objBlioneSlash, x, y, dir, 30 * dir, 0, i.sprite_index, 0); }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBlione1_Alarm_5",
        "if ((angry == true && (TARGET.y < y || TARGET == -1)) || place_meeting(x + wspeed + (dir * 52), y + 42, parAnyBlock) || place_meeting(x + wspeed + (dir * 5), y, parAnyBlock) || place_meeting(x, y, objNPCdj))",
        "if ((angry == true && (TARGET == -1 || (instance_exists(TARGET) && TARGET.y < y))) || place_meeting(x + wspeed + (dir * 52), y + 42, parAnyBlock) || place_meeting(x + wspeed + (dir * 5), y, parAnyBlock) || place_meeting(x, y, objNPCdj))"
    );
    group.QueuePrepend("gml_Object_objBlione1_Alarm_9", "if (scrCoopIsEnemyPuppet()) { alarmSet(9, 60); exit; }\n");
    group.QueuePrepend("gml_Object_objBlione1_Alarm_2", "if (scrCoopIsEnemyPuppet()) { exit; }\n");
    group.QueuePrepend("gml_Object_objBlione1_Alarm_3", "if (scrCoopIsEnemyPuppet()) { exit; }\n");
    group.QueuePrepend("gml_Object_objBlione1_Alarm_5", "if (scrCoopIsEnemyPuppet()) { exit; }\n");
    group.QueuePrepend("gml_Object_objBlione1_Alarm_6", "if (scrCoopIsEnemyPuppet()) { exit; }\n");
    group.QueuePrepend("gml_Object_objBlione1_Collision_objJumpBR2", "if (scrCoopIsEnemyPuppet()) { exit; }\n");
    group.QueuePrepend("gml_Object_objBlione1_Collision_objJumpBL2", "if (scrCoopIsEnemyPuppet()) { exit; }\n");
    group.QueuePrepend("gml_Object_objBlione1_Alarm_10", "if (scrCoopIsEnemyPuppet()) { alarmSet(10, 120); exit; }\n");

    // Sewer Vermin & Overworld Mobs
    foreach (string mobStep in new[] {
        "gml_Object_objKnijp_Step_0",
        "gml_Object_objWaterKnijp_Step_0",
        "gml_Object_objKnef_Step_0",
        "gml_Object_objKnefWater_Step_0",
        "gml_Object_objKnelf_Step_0",
        "gml_Object_objKregp_Step_0",
        "gml_Object_objBulga_Step_0",
        "gml_Object_objBulgaSelfdestruct_Step_0",
        "gml_Object_objMuilkruip_Step_0",
        "gml_Object_objOldTwnKneft1_Step_0",
        "gml_Object_objWaterKneft_Step_0",
        "gml_Object_objWorm1_Step_0"
    })
    {
        group.QueuePrepend(mobStep, "if (scrCoopIsEnemyPuppet()) { scrCoopPuppetStepEnemy(); exit; }\n");
    }

    foreach (string spitAlarm2 in new[] {
        "gml_Object_objKnef_Alarm_2",
        "gml_Object_objKnefWater_Alarm_2",
        "gml_Object_objKnelf_Alarm_2",
        "gml_Object_objBulga_Alarm_2",
        "gml_Object_objMuilkruip_Alarm_2"
    })
    {
        group.QueuePrepend(spitAlarm2, "if (scrCoopIsEnemyPuppet()) { alarmSet(2, 120); move = 0; exit; }\n");
    }

    group.QueuePrepend("gml_Object_objBulga_Alarm_4", "if (scrCoopIsEnemyPuppet()) { exit; }\n");
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBulga_Alarm_4",
        "t.hspeed = dir * 22;",
        "t.hspeed = dir * 22;\n    scrCoopSendEnemyProj(objBulgaWave, t.x, t.y, t.hspeed, 0, 0, t.sprite_index, 0);"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBulga_Create_0",
        "selfDestructProg = 0;",
        "selfDestructProg = 0;\nangle2 = 0;"
    );
    group.QueuePrepend(
        "gml_Object_objOldTwnKneft1_Alarm_0",
        "if (scrCoopIsEnemyPuppet()) { img += 1; if (img >= 4) { img = 0; } alarmSet(0, 10); exit; }\n"
    );
    group.QueuePrepend("gml_Object_objOldTwnKneft1_Alarm_5", "if (scrCoopIsEnemyPuppet()) { alarmSet(5, 120); exit; }\n");
    group.QueuePrepend("gml_Object_objOldTwnKneft1_Alarm_6", "if (scrCoopIsEnemyPuppet()) { exit; }\n");
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objOldTwnKneft1_Alarm_6",
        "sp.hsp = dir * (3 + random(1));",
        "sp.hsp = dir * (3 + random(1));\n    scrCoopSendEnemyProj(objVerminBlopBounce, sp.x, sp.y, sp.hsp, sp.vsp, sp.grav, clamp(round(sp.SCALE * 1000), 100, 3000), 0);"
    );
    group.QueuePrepend("gml_Object_objWaterKneft_Alarm_1", "if (scrCoopIsEnemyPuppet()) { alarmSet(1, 30); exit; }\n");
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objWaterKneft_Alarm_1",
        "side = sign(x - objBobo.x);",
        "side = sign(x - scrCoopAnyLivingTargetX(x));"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objKnef_Alarm_1",
        "if (dir == sign(objBobo.x - x))",
        "if (!scrCoopIsEnemyPuppet() && dir == sign(scrCoopAnyLivingTargetX(x) - x))"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objKnefWater_Step_0",
        "var bobdist = point_distance(x, y, objBobo.x, objBobo.y);",
        "var bobdist = point_distance(x, y, scrCoopAnyLivingTargetX(x), scrCoopAnyLivingTargetY(y));"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objKnefWater_Step_0",
        "if (point_distance(x, y, objBobo.x, objBobo.y) < 150)",
        "if (point_distance(x, y, scrCoopAnyLivingTargetX(x), scrCoopAnyLivingTargetY(y)) < 150)"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objKnefWater_Alarm_1",
        "if (ATTACKING)",
        "if (ATTACKING && !scrCoopIsEnemyPuppet())"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objMuilkruip_Alarm_1",
        "if (ATTACKING)",
        "if (ATTACKING && !scrCoopIsEnemyPuppet())"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objEnemyProjectileMain_Create_0",
        "Tx = objBobo.x;\nTy = objBobo.y;",
        "Tx = scrCoopAnyLivingTargetX(x);\nTy = scrCoopAnyLivingTargetY(y);"
    );
    group.QueuePrepend(
        "gml_Object_objEnemyProjectileMain_Alarm_0",
        "if (variable_instance_exists(id, \"coop_is_remote\") && coop_is_remote) { visible = true; exit; }\n"
    );
    group.QueueAppend(
        "gml_Object_objEnemyProjectileMain_Alarm_0",
        "\nscrCoopSendEnemyProj(objEnemyProjectileMain, x, y, d_hspeed, d_vspeed, d_gravity, clamp(round(image_xscale * 1000), 1, 9999) + (clamp(round(TYPE), 0, 5) * 10000), image_blend);\n"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objWaterKneft_Create_0",
        "rapidfire = 0;",
        "rapidfire = 0;\nUD = 0;"
    );
    group.QueuePrepend("gml_Object_objWorm1_Alarm_2", "if (scrCoopIsEnemyPuppet()) { alarmSet(2, 90); exit; }\n");
    group.QueuePrepend("gml_Object_objWorm1_Alarm_3", "if (scrCoopIsEnemyPuppet()) { alarmSet(3, 90); exit; }\n");

    // Krenktorium floating ghost (objSpom)
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objSpom_Step_0",
        "scrCollisionBoboLightKrenktoriumGetHit(0, 1);",
        "scrCollisionBoboLightKrenktoriumGetHit(0, 1);\nif (scrCoopIsEnemyPuppet()) { scrCoopPuppetStepEnemy(); exit; }"
    );

    // Sewer Vermin Arena wave spawner (objVerminCreator) — Authority spawns waves & drives unified pkt=22 HP bar; small vermin scale with Boss HP pool
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrEnemyHP",
        "Hp[2] = Hp2;\n    Hp[1] = Hp2;\n    return Hp2;",
        "Hp2 = scrCoopScaleVerminWaveMobHp(Hp2);\n    Hp[2] = Hp2;\n    Hp[1] = Hp2;\n    return Hp2;"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objVerminCreator_Create_0",
        "if (instance_number(objTubias) || global.bossmode_active)\n{\n    cango = true;\n    var boss9 = global.boss[9];\n    if (boss9)\n    {\n        if (global.RVAR[114] >= 1)\n        {\n            boss9 = !global.RVAR[105];\n        }\n    }\n    var storystage = scrPopostadStoryStage();\n    if (storystage >= 1 && storystage <= 3 && !instance_number(objTubias))\n    {\n        boss9 = 1;\n    }\n    if (boss9 == 1)\n    {\n        instance_destroy();\n        exit;\n    }",
        "var _coop_force_vc = (variable_global_exists(\"coop_force_spawning_boss\") && global.coop_force_spawning_boss);\nif (instance_number(objTubias) || global.bossmode_active || _coop_force_vc)\n{\n    cango = true;\n    var boss9 = _coop_force_vc ? 0 : global.boss[9];\n    if (!_coop_force_vc && boss9)\n    {\n        if (global.RVAR[114] >= 1)\n        {\n            boss9 = !global.RVAR[105];\n        }\n    }\n    var storystage = scrPopostadStoryStage();\n    if (!_coop_force_vc && storystage >= 1 && storystage <= 3 && !instance_number(objTubias))\n    {\n        boss9 = 1;\n    }\n    if (!_coop_force_vc && boss9 == 1)\n    {\n        instance_destroy();\n        exit;\n    }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objVerminCreator_Alarm_0",
        "if (Hp[1] <= 0 && instance_number(parEnemy) == 0)\n{\n    scrBosskill();\n    instance_destroy();\n}\nalarmSet(0, 1);",
        "if (variable_global_exists(\"coop_mode\") && global.coop_mode != 0)\n{\n    if (!scrCoopAmIBossAuthority(scrCoopGetActualRoom())) { alarmSet(0, 1); exit; }\n    if (!variable_instance_exists(id, \"coop_last_sent_hp1\") || abs(Hp[1] - coop_last_sent_hp1) >= 1 || (Hp[1] <= 0 && coop_last_sent_hp1 > 0))\n    {\n        coop_last_sent_hp1 = Hp[1];\n        if (instance_exists(objBossHP)) { scrBossHPupdate(); }\n        scrCoopSendBossHpSyncNow(id);\n    }\n}\nif (Hp[1] <= 0 && instance_number(parEnemy) == 0)\n{\n    scrBosskill();\n    instance_destroy();\n}\nalarmSet(0, 1);"
    );
    foreach (string verminHitCode in new[] {
        "gml_Object_parSewerVermin_Collision_parBoboAtk",
        "gml_Object_parSewerVermin_Collision_objDSboboAtkAllEnemiesOnce",
        "gml_Object_parSewerVermin_Collision_objBreftBlob",
        "gml_Object_parSewerVermin_Destroy_0"
    })
    {
        group.QueueTrimmedLinesFindReplace(
            verminHitCode,
            "if (instance_number(objVerminCreator))",
            "if (instance_number(objVerminCreator) && (!variable_global_exists(\"coop_mode\") || global.coop_mode == 0 || scrCoopAmIBossAuthority(scrCoopGetActualRoom())))"
        );
    }
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_parSewerVermin_Collision_parBoboAtk",
        "if (object_index == objBulga)\n    {\n        Hp[1] = objVerminCreator.Hp[1];\n    }",
        "if (object_index == objBulga || object_index == objBulgaSelfdestruct)\n    {\n        Hp[1] = objVerminCreator.Hp[1];\n        if (Hp[1] <= 0 && instance_exists(id)) { scrEnemyDie(); }\n    }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_parSewerVermin_Destroy_0",
        "if (scrInsideView())",
        "if (scrInsideView() || (instance_number(objVerminCreator) > 0 && variable_global_exists(\"coop_mode\") && global.coop_mode != 0))"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_parSewerVermin_Destroy_0",
        "        with (objVerminCreator)\n        {\n            scrBossHPupdate();\n        }",
        "        with (objVerminCreator)\n        {\n            scrBossHPupdate();\n            scrCoopSendBossHpSyncNow(id);\n        }"
    );
    group.QueuePrepend(
        "gml_Object_objBulga_Destroy_0",
        "if ((variable_global_exists(\"coop_silent_boss_cleanup\") && global.coop_silent_boss_cleanup) || (variable_global_exists(\"coop_handling_remote_bosskill\") && global.coop_handling_remote_bosskill) || x < -5000 || (variable_global_exists(\"coop_mode\") && global.coop_mode != 0 && !scrCoopAmIBossAuthority(scrCoopGetActualRoom()) && instance_exists(objBulgaSelfdestruct))) { exit; }\n"
    );
    group.QueuePrepend(
        "gml_Object_objBulgaSelfdestruct_Destroy_0",
        "if (variable_global_exists(\"coop_silent_boss_cleanup\") && global.coop_silent_boss_cleanup) { exit; }\n"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBulgaSelfdestruct_Destroy_0",
        "if (instance_number(objVerminCreator))",
        "if (instance_number(objVerminCreator) && (!variable_global_exists(\"coop_mode\") || global.coop_mode == 0 || (variable_global_exists(\"coop_handling_remote_bosskill\") && global.coop_handling_remote_bosskill) || scrCoopAmIBossAuthority(scrCoopGetActualRoom())))"
    );
    group.QueueAppend(
        "gml_Object_objVerminCreator_Destroy_0",
        "\nif (instance_exists(objTubias)) { with (objTubias) { boss9 = 1; } }\nif (instance_exists(objVerminDoor)) { with (objVerminDoor) { M = -1; } }\n"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objTubias_Alarm_5",
        "if (point_distance(x, y, objBobo.x, objBobo.y) < 250)",
        "if (point_distance(x, y, objBobo.x, objBobo.y) < ((variable_global_exists(\"coop_mode\") && global.coop_mode != 0) ? 720 : 250))"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objTubias_Alarm_5",
        "if (objBobo.PARALYZED)",
        "if (instance_exists(objBobo) && objBobo.PARALYZED)"
    );

    // Sync Fnakker thrown rocks (objFnakRock & child objFnakiantRock / objChefnaquerRock / objFnakSlabRock) from Room Authority
    group.QueuePrepend(
        "gml_Object_objFnakRock_Alarm_0",
        "if (variable_instance_exists(id, \"coop_is_remote\") && coop_is_remote) { exit; }\n"
    );
    group.QueueAppend(
        "gml_Object_objFnakRock_Alarm_0",
        "\nif (!FRIENDLY && object_index != objChefnaquerRock) { scrCoopSendEnemyProj(object_index, x, y, hspeed, vspeed, gravity, sprite_index, AngPlus); }\n"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objChefnaquerRock_Alarm_0",
        "if (instance_number(objBobo))\n{\n    hsp = abs(hsp) + random(2);\n    if (objBobo.x < x)\n    {\n        hsp *= -1;\n    }\n    if (objBobo.y < 272)\n    {\n        y -= 16;\n    }\n}",
        "if (instance_number(objBobo) || instance_exists(objChefnaquer))\n{\n    var _chr_tx = instance_exists(objBobo) ? objBobo.x : x;\n    var _chr_ty = instance_exists(objBobo) ? objBobo.y : y;\n    if (instance_exists(objChefnaquer))\n    {\n        with (objChefnaquer)\n        {\n            _chr_tx = scrCoopBossTgtX();\n            _chr_ty = scrCoopBossTgtY();\n        }\n    }\n    hsp = abs(hsp) + random(2);\n    if (_chr_tx < x)\n    {\n        hsp *= -1;\n    }\n    if (_chr_ty < 272)\n    {\n        y -= 16;\n    }\n}"
    );
    group.QueuePrepend(
        "gml_Object_objChefnaquerRock_Alarm_0",
        "if (variable_instance_exists(id, \"coop_is_remote\") && coop_is_remote) { exit; }\n"
    );
    group.QueueAppend(
        "gml_Object_objChefnaquerRock_Alarm_0",
        "\nif (!FRIENDLY) { scrCoopSendEnemyProj(objChefnaquerRock, x, y, hsp, vsp, grav, sprite_index, 0); }\n"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objChefnaquerRock_Step_0",
        "if (objBobo.y > 288)",
        "if ((variable_global_exists(\"coop_mode\") && global.coop_mode != 0) ? (!scrCoopHasChefUpperPlatformPlayer(0)) : (instance_exists(objBobo) && objBobo.y > 288))"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objChefnaquerRock_Step_0",
        "if (objBobo.y < 288 || y >= 368)",
        "if (((variable_global_exists(\"coop_mode\") && global.coop_mode != 0) ? scrCoopHasChefUpperPlatformPlayer(0) : (instance_exists(objBobo) && objBobo.y < 288)) || y >= 368)"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrFnakkerAnimations",
        "var ss = scrSoundSpecDist(51, random_range(0.7, 1));\n                    scrSoundPitch(ss, random_range(0.5, 0.9));",
        "if (!variable_instance_exists(id, \"coop_fnak_step_ms\") || current_time >= coop_fnak_step_ms)\n                    {\n                        coop_fnak_step_ms = current_time + 220;\n                        var ss = scrSoundSpecDist(51, random_range(0.7, 1));\n                        scrSoundPitch(ss, random_range(0.5, 0.9));\n                    }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrFnakkerAnimations",
        "case objFnakSlab1:\n                                        var i = instance_create(x + (10 * dir), y - 15, objFnakSlabRock);",
        "case objFnakSlab1:\n                                        var i = instance_create(x + (10 * dir), y - 15, objFnakSlabRock);\n                                        scrCoopSendEnemyProj(objFnakSlabRock, i.x, i.y, i.d_hspeed, -6, 0.125, i.sprite_index, 0);"
    );
    group.QueuePrepend(
        "gml_Object_objFnakSlabRock_Alarm_0",
        "if (variable_instance_exists(id, \"coop_is_remote\") && coop_is_remote) { cluster = false; }\n"
    );
}

// ============================================================================
// 8. Boss Common Lifecycle, HP Scaling, Arena Lock & Death-to-Spectate Hooks
// ============================================================================

void ApplyBossCommonAndReviveHooks(CodeImportGroup group)
{
    // Boss HP Bar & Dynamic Co-op HP Scaling
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrBossHPupdate",
        "if (object_index == objMiniBlendbjick && HPdisplay == -1)",
        "if (!variable_instance_exists(id, \"HPdisplay\"))\n    {\n        HPdisplay = -1;\n    }\n    if ((HPdisplay == -1 || !instance_exists(HPdisplay)) && object_index != objMiniBlendbjick && instance_exists(objBossHP))\n    {\n        HPdisplay = instance_find(objBossHP, 0);\n    }\n    if (HPdisplay != -1 && instance_exists(HPdisplay) && variable_instance_exists(id, \"Hp\") && Hp[2] > 0)\n    {\n        HPdisplay.HpMax = Hp[2];\n        if (object_index == objBankkrentDefinitiveController && variable_instance_exists(id, \"LightHP_max\") && LightHP_max > 0)\n        {\n            HPdisplay.HpMax2 = LightHP_max;\n        }\n    }\n    if (object_index == objMiniBlendbjick && HPdisplay == -1)"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrBossHPupdate",
        "with (HPdisplay)\n        {\n            if (HpCur >= (0.8 * HpMax))",
        "with (HPdisplay)\n        {\n            HpCur = clamp(HpCur, 0, max(1, HpMax));\n            if (HpCur >= (0.8 * HpMax))"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrBossHPupdate",
        "for (HPAT = 0; HPAT <= 4; HPAT += 1)\n            {\n                HPATCUR = HpCur - (HPAT * (HpMax / 5));\n                if (HPATCUR <= 0)\n                {\n                    Hp[HPAT] = 39;\n                }\n                else if (Hp[HPAT] > 30)\n                {\n                    Hp[HPAT] = 30;\n                }\n            }",
        "var _coop_seg1 = max(1, HpMax) / 5;\n            var _coop_active_hpat = clamp(HPAT, 0, 4);\n            Hp[_coop_active_hpat] = clamp(Hp[_coop_active_hpat], 0, 30);\n            for (HPAT = 0; HPAT <= 4; HPAT += 1)\n            {\n                HPATCUR = HpCur - (HPAT * _coop_seg1);\n                if (HPATCUR <= 0 || HpCur <= 0)\n                {\n                    Hp[HPAT] = 39;\n                }\n                else if (HPAT < _coop_active_hpat || HPATCUR >= _coop_seg1 || Hp[HPAT] > 30)\n                {\n                    Hp[HPAT] = 30;\n                }\n                else if (Hp[HPAT] < 0)\n                {\n                    Hp[HPAT] = 0;\n                }\n            }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrBossHPupdate",
        "for (HPAT = 0; HPAT <= (ddiv - 1); HPAT += 1)\n                {\n                    HPATCUR = HpCur2 - (HPAT * (HpMax2 / ddiv));\n                    if (HPATCUR <= 0)\n                    {\n                        Hp2[HPAT] = 39;\n                    }\n                    else if (Hp2[HPAT] > 30)\n                    {\n                        Hp2[HPAT] = 30;\n                    }\n                }",
        "var _coop_seg2 = max(1, HpMax2) / ddiv;\n                var _coop_active_hpat2 = clamp(HPAT, 0, ddiv - 1);\n                Hp2[_coop_active_hpat2] = clamp(Hp2[_coop_active_hpat2], 0, 30);\n                for (HPAT = 0; HPAT <= (ddiv - 1); HPAT += 1)\n                {\n                    HPATCUR = HpCur2 - (HPAT * _coop_seg2);\n                    if (HPATCUR <= 0 || HpCur2 <= 0)\n                    {\n                        Hp2[HPAT] = 39;\n                    }\n                    else if (HPAT < _coop_active_hpat2 || HPATCUR >= _coop_seg2 || Hp2[HPAT] > 30)\n                    {\n                        Hp2[HPAT] = 30;\n                    }\n                    else if (Hp2[HPAT] < 0)\n                    {\n                        Hp2[HPAT] = 0;\n                    }\n                }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrBossInitialize",
        "if (global.bossmode_active)\n    {\n        scrBossRunStartBoss();\n    }",
        "if (global.bossmode_active)\n    {\n        scrBossRunStartBoss();\n    }\n    if (room == rm_45_398 && object_index == objAllFnakkersAreAMiniBossController && instance_exists(HPdisplay))\n    {\n        HPdisplay.LightChanges = false;\n    }\n    scrBossHPupdate();\n    if (object_index != objFishyboss)\n    {\n        scrCoopOnLocalBossTriggered();\n    }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrBossInitialize",
        "Hp[2] = arg[0];\n    if (arg[1] == -1)\n    {\n        Hp[1] = Hp[2];\n    }\n    else\n    {\n        Hp[1] = arg[1];\n    }",
        "Hp[2] = arg[0];\n    if (arg[1] == -1)\n    {\n        Hp[1] = Hp[2];\n    }\n    else\n    {\n        Hp[1] = arg[1];\n    }\n    arg[2] = scrCoopApplyBossInitScaling(arg[0], arg[1], arg[2]);"
    );

    // Cross-Save Boss Kill Broadcast
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrBosskill",
        "var bigboss = false;",
        "if (variable_global_exists(\"coop_silent_boss_cleanup\") && global.coop_silent_boss_cleanup)\n    {\n        exit;\n    }\n    var bigboss = false;"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrBosskill",
        "scrMinimapUpdate();",
        "if (object_index == objBKrock) { global.RVAR[4] = 1; }\n    scrCoopOnLocalBossKilled(object_index, bossid);\n    scrMinimapUpdate();"
    );

    // Common Boss Puppet / Authority Step Dispatch (must run before per-Boss Step_0 edits)
    group.QueuePrepend("gml_Object_objMiniBlendbjick_Step_0", "if (scrCoopIsEnemyPuppet()) { scrCoopPuppetStepEnemy(); exit; }\n");

    foreach (string bossStep in new[] {
        "gml_Object_objFishyboss_Step_0",
        "gml_Object_objBlendbjick_Step_0",
        "gml_Object_objBlafknoft_Step_0",
        "gml_Object_objMurk_Step_0",
        "gml_Object_objKnevis_Step_0",
        "gml_Object_objDustboss_Step_0",
        "gml_Object_objKingCone_Step_0",
        "gml_Object_objChefnaquer_Step_0"
    })
    {
        group.QueuePrepend(bossStep, "if (scrCoopIsBossPuppet()) { scrCoopPuppetStepBoss(); exit; }\nscrCoopOnBossAuthorityStep();\n");
    }
    group.QueuePrepend("gml_Object_objHarft_Step_0", "if (!scrCoopIsBossPuppet()) { scrCoopScaleHarftHpTick(); }\nif (scrCoopIsBossPuppet()) { scrCoopPuppetStepBoss(); exit; }\nscrCoopOnBossAuthorityStep();\n");
    group.QueuePrepend("gml_Object_objSpierBlione_Step_0", "if (object_index == objSpierBlione) { if (scrCoopTickSpierBlionePostFight()) { exit; } if (scrCoopIsBossPuppet() || (variable_global_exists(\"coop_mode\") && global.coop_mode != 0 && room == rm_18_9 && instance_exists(objBossHP) && !scrCoopIsSpierBlionePostFightPeace() && !scrCoopAmIBossAuthority(scrCoopGetActualRoom()))) { scrCoopPuppetStepBoss(); exit; } scrCoopOnBossAuthorityStep(); }\n");
    group.QueuePrepend("gml_Object_objTLWF_Step_0", "if (scrCoopIsBossPuppet() && ANGRY) { scrCoopPuppetStepBoss(); exit; }\nif (ANGRY) { scrCoopOnBossAuthorityStep(); }\n");
    group.QueueAppend("gml_Object_objHarft_Create_0", "\nscrCoopScaleHarftHpTick();\n");
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objDreamBoboGumball_Step_0",
        "hp -= 1;\n                        if (CheckAlarm(10) < 120)\n                        {\n                            alarmSet(10, alarm[10] + 10);\n                        }\n                        if (hp <= 0)",
        "hp -= 1;\n                        if (!variable_instance_exists(id, \"Hp\")) { Hp[2] = max(1, hp + 1); }\n                        Hp[1] = max(0, hp);\n                        scrCoopOnLocalEnemyDamaged(id, -1, 1, other.x, other.y);\n                        if (CheckAlarm(10) < 120)\n                        {\n                            alarmSet(10, alarm[10] + 10);\n                        }\n                        if (hp <= 0 && !scrCoopIsBossPuppet())"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objDreamBoboGumball_Step_0",
        "ATTACK = 99;\n                            x = centerx;\n                            y = centery;\n                            M = 0;",
        "ATTACK = 99;\n                            x = centerx;\n                            y = centery;\n                            M = 0;\n                            with (objHarft) { scrCoopSendBossSnapshotNow(1, 1); }"
    );

    // Boss Arena Boundary Lockdown & Vertical Fall Rescue
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrBoboDontLeaveMapOnAccident",
        "if (objBobo.x > (room_width - 24))",
        "if (scrCoopClampBossArenaBobo())\n    {\n        exit;\n    }\n    if (objBobo.x > (room_width - 24))"
    );
    group.QueuePrepend(
        "gml_Object_objBobo_Other_1",
        "if (scrCoopIsBossArenaLocked()) { scrCoopClampBossArenaBobo(); exit; }\nif (PARALYZED && DEAD == 0 && (!variable_global_exists(\"coop_downed\") || !global.coop_downed) && !is_message()) { PARALYZED = 0; }\n"
    );

    // Co-op Boss Downed / Spectate / Teammate Rescue / Party Wipe & Camera Follow
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrBoboDead",
        "if (visible == true)",
        "if (scrCoopInterceptBoboDead())\n    {\n        exit;\n    }\n    if (visible == true)"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objCamera_Step_2",
        "var targx = objBobo.x;\n        var targy = objBobo.y;",
        "var targx = instance_exists(objBobo) ? objBobo.x : x;\n        var targy = instance_exists(objBobo) ? objBobo.y : y;\n        if (variable_global_exists(\"coop_downed\") && global.coop_downed)\n        {\n            var _coop_spec = scrCoopGetSpectateTarget();\n            if (_coop_spec != noone && instance_exists(_coop_spec))\n            {\n                targx = _coop_spec.x;\n                targy = _coop_spec.y;\n            }\n        }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objCamera_Step_2",
        "if (TARG == objBobo.id)",
        "if (instance_exists(objBobo) && TARG == objBobo.id)"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objCamera_Step_2",
        "if (diab)\n{\n    if (diab)",
        "if (instance_exists(objPause) || instance_exists(objCoopMenu) || !instance_exists(objBobo))\n{\n    diab = 0;\n}\nif (diab)\n{\n    if (diab)"
    );
    group.QueuePrepend(
        "gml_Object_objBossCameraMini_Step_0",
        "if (!instance_exists(objBobo))\n{\n    if (BOSS_INSTANCE != -1 && !instance_exists(BOSS_INSTANCE)) { instance_destroy(); }\n    exit;\n}\nif (variable_global_exists(\"coop_downed\") && global.coop_downed)\n{\n    var _bspec = scrCoopGetSpectateTarget();\n    if (_bspec != noone && instance_exists(_bspec))\n    {\n        x = _bspec.x;\n        y = lerp(y, 230 + (_bspec.y * 0.12), 0.15);\n        if (BOSS_INSTANCE != -1 && !instance_exists(BOSS_INSTANCE)) { instance_destroy(); }\n        exit;\n    }\n}\n"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBossCameraV2_Step_1",
        "var objlist = [121, 560, 584, 734];",
        "var _bcv2_p = 121;\nif (variable_global_exists(\"coop_downed\") && global.coop_downed)\n{\n    var _bcv2_sp = scrCoopGetSpectateTarget();\n    if (_bcv2_sp != noone && instance_exists(_bcv2_sp)) { _bcv2_p = _bcv2_sp; }\n}\nvar objlist = [_bcv2_p, 560, 584, 734];"
    );
}

// ============================================================================
// 9. Per-Boss AI Aggro, Projectile Sync & Arena/Dialogue Adapters
// ============================================================================

void ApplyBossAdapterHooks(CodeImportGroup group)
{
    // --- Fishyboss (rm_15_12 / rm_22_12) ---
    group.QueueAppend("gml_Object_objFishyboss_Create_0", "\ndepth = -5;\nscrCoopOnLocalBossTriggered();\n");
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objFishyboss_Step_0",
        "ANGLE = point_direction(x, y, objBobo.x, objBobo.y) - 90;",
        "ANGLE = point_direction(x, y, scrCoopBossTgtX(), scrCoopBossTgtY()) - 90;"
    );
    group.QueuePrepend("gml_Object_objFishyboss_Alarm_0", "if (scrCoopIsBossPuppet()) { alarmSet(0, 60); exit; }\n");
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objFishyboss_Alarm_0",
        "else if (move == 1)\n{\n    if (HOLDX == 0)",
        "else if (move == 1)\n{\n    if (Hp[1] <= 0 && x > 185 && x < 515)\n    {\n        if (x < 350)\n        {\n            x = 120;\n            image_yscale = 1;\n        }\n        else\n        {\n            x = 580;\n            image_yscale = -1;\n        }\n        HOLDX = 1;\n    }\n    if (HOLDX == 0)"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objFishyboss_Alarm_0",
        "sprite_index = sprSuperFishySpew2;\n            if (alarm[2] == -1)\n            {\n                alarmSet(2, 30);\n            }",
        "sprite_index = sprSuperFishySpew2;\n            if (alarm[2] == -1)\n            {\n                alarmSet(2, 30);\n            }\n            scrCoopSendBossSnapshotNow(1, 1);"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objFishyboss_Alarm_0",
        "if (objBobo.x < x)",
        "if (scrCoopBossTgtX() < x)"
    );
    group.QueuePrepend("gml_Object_objFishyboss_Alarm_1", "if (scrCoopIsBossPuppet()) { alarmSet(1, 10); exit; }\n");
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objFishyboss_Alarm_1",
        "atk.direction = point_direction(x, y, objBobo.x, objBobo.y);",
        "atk.direction = point_direction(x, y, scrCoopBossTgtX(), scrCoopBossTgtY());"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objFishyboss_Alarm_1",
        "with (atk)\n        {\n            deltamove_convert();\n        }",
        "scrCoopSendBossProj(objFishyBossBlop, atk.x, atk.y, atk.hspeed, atk.vspeed, atk.gravity);\n        with (atk)\n        {\n            deltamove_convert();\n        }"
    );
    group.QueuePrepend(
        "gml_Object_objFishyboss_Alarm_2",
        "if (variable_instance_exists(id, \"coop_boss_loot_done\") && coop_boss_loot_done)\n{\n    Hp[1] = -1000;\n    mask_index = sprNothing;\n    exit;\n}\n"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objFishyboss_Alarm_2",
        "if (!global.bossmode_active)\n    {\n        gift = instance_create(x, y - 12, objWehaPickup);",
        "if (!global.bossmode_active && variable_global_exists(\"coop_mode\") && global.coop_mode != 0)\n    {\n        scrCoopSpawnFishyBossLoot();\n    }\n    else if (!global.bossmode_active)\n    {\n        coop_boss_loot_done = true;\n        gift = instance_create(x, y - 12, objWehaPickup);"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objFishyboss_Alarm_2",
        "if (objBobo.x < x)",
        "if (instance_exists(objBobo) && objBobo.x < x)"
    );

    // --- Blendbjick & MiniBlendbjick (rm_19_12) ---
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBlendbjick_Step_0",
        "var BOBOx = objBobo.x;",
        "var BOBOx = scrCoopBossTgtX();"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBlendbjick_Step_0",
        "i1.dir = -dir;\n        i1.spd = 18;",
        "i1.dir = -dir;\n        i1.spd = 18;\n        scrCoopSendBossProj(objBlendbjickShockwave, x43, groundy, -dir, 18, 0);"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objMiniBlendbjick_Step_0",
        "var BOBOx = objBobo.x;",
        "var BOBOx = scrCoopAnyLivingTargetX(x);"
    );
    group.QueuePrepend("gml_Object_objBlendbjick_Alarm_0", "if (scrCoopIsBossPuppet()) { alarmSet(0, 10); exit; }\n");
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBlendbjick_Alarm_0",
        "instance_create(xx, yy, objBlendbjickBliksem);",
        "instance_create(xx, yy, objBlendbjickBliksem);\n        scrCoopSendBossProj(objBlendbjickBliksem, xx, yy, 0, 0, 0);"
    );
    group.QueuePrepend("gml_Object_objBlendbjick_Alarm_1", "if (scrCoopIsBossPuppet()) { exit; }\n");
    group.QueuePrepend("gml_Object_objBlendbjick_Alarm_2", "if (scrCoopIsBossPuppet()) { exit; }\n");
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBlendbjick_Create_0",
        "objBobo.PARALYZED = true;\nalarmSet(10, 240);",
        "if (variable_global_exists(\"coop_force_spawning_boss\") && global.coop_force_spawning_boss)\n{\n    if (instance_exists(objBobo)) { objBobo.PARALYZED = false; }\n}\nelse\n{\n    if (instance_exists(objBobo)) { objBobo.PARALYZED = true; }\n    alarmSet(10, 240);\n}"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBlendbjick_Create_0",
        "if (global.Quest[5] == 0 || global.boss[3])",
        "if ((global.Quest[5] == 0 || global.boss[3]) && (!variable_global_exists(\"coop_force_spawning_boss\") || !global.coop_force_spawning_boss))"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objMiniBlendbjick_Create_0",
        "if (objBlendbjick.BLIKSEM)",
        "if (instance_exists(objBlendbjick) && objBlendbjick.BLIKSEM)"
    );
    group.QueuePrepend(
        "gml_Object_objBlendbjickMask_Step_1",
        "if (!instance_exists(objBlendbjick)) { instance_destroy(); exit; }\n"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBlendbjickMask_Step_2",
        "if (objBobo.visible && object_index == objBobo)",
        "if (object_index == objBobo && instance_exists(objBobo) && objBobo.visible)"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBlendbjickMask_Step_1",
        "var ot = instance_nearest(x, y, parBoboAtk);",
        "var ot = collision_rectangle(bbox_left - 2, bbox_top - 2, bbox_right + 2, bbox_bottom + 2, parBoboAtk, percise, true);\n    if (ot == noone || ot <= 0 || !instance_exists(ot))\n    {\n        ot = instance_nearest(x, y, parBoboAtk);\n    }\n    if (ot == noone || ot <= 0 || !instance_exists(ot) || ot.object_index == obj_coop_atk_dummy)\n    {\n        exit;\n    }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBlendbjickMask_Step_1",
        "scrEnemyGetHit(id, ot.id, mult, other.x, other.y, ot.dmg);",
        "scrEnemyGetHit(id, ot.id, mult, other.x, other.y, ot.dmg);\n            if (VISIBLE && instance_exists(ot) && object_is_ancestor(ot.object_index, parBoboAtkProjectile))\n            {\n                with (ot)\n                {\n                    plop = 1;\n                    instance_destroy();\n                }\n            }"
    );
    group.QueueAppend("gml_Object_objBlendbjick_Destroy_0", "\nscrCoopOnBlendbjickDestroyed();\n");

    // --- KingCone (rm_13_12) ---
    group.QueuePrepend("gml_Object_objKingCone_Step_0", "scrCoopTickKingConeIntroAndCook();\n");
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objKingCone_Create_0",
        "PARALYZE = -1;",
        "PARALYZE = -1;\nfla = sit * dir * 90;\nfra = sit * dir * 90;\nflx = x + lengthdir_x(-dir * -40, bodyA);\nfly = y + lengthdir_y(-dir * -40, bodyA);\nfrx = x + lengthdir_x(-dir * 40, bodyA);\nfry = y + lengthdir_y(-dir * 40, bodyA);"
    );
    group.QueuePrepend("gml_Object_objKingCone_Alarm_0", "if (scrCoopIsBossPuppet()) { alarmSet(0, 10); exit; }\n");
    group.QueuePrepend("gml_Object_objKingCone_Alarm_5", "if (scrCoopIsBossPuppet()) { scrCoopSpitOutKingConeBobo(true); exit; }\n");
    group.QueuePrepend(
        "gml_Object_objKingCone_Destroy_0",
        "if (eatingBobo && ((variable_global_exists(\"coop_downed\") && global.coop_downed) || (instance_exists(objBobo) && objBobo.DEAD != 0))) { eatingBobo = false; }\n"
    );
    group.QueuePrepend(
        "gml_Object_objKC_tongue_Collision_objBobo",
        "if ((variable_global_exists(\"coop_downed\") && global.coop_downed) || other.DEAD != 0 || !other.visible) { exit; }\n"
    );
    group.QueuePrepend(
        "gml_Object_objKC_tongue_Destroy_0",
        "if (M == 2 && ((variable_global_exists(\"coop_downed\") && global.coop_downed) || (instance_exists(objBobo) && objBobo.DEAD != 0))) { M = 1; }\n"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrDayOne4_objKingCone_Alarm5_1",
        "var pdb = abs(objBobo.x - x);",
        "var pdb = abs(scrCoopBossTgtX() - x);"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrDayOne4_objKingCone_Alarm5_1",
        "if (eatingBobo)\n    {\n        scrSound(choose(5, 6));",
        "if (eatingBobo)\n    {\n        coop_kc_eat_ticks = 0;\n        if (instance_exists(objBobo)) { objBobo.hitable = 1; }\n        scrSound(choose(5, 6));"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrDayOne4_objKingCone_Alarm5_1",
        "instance_create(x + lengthdir_x(170 * size, bodyA2 + 90), y + lengthdir_y(170 * size, bodyA2 + 90), objKC_tongue);\n                scrSound(4);",
        "var _kct1 = instance_create(x + lengthdir_x(170 * size, bodyA2 + 90), y + lengthdir_y(170 * size, bodyA2 + 90), objKC_tongue);\n                if (instance_exists(_kct1)) { _kct1.image_angle = point_direction(_kct1.x, _kct1.y, scrCoopBossTgtX(), scrCoopBossTgtY()); scrCoopSendBossProj(objKC_tongue, _kct1.x, _kct1.y, _kct1.image_angle, _kct1.B, 0); }\n                scrSound(4);"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrDayOne4_objKingCone_Alarm5_1",
        "ATKreadyIn = 180;\n            scrSound(5);",
        "if (instance_exists(t)) { scrCoopSendBossProj(objKC_tongue, t.x, t.y, t.image_angle, t.B, 1); }\n            ATKreadyIn = 180;\n            scrSound(5);"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objKingCone_Step_0",
        "if (((objBobo.x > (x + 80) || x < 240) && dir == -1) || ((objBobo.x < (x - 80) || x > 500) && dir == 1))",
        "var _kc_tx = scrCoopBossTgtX();\n    if (((_kc_tx > (x + 80) || x < 240) && dir == -1) || ((_kc_tx < (x - 80) || x > 500) && dir == 1))"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objKingCone_Step_0",
        "if (objBobo.x > (x + 50))\n        {\n            dir = 1;\n        }\n        else if (objBobo.x < (x - 50))",
        "if (scrCoopBossTgtX() > (x + 50))\n        {\n            dir = 1;\n        }\n        else if (scrCoopBossTgtX() < (x - 50))"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objKingCone_Step_0",
        "angstart = point_direction(mouthX, mouthY, objBobo.x, objBobo.y) + (dir * 40);\n                var atk = irandom(3);\n                var tDIR = sign(objBobo.x - x);",
        "var _kcx = scrCoopBossTgtX();\n                var _kcy = scrCoopBossTgtY();\n                angstart = point_direction(mouthX, mouthY, _kcx, _kcy) + (dir * 40);\n                var atk = irandom(3);\n                var tDIR = sign(_kcx - x);"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objKingCone_Step_0",
        "angstart = point_direction(mouthX, mouthY, objBobo.x, objBobo.y);",
        "angstart = point_direction(mouthX, mouthY, _kcx, _kcy);"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objKingCone_Step_0",
        "angstart = point_direction(mouthX, mouthY, objBobo.x, objBobo.y) - (tDIR * 40);",
        "angstart = point_direction(mouthX, mouthY, _kcx, _kcy) - (tDIR * 40);"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objKingCone_Step_0",
        "var tmult = abs(x - objBobo.x) * 0.003;",
        "var tmult = abs(x - _kcx) * 0.003;"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objKingCone_Step_0",
        "t.direction = point_direction(mouthX, mouthY, objBobo.x + lengthdir_x(300, ultra_aanval_ammo * 30), (objBobo.y - 300) + lengthdir_y(200, ultra_aanval_ammo * 20));",
        "t.direction = point_direction(mouthX, mouthY, scrCoopBossTgtX() + lengthdir_x(300, ultra_aanval_ammo * 30), (scrCoopBossTgtY() - 300) + lengthdir_y(200, ultra_aanval_ammo * 20));"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objKingCone_Step_0",
        "bullet_at += 1;",
        "bullet_at += 1;\n                    scrCoopSendBossProj(objKCSpitIce, t.x, t.y, t.hspeed, t.vspeed, t.gravity);"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objKingCone_Step_0",
        "t.hspeed *= 0.7;",
        "t.hspeed *= 0.7;\n                scrCoopSendBossProj(objKCSpitIce, t.x, t.y, t.hspeed, t.vspeed, t.gravity - 10);"
    );

    // --- Stoplight / TLWF (rm_2_12) ---
    group.QueuePrepend("gml_Object_objTLWF_Alarm_1", "if (scrCoopIsBossPuppet() && ANGRY) { alarmSet(1, 30); exit; }\n");
    group.QueuePrepend("gml_Object_objTLWF_Alarm_3", "if (scrCoopIsBossPuppet() && ANGRY) { exit; }\n");
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objTLWFfist_Step_0",
        "targx = objBobo.x;\n    targy = objBobo.y;",
        "if (variable_instance_exists(id, \"coop_target_inst\") && instance_exists(coop_target_inst))\n    {\n        targx = coop_target_inst.x;\n        targy = coop_target_inst.y;\n    }\n    else if (!variable_instance_exists(id, \"coop_fixed_targ\") || !coop_fixed_targ)\n    {\n        targx = scrCoopAnyLivingTargetX(x);\n        targy = scrCoopAnyLivingTargetY(y);\n    }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objTLWF_Step_0",
        "leftX = 112;\n    rightX = 496;",
        "leftX = 112;\n    rightX = 496;\n    var _tl_tgt = scrCoopPickStoplightTarget();\n    var _tl_tx = instance_exists(_tl_tgt) ? _tl_tgt.x : x;\n    var _tl_ty = instance_exists(_tl_tgt) ? _tl_tgt.y : y;\n    var _tl_moving = instance_exists(_tl_tgt) && (abs(_tl_tgt.wspeed) > 0.5 || (_tl_tgt.move <= 2 && variable_instance_exists(_tl_tgt, \"fhsp\") && abs(_tl_tgt.fhsp) >= 1));"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objTLWF_Step_0",
        "if (move == 2 || (x > 256 && x < 320 && point_distance(x, y, objBobo.x, objBobo.y) < 50))\n            {\n                if (objBobo.x > bbox_right)\n                {\n                    AI_SIDE = -1;\n                }\n                else if (objBobo.x < bbox_left)\n                {\n                    AI_SIDE = 1;\n                }\n            }",
        "if (move == 2 || (x > 256 && x < 320 && point_distance(x, y, _tl_tx, _tl_ty) < 50))\n            {\n                if (_tl_tx > bbox_right)\n                {\n                    AI_SIDE = -1;\n                }\n                else if (_tl_tx < bbox_left)\n                {\n                    AI_SIDE = 1;\n                }\n            }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objTLWF_Step_0",
        "if (hand == 1 && CheckAlarm(2) == -1 && (abs(objBobo.wspeed) > 0.5 || (objBobo.move <= 2 && abs(objBobo.fhsp) >= 1)))\n                {\n                    if (objBobo.x > (x + 10))\n                    {\n                        dir = 1;\n                    }\n                    else if (objBobo.x < (x - 10))\n                    {\n                        dir = -1;\n                    }\n                    alarmSet(2, 100);\n                    move = 4;\n                    ani = 0;",
        "if (hand == 1 && CheckAlarm(2) == -1 && _tl_moving)\n                {\n                    if (_tl_tx > (x + 10))\n                    {\n                        dir = 1;\n                    }\n                    else if (_tl_tx < (x - 10))\n                    {\n                        dir = -1;\n                    }\n                    coop_punish_tgt = _tl_tgt;\n                    coop_punish_pid = 0;\n                    if (instance_exists(_tl_tgt))\n                    {\n                        if (_tl_tgt.object_index == objBobo) { coop_punish_pid = variable_global_exists(\"coop_local_pid\") ? global.coop_local_pid : 1; }\n                        else if (variable_instance_exists(_tl_tgt, \"remote_pid\")) { coop_punish_pid = _tl_tgt.remote_pid; }\n                    }\n                    alarmSet(2, 100);\n                    move = 4;\n                    ani = 0;"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objTLWF_Step_0",
        "if (objBobo.x > (x + 5))\n            {\n                dir = 1;\n            }\n            else if (objBobo.x < (x - 5))\n            {\n                dir = -1;\n            }",
        "if (_tl_tx > (x + 5))\n            {\n                dir = 1;\n            }\n            else if (_tl_tx < (x - 5))\n            {\n                dir = -1;\n            }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objTLWF_Step_0",
        "if ((hand == 1 && move == 0 && CheckAlarm(2) == -1) && (abs(objBobo.wspeed) > 0.5 || (objBobo.move <= 2 && abs(objBobo.fhsp) >= 1)))\n            {\n                alarmSet(2, 100);\n                move = 4;\n                ani = 0;",
        "if ((hand == 1 && move == 0 && CheckAlarm(2) == -1) && _tl_moving)\n            {\n                coop_punish_tgt = _tl_tgt;\n                coop_punish_pid = 0;\n                if (instance_exists(_tl_tgt))\n                {\n                    if (_tl_tgt.object_index == objBobo) { coop_punish_pid = variable_global_exists(\"coop_local_pid\") ? global.coop_local_pid : 1; }\n                    else if (variable_instance_exists(_tl_tgt, \"remote_pid\")) { coop_punish_pid = _tl_tgt.remote_pid; }\n                }\n                alarmSet(2, 100);\n                move = 4;\n                ani = 0;"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objTLWF_Step_0",
        "if (point_distance(x, y, objBobo.x, objBobo.y) < 56 && move == 0 && abs(image_angle) < 15)",
        "if (point_distance(x, y, _tl_tx, _tl_ty) < 56 && move == 0 && abs(image_angle) < 15)"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objTLWF_Step_0",
        "move = 5;\n        instance_create(x, y, objTLWFfist);\n        ani = 0;",
        "move = 5;\n        var _punish_inst = (variable_instance_exists(id, \"coop_punish_tgt\") && instance_exists(coop_punish_tgt)) ? coop_punish_tgt : _tl_tgt;\n        var _punish_tx = instance_exists(_punish_inst) ? _punish_inst.x : _tl_tx;\n        var _punish_ty = instance_exists(_punish_inst) ? _punish_inst.y : _tl_ty;\n        var _punish_pid = (variable_instance_exists(id, \"coop_punish_pid\") && coop_punish_pid >= 1 && coop_punish_pid <= 4) ? coop_punish_pid : 0;\n        if (_punish_pid == 0 && instance_exists(_punish_inst))\n        {\n            if (_punish_inst.object_index == objBobo) { _punish_pid = variable_global_exists(\"coop_local_pid\") ? global.coop_local_pid : 1; }\n            else if (variable_instance_exists(_punish_inst, \"remote_pid\")) { _punish_pid = _punish_inst.remote_pid; }\n        }\n        var _fist_local = instance_create(x, y, objTLWFfist);\n        if (instance_exists(_fist_local))\n        {\n            _fist_local.coop_target_inst = _punish_inst;\n            _fist_local.coop_fixed_targ = false;\n            _fist_local.targx = _punish_tx;\n            _fist_local.targy = _punish_ty;\n        }\n        scrCoopSendBossProj(objTLWFfist, x, y, _punish_tx, _punish_ty, _punish_pid);\n        ani = 0;"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objTLWF_Step_0",
        "                else\n                {\n                    AI_swiping = 0;\n                }\n                if (dir)\n                {\n                    himgR = 1;\n                }\n                else\n                {\n                    himgL = 1;\n                }\n                light = 1;\n                hand = 1;",
        "                else\n                {\n                    AI_swiping = 0;\n                }\n                if (GO_SWIPE || AI_swiping > 0)\n                {\n                    if (dir)\n                    {\n                        himgR = 1;\n                    }\n                    else\n                    {\n                        himgL = 1;\n                    }\n                    light = 1;\n                    hand = 1;\n                }"
    );

    // --- Chefnaquer (rm_43_394) ---
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objChefnaquerIntroController_Step_2",
        "    if (STAGE == 8)\n    {\n        if (point_distance(objChefnaquer.x, 0, objBobo.x, 0) < 60)\n        {\n            STAGE = 9;\n            with (objChefnaquer)\n            {\n                if (!scrAmITalking(1))\n                {\n                    scrSaveAutoSave();\n                    scrCreateDialogue(\"Fnakkers\", \"chefnaquer_fightintro1\", id);\n                }\n                scrMusicEvent(0);\n            }\n        }\n    }\n    if (STAGE == 10)\n    {\n        STAGE = 11;\n        PARALYZE = instance_create(x, y, parMenu);\n    }\n    if (STAGE == 11)\n    {\n        with (objChefnaquer)\n        {\n            if (objBobo.x > (bbox_right + 20))\n            {\n                M = 1;\n            }\n            else if (objBobo.x < (bbox_left - 20))\n            {\n                M = -1;\n            }\n            else\n            {\n                M = 0;\n                wspeed *= 0.7;\n            }\n        }\n        if (objChefnaquer.wspeed == 0 && objChefnaquer.M == 0 && !objBobo.free)\n        {\n            if (objBobo.x < objChefnaquer.x)\n            {\n                objChefnaquer.dir = -1;\n            }\n            else\n            {\n                objChefnaquer.dir = 1;\n            }\n            STAGE = 12;\n            alarmSet(1, 50);\n        }\n    }",
        "    if (STAGE == 8)\n    {\n        if (point_distance(objChefnaquer.x, 0, objBobo.x, 0) < 60 && objBobo.y < 280)\n        {\n            STAGE = 9;\n            with (objChefnaquer)\n            {\n                if (!scrAmITalking(1))\n                {\n                    scrSaveAutoSave();\n                    scrCreateDialogue(\"Fnakkers\", \"chefnaquer_fightintro1\", id);\n                }\n                scrMusicEvent(0);\n            }\n        }\n    }\n    if (STAGE == 10)\n    {\n        STAGE = 11;\n        coop_stage11_ticks = 0;\n        PARALYZE = instance_create(x, y, parMenu);\n    }\n    if (STAGE == 11)\n    {\n        if (!variable_instance_exists(id, \"coop_stage11_ticks\"))\n        {\n            coop_stage11_ticks = 0;\n        }\n        coop_stage11_ticks += 1;\n        with (objChefnaquer)\n        {\n            if (objBobo.x > (bbox_right + 20))\n            {\n                M = 1;\n            }\n            else if (objBobo.x < (bbox_left - 20))\n            {\n                M = -1;\n            }\n            else\n            {\n                M = 0;\n                wspeed *= 0.7;\n                if (abs(wspeed) < 0.05)\n                {\n                    wspeed = 0;\n                }\n            }\n        }\n        if (coop_stage11_ticks > 120)\n        {\n            objChefnaquer.M = 0;\n            objChefnaquer.wspeed = 0;\n        }\n        if ((objChefnaquer.wspeed == 0 && objChefnaquer.M == 0 && !objBobo.free) || coop_stage11_ticks > 120)\n        {\n            coop_stage11_ticks = 0;\n            if (objBobo.x < objChefnaquer.x)\n            {\n                objChefnaquer.dir = -1;\n            }\n            else\n            {\n                objChefnaquer.dir = 1;\n            }\n            STAGE = 12;\n            alarmSet(1, 50);\n        }\n    }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objChefnaquer_Step_0",
        "if (objBobo.y <= 261)",
        "if (violent && ((TARGET != noone && TARGET > 0 && instance_exists(TARGET)) ? TARGET.y : objBobo.y) <= 261)"
    );
    group.QueuePrepend("gml_Object_objChefnaquer_Alarm_4", "if (scrCoopIsBossPuppet()) { exit; }\n");
    group.QueuePrepend(
        "gml_Object_objChefnaquer_Destroy_0",
        "if (variable_global_exists(\"coop_silent_boss_cleanup\") && global.coop_silent_boss_cleanup)\n{\n    if (instance_exists(objChefnaquerRock)) { with (objChefnaquerRock) { instance_destroy(); } }\n    exit;\n}\n"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objChefnaquer_Destroy_0",
        "if (objBobo.y <= 261)",
        "if (instance_exists(objBobo) && objBobo.y <= 261)"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objChefnaquerController_Create_0",
        "with (objChefnaquerDoor)\n    {\n        M = 1;\n    }",
        "with (objChefnaquerDoor)\n    {\n        if (y < (ystart + sprite_height - 2))\n        {\n            M = 1;\n        }\n    }"
    );
    group.QueuePrepend(
        "gml_Object_objChefnaquerDoor_Step_0",
        "if ((M > 0 && y >= (ystart + sprite_height - 1)) || (M < 0 && y <= (ystart + 1)))\n{\n    y = (M > 0) ? (ystart + sprite_height) : ystart;\n    vsp = 0;\n    M = 0;\n}\n"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objChefnaquerDoor_Step_0",
        "else if (SOUND != -1)\n{\n    scrSoundStop(SOUND);\n    SOUND = -1;\n}",
        "else if (SOUND != -1)\n{\n    audio_stop_sound(SOUND);\n    audio_stop_sound(106);\n    scrSoundStop(SOUND);\n    SOUND = -1;\n}"
    );
    group.QueuePrepend(
        "gml_Object_objChefnaquerController_Alarm_0",
        "if (variable_global_exists(\"coop_mode\") && global.coop_mode != 0 && !scrCoopAmIBossAuthority(scrCoopGetActualRoom())) { exit; }\n"
    );
    group.QueuePrepend(
        "gml_Object_objChefnaquerController_Alarm_1",
        "if (variable_global_exists(\"coop_mode\") && global.coop_mode != 0 && !scrCoopAmIBossAuthority(scrCoopGetActualRoom())) { exit; }\n"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objChefnaquerController_Step_0",
        "if (cur_water != waterheight)\n{\n    cur_water += (0.01 * (waterheight - cur_water));",
        "if (cur_water != waterheight && scrCoopEnsureChefWaterBlock())\n{\n    cur_water += (0.01 * (waterheight - cur_water));"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objChefnaquerController_Step_0",
        "if (objWaterBlock.y != objWaterBlock.yprevious)\n        {\n            var yspd = objWaterBlock.y - objWaterBlock.yprevious;",
        "if (objWaterBlock.y != objWaterBlock.yprevious && instance_exists(objBobo))\n        {\n            var yspd = objWaterBlock.y - objWaterBlock.yprevious;"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objChefnaquerController_Step_0",
        "if (objBobo.col_w_water)\n{\n    if (objBobo.heath < 1)\n    {\n        objBobo.heath += 0.01;\n        if (objBobo.heath > 1)\n        {\n            objBobo.heath = 1;\n        }\n    }\n}\nif (instance_exists(objChefnaquer))",
        "if (instance_exists(objBobo) && objBobo.col_w_water)\n{\n    if (objBobo.heath < 1)\n    {\n        objBobo.heath += 0.01;\n        if (objBobo.heath > 1)\n        {\n            objBobo.heath = 1;\n        }\n    }\n}\nif (variable_global_exists(\"coop_mode\") && global.coop_mode != 0 && instance_exists(objChefnaquer) && !scrCoopAmIBossAuthority(scrCoopGetActualRoom()))\n{\n    exit;\n}\nif (instance_exists(objChefnaquer))"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objChefnaquerController_Step_0",
        "if (objBobo.y > 290)\n                {\n                    if (objBobo.x < 254)\n                    {\n                        if (x < objBobo.x)\n                        {\n                            dir = 1;\n                            scrFnakGoToOtherSidePose();\n                        }\n                    }\n                    else if (objBobo.x > 302)\n                    {\n                        if (x > objBobo.x)\n                        {\n                            dir = -1;\n                            scrFnakGoToOtherSidePose();\n                        }\n                    }\n                }\n                else\n                {\n                    if (x < 128 && x < objBobo.x)\n                    {\n                        dir = -1;\n                        scrFnakGoToOtherSidePose();\n                    }\n                    if (x > 480 && x > objBobo.x)\n                    {\n                        dir = 1;\n                        scrFnakGoToOtherSidePose();\n                    }",
        "var _cf3_t = (TARGET != noone && TARGET > 0 && instance_exists(TARGET)) ? TARGET : objBobo;\n                var _cf3_tx = instance_exists(_cf3_t) ? _cf3_t.x : x;\n                var _cf3_ty = instance_exists(_cf3_t) ? _cf3_t.y : y;\n                if (_cf3_ty > 290)\n                {\n                    if (_cf3_tx < 254)\n                    {\n                        if (x < _cf3_tx)\n                        {\n                            dir = 1;\n                            scrFnakGoToOtherSidePose();\n                        }\n                    }\n                    else if (_cf3_tx > 302)\n                    {\n                        if (x > _cf3_tx)\n                        {\n                            dir = -1;\n                            scrFnakGoToOtherSidePose();\n                        }\n                    }\n                }\n                else\n                {\n                    if (x < 128 && x < _cf3_tx)\n                    {\n                        dir = -1;\n                        scrFnakGoToOtherSidePose();\n                    }\n                    if (x > 480 && x > _cf3_tx)\n                    {\n                        dir = 1;\n                        scrFnakGoToOtherSidePose();\n                    }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objChefnaquerController_Step_0",
        "if (objBobo.y > 284 && CF_STATE != 3)",
        "if (!scrCoopHasChefUpperPlatformPlayer(0) && CF_STATE != 3)"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objChefnaquerController_Step_0",
        "else if (!objBobo.free)",
        "else if (scrCoopHasChefUpperPlatformPlayer(1) || (CF_STATE == 3 && scrCoopHasChefUpperPlatformPlayer(2)))"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objChefnaquerController_Step_0",
        "if (BOSS_FASE < 100 && !obj_exists(667))\n{\n    if (!objBobo.free && objBobo.y < 272)\n    {\n        alarmSet(2, 80);\n        BOSS_FASE = 100;\n    }\n}",
        "if (BOSS_FASE < 100 && !obj_exists(667))\n{\n    var _chef_post_ok = (instance_exists(objBobo) && !objBobo.free && objBobo.y < 272);\n    if (!_chef_post_ok && variable_global_exists(\"coop_mode\") && global.coop_mode != 0)\n    {\n        if (!variable_instance_exists(id, \"coop_post_chef_ticks\"))\n        {\n            coop_post_chef_ticks = 0;\n        }\n        coop_post_chef_ticks += global.DELTA;\n        if (coop_post_chef_ticks >= 180)\n        {\n            _chef_post_ok = 1;\n        }\n    }\n    if (_chef_post_ok)\n    {\n        alarmSet(2, 80);\n        BOSS_FASE = 100;\n    }\n}"
    );
    group.QueuePrepend(
        "gml_Object_objFnakFood2_Alarm_0",
        "if (variable_instance_exists(id, \"coop_is_remote\") && coop_is_remote) { exit; }\n"
    );
    group.QueueAppend(
        "gml_Object_objFnakFood2_Alarm_0",
        "\nif (room == rm_43_394 && instance_exists(objChefnaquer)) { scrCoopSendBossProj(objFnakFood2, x, y, d_hspeed, d_vspeed, round(image_index)); }\n"
    );

    // --- SpierBlione & rm_18_9 Door ---
    group.QueuePrepend("gml_Object_objSpierBlione_Create_0", "TARGET = -1;\n");
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objSpierBlione_Step_2",
        "if (objBobo.curItem == global.specialitem_id[1] && scrNPCtalkerClickable())",
        "if (instance_exists(objBobo) && objBobo.curItem == global.specialitem_id[1] && scrNPCtalkerClickable())"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objSpierBlione_Alarm_5",
        "if ((angry == true && TARGET.y < y) || place_meeting(x + wspeed + (dir * 52), y + 42, parAnyBlock) || place_meeting(x + wspeed + (dir * 5), y, parAnyBlock) || place_meeting(x, y, objNPCdj))",
        "var _sb_a5_t = (variable_global_exists(\"coop_mode\") && global.coop_mode != 0 && room == rm_18_9) ? scrCoopBossTgtInst() : TARGET;\nif ((angry == true && _sb_a5_t != noone && _sb_a5_t >= 0 && instance_exists(_sb_a5_t) && _sb_a5_t != id && _sb_a5_t.y < y) || place_meeting(x + wspeed + (dir * 52), y + 42, parAnyBlock) || place_meeting(x + wspeed + (dir * 5), y, parAnyBlock) || place_meeting(x, y, objNPCdj))"
    );
    group.QueuePrepend("gml_Object_objSpierBlione_Collision_objJumpBR2", "if (scrCoopIsBossPuppet()) { exit; }\n");
    group.QueuePrepend("gml_Object_objSpierBlione_Collision_objJumpBL2", "if (scrCoopIsBossPuppet()) { exit; }\n");
    group.QueuePrepend("gml_Object_objSpierBlione_Alarm_3", "if (scrCoopIsBossPuppet()) { exit; }\n");
    group.QueuePrepend("gml_Object_objSpierBlione_Alarm_5", "if (scrCoopIsBossPuppet()) { exit; }\n");
    group.QueuePrepend("gml_Object_objSpierBlione_Alarm_6", "if (scrCoopIsBossPuppet()) { exit; }\n");
    group.QueuePrepend("gml_Object_objSpierBlione_Alarm_10", "if (scrCoopIsBossPuppet()) { alarmSet(10, 120); exit; }\n");
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objSpierBlione_Step_0",
        "HPdisp = 10 - round(10 * (Hp[1] / Hp[2]));",
        "HPdisp = clamp(10 - round(10 * (Hp[1] / max(1, Hp[2]))), 0, 10);"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objSpierBlione_Step_0",
        "if (objBobo.curItem != global.specialitem_id[1] && bobo_is_paying == 1 && instance_number(objThrowItem) == 0)",
        "if (instance_exists(objBobo) && objBobo.curItem != global.specialitem_id[1] && bobo_is_paying == 1 && instance_number(objThrowItem) == 0)"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objSpierBlione_Step_0",
        "scrCreateDialogue(\"Blione\", \"SpierBlioneChangedWehaWhilePaying\", id);",
        "if (instance_exists(objBobo) && objBobo.GiveToID == id) { objBobo.CarryMoney = 0; objBobo.GiveToID = noone; }\n            scrCreateDialogue(\"Blione\", \"SpierBlioneChangedWehaWhilePaying\", id);"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objSpierBlione_Step_0",
        "if (objBobo.curItem == 200)",
        "if (instance_exists(objBobo) && objBobo.curItem == 200)"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objSpierBlione_Step_0",
        "TARGET = 121;",
        "if (variable_global_exists(\"coop_mode\") && global.coop_mode != 0 && scrCoopSameRoomCount() > 0)\n            {\n                var _sbt = scrCoopBossTgtInst();\n                TARGET = (_sbt != id && instance_exists(_sbt)) ? _sbt : (instance_exists(objBobo) ? 121 : -1);\n            }\n            else\n            {\n                TARGET = instance_exists(objBobo) ? 121 : -1;\n            }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objSpierBlione_Step_0",
        "if (TARGET != -1)",
        "if (TARGET != -1 && instance_exists(TARGET))"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objSpierBlione_Step_0",
        "if (((place_meeting(x + (dir * 3), y, parSolid) && !place_meeting(x + (dir * 3), y, parSlope) && !place_meeting(x + wspeed, y - 100, parBlock) && free == 0) || (!place_meeting(x + wspeed + (3 * dir), y + 8, parAnyBlock) && free == 0) || (!place_meeting(x + wspeed + (3 * dir), y + 1, parAnyBlock) && TARGET.y < (y - 32))) && move < 2)",
        "if (((place_meeting(x + (dir * 3), y, parSolid) && !place_meeting(x + (dir * 3), y, parSlope) && !place_meeting(x + wspeed, y - 100, parBlock) && free == 0) || (!place_meeting(x + wspeed + (3 * dir), y + 8, parAnyBlock) && free == 0) || (!place_meeting(x + wspeed + (3 * dir), y + 1, parAnyBlock) && instance_exists(TARGET) && TARGET.y < (y - 32))) && move < 2)"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objSpierBlione_Alarm_11",
        "angry = true;\n    objBlione1.angry = true;",
        "if (room == rm_18_9 && scrCoopShouldSkipSpierBlioneFightToMercy()) { exit; }\n    angry = true;\n    if (instance_exists(objBlione1))\n    {\n        with (objBlione1) { angry = true; }\n    }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objSpierBlione_Alarm_11",
        "else if (INTRO == 100)\n{\n    scrCreateDialogue(\"Blione\", \"SpierBlionePaid\", id);\n}",
        "else if (INTRO == 100)\n{\n    INTRO = 2;\n    if (instance_exists(objBobo)) { objBobo.CarryMoney = 0; objBobo.GiveToID = noone; }\n    scrCreateDialogue(\"Blione\", \"SpierBlionePaid\", id);\n}"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objSpierBlione_Alarm_1",
        "if (objSpierBlioneHuis1.x > x)",
        "if (instance_exists(objSpierBlioneHuis1) && objSpierBlioneHuis1.x > x)"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objSpierBlione_Alarm_1",
        "fix_stuckendsceneboss_check = 1;",
        "if (instance_exists(objBobo) && objBobo.GiveToID == id) { objBobo.CarryMoney = 0; objBobo.GiveToID = noone; }\n        fix_stuckendsceneboss_check = 1;"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objSpierBlione_Alarm_1",
        "scrBoboGrabCoins(global.RVAR[1]);",
        "global.RVAR[3] = 1;\n            fix_stuckendsceneboss_check = 0;\n            scrBoboGrabCoins(global.RVAR[1]);"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objSpierBlioneHuis1_Step_0",
        "with (objSpierBlione)\n            {\n                instance_destroy();\n            }",
        "scrCoopOnLocalSpierBlioneFledHome();\n            with (objSpierBlione)\n            {\n                instance_destroy();\n            }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objSpierBlioneHuis1_Step_0",
        "objBobo.PARALYZED = 0;",
        "if (instance_exists(objBobo)) { objBobo.PARALYZED = 0; }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objSpierBlioneHuis1_Step_0",
        "if (fleeback == 0 && instance_number(objSpierBlione) && M == 0 && UD >= 0 && random(100) > 99)",
        "if (fleeback == 0 && (!variable_global_exists(\"coop_mode\") || global.coop_mode == 0 || scrCoopAmIRoomAuthority(scrCoopGetActualRoom())) && instance_number(objSpierBlione) && M == 0 && UD >= 0 && random(100) > 99)"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objSpierBlioneHuis1_Step_0",
        "i = instance_create(x + 32, y - 52, objBlione1);\n        i.depth = 8;\n        alarmSet(2, 22);",
        "i = instance_create(x + 32, y - 52, objBlione1);\n        i.depth = 8;\n        scrCoopOnSpierBlioneHuisSpawnGuard(i);\n        alarmSet(2, 22);"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objSpierBlione_Alarm_2",
        "i.image_xscale = dir;\n    i.image_angle = 30 * dir;",
        "i.image_xscale = dir;\n    i.image_angle = 30 * dir;\n    i.coop_from_spier_boss = true;\n    scrCoopSendBossProj(objBlioneSlash, x, y, dir, 30 * dir, 0);"
    );
    group.QueuePrepend("gml_Object_objSpierBlione_Alarm_2", "if (scrCoopIsBossPuppet()) { exit; }\n");
    group.QueuePrepend(
        "gml_Object_objBlioneSlash_Collision_objBobo",
        "if (scrCoopShouldIgnoreRm18_9SlashHit(id)) { exit; }\n"
    );
    group.QueuePrepend(
        "gml_Object_objSpierBlioneThrowStick_Collision_parPlayer",
        "if (variable_global_exists(\"coop_mode\") && global.coop_mode != 0 && ((room == rm_18_9 && (!instance_exists(objBossHP) || scrCoopIsSpierBlionePostFightPeace())) || (!instance_exists(objBossHP) && scrCoopIsLocalInDialogueOrCutscene()))) { exit; }\n"
    );
    group.QueuePrepend(
        "gml_Object_objDefinitiveSpierBlioneBossBattle_Step_0",
        "if (!instance_exists(objSpierBlione)) { instance_destroy(); exit; }\nvar _dsb_mode = 0;\nwith (objSpierBlione)\n{\n    if ((variable_instance_exists(id, \"coop_spier_postfight\") && coop_spier_postfight) || (variable_instance_exists(id, \"INTRO\") && INTRO >= 2))\n    {\n        _dsb_mode = -1;\n    }\n}\nif (_dsb_mode == 0 && variable_global_exists(\"coop_mode\") && global.coop_mode != 0 && (!instance_exists(objBossHP) || !scrCoopAmIBossAuthority(scrCoopGetActualRoom())))\n{\n    _dsb_mode = -1;\n}\nif (_dsb_mode < 0) { ani_override = false; instance_destroy(); exit; }\n"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objDefinitiveSpierBlioneBossBattle_Step_0",
        "if (objBobo.x < (x - 16))\n            {\n                dir = -1;\n            }\n            else if (objBobo.x > (x + 16))\n            {\n                dir = 1;\n            }",
        "var _dsb_tx = scrCoopBossTgtX();\n            if (_dsb_tx < (x - 16))\n            {\n                dir = -1;\n            }\n            else if (_dsb_tx > (x + 16))\n            {\n                dir = 1;\n            }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objDefinitiveSpierBlioneBossBattle_Step_0",
        "var ttt = instance_create(x, y, objSpierBlioneThrowStick);\n                ttt.depth = -15;",
        "var ttt = instance_create(x, y, objSpierBlioneThrowStick);\n                ttt.depth = -15;\n                scrCoopSendBossProj(objSpierBlioneThrowStick, x, y, ttt.targx, ttt.targy, ttt.circle_direction);"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objSpierBlioneThrowStick_Create_0",
        "targx = objBobo.x + (sign(objBobo.x - x) * wider);\ntargy = objBobo.y + higher;",
        "var _sb_tx = scrCoopAnyLivingTargetX(x);\nvar _sb_ty = scrCoopAnyLivingTargetY(y);\ntargx = _sb_tx + (sign(_sb_tx - x) * wider);\ntargy = _sb_ty + higher;"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objSpierBlioneThrowStick_Create_0",
        "if (objBobo.x > x)",
        "if (_sb_tx > x)"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objFG18_9_Create_0",
        "if (global.boss[2])",
        "if (scrCoopCanOpenFG18_9())"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objFG18_9_Alarm_0",
        "if (global.boss[2])",
        "if (scrCoopCanOpenFG18_9())"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objFG18_9_Alarm_0",
        "alarmSet(0, 180);",
        "alarmSet(0, 35);"
    );

    // --- Dustboss (rm_11_8) ---
    group.QueuePrepend(
        "gml_Object_objDustboss_Create_0",
        "img = 0;\nFirstAttack = true;\nDustWall = -1;\ndiff_atk7 = 45;\ndiff_atk3 = 20;\nused_breft_only = true;\n"
    );
    group.QueuePrepend(
        "gml_Object_objDUSTBALL_Collision_parBoboAtk",
        "if (other.object_index == obj_coop_atk_dummy || (variable_instance_exists(other, \"coop_is_dummy\") && other.coop_is_dummy)) { exit; }\n"
    );
    group.QueuePrepend("gml_Object_objDustboss_Alarm_5", "if (scrCoopIsBossPuppet()) { alarmSet(5, 60); exit; }\n");
    group.QueuePrepend("gml_Object_objDustboss_Alarm_6", "if (scrCoopIsBossPuppet()) { exit; }\n");
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objDustboss_Alarm_6",
        "AMMO -= 1;",
        "AMMO -= 1;\n    if (instance_exists(biebel))\n    {\n        var _db2_hx = (AMMO > 0 && global.difficulty_style == 0) ? clamp(biebel.d_hspeed, -4, 4) : biebel.d_hspeed;\n        scrCoopSendBossProj(objDustbossatk2, biebel.x, biebel.y, _db2_hx, biebel.d_vspeed, biebel.d_gravity);\n    }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objDustboss_Step_0",
        "PD = point_direction(x, y, objBobo.x, objBobo.y);\nif (y >= ystart)\n{\n    if (objBobo.x > x)",
        "PD = point_direction(x, y, scrCoopBossTgtX(), scrCoopBossTgtY());\nif (y >= ystart)\n{\n    if (scrCoopBossTgtX() > x)"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objDustboss_Step_0",
        "scrSound(1);\n        scrShakeScreen();",
        "scrCoopSendBossProj(objDustbossatk1, x, 396, maxdist, 0, 0);\n        scrSound(1);\n        scrShakeScreen();"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objDustboss_Step_0",
        "instance_create((x - (100 * SCALE)) + random(200 * SCALE), y - (10 * SCALE) - random(250 * SCALE), objDustbossatk3);",
        "var _db3 = instance_create((x - (100 * SCALE)) + random(200 * SCALE), y - (10 * SCALE) - random(250 * SCALE), objDustbossatk3);\n            if (instance_exists(_db3))\n            {\n                scrCoopSendBossProj(objDustbossatk3, _db3.x, _db3.y, _db3.d_hspeed, _db3.d_vspeed, _db3.d_gravity);\n            }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objDustbossatk2_Create_0",
        "move_towards_point(objBobo.x, objBobo.y, 4);",
        "var _db_tx = instance_exists(objDustboss) ? objDustboss.x : x;\nvar _db_ty = instance_exists(objDustboss) ? objDustboss.y : y;\nif (instance_exists(objDustboss))\n{\n    with (objDustboss) { _db_tx = scrCoopBossTgtX(); _db_ty = scrCoopBossTgtY(); }\n}\nelse if (instance_exists(objBobo))\n{\n    _db_tx = objBobo.x; _db_ty = objBobo.y;\n}\nmove_towards_point(_db_tx, _db_ty, 4);"
    );

    // --- Murk (rm_8_205 cauldron Boss) ---
    group.QueuePrepend("gml_Object_objMurk_Alarm_5", "if (scrCoopIsBossPuppet()) { exit; }\n");
    group.QueuePrepend("gml_Object_objMurk_Alarm_10", "if (scrCoopIsBossPuppet()) { alarmSet(10, 120); exit; }\n");
    group.QueuePrepend("gml_Object_objMurk_Alarm_11", "if (scrCoopIsBossPuppet()) { exit; }\n");
    group.QueueAppend("gml_Object_objMurk_Alarm_11", "\nif (LIVE) { coop_murk_intro_done = true; scrCoopSendBossSnapshotNow(true, 1); }\n");
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objMurk_Step_0",
        "if (objBobo.x < 586)",
        "if (scrCoopBossTgtX() < 586)"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objMurk_Step_0",
        "b.speed = b.ALL_MULT * (bspd - random(3));",
        "b.speed = b.ALL_MULT * (bspd - random(3));\n                        scrCoopSendBossProj(objMurkShot, b.x, b.y, b.hspeed, b.vspeed, b.gravity);"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objMurk_Step_0",
        "b.vspeed -= 2;\n                        b.hspeed *= 1.1;",
        "b.vspeed -= 2;\n                        b.hspeed *= 1.1;\n                        scrCoopSendBossProj(objMurkShot, b.x, b.y, b.hspeed, b.vspeed, b.gravity);"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objMurk_Step_0",
        "scrShakeScreen(0.5);\n        }\n    }\n    wiggle_a += (global.DELTA * 1);",
        "scrShakeScreen(0.5);\n        }\n        scrCoopLockDeadMurkMotion();\n        exit;\n    }\n    wiggle_a += (global.DELTA * 1);"
    );
    group.QueuePrepend("gml_Object_objMurk_Step_0", "if (DEAD && !LIVE) { scrCoopLockDeadMurkMotion(); exit; }\n");

    // --- Blafknoft (rm_9_13 underground rock giant) ---
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBlafknoft_Create_0",
        "mouthAng2 = 0;",
        "mouthAng2 = 0;\nbarfspd = 0;"
    );
    group.QueueAppend(
        "gml_Object_objBlafknoftFoot_Create_0",
        "\nflPdst = 80;\nflPdir = 270;\nAngleOffset = 0;\nYBACKUP = y;\n"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBlafknoft_Step_0",
        "if (CheckAlarm(11) > 0)",
        "if (CheckAlarm(11) > 0 && instance_exists(objBobo))"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBlafknoft_Create_0",
        "if (global.boss[4] == 1)",
        "if (global.boss[4] == 1 && (!variable_global_exists(\"coop_force_spawning_boss\") || !global.coop_force_spawning_boss))"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBlafknoft_Create_0",
        "scrForceBoboWalkToX(1252);",
        "if (!variable_global_exists(\"coop_force_spawning_boss\") || !global.coop_force_spawning_boss)\n    {\n        scrForceBoboWalkToX(1252);\n    }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBlafknoft_Step_0",
        "var tt = instance_create(ox, oy, objBKbigRock);\n                with (tt)\n                {\n                    var ddd = scrBulletAngled(9299, 50, objBobo.x + tt_xoff[ttat], objBobo.y + tt_yoff[ttat], 0, 0, ttgrav);",
        "var _bk_tx = scrCoopBossTgtX();\n                var _bk_ty = scrCoopBossTgtY();\n                var tt = instance_create(ox, oy, objBKbigRock);\n                with (tt)\n                {\n                    var ddd = scrBulletAngled(9299, 50, _bk_tx + tt_xoff[ttat], _bk_ty + tt_yoff[ttat], 0, 0, ttgrav);"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBlafknoft_Step_0",
        "maxHspd = 6;\n                    deltamove_convert();",
        "maxHspd = 6;\n                    scrCoopSendBossProj(objBKbigRock, x, y, hspeed, vspeed, gravity);\n                    deltamove_convert();"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBlafknoft_Step_0",
        "if ((dir == 1 && objBobo.x < x && x > 480) || (dir == -1 && objBobo.x > x && x < 1064))",
        "var _bk_ax = scrCoopBossTgtX();\n    if ((dir == 1 && _bk_ax < x && x > 480) || (dir == -1 && _bk_ax > x && x < 1064))"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBlafknoft_Step_0",
        "UPPP = 66;\n        M = 9.1;\n        UPPPspd = -12;\n        with (foot[1].object_index)\n        {\n            y = YBACKUP;\n        }",
        "UPPP = 66;\n        ANGLE = 0;\n        M = 9.1;\n        UPPPspd = -12;\n        scrCoopSnapBlafknoftFeetCohesive(1);"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBlafknoft_Step_0",
        "d_gravity = 0.5;\n        M = 5;\n        angleSpd = 0;\n        d_vspeed = UPPPspd;",
        "ANGLE = ((ANGLE mod 360) + 360) mod 360;\n        d_gravity = 0.5;\n        M = 5;\n        angleSpd = 0;\n        d_vspeed = UPPPspd;"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBlafknoft_Step_0",
        "d_vspeed = 0;\n        d_gravity = 0;\n        for (i = 1; i <= 4; i += 1)\n        {\n            with (foot[i])\n            {\n                with (TARGET)\n                {\n                    scrBK_ConnectToPath(FOOT.x, FOOT.y);\n                    image_angle = 90 + scrBK_pathAngle();\n                    path_position = path_get_nearest_pos(objBKpath.mypath, x, y);\n                }\n                x = TARGET.x;\n                y = TARGET.y;\n                ANGLE = TARGET.image_angle;\n                oldX = x;\n                oldY = y;\n                targX = x;\n                targY = y;\n                targAng = ANGLE;\n                oldAng = ANGLE;\n            }\n        }",
        "d_vspeed = 0;\n        d_gravity = 0;\n        scrCoopSnapBlafknoftFeetCohesive(1);"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBlafknoft_Step_0",
        "else if (TURN_AMMO == 0 && M == 1 && ((goToCenter == 1 && SPECIALMOVE2DO == 1 && ((jumpFromCeiling && y < 500) || (!jumpFromCeiling && y > 500))) || (DEAD == 1 && y > 500)) && (x > 680 && x < 800))",
        "else if (TURN_AMMO == 0 && M == 1 && ((goToCenter == 1 && SPECIALMOVE2DO == 1 && ((jumpFromCeiling && y < 500) || (!jumpFromCeiling && y > 820 && abs(angle_difference(ANGLE, 0)) < 40))) || (DEAD == 1 && y > 820 && abs(angle_difference(ANGLE, 0)) < 40)) && (x > 680 && x < 800))"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBlafknoft_Alarm_6",
        "if ((x > 640 && x < 880) && y > 500)\n    {\n        ANGRY = 0;\n        scrSound(3);\n        M = 7;\n        UPPPspd = 12;",
        "if ((x > 640 && x < 880) && y > 820 && abs(angle_difference(ANGLE, 0)) < 40)\n    {\n        ANGRY = 0;\n        scrSound(3);\n        UPPP = 66;\n        ANGLE = 0;\n        scrCoopSnapBlafknoftFeetCohesive(1);\n        y = 878;\n        M = 7;\n        UPPPspd = 12;"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBlafknoft_Collision_objBlock1",
        "if (M == 5)",
        "if (M == 5 && (y < 680 || d_vspeed < 0)) { exit; }\nif (M == 5)"
    );
    group.QueuePrepend(
        "gml_Object_objBlafknoft_Alarm_0",
        "if (scrCoopIsBossPuppet())\n{\n    img[1] = (img[1] + 1) mod 4;\n    alarmSet(0, (prepBlaf > 0) ? 6 : 8);\n    if (M == 9.2 || (M == 9.1 && mouthAng1 > 20))\n    {\n        var _pwox = x + lengthdir_x(100, ANGLE + 90) + lengthdir_x(dir * 150, ANGLE);\n        var _pwoy = y + lengthdir_y(100, ANGLE + 90) + lengthdir_y(dir * 150, ANGLE);\n        instance_create(_pwox, _pwoy, objBlafknoftWave);\n    }\n    exit;\n}\n"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBlafknoft_Alarm_0",
        "var tt = instance_create(ox + lengthdir_x(80, current_time * 33), oy + lengthdir_y(55, current_time * 13), objBKbigRock);\n                with (tt)\n                {\n                    image_xscale *= 0.5;\n                    image_yscale *= 0.5;\n                    var ddd = scrBulletAngled(1999, 50, objBobo.x + lengthdir_x(80, current_time * 34), objBobo.y + lengthdir_x(200, current_time * 88), 0, 0, ttgrav);",
        "var _bka_tx = scrCoopBossTgtX();\n                var _bka_ty = scrCoopBossTgtY();\n                var tt = instance_create(ox + lengthdir_x(80, current_time * 33), oy + lengthdir_y(55, current_time * 13), objBKbigRock);\n                with (tt)\n                {\n                    image_xscale *= 0.5;\n                    image_yscale *= 0.5;\n                    var ddd = scrBulletAngled(1999, 50, _bka_tx + lengthdir_x(80, current_time * 34), _bka_ty + lengthdir_x(200, current_time * 88), 0, 0, ttgrav);"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBlafknoft_Alarm_0",
        "maxHspd = 8;\n                    deltamove_convert();",
        "maxHspd = 8;\n                    scrCoopSendBossProj(objBKbigRock, x, y, hspeed, vspeed, gravity);\n                    deltamove_convert();"
    );
    group.QueuePrepend("gml_Object_objBlafknoft_Alarm_1", "if (scrCoopIsBossPuppet()) { exit; }\n");
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBlafknoft_Alarm_1",
        "scrBossRunTimerStart();",
        "coop_bk_intro_ms = current_time;\n    coop_bk_intro_played = true;\n    scrBossRunTimerStart();"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBlafknoft_Alarm_3",
        "scrMusicEvent(762);",
        "if (audio_is_playing(764))\n{\n    audio_stop_sound(764);\n}\nif (global.music_event != 1 || global.music_event_song_playing != 762 || global.music_event_id == -1 || !audio_is_playing(global.music_event_id))\n{\n    scrMusicEvent(762);\n}"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrDayOne4_objBlafknoftWave_objBlafknoftWaveCollider2_1",
        "if (!CreatedBigRock)",
        "var _coop_bk_wave_pup = false;\n    if (instance_exists(objBlafknoft))\n    {\n        with (objBlafknoft)\n        {\n            if (scrCoopIsBossPuppet())\n            {\n                _coop_bk_wave_pup = true;\n            }\n        }\n    }\n    if (_coop_bk_wave_pup)\n    {\n        CreatedBigRock = true;\n    }\n    if (!CreatedBigRock)"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrDayOne4_objBlafknoftWave_objBlafknoftWaveCollider2_1",
        "if (trep > 0)",
        "if (variable_global_exists(\"coop_mode\") && global.coop_mode != 0 && instance_number(objBKbigRock) >= 12)\n                {\n                    trep = 0;\n                }\n                if (trep > 0)"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrDayOne4_objBlafknoftWave_objBlafknoftWaveCollider2_1",
        "with (t)\n                        {\n                            deltamove_convert();\n                        }",
        "if (variable_global_exists(\"coop_mode\") && global.coop_mode != 0)\n                        {\n                            scrCoopSendBossProj(objBKbigRock, t.x, t.y, t.hspeed, t.vspeed, smallrx ? 10.25 : 20.25);\n                        }\n                        with (t)\n                        {\n                            deltamove_convert();\n                        }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrDayOne4_objBlafknoftWave_objBlafknoftWaveCollider2_1",
        "if (!scrSoundIsPlaying(14))",
        "if (!scrSoundIsPlaying(14) && scrCoopAllowWaveWallSfx14())"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrSound",
        "var sndID = audio_play_sound(SND, 15, arg[1]);\n    audio_sound_gain(sndID, audio_sound_get_gain(sndID) * global.lastsoundvolume * global.OPTIONS_AUDIO_GAIN[2], 0);\n    audio_sound_pitch(sndID, global.lastsoundpitch);\n    return sndID;",
        "if (!scrCoopAudioRadarAllowSfx(SND, arg[1], object_index))\n    {\n        return scrCoopAudioRadarGetFallbackInst(SND);\n    }\n    var sndID = audio_play_sound(SND, 15, arg[1]);\n    audio_sound_gain(sndID, audio_sound_get_gain(sndID) * global.lastsoundvolume * global.OPTIONS_AUDIO_GAIN[2], 0);\n    audio_sound_pitch(sndID, global.lastsoundpitch);\n    scrCoopAudioRadarOnSfx(SND, sndID, object_index);\n    return sndID;"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrSoundSpec",
        "var sndID = audio_play_sound(arg[0], arg[3], arg[1]);\n    audio_sound_gain(sndID, global.lastsoundvolume * global.OPTIONS_AUDIO_GAIN[2], 0);\n    return sndID;",
        "if (!scrCoopAudioRadarAllowSfx(arg[0], arg[1], object_index))\n    {\n        return scrCoopAudioRadarGetFallbackInst(arg[0]);\n    }\n    var sndID = audio_play_sound(arg[0], arg[3], arg[1]);\n    audio_sound_gain(sndID, global.lastsoundvolume * global.OPTIONS_AUDIO_GAIN[2], 0);\n    scrCoopAudioRadarOnSfx(arg[0], sndID, object_index);\n    return sndID;"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrSoundSpecDist",
        "if (vol >= 1)\n        {\n            vol = 1;\n        }",
        "if (vol >= 1)\n        {\n            vol = 1;\n        }\n        if (!scrCoopAudioRadarAllowSfx(arg[0], 0, object_index))\n        {\n            return scrCoopAudioRadarGetFallbackInst(arg[0]);\n        }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrSoundSpecDist",
        "scrSoundGain(tSND, vol * arg[1], 0);\n        return tSND;",
        "scrSoundGain(tSND, vol * arg[1], 0);\n        scrCoopAudioRadarOnSfx(arg[0], tSND, object_index);\n        return tSND;"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrSoundSpecPitch",
        "sndID = audio_play_sound(arg[0], 15, arg[1]);\n    audio_sound_gain(sndID, global.lastsoundvolume * global.OPTIONS_AUDIO_GAIN[2], 0);\n    audio_sound_pitch(sndID, global.lastsoundpitch);\n    return sndID;",
        "if (!scrCoopAudioRadarAllowSfx(arg[0], arg[1], object_index))\n    {\n        sndID = scrCoopAudioRadarGetFallbackInst(arg[0]);\n        return sndID;\n    }\n    sndID = audio_play_sound(arg[0], 15, arg[1]);\n    audio_sound_gain(sndID, global.lastsoundvolume * global.OPTIONS_AUDIO_GAIN[2], 0);\n    audio_sound_pitch(sndID, global.lastsoundpitch);\n    scrCoopAudioRadarOnSfx(arg[0], sndID, object_index);\n    return sndID;"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrSoundSpecPitch1",
        "sndID = audio_play_sound(arg[0], 15, arg[1]);\n    audio_sound_gain(sndID, global.lastsoundvolume * global.OPTIONS_AUDIO_GAIN[2], 0);\n    audio_sound_pitch(sndID, global.lastsoundpitch);\n    return sndID;",
        "if (!scrCoopAudioRadarAllowSfx(arg[0], arg[1], object_index))\n    {\n        sndID = scrCoopAudioRadarGetFallbackInst(arg[0]);\n        return sndID;\n    }\n    sndID = audio_play_sound(arg[0], 15, arg[1]);\n    audio_sound_gain(sndID, global.lastsoundvolume * global.OPTIONS_AUDIO_GAIN[2], 0);\n    audio_sound_pitch(sndID, global.lastsoundpitch);\n    scrCoopAudioRadarOnSfx(arg[0], sndID, object_index);\n    return sndID;"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrSoundSpecControlled",
        "with (objMusic)",
        "var _ar_ctrl_caller = object_index;\n    if (!scrCoopAudioRadarAllowSfx(arg[1], arg[2], _ar_ctrl_caller))\n    {\n        return scrCoopAudioRadarGetFallbackInst(arg[1]);\n    }\n    with (objMusic)"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrSoundSpecControlled",
        "coin_sound_id[coin_sound_at] = audio_play_sound(arg[1], 15, arg[2]);",
        "coin_sound_id[coin_sound_at] = audio_play_sound(arg[1], 15, arg[2]);\n                scrCoopAudioRadarOnSfx(arg[1], coin_sound_id[coin_sound_at], _ar_ctrl_caller);"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrSoundSpecControlled",
        "hit1_sound_id[hit1_sound_at] = audio_play_sound(arg[1], 15, arg[2]);",
        "hit1_sound_id[hit1_sound_at] = audio_play_sound(arg[1], 15, arg[2]);\n                scrCoopAudioRadarOnSfx(arg[1], hit1_sound_id[hit1_sound_at], _ar_ctrl_caller);"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrSoundSpecControlled",
        "any_sound_id[any_sound_at] = audio_play_sound(arg[1], 15, arg[2]);",
        "any_sound_id[any_sound_at] = audio_play_sound(arg[1], 15, arg[2]);\n                scrCoopAudioRadarOnSfx(arg[1], any_sound_id[any_sound_at], _ar_ctrl_caller);"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrMusic",
        "var rtrn = audio_play_sound(arg[0], 100, arg[1]);\n    var tvolmu = audio_sound_get_gain(rtrn);\n    audio_sound_gain(rtrn, tvolmu * global.OPTIONS_AUDIO_GAIN[0], 0);\n    return rtrn;",
        "var _ar_m_prev_song = (arg[0] >= 0 && audio_is_playing(arg[0])) ? arg[0] : -1;\n    var _ar_m_prev_pos = (_ar_m_prev_song >= 0) ? audio_sound_get_track_position(arg[0]) : 0;\n    var rtrn = audio_play_sound(arg[0], 100, arg[1]);\n    var tvolmu = audio_sound_get_gain(rtrn);\n    audio_sound_gain(rtrn, tvolmu * global.OPTIONS_AUDIO_GAIN[0], 0);\n    scrCoopAudioRadarOnBgm(\"scrMusic\", arg[0], arg[1], object_index, _ar_m_prev_song, _ar_m_prev_pos);\n    return rtrn;"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrMusicEvent",
        "if (arg[2] == -1)\n    {\n        arg[2] = 0;\n    }",
        "if (arg[2] == -1)\n    {\n        arg[2] = 0;\n    }\n    var _ar_me_prev_song = (variable_global_exists(\"music_event\") && global.music_event == 1 && variable_global_exists(\"music_event_song_playing\")) ? global.music_event_song_playing : -1;\n    var _ar_me_prev_pos = (_ar_me_prev_song > 0 && variable_global_exists(\"music_event_id\") && global.music_event_id != -1 && audio_is_playing(global.music_event_id)) ? audio_sound_get_track_position(global.music_event_id) : 0;"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrMusicEvent",
        "return global.music_event_id;",
        "scrCoopAudioRadarOnBgm(\"scrMusicEvent\", arg[0], arg[3], object_index, _ar_me_prev_song, _ar_me_prev_pos);\n        return global.music_event_id;"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrMusicEvent",
        "with (objMusic)\n            {\n                scrWorldGetOdio();\n            }",
        "with (objMusic)\n            {\n                scrWorldGetOdio();\n            }\n        scrCoopAudioRadarOnBgm(\"scrMusicEvent\", arg[0], 0, object_index, _ar_me_prev_song, _ar_me_prev_pos);"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBlafknoft_Alarm_1",
        "scrBossInitialize(Hp[2], Hp[1]);",
        "objBlafknoft.INTRODUCTION = true;\n        scrBossInitialize(Hp[2], Hp[1]);"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBlafknoft_Alarm_1",
        "scrBossCameraCreate();",
        "scrBossCameraCreate();\n    scrCoopSendBossSnapshotNow(true, 1);"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBlafknoft_Alarm_4",
        "if ((x > 700 && dir == 1 && y < (objBobo.y - 16)) || (objBobo.x < x && dir == 1) || (objBobo.x > x && dir == -1) || (x < 700 && dir == -1 && y < (objBobo.y - 16)))",
        "var _bk4_tx = scrCoopBossTgtX();\nvar _bk4_ty = scrCoopBossTgtY();\nif (!DEAD && ((x > 700 && dir == 1 && y < (_bk4_ty - 16)) || (_bk4_tx < x && dir == 1) || (_bk4_tx > x && dir == -1) || (x < 700 && dir == -1 && y < (_bk4_ty - 16))))"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBlafknoft_Alarm_4",
        "if (M == 0 && x == xprevious)",
        "if (M == 0 && (DEAD || x == xprevious))"
    );
    foreach (string bkAiAlarm in new[] {
        "gml_Object_objBlafknoft_Alarm_2",
        "gml_Object_objBlafknoft_Alarm_3",
        "gml_Object_objBlafknoft_Alarm_4",
        "gml_Object_objBlafknoft_Alarm_5",
        "gml_Object_objBlafknoft_Alarm_6",
        "gml_Object_objBlafknoft_Alarm_7",
        "gml_Object_objBlafknoft_Alarm_9",
        "gml_Object_objBlafknoft_Collision_objBlock1"
    })
    {
        group.QueuePrepend(bkAiAlarm, "if (scrCoopIsBossPuppet()) { exit; }\n");
    }
    group.QueuePrepend("gml_Object_objBlafknoft_Alarm_10", "if (scrCoopIsBossPuppet()) { alarmSet(10, 120); exit; }\n");
    group.QueuePrepend(
        "gml_Object_objBlafknoft_Destroy_0",
        "if (variable_instance_exists(id, \"SPITOUTBOBO\") && SPITOUTBOBO && instance_exists(objBobo) && (!variable_global_exists(\"coop_downed\") || !global.coop_downed))\n{\n    SPITOUTBOBO = false;\n    objBobo.visible = true;\n}\n"
    );
    group.QueuePrepend(
        "gml_Object_objBlafknoftFoot_Step_0",
        "if (instance_exists(objBlafknoft))\n{\n    var _bkf_pup = false;\n    with (objBlafknoft) { _bkf_pup = scrCoopIsBossPuppet(); }\n    if (_bkf_pup) { exit; }\n}\n"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrBKhpDown",
        "if (Hp[1] <= 0 && objBlafknoft.DEAD == false && objBobo.visible == true && instance_number(objBlafknoftSharkATK) == 0 && objBlafknoft.M < 7)",
        "if (Hp[1] <= 0 && objBlafknoft.DEAD == false && objBobo.visible == true && instance_number(objBlafknoftSharkATK) == 0 && (objBlafknoft.M < 7 || objBlafknoft.M >= 9))"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrBKhpDown",
        "image_index = round((1 - (Hp[1] / Hp[2])) * 4);\n    if (image_index > 4)\n    {\n        image_index = 4;\n    }",
        "image_index = clamp(round((1 - (Hp[1] / max(1, Hp[2]))) * 4), 0, 4);"
    );
    group.QueueAppend(
        "gml_Object_objBKrock_Step_0",
        "\nimage_index = clamp(round(image_index), 0, 4);\nscrCoopClampBlafknoftRockScale();\n"
    );
    group.QueueTrimmedLinesFindReplace("gml_GlobalScript_scrDrawBKhead", "with (objBKrock)", "scrCoopSyncBlafknoftRockPose();\n    with (objBKrock)");
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrDrawBKhead",
        "if (!other.DEAD)",
        "if ((!other.DEAD || instance_exists(objDSblafknoftImplode)) && XSCALE > 0.01 && image_yscale > 0.01)"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrDrawBKhead",
        "draw_sprite_ext(sprite_index, image_index, x, y, image_xscale * XSCALE, image_yscale, image_angle, image_blend, image_alpha);",
        "image_index = clamp(round(image_index), 0, 4);\n            draw_sprite_ext(sprite_index, image_index, x, y, image_xscale * XSCALE, image_yscale, image_angle, image_blend, image_alpha);"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrBKhpDown",
        "var imgprev = image_index;",
        "var _coop_restore_bvis = false;\n    var imgprev = image_index;"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrBKhpDown",
        "objBlafknoft.HPdown01 = 1 - (Hp[1] / Hp[2]);",
        "objBlafknoft.HPdown01 = 1 - (Hp[1] / Hp[2]);\n        if (variable_global_exists(\"coop_downed\") && global.coop_downed && instance_exists(objBobo) && !objBobo.visible && !objBlafknoft.SPITOUTBOBO)\n        {\n            objBobo.visible = true;\n            _coop_restore_bvis = true;\n        }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrBKhpDown",
        "scrBossRunTimerStop();",
        "if (_coop_restore_bvis && instance_exists(objBobo)) { objBobo.visible = false; _coop_restore_bvis = false; }\n            scrBossRunTimerStop();\n            objBlafknoft.coop_bk_imploded = true;\n            scrCoopOnBlafknoftLethalTransition();\n            scrCoopSendBossSnapshotNow(true, 0);"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrBKhpDown",
        "if (image_index != imgprev)",
        "if (_coop_restore_bvis && instance_exists(objBobo)) { objBobo.visible = false; }\n    if (image_index != imgprev)"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrBKhpDown",
        "alarmSet(1, 88);",
        "alarmSet(1, 88);\n                    scrCoopOnBlafknoftRockCracked();"
    );
    group.QueuePrepend(
        "gml_Object_objBKrock_Collision_parBoboAtk",
        "if (other.object_index == obj_coop_atk_dummy || (variable_instance_exists(other, \"coop_is_dummy\") && other.coop_is_dummy))\n{\n    other.x = -99999;\n    other.y = -99999;\n    exit;\n}\nif (variable_instance_exists(other, \"coop_is_remote\") && other.coop_is_remote)\n{\n    with (other) { plop = 1; instance_destroy(); }\n    exit;\n}\n"
    );
    group.QueuePrepend(
        "gml_Object_objBKrock_Collision_objBlioneSlash",
        "if (instance_exists(objBlafknoft))\n{\n    var _bks_pup = false;\n    with (objBlafknoft) { _bks_pup = scrCoopIsBossPuppet(); }\n    if (_bks_pup)\n    {\n        if (other.mask_index != sprNothing)\n        {\n            scrParticle(other.x + (other.image_xscale * 32), other.y, 39, 8);\n            other.mask_index = sprNothing;\n            scrSoundSpecPitch1(37, false, 0.5 - random(0.1), 1 - random(0.1));\n        }\n        exit;\n    }\n}\n"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBKrock_Collision_objBlioneSlash",
        "scrBKhpDown();",
        "scrBKhpDown();\n    if (instance_exists(objBossHP)) { scrBossHPupdate(); }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBossHP_Step_0",
        "if (objBlafknoft.DEAD)\n                {\n                    with (objLightNshader)\n                    {\n                        RGB_r2 = 0.6;\n                        RGB_g2 = 0.7;\n                        RGB_b2 = 0.8;\n                    }\n                }",
        "if (objBlafknoft.DEAD)\n                {\n                    scrCoopApplyBlafknoftDeathLighting();\n                }"
    );
    group.QueueAppend(
        "gml_Object_objDSblafknoftImplode_Create_0",
        "\ncoop_implode_start_ms = current_time;\n"
    );
    group.QueueAppend(
        "gml_Object_objDSblafknoftImplode_Step_0",
        "\nscrCoopTickBlafknoftImplode();\n"
    );
    group.QueueAppend(
        "gml_Object_objSpierBlione2_blafknoft_Step_0",
        "\nscrCoopTickSpierBlionePostBlafknoft();\n"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objSpierBlione2_blafknoft_Alarm_11",
        "INTRO = 101;",
        "if (scrCoopDeferSpierBlionePostBlafknoftTalk()) { exit; }\n        INTRO = 101;"
    );

    // --- Safe Boss Camera Zoom Out & Breevis / Knevis (rm_18_404) ---
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrBossCameraZoomOut",
        "objBossCameraV2.ZOOM_OUT = arg0;",
        "if (!instance_exists(objBossCameraV2))\n    {\n        return 0;\n    }\n    objBossCameraV2.ZOOM_OUT = arg0;"
    );
    group.QueuePrepend(
        "gml_Object_objKnevis_Destroy_0",
        "if (scrSoundIsPlaying(3)) { scrSoundStop(3); }\nif (variable_global_exists(\"coop_silent_boss_cleanup\") && global.coop_silent_boss_cleanup)\n{\n    with (parKnevis) { instance_destroy(); }\n    with (objKnevisMask) { instance_destroy(); }\n    with (objKnevisLimb) { instance_destroy(); }\n    with (objKnevisTand) { instance_destroy(); }\n    with (objKnevisSuckin) { instance_destroy(); }\n    if (instance_exists(objKnevisUltraSuck)) { with (objKnevisUltraSuck) { instance_destroy(); } }\n    if (instance_exists(objKnevisWaste)) { with (objKnevisWaste) { instance_destroy(); } }\n    global.game_speed = 1;\n    exit;\n}\n"
    );
    group.QueuePrepend("gml_Object_objKnevis_Alarm_0", "if (scrCoopIsBossPuppet()) { exit; }\n");
    group.QueuePrepend("gml_Object_objKnevis_Alarm_1", "if (scrCoopIsBossPuppet()) { alarmSet(1, 12); exit; }\n");
    group.QueuePrepend("gml_Object_objKnevis_Alarm_2", "if (scrCoopIsBossPuppet()) { exit; }\n");
    group.QueuePrepend("gml_Object_objKnevis_Alarm_4", "if (scrCoopIsBossPuppet()) { exit; }\n");
    group.QueuePrepend("gml_Object_objKnevis_Alarm_5", "if (scrCoopIsBossPuppet()) { exit; }\n");
    group.QueuePrepend("gml_Object_objKnevis_Alarm_11", "if (scrCoopIsBossPuppet()) { alarmSet(11, 60); exit; }\n");
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objKnevis_Alarm_2",
        "var dir = point_direction(room_width * 0.5, room_height * 0.5, objBobo.x, objBobo.y);",
        "var _kn2_tx = scrCoopBossTgtX();\nvar _kn2_ty = scrCoopBossTgtY();\nvar dir = point_direction(room_width * 0.5, room_height * 0.5, _kn2_tx, _kn2_ty);"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objKnevis_Alarm_2",
        "direction = point_direction(x, y, objBobo.x, objBobo.y);",
        "direction = point_direction(x, y, _kn2_tx, _kn2_ty);"
    );
    group.QueueAppend("gml_Object_objKnevis_Alarm_2", "\nscrCoopSendBossSnapshotNow(true, 1);\n");
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objKnevis_Step_0",
        "targx = objBobo.x;\n        targy = objBobo.y;",
        "targx = scrCoopBossTgtX();\n        targy = scrCoopBossTgtY();"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objKnevis_Step_0",
        "if (distance_to_object(objBobo) > 200)",
        "if (point_distance(x, y, targx, targy) > 200)"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objKnevis_Step_0",
        "var ttargdir = point_direction(tcenterx, tcentery, objBobo.x, objBobo.y);",
        "var ttargdir = point_direction(tcenterx, tcentery, scrCoopBossTgtX(), scrCoopBossTgtY());"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objKnevis_Step_0",
        "escape -= 1;\n                        if (escape <= 0)\n                        {\n                            break;\n                        }\n                    }",
        "escape -= 1;\n                        if (escape <= 0)\n                        {\n                            break;\n                        }\n                    }\n                    cb.d_hspeed = lengthdir_x(cb.d_speed, cb.d_direction);\n                    cb.d_vspeed = lengthdir_y(cb.d_speed, cb.d_direction);\n                    scrCoopSendBossProj(objKnevisWaste, cb.x, cb.y, cb.d_speed, cb.d_direction, cb.SCALE);"
    );
    group.QueuePrepend("gml_Object_objKnevisCreator_Collision_objBobo", "if (scrCoopShouldBlockKnevisCreator()) { exit; }\n");
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objKnevisSuckin_Step_0",
        "else if (image_alpha > 0 && objKnevis.headAng <= 0)\n{\n    image_alpha -= 0.05;\n    suckin = false;\n}",
        "else\n{\n    if (image_alpha > 0) { image_alpha = max(0, image_alpha - 0.05); }\n    suckin = false;\n}"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objKnevisSuckin_Step_0",
        "if (objKnevis.STAGE == 1)",
        "if (scrCoopKnevisSuckinMouthTick(notInSolid) >= 0)\n{\n    exit;\n}\nif (objKnevis.STAGE == 1)"
    );
    group.QueuePrepend(
        "gml_Object_objKnevisSuckin_Step_0",
        "if (!instance_exists(objKnevis)) { audio_sound_gain(sound, 0, 0); instance_destroy(); exit; }\n"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objKnevisUltraSuck_Step_0",
        "    repeat (24)\n    {\n        var tx = 200 + random(1000);\n        var ty = 200 + random(600);\n        if (!collision_rectangle(tx - 60, ty - 60, tx + 60, ty + 60, objBigBubble, false, true))\n        {\n            if (!collision_rectangle(tx - 60, ty - 60, tx + 60, ty + 60, objBobo, false, true))\n            {\n                var t = instance_create(tx, ty, objBigBubble);\n                t.speed = 0.5;\n                t.direction = random(360);\n                with (t)\n                {\n                    deltamove_convert();\n                }\n            }\n        }\n        if (instance_number(objBigBubble) > 30)\n        {\n            break;\n        }\n    }\n    if (obj_exists(584))\n    {\n        with (objKnevis)\n        {\n            OpenMouth = false;\n            ReadyToClose = true;\n            ReadyToOpen = false;\n            speed = 10;\n        }\n    }",
        "    scrCoopOnKnevisUltraShockTrigger();"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objKnevisSuckin_Collision_objBoboGumball",
        "var baldmg = other.dmg;",
        "if (scrCoopOnKnevisSwallowGumball(other)) { exit; }\n        var baldmg = other.dmg;"
    );

    // --- Fnakker Friends / Church MiniBoss Wave Controller (rm_44_395 / rm_45_398) ---
    group.QueuePrepend(
        "gml_Object_objFnakPelvin1_Alarm_1",
        "if (room == rm_44_395 && (instance_exists(objAllFnakkersAreAMiniBossController) || (instance_exists(objFnakkerVriendenCreator) && objFnakkerVriendenCreator.STAGE >= 4)))\n{\n    exit;\n}\n"
    );
    group.QueuePrepend(
        "gml_Object_objFnakkerVriendenCreator_Step_0",
        "if (room == rm_44_395 && instance_exists(objAllFnakkersAreAMiniBossController) && STAGE < 4)\n{\n    STAGE = 4;\n}\n"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objFnakkerVriendenCreator_Step_0",
        "else if (STAGE == 2.5)",
        "else if (STAGE == 2.5 && !instance_exists(objAllFnakkersAreAMiniBossController))"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objFnakkerVriendenCreator_Step_0",
        "if (PARALYZE != -1)\n            {\n                scrCancelAllDialoguesAndChoices();\n                with (PARALYZE)\n                {\n                    instance_destroy();\n                }\n                PARALYZE = -1;",
        "if (PARALYZE != -1)\n            {\n                scrCancelAllDialoguesAndChoices();\n                if (instance_exists(PARALYZE))\n                {\n                    with (PARALYZE)\n                    {\n                        instance_destroy();\n                    }\n                }\n                PARALYZE = -1;"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objFnakkerVriendenCreator_Step_0",
        "if (slab1.x >= 608)\n            {\n                slab1.move = 10;\n                with (objFnakdoorUp)\n                {\n                    if (image_xscale >= 0.9)\n                    {\n                        M = -1;\n                    }\n                }\n                if (PARALYZE != -1)\n                {\n                    with (PARALYZE)\n                    {\n                        instance_destroy();\n                    }\n                    PARALYZE = -1;\n                }\n                STAGE = 9;\n                scrBosskill();\n            }",
        "if (!variable_instance_exists(id, \"slab1\") || !instance_exists(slab1) || slab1.x >= 608)\n            {\n                if (variable_instance_exists(id, \"slab1\") && instance_exists(slab1))\n                {\n                    slab1.move = 10;\n                }\n                with (objFnakdoorUp)\n                {\n                    if (image_xscale >= 0.9)\n                    {\n                        M = -1;\n                    }\n                }\n                if (PARALYZE != -1)\n                {\n                    if (instance_exists(PARALYZE))\n                    {\n                        with (PARALYZE)\n                        {\n                            instance_destroy();\n                        }\n                    }\n                    PARALYZE = -1;\n                }\n                STAGE = 9;\n                scrBosskill();\n            }"
    );
    group.QueuePrepend(
        "gml_Object_objAllFnakkersAreAMiniBossController_Create_0",
        "if (instance_number(objAllFnakkersAreAMiniBossController) > 1) { instance_destroy(); exit; }\n"
    );
    group.QueuePrepend(
        "gml_Object_objAllFnakkersAreAMiniBossController_Step_0",
        "if (variable_global_exists(\"coop_mode\") && global.coop_mode != 0 && !scrCoopAmIBossAuthority(scrCoopGetActualRoom()))\n{\n    if (Hp[1] > 0 && (global.music_event != 1 || global.music_event_song_playing != 667))\n    {\n        scrMusicEvent(667);\n    }\n    with (parFnak) { if (object_index != objFnakSlab1 && object_index != objFnakSlab2) { violent = true; } }\n    exit;\n}\n"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objAllFnakkersAreAMiniBossController_Step_0",
        "fnakHap[i] = fnak[i].Hp[1];",
        "fnakHap[i] = max(0, fnak[i].Hp[1]);"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objAllFnakkersAreAMiniBossController_Step_0",
        "if (HPPP != lastHP)\n{\n    Hp[1] = HPPP;\n    scrBossHPupdate();\n}",
        "if (HPPP != lastHP)\n{\n    Hp[1] = HPPP;\n    scrBossHPupdate();\n    scrCoopSendBossHpSyncNow(id);\n}"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objAllFnakkersAreAMiniBossController_Step_0",
        "if (DEAD >= TOTAL_FNAKKERS)\n{\n    instance_destroy();\n}",
        "if (DEAD >= TOTAL_FNAKKERS)\n{\n    scrCoopOnAllFnakkersMiniBossCleared();\n    instance_destroy();\n}"
    );

    // --- Church Drumcirkel (#12 ChurchFnak, rm_45_398) & Slab Fnakkers (#11 BibFnakkers, rm_42_402 / rm_38_402) ---
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objFnakkerDrumcirkelController_Step_0",
        "        fnak[t].M = 0;\n        viola += fnak[t].violent;",
        "        fnak[t].M = 0;\n        if (room == rm_45_398 && fnak[t].Hp[1] < fnak[t].Hp[2])\n        {\n            fnak[t].violent = true;\n        }\n        viola += fnak[t].violent;"
    );

    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objMiniFnak_Create_0",
        "if ((scrCheckWehaQ(65) > 0 && room != rm_1002_8) || global.bossmode_active)\n{\n    CANCEL_ME = true;\n    instance_destroy();\n    exit;\n}",
        "if ((scrCheckWehaQ(65) > 0 && room != rm_1002_8) || global.bossmode_active || ((room == rm_42_402 || room == rm_38_402) && global.boss[14] && !global.boss[11]))\n{\n    CANCEL_ME = true;\n    instance_destroy();\n    exit;\n}"
    );

    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objMiniFnak_Other_4",
        "    with (objFnakker1)\n    {\n        scrFnakPreDestroy();\n    }",
        "    with (objFnakker1)\n    {\n        if (object_index != objFnakSlab1 && object_index != objFnakSlab2 && !instance_exists(objAllFnakkersAreAMiniBossController))\n        {\n            scrFnakPreDestroy();\n        }\n    }"
    );

    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objDSManageFnakkerCrowd_Other_4",
        "    else if (room == rm_42_402)",
        "    else if (room == rm_42_402 && !instance_exists(objSlabFnakkerBoss) && global.boss[11])"
    );

    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objSlabFnakkerBoss_Create_0",
        "if ((room == rm_42_402 && global.boss[13]) || (room == rm_38_402 && !global.boss[13]))\n{\n    instance_destroy();\n    exit;\n}\nfightSTARTED = false;\nif (!global.boss[13] && global.boss[14])\n{\n    if (global.RVAR[43])\n    {\n        if (scrCheckWehaQ(73) <= 0)\n        {\n            if (!global.RVAR[47])\n            {\n                global.boss[11] = false;\n                global.RVAR[43] = false;\n            }\n        }\n    }\n}\nslabber[0] = -1;\nslabber[1] = -1;\nBOSS_STARTED = false;\nAUTOSAVE = 0;\nif (global.boss[14] && !global.boss[11])\n{\n    AUTOSAVE = 1;\n    with (objFnakker1)\n    {\n        scrFnakPreDestroy();\n    }\n    if (!global.RVAR[43])\n    {\n        slabber[0] = instance_create(304, 328, objFnakSlab1);\n    }\n    if (!global.RVAR[44])\n    {\n        slabber[1] = instance_create(400, 304, objFnakSlab2);\n    }\n    if (slabber[0] != -1 || slabber[1] != -1)\n    {\n        if ((global.RVAR[43] + global.RVAR[44]) < 2)\n        {\n            var HPPP = 0;\n            for (i = 0; i <= 1; i += 1)\n            {\n                if (instance_exists(slabber[i]) && slabber[i] != -1)\n                {\n                    HPPP += slabber[i].Hp[1];\n                }\n            }\n            Hp[2] = HPPP;\n            Hp[1] = HPPP;\n            scrBossInitialize(Hp[2]);\n            BOSS_STARTED = true;\n            scrMusicEvent(667);\n            with (parFnak)\n            {\n                violent = true;\n            }\n        }\n    }\n}",
        "var _coop_force_slab = (variable_global_exists(\"coop_force_spawning_boss\") && global.coop_force_spawning_boss);\nif ((!variable_global_exists(\"coop_force_spawning_boss\") || !global.coop_force_spawning_boss) && ((room == rm_42_402 && global.boss[13]) || (room == rm_38_402 && !global.boss[13])))\n{\n    instance_destroy();\n    exit;\n}\nfightSTARTED = false;\nif (!_coop_force_slab && !global.boss[13] && global.boss[14])\n{\n    if (global.RVAR[43])\n    {\n        if (scrCheckWehaQ(73) <= 0)\n        {\n            if (!global.RVAR[47])\n            {\n                global.boss[11] = false;\n                global.RVAR[43] = false;\n            }\n        }\n    }\n}\nslabber[0] = -1;\nslabber[1] = -1;\nBOSS_STARTED = false;\nAUTOSAVE = 0;\nif (_coop_force_slab || (global.boss[14] && !global.boss[11]))\n{\n    AUTOSAVE = _coop_force_slab ? 2 : 1;\n    with (objFnakker1)\n    {\n        scrFnakPreDestroy();\n    }\n    if (_coop_force_slab || !global.RVAR[43])\n    {\n        slabber[0] = instance_exists(objFnakSlab1) ? instance_find(objFnakSlab1, 0) : instance_create(304, 328, objFnakSlab1);\n    }\n    if (_coop_force_slab || !global.RVAR[44])\n    {\n        slabber[1] = instance_exists(objFnakSlab2) ? instance_find(objFnakSlab2, 0) : instance_create(400, 304, objFnakSlab2);\n    }\n    if (slabber[0] != -1 || slabber[1] != -1)\n    {\n        if (_coop_force_slab || (global.RVAR[43] + global.RVAR[44]) < 2)\n        {\n            var HPPP = 0;\n            for (i = 0; i <= 1; i += 1)\n            {\n                if (instance_exists(slabber[i]) && slabber[i] != -1)\n                {\n                    HPPP += max(0, slabber[i].Hp[1]);\n                }\n            }\n            Hp[2] = max(1, HPPP);\n            Hp[1] = Hp[2];\n            scrBossInitialize(Hp[2]);\n            var _slab_scale = Hp[2] / max(1, HPPP);\n            if (_slab_scale > 1.01)\n            {\n                var _scaled_hppp = 0;\n                for (i = 0; i <= 1; i += 1)\n                {\n                    if (instance_exists(slabber[i]) && slabber[i] != -1)\n                    {\n                        if (!variable_instance_exists(slabber[i], \"coop_hp_scaled\") || !slabber[i].coop_hp_scaled)\n                        {\n                            slabber[i].Hp[2] = max(1, round(slabber[i].Hp[2] * _slab_scale));\n                            slabber[i].Hp[1] = max(1, round(slabber[i].Hp[1] * _slab_scale));\n                            slabber[i].coop_hp_scaled = true;\n                        }\n                        _scaled_hppp += max(0, slabber[i].Hp[1]);\n                    }\n                }\n                if (_scaled_hppp > 0)\n                {\n                    Hp[2] = _scaled_hppp;\n                    Hp[1] = _scaled_hppp;\n                    scrBossHPupdate();\n                }\n            }\n            BOSS_STARTED = true;\n            if (_coop_force_slab)\n            {\n                fightSTARTED = true;\n            }\n            scrMusicEvent(667);\n            with (parFnak)\n            {\n                violent = true;\n            }\n        }\n    }\n}"
    );

    group.QueuePrepend(
        "gml_Object_objSlabFnakkerBoss_Step_0",
        "if (variable_global_exists(\"coop_mode\") && global.coop_mode != 0 && !scrCoopAmIBossAuthority(scrCoopGetActualRoom()))\n{\n    if (BOSS_STARTED)\n    {\n        scrBoboDontLeaveMapOnAccident();\n        if (fightSTARTED)\n        {\n            with (parFnak) { violent = true; }\n        }\n    }\n    exit;\n}\n"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objSlabFnakkerBoss_Step_0",
        "            Hp[1] = HPPP;\n            scrBossHPupdate();",
        "            var _prev_sfb_hp = Hp[1];\n            Hp[1] = max(0, HPPP);\n            scrBossHPupdate();\n            if (variable_global_exists(\"coop_mode\") && global.coop_mode != 0 && Hp[1] != _prev_sfb_hp)\n            {\n                scrCoopSendBossHpSyncNow(id);\n            }"
    );

    // --- Side Boss Bram Sparring Fight (objBramFight, rm_11_8) ---
    group.QueuePrepend(
        "gml_Object_objBramFight_Destroy_0",
        "if (variable_global_exists(\"coop_silent_boss_cleanup\") && global.coop_silent_boss_cleanup)\n{\n    if (DustWall != -1 && instance_exists(DustWall)) { with (DustWall) { instance_destroy(); } }\n    exit;\n}\n"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBramFight_Step_2",
        "if (instance_number(objDSboboCantDie))\n{\n    if (objDSboboCantDie.DEAD)\n    {",
        "if (scrCoopIsBossPuppet())\n{\n    scrCoopPuppetStepBoss();\n    exit;\n}\nscrCoopOnBossAuthorityStep();\nif (instance_number(objDSboboCantDie))\n{\n    if (objDSboboCantDie.DEAD && !scrCoopHasStandingBramPeer())\n    {"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBramFight_Step_2",
        "wspeedM = 2;\n    pd = point_direction(x, y, objBobo.x, objBobo.y);",
        "var _coop_btx = scrCoopBossTgtX();\n    var _coop_bty = scrCoopBossTgtY();\n    wspeedM = 2;\n    pd = point_direction(x, y, _coop_btx, _coop_bty);"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBramFight_Step_2",
        "if (objBobo.x < (x - 50))\n    {\n        FIGHT_dir = -1;\n    }\n    if (objBobo.x > (x + 50))\n    {\n        FIGHT_dir = 1;\n    }\n    var checkX = objBobo.x - (FIGHT_dir * prefDist);\n    if (checkX > 64 && checkX < 555)\n    {\n        WalkToX = objBobo.x - (FIGHT_dir * prefDist);\n    }\n    else\n    {\n        WalkToX = objBobo.x + (FIGHT_dir * prefDist);\n    }",
        "if (_coop_btx < (x - 50))\n    {\n        FIGHT_dir = -1;\n    }\n    if (_coop_btx > (x + 50))\n    {\n        FIGHT_dir = 1;\n    }\n    var checkX = _coop_btx - (FIGHT_dir * prefDist);\n    if (checkX > 64 && checkX < 555)\n    {\n        WalkToX = _coop_btx - (FIGHT_dir * prefDist);\n    }\n    else\n    {\n        WalkToX = _coop_btx + (FIGHT_dir * prefDist);\n    }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBramFight_Step_2",
        "var myTargX = objBobo.x;\n    var myTargY = objBobo.y;",
        "var myTargX = _coop_btx;\n    var myTargY = _coop_bty;"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBramFight_Step_2",
        "}\n                }\n                iShot = -1;\n                alarmSet(2, alrm2_default);",
        "scrCoopSendBossProj(objEnemyGumball, x, y, hspeed, vspeed, (cluster > 0) ? (1 + image_blend) : 0);\n                    }\n                }\n                iShot = -1;\n                alarmSet(2, alrm2_default);"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBramFight_Step_2",
        "scrEatItem();\n                FIGHT_heal_cooldown = 200;",
        "scrEatItem();\n                FIGHT_heal_cooldown = 200;\n                scrCoopSendBossHpSyncNow(id);"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrChangeToWum1",
        "wum.dir = dir;\n    wum.Hp[1] = Hp[1];",
        "wum.dir = dir;\n    if (wum.object_index == objBramFight)\n    {\n        wum.Hp[1] = wum.Hp[2];\n        if (instance_exists(objBossHP)) { with (wum) { scrBossHPupdate(); } }\n    }\n    else\n    {\n        wum.Hp[1] = Hp[1];\n    }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrWumHurt",
        "Hp[1] -= arg[3];\n    if (arg[4])",
        "Hp[1] -= arg[3];\n    if (object_index == objBramFight)\n    {\n        if (instance_exists(objBossHP)) { scrBossHPupdate(); }\n        scrCoopSendBossHpSyncNow(id);\n    }\n    if (arg[4])"
    );

    // --- Final Boss Bankkrent Phase 1 (rm_39_402, bkind=13) & Phase 2 (rm_1002_8, bkind=12) ---
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrBankkrent2Warp",
        "var x_to = arg0;\n    var y_to = arg1;\n    if (Warp <= 0)",
        "if (scrCoopIsBankkrent2Puppet())\n    {\n        if (instance_exists(objBankkrent) && variable_instance_exists(objBankkrent, \"coop_bk_net_warping\") && objBankkrent.coop_bk_net_warping)\n        {\n            Warp_busy = true;\n            return false;\n        }\n        Warp = 0;\n        Warp_busy = false;\n        return true;\n    }\n    var x_to = arg0;\n    var y_to = arg1;\n    if (Warp <= 0)"
    );
    group.QueueAppend("gml_Object_objBankkrent_Step_0", "\nscrCoopSyncRemoteBankkrentBody();\n");
    group.QueuePrepend("gml_Object_objBankkrent_Alarm_11", "if (scrCoopShouldSuppressBankkrentBlink()) { alarmSet(11, 30); exit; }\n");
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrDayOne5_objBankkrentBossController_EndStep",
        "with (objBankkrent)\n                {\n                    LookTarget = objBobo.id;\n                    mouth_img = 4;",
        "with (objBankkrent)\n                {\n                    LookTarget = scrCoopAnyLivingTargetInst();\n                    mouth_img = 4;"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrDayOne5_objBankkrentBossController_EndStep",
        "if (irandom(100) == 1)\n                {\n                    objBankkrent.LookTarget = objBobo.id;",
        "if (!scrCoopShouldSuppressBankkrentP1Ai() && irandom(100) == 1)\n                {\n                    objBankkrent.LookTarget = scrCoopAnyLivingTargetInst();"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrDayOne5_objBankkrentBossController_EndStep",
        "if (!Explobol)\n                            {\n                                with (objBankkrent)\n                                {\n                                    LookTarget = objBobo.id;\n                                }\n                            }",
        "if (!Explobol)\n                            {\n                                with (objBankkrent)\n                                {\n                                    LookTarget = scrCoopAnyLivingTargetInst();\n                                }\n                            }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrDayOne5_objBankkrentBossController_EndStep",
        "STAGE = 1;\n                            objBankkrent.LookTarget = objBobo.id;",
        "STAGE = 1;\n                            objBankkrent.LookTarget = scrCoopAnyLivingTargetInst();"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrDayOne5_objBankkrentBossController_EndStep",
        "VAR2 += 1;\n                    scrBankkrentMove(MOV);",
        "VAR2 += 1;\n                    scrBankkrentMove(MOV);\n                    scrCoopSendBossSnapshotNow(0, 0);"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrDayOne2_objBankkrentBossController_Step_3",
        "var AtkId = id;\n                        if (other.BOSS_FASE == 1 || other.BOBOFIELD == other.BANKFIELD)",
        "if (!scrCoopFilterBankkrentEyeAtk(id)) { continue; }\n                        var AtkId = id;\n                        if (other.BOSS_FASE == 1 || other.BOBOFIELD == other.BANKFIELD)"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrDayOne2_objBankkrentBossController_Step_3",
        "scrEnemyGetHit(id, AtkId);",
        "scrEnemyGetHit(id, AtkId);\n                                if (scrCoopIsBossPuppet() && Hp[1] < 1) { Hp[1] = 1; }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentBossController_Step_0",
        "if (Warp == 1)\n{\n    with (objBankkrent)",
        "if (Warp == 1 && scrCoopShouldSuppressBankkrentP1Ai())\n{\n    Warp = 0;\n}\nif (Warp == 1)\n{\n    with (objBankkrent)"
    );
    group.QueuePrepend(
        "gml_Object_objBankkrentBossController_Step_0",
        "if (room == rm_39_402 && !instance_exists(objBankkrentDefinitivePhase1Controller)) { if (scrCoopIsBossPuppet()) { scrCoopPuppetStepBoss(); } else { scrCoopOnBossAuthorityStep(); } }\n"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrBankkrentMove",
        "case 2:\n            Suck = false;\n            alarmSet(3, 40);\n            ShootAmmo = 10;\n            break;\n        case 2.1:\n            Suck = false;\n            alarmSet(3, 40);\n            ShootAmmo = 20;\n            break;",
        "case 2:\n            Suck = false;\n            alarmSet(3, 40);\n            var _p1_alv = (BOSS_FASE == 1) ? scrCoopCountBankkrentLivingPlayers() : 1;\n            ShootAmmo = 10 + (3 * (_p1_alv - 1));\n            break;\n        case 2.1:\n            Suck = false;\n            alarmSet(3, 40);\n            var _p1_alv2 = (BOSS_FASE == 1) ? scrCoopCountBankkrentLivingPlayers() : 1;\n            ShootAmmo = 20 + (4 * (_p1_alv2 - 1));\n            break;"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentBossController_Alarm_3",
        "objBankkrent.mouth_img = 2;\n    objBankkrent.mouthBack_img = 3;\n    alarmSet(3, mudbullet_alarm3);\n    ShootAmmo -= 1;\n    var t = instance_create(X, Y, objBankkrentBullet);\n    with (t)\n    {\n        scrSound(0);\n    }",
        "objBankkrent.mouth_img = 2;\n    objBankkrent.mouthBack_img = 3;\n    var _p1_alv = (BOSS_FASE == 1) ? scrCoopCountBankkrentLivingPlayers() : 1;\n    var _p1_cd = mudbullet_alarm3;\n    if (BOSS_FASE == 1 && _p1_alv >= 2)\n    {\n        var _p1_cmult = (_p1_alv == 2) ? 0.78 : ((_p1_alv == 3) ? 0.68 : 0.60);\n        _p1_cd = max(11, round(mudbullet_alarm3 * _p1_cmult));\n    }\n    alarmSet(3, _p1_cd);\n    ShootAmmo -= 1;\n    if (!scrCoopShouldSuppressBankkrentP1Ai())\n    {\n        if (!variable_instance_exists(id, \"coop_p1_mud_rr\")) { coop_p1_mud_rr = 0; }\n        var _p1_tgt = scrCoopPickDeterministicLivingPlayer(coop_p1_mud_rr);\n        coop_p1_mud_rr += 1;\n        var t = instance_create(X, Y, objBankkrentBullet);\n        t.coop_targ_x = _p1_tgt.x;\n        t.coop_targ_y = _p1_tgt.y;\n        with (t)\n        {\n            scrSound(0);\n        }\n    }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentDefinitivePhase1Controller_Step_0",
        "mouth_img = 4;\n                    LookTarget = instance_nearest(x, y, objBobo);",
        "mouth_img = 4;\n                    LookTarget = scrCoopAnyLivingTargetInst();"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentDefinitivePhase1Controller_Step_0",
        "var thitable = global.DELTA != 0 && Hp[1] > 0;\nwith (objBankkrent)",
        "if (scrCoopIsBossPuppet()) { scrCoopPuppetStepBoss(); } else { scrCoopOnBossAuthorityStep(); }\nscrCoopSyncRemoteBankkrentBody();\nvar thitable = global.DELTA != 0 && Hp[1] > 0;\nwith (objBankkrent)"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentDefinitivePhase1Controller_Step_0",
        "var AtkId = id;\n                with (other)",
        "if (!scrCoopFilterBankkrentEyeAtk(id)) { continue; }\n                var AtkId = id;\n                with (other)"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentDefinitivePhase1Controller_Step_0",
        "if (!irandom(3))\n                    {\n                        if (other.x > x)\n                        {\n                            with (objBankkrent)\n                            {\n                                EyeHitRight = 2;",
        "if (scrCoopIsBossPuppet() && Hp[1] < 1) { Hp[1] = 1; }\n                    if (!irandom(3))\n                    {\n                        if (other.x > x)\n                        {\n                            with (objBankkrent)\n                            {\n                                EyeHitRight = 2;"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentDefinitivePhase1Controller_Step_0",
        "if (gotHit)\n    {\n        scrBossHPupdate();",
        "if (gotHit)\n    {\n        scrBossHPupdate();\n        if (!scrCoopIsBossPuppet() && Hp[1] > 0)\n        {\n            scrCoopSendBossHpSyncNow(id);\n        }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentDefinitivePhase1Controller_Step_0",
        "repeat (HEAL_bonus_bar)\n            {\n                instance_create(x, y, objHp1);\n            }",
        "scrCoopMarkBankkrentHealTierCrossed(id, last_hp1, Hp[1], Hp[2]);\n            repeat (HEAL_bonus_bar)\n            {\n                instance_create(x, y, objHp1);\n            }"
    );
    group.QueueAppend(
        "gml_Object_objBankkrentDefinitiveController_Create_0",
        "\ncoop_orig_single_hp2 = Hp[2];\n"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentDefinitiveController_Step_0",
        "scrBossInitialize(Hp[2], Hp[1], LightHP);",
        "global.CurrentWorld = 98;\n    var _bk2_saved_fspawn = (variable_global_exists(\"coop_force_spawning_boss\") && global.coop_force_spawning_boss);\n    if (scrCoopIsBankkrent2Puppet() || (variable_instance_exists(id, \"coop_remote_init_wake\") && coop_remote_init_wake))\n    {\n        global.coop_force_spawning_boss = true;\n    }\n    scrBossInitialize(Hp[2], Hp[1], LightHP);\n    global.coop_force_spawning_boss = _bk2_saved_fspawn;\n    if (instance_exists(objBossHP))\n    {\n        objBossHP.double_bar = true;\n        objBossHP.col2 = 65535;\n    }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentDefinitiveController_Step_0",
        "if (!ACTIVE)\n{\n    exit;\n}\nstep += global.DELTA;",
        "if (!ACTIVE || final_cutscene || instance_exists(objDSendgameController))\n{\n    exit;\n}\nif (scrCoopIsBossPuppet()) { scrCoopPuppetStepBoss(); } else { scrCoopOnBossAuthorityStep(); }\nvar _bk2_tx = scrCoopBossTgtX();\nvar _bk2_ty = scrCoopBossTgtY();\nstep += global.DELTA;"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentDefinitiveController_Step_0",
        "if (final_cutscene_buildup > 0)\n        {\n            final_cutscene_buildup -= global.DELTA;\n        }",
        "if (final_cutscene_buildup > 0)\n        {\n            final_cutscene_buildup -= global.DELTA;\n            if (scrCoopIsBankkrent2Puppet() && final_cutscene_buildup < 2)\n            {\n                final_cutscene_buildup = 2;\n            }\n        }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objMinikrentBash_Step_0",
        "x_off = 0;\n    y_off = 0;\n    var targdir = point_direction(x, y, objBobo.x + x_off, objBobo.y + y_off);",
        "x_off = 0;\n    y_off = 0;\n    var _mk_tgt = scrCoopPickDeterministicLivingPlayer(order_id);\n    var targdir = point_direction(x, y, _mk_tgt.x + x_off, _mk_tgt.y + y_off);"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objMinikrentBash_Step_0",
        "if (objBobo.x < x)\n        {\n            DIR = -1;\n        }",
        "if (_mk_tgt.x < x)\n        {\n            DIR = -1;\n        }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentSpiritBomb_Step_0",
        "eff_a += global.DELTA_HUD;\n        direction = point_direction(x, y, objBobo.x, objBobo.y);",
        "eff_a += global.DELTA_HUD;\n        var _sb_tgt = scrCoopAnyLivingTargetInst();\n        direction = point_direction(x, y, _sb_tgt.x, _sb_tgt.y);"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentBullet_Create_0",
        "var Tx = objBobo.x;\nvar Ty = objBobo.y;\nwith (objBankkrent)\n{\n    if (LookTarget != -1)\n    {\n        if (instance_exists(LookTarget))\n        {\n            Tx = LookTarget.x;\n            Ty = LookTarget.y;\n        }\n    }\n}",
        "var Tx = scrCoopAnyLivingTargetX(x);\nvar Ty = scrCoopAnyLivingTargetY(y);\nwith (objBankkrent)\n{\n    if (LookTarget != -1)\n    {\n        if (instance_exists(LookTarget) && ((LookTarget.object_index != objBobo && LookTarget.object_index != obj_remote_wum) || scrCoopIsTargetPlayerAlive(LookTarget)))\n        {\n            Tx = LookTarget.x;\n            Ty = LookTarget.y;\n        }\n    }\n}"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentBullet_Alarm_0",
        "var Tx = objBobo.x;\nvar Ty = objBobo.y;\nwith (objBankkrent)\n{\n    if (LookTarget != -1 && instance_exists(LookTarget))\n    {\n        Tx = LookTarget.x;\n        Ty = LookTarget.y;\n    }\n}",
        "if (variable_instance_exists(id, \"coop_is_remote\") && coop_is_remote) { exit; }\nif (scrCoopShouldSuppressBankkrentP1Ai() || scrCoopIsBankkrent2Puppet()) { instance_destroy(); exit; }\nvar Tx = scrCoopAnyLivingTargetX(x);\nvar Ty = scrCoopAnyLivingTargetY(y);\nif (variable_instance_exists(id, \"coop_targ_x\") && variable_instance_exists(id, \"coop_targ_y\"))\n{\n    Tx = coop_targ_x;\n    Ty = coop_targ_y;\n}\nelse if (variable_global_exists(\"coop_mode\") && global.coop_mode != 0)\n{\n    var _b_tgt = scrCoopPickDeterministicLivingPlayer(round(current_time / 50));\n    if (_b_tgt != noone && instance_exists(_b_tgt))\n    {\n        Tx = _b_tgt.x;\n        Ty = _b_tgt.y;\n    }\n}\nelse\n{\n    with (objBankkrent)\n    {\n        if (LookTarget != -1 && instance_exists(LookTarget) && scrCoopIsTargetPlayerAlive(LookTarget))\n        {\n            Tx = LookTarget.x;\n            Ty = LookTarget.y;\n        }\n    }\n}"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentBullet_Alarm_0",
        "gravity *= tmult;\ndeltamove_convert();",
        "gravity *= tmult;\ndeltamove_convert();\nscrCoopSendBossProj(objBankkrentBullet, x, y, d_hspeed, d_vspeed, d_gravity + ((SoundStyle == 1) ? 10 : 0));"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentHyperCrack_Step_0",
        "var PTDT = point_direction(tx[t], ty[t], objBobo.x, objBobo.y);",
        "var _hc_tgt = scrCoopAnyLivingTargetInst();\n            var PTDT = point_direction(tx[t], ty[t], _hc_tgt.x, _hc_tgt.y);"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentDefinitiveController_Step_0",
        "var pairs = 2;\n            var waves = 3 + tdif + (global.bankkrent_definitive_progress * 4);",
        "if (progstate == 20 || !variable_instance_exists(id, \"coop_s3_pairs\") || coop_s3_pairs < 2)\n            {\n                if (!scrCoopIsBankkrent2Puppet())\n                {\n                    coop_s3_pairs = scrCoopCalcBankkrentMinikrentPairs();\n                }\n                else if (!variable_instance_exists(id, \"coop_s3_pairs\") || coop_s3_pairs < 2)\n                {\n                    coop_s3_pairs = scrCoopCalcBankkrentMinikrentPairs();\n                }\n            }\n            var pairs = coop_s3_pairs;\n            var waves = 3 + tdif + (global.bankkrent_definitive_progress * 4);"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentDefinitiveController_Step_0",
        "missile_wave_at = 0;\n                    }\n                    break;",
        "missile_wave_at = 0;\n                        if (!scrCoopIsBankkrent2Puppet()) { scrCoopSendBossSnapshotNow(0, 0); }\n                    }\n                    break;"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentDefinitiveController_Step_0",
        "var tpd = point_direction(x, y, objBobo.x, objBobo.y);\n                                        launched = 1;",
        "var _mk0 = scrCoopPickDeterministicLivingPlayer(order_id);\n                                        var tpd = point_direction(x, y, _mk0.x, _mk0.y);\n                                        launched = 1;"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentDefinitiveController_Step_0",
        "if (x >= (objBobo.x - xoff) && x <= (objBobo.x + xoff) && (abs(bkhsp) < 0.5 || prog > 180) && (bbstomp_at > 0 || prog > 120))",
        "if (x >= (_bk2_tx - xoff) && x <= (_bk2_tx + xoff) && (abs(bkhsp) < 0.5 || prog > 180) && (bbstomp_at > 0 || prog > 120))"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentDefinitiveController_Step_0",
        "if (objBobo.x > (x + xoff))\n                            {\n                                hsp += (acc * global.DELTA);\n                            }\n                            else if (objBobo.x < (x - xoff))\n                            {\n                                hsp -= (acc * global.DELTA);\n                            }",
        "if (_bk2_tx > (x + xoff))\n                            {\n                                hsp += (acc * global.DELTA);\n                            }\n                            else if (_bk2_tx < (x - xoff))\n                            {\n                                hsp -= (acc * global.DELTA);\n                            }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentDefinitiveController_Step_0",
        "var colbobo = instance_place(x, y, objBobo);",
        "var colbobo = ((!variable_global_exists(\"coop_downed\") || !global.coop_downed) && instance_exists(objBobo) && objBobo.DEAD == 0) ? instance_place(x, y, objBobo) : noone;"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentDefinitiveController_Step_0",
        "if (objBobo.x > (x + 5))\n                            {\n                                hsp += (tspd * global.DELTA);\n                            }\n                            else if (objBobo.x < (x - 5))\n                            {\n                                hsp -= (tspd * global.DELTA);\n                            }",
        "if (_bk2_tx > (x + 5))\n                            {\n                                hsp += (tspd * global.DELTA);\n                            }\n                            else if (_bk2_tx < (x - 5))\n                            {\n                                hsp -= (tspd * global.DELTA);\n                            }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentDefinitiveController_Step_0",
        "var tbobdir = 0;\n                        if (objBobo.x > (x + 32))\n                        {\n                            tbobdir = 1;\n                        }\n                        else if (objBobo.x < (x - 32))\n                        {\n                            tbobdir = -1;\n                        }\n                        var tmore_spd = (hsp < 0 && x < 880 && tbobdir == 1) || (hsp > 0 && x > 1500 && tbobdir == -1);\n                        var tspd = 0.011 + (0.031 * tmore_spd);\n                        hsp += (global.DELTA * tspd * tbobdir);\n                        if (objBobo.y < (y - 64))\n                        {\n                            vsp = -1;\n                        }\n                        else if (objBobo.y > (y + 120))\n                        {\n                            vsp = 1;\n                        }",
        "var tbobdir = 0;\n                        if (_bk2_tx > (x + 32))\n                        {\n                            tbobdir = 1;\n                        }\n                        else if (_bk2_tx < (x - 32))\n                        {\n                            tbobdir = -1;\n                        }\n                        var tmore_spd = (hsp < 0 && x < 880 && tbobdir == 1) || (hsp > 0 && x > 1500 && tbobdir == -1);\n                        var tspd = 0.011 + (0.031 * tmore_spd);\n                        hsp += (global.DELTA * tspd * tbobdir);\n                        if (_bk2_ty < (y - 64))\n                        {\n                            vsp = -1;\n                        }\n                        else if (_bk2_ty > (y + 120))\n                        {\n                            vsp = 1;\n                        }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentDefinitiveController_Step_0",
        "var tbobdist = point_distance(x, y, objBobo.x, objBobo.y);\n                    if (tbobdist < 120)",
        "var tbobdist = point_distance(x, y, objBobo.x, objBobo.y);\n                    if (tbobdist < 120 && (!variable_global_exists(\"coop_downed\") || !global.coop_downed) && instance_exists(objBobo) && objBobo.DEAD == 0)"
    );
    // 最终 Boss P2 state == 2 紫云 (objHeathCloud) 由权威端唯一生成并通过 pkt=34 同步至客户端
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentDefinitiveController_Step_0",
        "if (scrUpdate60() && !irandom(3) && tglow >= 1)",
        "if (!scrCoopIsBankkrent2Puppet() && scrUpdate60() && !irandom(3) && tglow >= 1)"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentDefinitiveController_Step_0",
        "var hcdir = hcloud_dirplus * instance_number(objHeathCloud);\n                            var hc = instance_create_layer(x + lengthdir_x(random_range(10, 60), hcdir), y + 64 + lengthdir_y(random_range(10, 60), hcdir), layer, objHeathCloud);\n                            with (hc)\n                            {\n                                image_xscale = 1;\n                                image_yscale = image_xscale;\n                                quick_die = 0.3;\n                                d_speed = 1;\n                                d_direction = hcdir;\n                            }",
        "var hcdir = hcloud_dirplus * instance_number(objHeathCloud);\n                            var hc = instance_create_layer(x + lengthdir_x(random_range(10, 60), hcdir), y + 64 + lengthdir_y(random_range(10, 60), hcdir), layer, objHeathCloud);\n                            with (hc)\n                            {\n                                image_xscale = 1;\n                                image_yscale = image_xscale;\n                                quick_die = 0.3;\n                                d_speed = 1;\n                                d_direction = hcdir;\n                            }\n                            scrCoopSendBossProj(objHeathCloud, hc.x, hc.y, hc.d_speed, hc.d_direction, 0.3);"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentDefinitiveController_Step_0",
        "var tbul_wave = 16;",
        "var tbul_wave = 16;\n                        var _fr_alv = scrCoopCountBankkrentLivingPlayers();\n                        if (_fr_alv == 2) { tbul_delay = 4.4; tbul_wave = 22; }\n                        else if (_fr_alv == 3) { tbul_delay = 3.7; tbul_wave = 26; }\n                        else if (_fr_alv >= 4) { tbul_delay = 3.2; tbul_wave = 30; }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentDefinitiveController_Step_0",
        "if (progloop > tbul_delay)\n                        {\n                            with (objBankkrent)\n                            {\n                                mouth_img = 8;\n                            }\n                            progloop = 0;\n                            var t = instance_create(x, y + 46, objBankkrentFredrick);\n                            if (phase >= 3 && MUSIC_CHANGED)\n                            {\n                                t.sprite_index = sprBankMiniRockBulletNight;\n                            }\n                            t.dmg = dmg_fredrick;\n                            scrSoundSpec(387);\n                            t.direction = point_direction(x, y, objBobo.x, objBobo.y);\n                            t.speed = 4 + random(2);\n                            t.vspeed = -10 + random(3);\n                            with (t)\n                            {\n                                deltamove_convert();\n                            }\n                        }",
        "if (progloop > tbul_delay)\n                        {\n                            with (objBankkrent)\n                            {\n                                mouth_img = 8;\n                            }\n                            progloop = 0;\n                            if (!scrCoopIsBankkrent2Puppet())\n                            {\n                                if (!variable_instance_exists(id, \"coop_fred_rr\")) { coop_fred_rr = 0; }\n                                var _fr_tgt = scrCoopPickDeterministicLivingPlayer(coop_fred_rr);\n                                coop_fred_rr += 1;\n                                var t = instance_create(x, y + 46, objBankkrentFredrick);\n                                if (phase >= 3 && MUSIC_CHANGED)\n                                {\n                                    t.sprite_index = sprBankMiniRockBulletNight;\n                                }\n                                t.dmg = dmg_fredrick;\n                                scrCoopPlayBossProjSfx(387, 45);\n                                t.direction = point_direction(x, y, _fr_tgt.x, _fr_tgt.y);\n                                t.speed = 4 + random(2);\n                                t.vspeed = -10 + random(3);\n                                with (t)\n                                {\n                                    deltamove_convert();\n                                }\n                                scrCoopSendBossProj(objBankkrentFredrick, t.x, t.y, t.d_hspeed, t.d_vspeed, (phase >= 3 && MUSIC_CHANGED) ? 1 : 0);\n                            }\n                        }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentDefinitiveController_Step_0",
        "if (bomb_side == 0)\n                        {\n                            if (objBobo.x > 1234)\n                            {\n                                bomb_side = -1;\n                            }\n                            else\n                            {\n                                bomb_side = 1;\n                            }\n                        }",
        "if (bomb_side == 0)\n                        {\n                            if (_bk2_tx > 1234)\n                            {\n                                bomb_side = -1;\n                            }\n                            else\n                            {\n                                bomb_side = 1;\n                            }\n                        }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentDefinitiveController_Step_0",
        "scrShakeScreen(20);\n                        var tpd = point_direction(x, y, objBobo.x, objBobo.y);\n                        with (objBankkrent)",
        "scrShakeScreen(20);\n                        var tpd = point_direction(x, y, _bk2_tx, _bk2_ty);\n                        with (objBankkrent)"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentDefinitiveController_Step_0",
        "var t = instance_create(x, y, objBankkrentShockwave);\n                        t.force = 30;\n                        with (bomb_id)",
        "var t = instance_create(x, y, objBankkrentShockwave);\n                        t.force = 30;\n                        if (!scrCoopIsBankkrent2Puppet()) { scrCoopSendBossSnapshotNow(0, 0); }\n                        with (bomb_id)"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentDefinitiveController_Step_0",
        "scrParticle(random_range(x - 64, x + 64), random_range(y - 64, y + 64), 48, 20);\n                            tpd = point_direction(x, y, objBobo.x, objBobo.y);\n                            repeat (3)",
        "scrParticle(random_range(x - 64, x + 64), random_range(y - 64, y + 64), 48, 20);\n                            tpd = point_direction(x, y, _bk2_tx, _bk2_ty);\n                            direction = tpd;\n                            repeat (3)"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentDefinitiveController_Step_0",
        "var tdist = 92;\n                        var txat = 730 + choose(0, 0.5 * tdist);",
        "var tdist = 92;\n                        var _rf_wave = round(prog / max(1, tdelay));\n                        var txat = 730 + ((variable_global_exists(\"coop_mode\") && global.coop_mode != 0) ? ((_rf_wave mod 2) * 0.5 * tdist) : choose(0, 0.5 * tdist));"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentDefinitiveController_Step_0",
        "with (instance_create_layer(txat, 600 + choose(0, -tdist), layer, objBKrockfall))",
        "var _rf_yoff = (variable_global_exists(\"coop_mode\") && global.coop_mode != 0) ? (-(((tat + _rf_wave) mod 2) * tdist)) : choose(0, -tdist);\n                            with (instance_create_layer(txat, 600 + _rf_yoff, layer, objBKrockfall))"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentDefinitiveController_Step_0",
        "with (objBobo)\n                    {\n                        if (vsp > -3 && y > other.y)",
        "with (objBobo)\n                    {\n                        if ((variable_global_exists(\"coop_downed\") && global.coop_downed) || DEAD != 0) { break; }\n                        if (vsp > -3 && y > other.y)"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentDefinitiveController_Step_0",
        "var t_shoot_delay = round(38 - (10 * (tdif + tdifp)));\n                    var t_shoot_times = 2 + (tdif * (1 + tdifp));",
        "var t_shoot_delay = round(38 - (10 * (tdif + tdifp)));\n                    var t_shoot_times = 2 + (tdif * (1 + tdifp));\n                    var _mb_alv = scrCoopCountBankkrentLivingPlayers();\n                    if (_mb_alv >= 2)\n                    {\n                        t_shoot_times += (_mb_alv - 1);\n                        var _mb_dmult = (_mb_alv == 2) ? 0.80 : ((_mb_alv == 3) ? 0.70 : 0.62);\n                        t_shoot_delay = max(10, round(t_shoot_delay * _mb_dmult));\n                    }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentDefinitiveController_Step_0",
        "if (prog >= tposition_switch)\n                    {\n                        if (triple_at > 4)",
        "if (prog >= tposition_switch && !scrCoopIsBankkrent2Puppet())\n                    {\n                        if (triple_at > 4)"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentDefinitiveController_Step_0",
        "if (progloop >= t_shoot_delay)\n                            {\n                                progloop = 0;\n                                var t = instance_create(x, y + 50, objBankkrentBullet);\n                                t.dmg = dmg_roam;\n                                if (phase >= 3 && MUSIC_CHANGED)\n                                {\n                                    t.sprite_index = sprBankMudBulletNight;\n                                    t.SoundStyle = 1;\n                                }\n                                scrSoundSpec(368);\n                            }",
        "if (progloop >= t_shoot_delay)\n                            {\n                                progloop = 0;\n                                if (!scrCoopIsBankkrent2Puppet())\n                                {\n                                    if (!variable_instance_exists(id, \"coop_mud_rr\")) { coop_mud_rr = 0; }\n                                    var _mb_tgt = scrCoopPickDeterministicLivingPlayer(coop_mud_rr);\n                                    coop_mud_rr += 1;\n                                    var t = instance_create(x, y + 50, objBankkrentBullet);\n                                    t.coop_targ_x = _mb_tgt.x;\n                                    t.coop_targ_y = _mb_tgt.y;\n                                    t.dmg = dmg_roam;\n                                    if (phase >= 3 && MUSIC_CHANGED)\n                                    {\n                                        t.sprite_index = sprBankMudBulletNight;\n                                        t.SoundStyle = 1;\n                                    }\n                                    scrCoopPlayBossProjSfx(368, 45);\n                                }\n                            }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentDefinitiveController_Step_0",
        "phase_time += global.DELTA;\nswitch (phase)\n{\n    default:\n        if (phase_time >= 3600)\n        {\n            phase_time = 0;\n            phase += 1;\n            attacked_times = 0;\n        }\n        break;\n}",
        "var _coop_bk2_pup = scrCoopIsBankkrent2Puppet();\nvar _coop_bk2_prev_st = state;\nif (!_coop_bk2_pup)\n{\n    phase_time += global.DELTA;\n    switch (phase)\n    {\n        default:\n            if (phase_time >= 3600)\n            {\n                phase_time = 0;\n                phase += 1;\n                attacked_times = 0;\n            }\n            break;\n    }\n}\nelse if (state == 0)\n{\n    state = -99;\n}"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentDefinitiveController_Step_0",
        "LightHP -= global.DELTA;\nvar tprevLightHP = LightHP_percentage;\nLightHP_percentage = LightHP / LightHP_max;",
        "if (_coop_bk2_pup)\n{\n    if (state == -99)\n    {\n        state = 0;\n    }\n    if (variable_instance_exists(id, \"coop_auth_light_hp\"))\n    {\n        LightHP = coop_auth_light_hp;\n    }\n}\nelse\n{\n    LightHP -= global.DELTA;\n    if (_coop_bk2_prev_st == 0 && state != 0)\n    {\n        scrCoopSendBossSnapshotNow(0, 0);\n    }\n}\nvar tprevLightHP = LightHP_percentage;\nLightHP_percentage = LightHP / max(1, LightHP_max);"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentDefinitiveController_Step_0",
        "scrBossHPupdate();\nvar thitable = global.DELTA != 0;",
        "scrBossHPupdate();\nscrCoopSyncRemoteBankkrentBody();\nvar thitable = global.DELTA != 0;"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentDefinitiveController_Step_0",
        "var AtkId = id;\n                with (other)",
        "if (!scrCoopFilterBankkrentEyeAtk(id)) { continue; }\n                var AtkId = id;\n                with (other)"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentDefinitiveController_Step_0",
        "if (!irandom(3))\n                    {\n                        if (other.x > x)\n                        {\n                            with (objBankkrent)\n                            {\n                                EyeHitRight = 2;",
        "if (scrCoopIsBossPuppet() && Hp[1] < 1) { Hp[1] = 1; }\n                    if (!irandom(3))\n                    {\n                        if (other.x > x)\n                        {\n                            with (objBankkrent)\n                            {\n                                EyeHitRight = 2;"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentDefinitiveController_Step_0",
        "if (Hp[1] < Hp[2])\n                    {\n                        Hp[1] += 1;\n                    }",
        "if (!scrCoopIsBankkrent2Puppet() && Hp[1] < Hp[2])\n                    {\n                        Hp[1] += 1;\n                        scrBossHPupdate();\n                        if ((round(prog) mod 10) == 0) { scrCoopSendBossHpSyncNow(id); }\n                    }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentDefinitiveController_Step_0",
        "Hp[1] = (ceil(prog) / tcooldown) * Hp[2];\n                    scrBossHPupdate();\n                    if (prog >= tcooldown)",
        "if (!scrCoopIsBankkrent2Puppet())\n                    {\n                        Hp[1] = (ceil(prog) / tcooldown) * Hp[2];\n                        if ((round(prog) mod 6) == 0) { scrCoopSendBossHpSyncNow(id); }\n                    }\n                    scrBossHPupdate();\n                    if (prog >= tcooldown && !scrCoopIsBankkrent2Puppet())"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentDefinitiveController_Step_0",
        "scrBankkrentMakeFace(1);\n                        Hp[1] = Hp[2];\n                        scrBossHPupdate();",
        "scrBankkrentMakeFace(1);\n                        Hp[1] = Hp[2];\n                        scrBossHPupdate();\n                        scrCoopSendBossSnapshotNow(1, 0);\n                        scrCoopSendBossHpSyncNow(id);"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentDefinitiveController_Step_0",
        "if (gotHit)\n    {\n        scrBossHPupdate();",
        "if (gotHit)\n    {\n        scrBossHPupdate();\n        if (!scrCoopIsBankkrent2Puppet() && Hp[1] > 0)\n        {\n            scrCoopSendBossHpSyncNow(id);\n        }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentDefinitiveController_Step_0",
        "if (Hp[1] <= 0)",
        "if (Hp[1] <= 0 && state == 12)\n        {\n            Hp[1] = 1;\n            scrBossHPupdate();\n        }\n        else if (Hp[1] <= 0)"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentDefinitiveController_Step_0",
        "Hp[1] = 1;\n                    with (objMinikrentBash)\n                    {\n                        instance_destroy();\n                    }\n                    with (parEnemyProjectile)\n                    {\n                        instance_destroy();\n                    }",
        "Hp[1] = 1;\n                    with (objMinikrentBash)\n                    {\n                        instance_destroy();\n                    }\n                    with (parEnemyProjectile)\n                    {\n                        instance_destroy();\n                    }\n                    scrCoopSendBossSnapshotNow(1, 0);\n                    scrCoopSendBossHpSyncNow(id);"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentDefinitiveController_Step_0",
        "repeat (HEAL_bonus_bar)\n            {\n                instance_create(x, y, objHp1);\n            }",
        "scrCoopMarkBankkrentHealTierCrossed(id, last_hp1, Hp[1], Hp[2]);\n            repeat (HEAL_bonus_bar)\n            {\n                instance_create(x, y, objHp1);\n            }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentDefinitiveController_Step_0",
        "instance_create(1264, 812, objDSendgameController);",
        "final_cutscene = true;\n            instance_create(1264, 812, objDSendgameController);\n            if (!scrCoopIsBankkrent2Puppet()) { scrCoopSendBossSnapshotNow(1, 0); }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentDefinitiveController_Step_2",
        "if (summon_new)\n    {\n        if (!irandom(300))\n        {\n            if (instance_number(objRedavBringsLight) == 0)\n            {\n                var teng = 45 + random(90);\n                var rk = instance_create(objBobo.x + lengthdir_x(50, teng), objBobo.y + lengthdir_y(50, teng), objRedavBringsLight);\n                rk.TYPE = 2;\n            }\n        }\n    }",
        "if (summon_new && !scrCoopIsBankkrent2Puppet())\n    {\n        if (!irandom(300))\n        {\n            if (instance_number(objRedavBringsLight) == 0)\n            {\n                if (!variable_instance_exists(id, \"coop_redav_rr\")) { coop_redav_rr = 0; }\n                var _rk_tgt = scrCoopPickDeterministicLivingPlayer(coop_redav_rr);\n                coop_redav_rr += 1;\n                var _rk_pid = scrCoopGetPlayerInstPid(_rk_tgt);\n                var teng = 45 + random(90);\n                var rk = instance_create(_rk_tgt.x + lengthdir_x(50, teng), _rk_tgt.y + lengthdir_y(50, teng), objRedavBringsLight);\n                rk.TYPE = 2;\n                rk.coop_target_pid = _rk_pid;\n                scrCoopSendBossProj(objRedavBringsLight, rk.x, rk.y, _rk_pid, 2, 0);\n            }\n        }\n    }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentDefinitiveController_Step_2",
        "if (!irandom(tchanc))\n        {\n            show_debug_message(\"SHOULD...\");\n            var TX = global.view0_left + random(global.view0_width);\n            var TY = global.view0_top + random(global.view0_height);",
        "if (!scrCoopIsBankkrent2Puppet() && !irandom(tchanc))\n        {\n            var TX = clamp(global.view0_left + random(global.view0_width), 920, 1560);\n            var TY = clamp(global.view0_top + random(global.view0_height), 620, 960);"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objBankkrentDefinitiveController_Step_2",
        "if (instance_number(objRedavBringsLight) <= 1)\n            {\n                var a = instance_create(TX, TY, objRedavBringsLight);\n                a.TYPE = 1;\n            }",
        "if (instance_number(objRedavBringsLight) <= 1)\n            {\n                var a = instance_create(TX, TY, objRedavBringsLight);\n                a.TYPE = 1;\n                scrCoopSendBossProj(objRedavBringsLight, TX, TY, 0, 1, 0);\n            }"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objRedavBringsLight_Create_0",
        "dir = sign(objBobo.x - x);",
        "dir = sign(scrCoopAnyLivingTargetX(x) - x);"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_Object_objRedavBringsLight_Step_0",
        "case 2:\n                    instance_create(x, y, objRedavLightFriend);\n                    scrRedavDestroysProjectiles();\n                    break;",
        "case 2:\n                    var _lf = instance_create(x, y, objRedavLightFriend);\n                    if (instance_exists(_lf) && variable_instance_exists(id, \"coop_target_pid\"))\n                    {\n                        _lf.coop_target_pid = coop_target_pid;\n                    }\n                    scrRedavDestroysProjectiles();\n                    break;"
    );
    group.QueueTrimmedLinesFindReplace(
        "gml_GlobalScript_scrRedavDestroysProjectiles",
        "if (!instance_number(objDSspoderangHealEffect))\n        {\n            with (objBobo)\n            {\n                var tt = instance_create(x, y, objDSspoderangHealEffect);\n                tt.BOBO = id;\n                tt.ITEM = curItem;\n                tt.seconds = 3;\n            }\n        }",
        "if (!instance_number(objDSspoderangHealEffect))\n        {\n            var _sh_pid = variable_instance_exists(id, \"coop_target_pid\") ? coop_target_pid : 0;\n            var _sh_tgt = (_sh_pid >= 1 && _sh_pid <= 4) ? scrCoopResolveLivingPlayerByPid(_sh_pid) : noone;\n            if (!scrCoopIsTargetPlayerAlive(_sh_tgt))\n            {\n                _sh_tgt = scrCoopPickDeterministicLivingPlayer(0);\n            }\n            if (scrCoopIsTargetPlayerAlive(_sh_tgt))\n            {\n                var _sh_item = variable_instance_exists(_sh_tgt, \"curItem\") ? _sh_tgt.curItem : 0;\n                var tt = instance_create(_sh_tgt.x, _sh_tgt.y, objDSspoderangHealEffect);\n                tt.BOBO = _sh_tgt;\n                tt.ITEM = _sh_item;\n                tt.seconds = 3;\n            }\n        }"
    );
    group.QueueReplace(
        "gml_Object_objRedavLightFriend_Step_0",
        "ani += ((global.DELTA * 2) + lengthdir_x(1, ani));\nvar ded = true;\nvar _lf_pid = variable_instance_exists(id, \"coop_target_pid\") ? coop_target_pid : 0;\nvar _lf_tgt = (_lf_pid >= 1 && _lf_pid <= 4) ? scrCoopResolveLivingPlayerByPid(_lf_pid) : noone;\nif (!scrCoopIsTargetPlayerAlive(_lf_tgt))\n{\n    _lf_tgt = scrCoopPickDeterministicLivingPlayer(0);\n    if (scrCoopIsTargetPlayerAlive(_lf_tgt))\n    {\n        coop_target_pid = scrCoopGetPlayerInstPid(_lf_tgt);\n    }\n}\nif (scrCoopIsTargetPlayerAlive(_lf_tgt))\n{\n    ded = false;\n    targx = _lf_tgt.x + lengthdir_x(lengthdir_y(80, 1.4 * ani), ani);\n    targy = _lf_tgt.y + lengthdir_y(lengthdir_x(80, 0.4 * ani), ani);\n    x = lerp(x, targx, global.DELTA * 0.02);\n    y = lerp(y, targy, global.DELTA * 0.02);\n    if (scrSoundIsPlaying(mySOUND))\n    {\n        var _ear_x = (instance_exists(objBobo) && scrCoopIsTargetPlayerAlive(objBobo.id)) ? objBobo.x : _lf_tgt.x;\n        var _ear_y = (instance_exists(objBobo) && scrCoopIsTargetPlayerAlive(objBobo.id)) ? objBobo.y : _lf_tgt.y;\n        var pd = point_distance(x, y, _ear_x, _ear_y);\n        var tpd = clamp((300 - pd) * 0.003, 0.001, 1);\n        scrSoundGain(mySOUND, tpd * hp, 10);\n    }\n}\nimage_alpha = hp;\nif (ded || hp <= 0)\n{\n    instance_destroy();\n}\nhp -= (global.DELTA * 0.0004);\n"
    );
}

// ============================================================================
// 10. GlobalInitScripts Registration Verification
// ============================================================================

void EnsureGlobalInitRegistration()
{
    foreach (string gsName in coopGlobalScripts)
    {
        var gsCode = Data.Code.ByName(gsName);
        if (gsCode is null)
        {
            throw new Exception("GlobalScript code entry was not created: " + gsName);
        }
        bool inGlobalInit = Data.GlobalInitScripts.Any(gi => gi.Code == gsCode);
        if (!inGlobalInit)
        {
            Data.GlobalInitScripts.Add(new UndertaleGlobalInit() { Code = gsCode });
            Console.WriteLine($"[WuppoCoop-Phase4] Registered {gsName} into GlobalInitScripts.");
        }
        else
        {
            Console.WriteLine($"[WuppoCoop-Phase4] Verified {gsName} is in GlobalInitScripts.");
        }
    }
}

// ============================================================================
// 0. Native Steam Lobby & P2P Extension Registration (wuppo_steam.dll)
// ============================================================================

void RegisterSteamExtension()
{
    var existingExt = Data.Extensions.FirstOrDefault(e => e.Name?.Content == "wuppo_steam");
    if (existingExt != null)
    {
        Console.WriteLine("[WuppoCoop-Phase4] Extension 'wuppo_steam' already registered.");
        return;
    }

    uint nextId = 1;
    foreach (var e in Data.Extensions)
    {
        foreach (var f in e.Files)
        {
            foreach (var fn in f.Functions)
            {
                if (fn.ID >= nextId) nextId = fn.ID + 1;
            }
        }
    }

    var ext = new UndertaleExtension()
    {
        FolderName = Data.Strings.MakeString(""),
        Name = Data.Strings.MakeString("wuppo_steam"),
        ClassName = Data.Strings.MakeString("")
    };

    var extFile = new UndertaleExtensionFile()
    {
        Filename = Data.Strings.MakeString("wuppo_steam.dll"),
        InitScript = Data.Strings.MakeString(""),
        CleanupScript = Data.Strings.MakeString("wuppo_steam_cleanup"),
        Kind = UndertaleExtensionKind.Dll
    };

    void AddSteamFn(string name, UndertaleExtensionVarType retType, params UndertaleExtensionVarType[] argTypes)
    {
        var fn = new UndertaleExtensionFunction()
        {
            Name = Data.Strings.MakeString(name),
            ExtName = Data.Strings.MakeString(name),
            ID = nextId++,
            Kind = 1,
            RetType = retType
        };
        foreach (var at in argTypes)
        {
            fn.Arguments.Add(new UndertaleExtensionFunctionArg() { Type = at });
        }
        extFile.Functions.Add(fn);
        Data.Functions.EnsureDefined(name, Data.Strings);
    }

    var D = UndertaleExtensionVarType.Double;
    var S = UndertaleExtensionVarType.String;

    AddSteamFn("wuppo_steam_init",                  D);
    AddSteamFn("wuppo_steam_cleanup",               D);
    AddSteamFn("wuppo_steam_is_ready",              D);
    AddSteamFn("wuppo_steam_get_persona_name",      S);
    AddSteamFn("wuppo_steam_get_user_id_str",       S);
    AddSteamFn("wuppo_steam_poll",                  D);
    AddSteamFn("wuppo_steam_host_start",            D, D, D, S, S);
    AddSteamFn("wuppo_steam_get_host_state",        D);
    AddSteamFn("wuppo_steam_host_update_meta",      D, D, D, S);
    AddSteamFn("wuppo_steam_get_lobby_id_str",      S);
    AddSteamFn("wuppo_steam_get_join_link",         S);
    AddSteamFn("wuppo_steam_open_invite_dialog",    D);
    AddSteamFn("wuppo_steam_pop_invite",            S);
    AddSteamFn("wuppo_steam_join_start",            D, S);
    AddSteamFn("wuppo_steam_get_join_state",        D);
    AddSteamFn("wuppo_steam_get_client_proxy_port", D);
    AddSteamFn("wuppo_steam_get_last_error",        S);
    AddSteamFn("wuppo_steam_search_lobbies",        D, S);
    AddSteamFn("wuppo_steam_get_lobbies_str",       S);
    AddSteamFn("wuppo_steam_leave",                 D);

    ext.Files.Add(extFile);
    Data.Extensions.Add(ext);

    if (Data.FORM.Chunks.ContainsKey("EXTN") && Data.FORM.Chunks["EXTN"] is UndertaleChunkEXTN extnChunk && extnChunk.productIdData != null)
    {
        while (extnChunk.productIdData.Count < Data.Extensions.Count)
        {
            extnChunk.productIdData.Add(new byte[] { 0x57, 0x50, 0x43, 0x4F, 0x4F, 0x50, 0x53, 0x54, 0x45, 0x41, 0x4D, 0x50, 0x32, 0x50, 0x01, 0x02 });
        }
    }

    Console.WriteLine($"[WuppoCoop-Phase4] Registered extension 'wuppo_steam.dll' ({extFile.Functions.Count} functions).");
}

// ============================================================================
// Main Patch Pipeline Execution
// ============================================================================

RegisterSteamExtension();

CodeImportGroup importGroup = new(Data)
{
    AutoCreateAssets = true,
    ThrowOnNoOpFindReplace = true,
    MainThreadAction = MainThreadAction
};

RegisterCoopScriptsAndObjects(importGroup);
ApplyCoreHooks(importGroup);
ApplyMenuAndHudHooks(importGroup);
ApplyMinimapHooks(importGroup);
ApplyDebugHooks(importGroup);
ApplyCombatAndLootHooks(importGroup);
ApplyRegularEnemyHooks(importGroup);
ApplyBossCommonAndReviveHooks(importGroup);
ApplyBossAdapterHooks(importGroup);

Console.WriteLine("[WuppoCoop-Phase4] Compiling and linking all GML changes...");
importGroup.Import();

EnsureGlobalInitRegistration();

Console.WriteLine("[WuppoCoop-Phase4] Patch completed successfully!");
