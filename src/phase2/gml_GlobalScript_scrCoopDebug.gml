// 发版单一总开关：默认 false 关闭全部调试热键与调试 HUD 提示（开发构建可通过 -EnableDebugHotkeys 开启）
global.COOP_DEBUG_HOTKEYS = false;

function scrCoopIsDebugHotkeysAllowed()
{
    return variable_global_exists("COOP_DEBUG_HOTKEYS") && global.COOP_DEBUG_HOTKEYS;
}

function scrCoopDebugHudDraw()
{
    if (!scrCoopIsDebugHotkeysAllowed())
    {
        return 0;
    }
    var dbg_on = (variable_global_exists("coop_debug_hotkeys") && global.coop_debug_hotkeys);
    if ((dbg_on || debug_toast_timer > 0) && !instance_exists(objCoopMenu))
    {
        if (dbg_on && scrCoopIsEscMapMenuOpen())
        {
            var dbg_bar = scrCoopText("DBG热键 [F3秒杀 | F6上个Boss F7下个Boss | F9自杀 F10复活 F11重进 Shift+F11重置]", "DBG [F3:InstaKill | F6:PrevBoss F7:NextBoss | F9:Kill F10:Heal F11:Reload S+F11:Reset]");
            scrCoopDrawText(9, global.view_height - 18, dbg_bar, fa_left, make_colour_rgb(255, 210, 110), 0.65);
        }
        if (debug_toast_timer > 0 && string_length(debug_toast_msg) > 0)
        {
            var tcx = global.view_width * 0.5;
            var tby = global.view_height - 40;
            scrCoopDrawText(tcx, tby + 1, debug_toast_msg, fa_center, make_colour_rgb(135, 255, 195), 0.70);
        }
    }
    return 1;
}

function scrCoopShowDebugToast(arg0)
{
    var tmsg = string(arg0);
    if (instance_exists(objCoopManager))
    {
        objCoopManager.debug_toast_msg = tmsg;
        objCoopManager.debug_toast_timer = 240;
    }
    scrCoopLog("[DEBUG_HOTKEY] " + tmsg);
    return 1;
}

function scrCoopDescribeObject(arg0)
{
    var o = round(arg0);
    if (o >= 0 && object_exists(o))
    {
        return object_get_name(o) + "(#" + string(o) + ")";
    }
    return "obj#" + string(o);
}

function scrCoopDescribeLiveBossState()
{
    var lb = scrCoopFindAnyLiveBoss();
    if (lb == noone || !instance_exists(lb))
    {
        return "none";
    }
    var desc = scrCoopDescribeObject(lb.object_index) + "#" + string(lb.id);
    if (lb.object_index == objBlafknoft)
    {
        var rhp = instance_exists(objBKrock) ? (string(objBKrock.Hp[1]) + "/" + string(objBKrock.Hp[2])) : "no_rock";
        desc += "(M=" + string(lb.M) + ",INTRO=" + string(lb.INTRODUCTION) + ",DEAD=" + string(lb.DEAD) + ",rockHP=" + rhp + ")";
    }
    else if (lb.object_index == objMurk)
    {
        var mhp = instance_exists(objMurkMask) ? (string(objMurkMask.Hp[1]) + "/" + string(objMurkMask.Hp[2])) : "no_mask";
        desc += "(M=" + string(lb.M) + ",LIVE=" + string(lb.LIVE) + ",DEAD=" + string(lb.DEAD) + ",maskHP=" + mhp + ")";
    }
    else if (variable_instance_exists(lb, "Hp") && is_array(lb.Hp) && array_length(lb.Hp) > 2)
    {
        desc += "(HP=" + string(lb.Hp[1]) + "/" + string(lb.Hp[2]) + ")";
    }
    return desc;
}

function scrCoopLogRoomEnterDiag()
{
    var cur_rm = scrCoopGetActualRoom();
    if (cur_rm < 0)
    {
        return 0;
    }
    var same_n = scrCoopSameRoomCount();
    var r_auth = scrCoopGetRoomAuthorityPid(cur_rm);
    var b_auth = scrCoopGetBossAuthorityPid(cur_rm);
    var am_bauth = scrCoopAmIBossAuthority(cur_rm);
    var pre_ok = scrCoopIsLocalBossPrereqMet(cur_rm, 0);
    var in_cut = scrCoopIsLocalInDialogueOrCutscene();
    var in_act = scrCoopIsLocalInActiveBossFight();
    var ar_lck = scrCoopIsBossArenaLocked();
    var has_bhp = instance_exists(objBossHP);
    var lb_str = scrCoopDescribeLiveBossState();
    if (same_n > 0 || has_bhp || in_act || ar_lck || lb_str != "none")
    {
        scrCoopLog("[ROOM_ENTER] same_rm=" + string(same_n) + " room_auth=P" + string(r_auth) + " boss_auth=P" + string(b_auth) + "(me=" + string(am_bauth) + ") prereq=" + string(pre_ok) + " cutscene=" + string(in_cut) + " active_boss=" + string(in_act) + " arena_lock=" + string(ar_lck) + " has_BossHP=" + string(has_bhp) + " live_boss=" + lb_str);
    }
    return 1;
}

function scrCoopLogMissingBossHpDiag(arg0)
{
    var rm_id = arg0;
    var reason = "UNKNOWN";
    if (rm_id == rm_15_12 || rm_id == rm_22_12)
    {
        reason = "FISHYBOSS_HAS_NO_HP_BAR_IN_STORY_MODE";
    }
    else if (!scrCoopIsLocalBossPrereqMet(rm_id, 0))
    {
        reason = "PREREQ_NOT_MET (local story flag/boss defeated flag blocks sync)";
    }
    else if (scrCoopIsLocalInDialogueOrCutscene())
    {
        reason = "IN_DIALOGUE_OR_CUTSCENE (waiting for local dialogue/intro to finish)";
    }
    else if (scrCoopFindAnyLiveBoss() == noone)
    {
        reason = "NO_LOCAL_LIVE_BOSS_INSTANCE (requesting full room sync from authority)";
        scrCoopSendReqRoomSync(rm_id);
    }
    else
    {
        reason = "BOSS_EXISTS_WITHOUT_OBJBOSSHP (requesting pkt22/pkt33 resync from authority)";
        scrCoopSendReqRoomSync(rm_id);
    }
    var b_auth = scrCoopGetBossAuthorityPid(rm_id);
    var rx_seq = (instance_exists(objCoopManager) && b_auth >= 1 && b_auth <= 4) ? objCoopManager.boss_rx_seq[b_auth] : -1;
    scrCoopLog("[BOSS_HP_WATCHDOG_DIAG] Teammate in_boss=1 for 2s while local objBossHP=0 -> reason=" + reason + " | boss_auth=P" + string(b_auth) + " auth_rx_seq=" + string(rx_seq) + " live_boss=" + scrCoopDescribeLiveBossState());
    return 1;
}

function scrCoopResetBossCamerasAndView()
{
    if (instance_exists(objBossCameraV2))
    {
        scrBossCameraEnd();
        with (objBossCameraV2) { instance_destroy(); }
    }
    if (instance_exists(objBossCameraMini))
    {
        with (objBossCameraMini) { instance_destroy(); }
    }
    if (instance_exists(objBankCam))
    {
        with (objBankCam) { instance_destroy(); }
    }
    if (variable_global_exists("view_width") && variable_global_exists("view_height") && global.view_width > 0 && global.view_height > 0)
    {
        camera_set_view_size(view_camera[0], global.view_width, global.view_height);
        global.view0_width = global.view_width;
        global.view0_height = global.view_height;
    }
    return 1;
}

function scrCoopGrantBossTestLoadout(arg0)
{
    var rname = string(arg0);
    if (!instance_exists(objBobo))
    {
        return "no_bobo";
    }
    var granted = "";
    if (scrCheckWehaQ(1) <= 0)
    {
        scrAddItemToInventory(1);
        granted += "+胶胶枪";
    }
    if (scrCheckWehaQ(2) <= 0)
    {
        scrAddItemToInventory(2);
        granted += "+水桶";
    }
    global.powerup[2] = max(global.powerup[2], 1);
    global.powerup[5] = max(global.powerup[5], 1);
    if (instance_exists(objBluswdisp))
    {
        with (objBluswdisp)
        {
            water = maxwater;
        }
    }

    var is_dark_boss = (rname == "rm_9_13" || rname == "rm_8_205");
    if (is_dark_boss)
    {
        if (scrCheckWehaQ(13) <= 0)
        {
            scrAddItemToInventory(13);
            granted += "+矿工帽";
        }
        if (scrCheckWehaQ(5) <= 0)
        {
            scrAddItemToInventory(5);
        }
        if (scrCheckWehaQ(105) <= 0)
        {
            scrAddItemToInventory(105, 16777215, 3);
            granted += "+照明灯泡";
        }
    }

    var is_mid_late = (rname == "rm_2_12" || rname == "rm_8_205" || rname == "rm_24_399" || rname == "rm_18_404" || rname == "rm_44_395" || rname == "rm_42_402" || rname == "rm_45_398" || rname == "rm_43_394" || rname == "rm_39_402" || rname == "rm_1002_8");
    if (is_mid_late)
    {
        if (scrCheckWehaQ(97) <= 0) { scrAddItemToInventory(97); }
        if (scrCheckWehaQ(98) <= 0) { scrAddItemToInventory(98); }
        if (scrCheckWehaQ(99) <= 0) { scrAddItemToInventory(99); }
        global.powerup[1] = max(global.powerup[1], 1);
        if (scrCheckWehaQ(15) <= 0)
        {
            scrAddItemToInventory(15);
            granted += "+重炮";
        }
        if (scrCheckWehaQ(53) <= 0)
        {
            scrAddItemToInventory(53);
        }
    }

    if (rname == "rm_18_404")
    {
        if (scrCheckWehaQ(42) <= 0)
        {
            scrAddItemToInventory(42);
            granted += "+潜水服";
        }
    }

    if (rname == "rm_39_402" || rname == "rm_1002_8")
    {
        if (scrCheckWehaQ(75) <= 0)
        {
            scrAddItemToInventory(75);
            granted += "+布莱克斯";
        }
        if (scrCheckWehaQ(76) <= 0)
        {
            scrAddItemToInventory(76);
            granted += "+布莱卡斯";
        }
    }

    with (objBobo)
    {
        gotGumgumgun = true;
        if (scrCheckWehaQ(15) > 0)
        {
            gotBazooka = true;
        }
        PARALYZED = 0;
        heath = 0;
        poison = 0;
        DEAD = 0;
        visible = true;
        mask_index = sprBoboMask;
        Hp[2] = max(Hp[2], 50);
        Hp[1] = Hp[2];
        if (rname == "rm_18_404")
        {
            curItem = 42;
            scrWepAdObj();
            scrWEAPTO(42);
        }
        else if (curItem <= 0 || (curItem == 42 && rname != "rm_18_404") || scrIsFnakhat(curItem))
        {
            curItem = 1;
            scrWepAdObj();
            scrWEAPTO(1);
        }
    }
    if (string_length(granted) <= 0)
    {
        granted = "道具已齐";
    }
    return granted;
}

function scrCoopEnsureDarkRoomDebugGlow()
{
    if (!instance_exists(objBobo) || (room != rm_9_13 && room != rm_8_205))
    {
        return 0;
    }
    var has_glow = false;
    if (instance_exists(objDSfoodeffectMain))
    {
        with (objDSfoodeffectMain)
        {
            if (BOBO == objBobo.id && (ITEM == 105 || ITEM == 83))
            {
                ALARM = max(ALARM, 28800);
                has_glow = true;
            }
        }
    }
    if (!has_glow)
    {
        if (!variable_instance_exists(objBobo, "coop_pre_debug_glow_col1") || objBobo.coop_pre_debug_glow_col1 < 0)
        {
            objBobo.coop_pre_debug_glow_col1 = objBobo.col[1];
        }
        var fe = instance_create(objBobo.x, objBobo.y, objDSfoodeffectMain);
        if (instance_exists(fe))
        {
            fe.BOBO = objBobo.id;
            fe.ITEM = 105;
            fe.ALARM = 28800;
            fe.coop_debug_injected_glow = true;
        }
    }
    if (instance_exists(objCoopManager))
    {
        objCoopManager.debug_dark_glow_active = true;
    }
    return 1;
}

function scrCoopClearDarkRoomDebugGlow()
{
    var _had_dbg = (instance_exists(objCoopManager) && variable_instance_exists(objCoopManager, "debug_dark_glow_active") && objCoopManager.debug_dark_glow_active)
        || (instance_exists(objBobo) && variable_instance_exists(objBobo, "coop_pre_debug_glow_col1") && objBobo.coop_pre_debug_glow_col1 >= 0);
    if (!_had_dbg)
    {
        return 0;
    }
    if (instance_exists(objDSfoodeffectMain))
    {
        with (objDSfoodeffectMain)
        {
            if ((variable_instance_exists(id, "coop_debug_injected_glow") && coop_debug_injected_glow) || (instance_exists(objBobo) && BOBO == objBobo.id && ITEM == 105))
            {
                instance_destroy();
            }
        }
    }
    if (instance_exists(objBobo) && variable_instance_exists(objBobo, "coop_pre_debug_glow_col1") && objBobo.coop_pre_debug_glow_col1 >= 0)
    {
        objBobo.col[1] = objBobo.coop_pre_debug_glow_col1;
        objBobo.coop_pre_debug_glow_col1 = -1;
    }
    if (instance_exists(objCoopManager))
    {
        objCoopManager.debug_dark_glow_active = false;
    }
    return 1;
}

function scrCoopInferRoomWorldFallback(arg0, arg1, arg2)
{
    var rm_id = arg0;
    var rx = arg1;
    var ry = arg2;
    var rname = (rm_id >= 0 && room_exists(rm_id)) ? room_get_name(rm_id) : "";
    var _explicit_cw = -1;

    if (rname == "rm_9_13" || rname == "rm_8_13")
    {
        _explicit_cw = 3;
    }
    else if (rname == "rm_m1_14")
    {
        _explicit_cw = 1.7;
    }
    else if (rname == "rm_14_7" || rname == "rm_14_8" || rname == "rm_23_13" || rname == "rm_24_13" || rname == "rm_24_14")
    {
        _explicit_cw = 2;
    }
    else if (rname == "rm_11_6")
    {
        _explicit_cw = 1;
    }
    else if (rname == "rm_26_396" || rname == "rm_26_397" || rname == "rm_27_397" || rname == "rm_28_397" || rname == "rm_29_397" || rname == "rm_25_397")
    {
        _explicit_cw = 8;
    }
    else if (rname == "rm_38_403")
    {
        _explicit_cw = (variable_global_exists("CurrentWorld") && (global.CurrentWorld == 9 || global.CurrentWorld == 10)) ? global.CurrentWorld : 9;
    }
    else if (rname == "rm_998_12" || rname == "rm_999_12" || rname == "rm_10_12")
    {
        _explicit_cw = 1.5;
    }
    else if (rname == "rm_white" || rname == "rm_dream")
    {
        _explicit_cw = 0;
    }
    else if (rx >= 1000 && ry <= 11)
    {
        _explicit_cw = 98;
    }

    global.CurrentWorld = (_explicit_cw >= 0) ? _explicit_cw : 1.5;
    scrGetCurrentWorld();
    if (_explicit_cw >= 0 && global.CurrentWorld != _explicit_cw)
    {
        global.CurrentWorld = _explicit_cw;
        global.WorldOutside = scrWorldOutside();
    }
    return global.CurrentWorld;
}

function scrCoopRefreshRoomLightingBaseline()
{
    if (room == rm_9_13)
    {
        global.raylight_alpha = 0;
    }
    if (!instance_exists(objLightNshader))
    {
        return 0;
    }
    var _cw = global.CurrentWorld;
    var _rx = global.room_x;
    var _ry = global.room_y;
    with (objLightNshader)
    {
        RGB_r = 0;
        RGB_g = 0;
        RGB_b = 0;
        RGB_r2 = (room == rm_9_13) ? -0.2 : 0;
        RGB_g2 = (room == rm_9_13) ? -0.1 : 0;
        RGB_b2 = (room == rm_9_13) ? 0.1 : 0;
        var_shader_contrast = 0.25;
        var_shader_curve = 0;
        var_shader_brightness = 1 + ((global.OPTIONS_BRIGHTNESS - 4) * 0.2);

        if (room == rm_white || room == rm_dream)
        {
            var_active_shader = 2;
        }
        else if (room == rm_111_111)
        {
            var_active_shader = 5;
            var_shader_curve = 1;
            var_shader_contrast = 0.5;
        }
        else if (room == rm_9_13)
        {
            var_active_shader = 2;
            var_shader_contrast = 0.4;
        }
        else
        {
            switch (_cw)
            {
                case 7:
                    var_active_shader = 1;
                    var_shader_contrast = 0;
                    break;
                case 7.5:
                    var_active_shader = 2;
                    var_shader_contrast = 0.25;
                    break;
                case 8:
                    var_active_shader = 2;
                    var_shader_contrast = 0.15;
                    break;
                case 9:
                case 10:
                    var_shader_contrast = (_ry >= 403 && global.RKlight == false) ? 1 : 0.25;
                    var_active_shader = (_cw == 10) ? 2 : 4;
                    break;
                case 98:
                    var_active_shader = 6;
                    var_shader_contrast = 1;
                    break;
                case 99:
                    var_active_shader = 5;
                    var_shader_curve = 1;
                    var_shader_contrast = 0.5;
                    break;
                case 1.7:
                    var_active_shader = 6;
                    break;
                case 1.8:
                    var_active_shader = 6;
                    var_shader_contrast = global.skytimeNight * 0.25;
                    break;
                case 3:
                    var_active_shader = 2;
                    var_shader_contrast = (_rx > 12 && _rx <= 18) ? 0.65 : 0;
                    break;
                case 5:
                    var_active_shader = (room == rm_7_250) ? 4 : 1;
                    break;
                default:
                    var_active_shader = 1;
                    break;
            }
        }

        lightmaskALPHA = 0.65;
        darknessCOLOR = 0;
        if (room == rm_18_404)
        {
            darknessCOLOR = 0;
        }
        else if ((_cw == 9 || _cw == 10) && _ry >= 403)
        {
            darknessCOLOR = (global.RKlight == false) ? 0 : 5324572;
        }
        else if (instance_number(objTrainController))
        {
            darknessCOLOR = 5314096;
        }
        else if (instance_number(objLightMaskBlafknoft))
        {
            darknessCOLOR = 2639429;
        }
        else if (room == rm_6_12)
        {
            darknessCOLOR = 5314096;
        }
        else if (_ry == 13)
        {
            darknessCOLOR = 0;
        }
        if (_cw == 3 && room != rm_9_13 && !instance_number(objLightMaskBlafknoft))
        {
            darknessCOLOR = (_rx < 13) ? 5314096 : 0;
        }
        scrLightNshaderAnualEventChanges();
    }
    return 1;
}

function scrCoopApplyPostBossWarpSetup()
{
    if (!instance_exists(objCoopManager))
    {
        return 0;
    }
    var wx = objCoopManager.debug_pending_warp_x;
    var wy = objCoopManager.debug_pending_warp_y;
    objCoopManager.debug_pending_warp_rm = -1;
    if (room != rm_9_13 && room != rm_8_205)
    {
        scrCoopClearDarkRoomDebugGlow();
    }

    if (instance_exists(objBobo))
    {
        with (objBobo)
        {
            x = wx;
            y = wy;
            xprevious = wx;
            yprevious = wy;
            xstart = wx;
            ystart = wy;
            wspeed = 0;
            vsp = 0;
            fhsp = 0;
            fvsp = 0;
            d_hspeed = 0;
            d_vspeed = 0;
            PARALYZED = 0;
            DEAD = 0;
            visible = true;
            if (room == rm_18_404)
            {
                move = 9;
                swim_float = false;
                if (curItem != 42)
                {
                    curItem = 42;
                    scrWepAdObj();
                    scrWEAPTO(42);
                }
            }
            else
            {
                if (move >= 9 && move < 10)
                {
                    move = 0;
                }
            }
        }
        if (instance_exists(objCamera))
        {
            objCamera.x = wx;
            objCamera.y = wy;
        }
        if (room == rm_9_13 || room == rm_8_205)
        {
            scrCoopEnsureDarkRoomDebugGlow();
        }
    }
    scrCoopInferRoomWorldFallback(room, global.room_x, global.room_y);
    scrCoopRefreshRoomLightingBaseline();
    if (room == rm_45_398 && !global.boss[12])
    {
        global.RVAR[38] = -1050;
        if (!instance_exists(objFnakkerDrumcirkelController))
        {
            instance_create(wx, wy, objFnakkerDrumcirkelController);
        }
        if (instance_exists(objFnakkerDrumcirkelController))
        {
            with (objFnakkerDrumcirkelController)
            {
                if (!variable_instance_exists(id, "fnak") || fnak[0] == -1 || !instance_exists(fnak[0]))
                {
                    event_perform(ev_other, ev_room_start);
                }
            }
        }
    }
    if (room == rm_43_394 && !global.boss[13])
    {
        if (instance_exists(objBobo))
        {
            with (objBobo)
            {
                col_w_water = false;
                heath = 0;
                if (variable_instance_exists(id, "heath_obj") && heath_obj != -1)
                {
                    if (instance_exists(heath_obj))
                    {
                        with (heath_obj) { instance_destroy(); }
                    }
                    heath_obj = -1;
                }
                if (variable_instance_exists(id, "braad_sound_snd") && braad_sound_snd != -1)
                {
                    audio_stop_sound(braad_sound_snd);
                    scrSoundStop(braad_sound_snd);
                    braad_sound_snd = -1;
                }
                audio_stop_sound(270);
                if (!variable_global_exists("coop_downed") || !global.coop_downed)
                {
                    PARALYZED = 0;
                }
            }
        }
        if (instance_exists(objBliekHandle))
        {
            with (objBliekHandle)
            {
                FnakkerUsable = false;
            }
        }
        var _chef_warp_inst = instance_exists(objChefnaquer) ? instance_find(objChefnaquer, 0) : noone;
        scrCoopCleanupChefnaquerIntroForCombat(_chef_warp_inst);
    }
    if (room == rm_42_402 && !global.boss[11])
    {
        global.RVAR[94] = true;
        if (instance_exists(objMiniFnak))
        {
            with (objMiniFnak)
            {
                CANCEL_ME = true;
                instance_destroy();
            }
        }
        if (instance_exists(objDSfnakkerDeathSequence))
        {
            with (objDSfnakkerDeathSequence)
            {
                if (variable_instance_exists(id, "PARALYZE") && PARALYZE != -1 && instance_exists(PARALYZE))
                {
                    with (PARALYZE) { instance_destroy(); }
                }
                instance_destroy();
            }
        }
        if (instance_exists(objDSallCreate))
        {
            with (objDSallCreate)
            {
                if (variable_instance_exists(id, "ACTION") && ACTION == 11)
                {
                    instance_destroy();
                }
            }
        }
        if (instance_exists(objBobo))
        {
            with (objBobo)
            {
                if (y < 280)
                {
                    x = 180;
                    y = 332;
                    xprevious = 180;
                    yprevious = 332;
                    vsp = 0;
                    fvsp = 0;
                }
                if (scrIsFnakhat(curItem))
                {
                    curItem = 1;
                    scrWepAdObj();
                    scrWEAPTO(1);
                }
                if (!variable_global_exists("coop_downed") || !global.coop_downed)
                {
                    PARALYZED = 0;
                }
            }
            if (instance_exists(objCamera))
            {
                objCamera.x = objBobo.x;
                objCamera.y = objBobo.y;
            }
        }
        if (!instance_exists(objSlabFnakkerBoss))
        {
            global.coop_force_spawning_boss = true;
            instance_create(320, 256, objSlabFnakkerBoss);
            global.coop_force_spawning_boss = false;
        }
        if (instance_exists(objSlabFnakkerBoss))
        {
            var _sfb_fix = instance_find(objSlabFnakkerBoss, 0);
            var _s1_fix = instance_exists(objFnakSlab1) ? instance_find(objFnakSlab1, 0) : instance_create(304, 328, objFnakSlab1);
            var _s2_fix = instance_exists(objFnakSlab2) ? instance_find(objFnakSlab2, 0) : instance_create(400, 304, objFnakSlab2);
            var _s_mult = max(1.0, scrCoopGetBossHpMultiplier());
            var _s_total_hp = 0;
            if (instance_exists(_s1_fix))
            {
                with (_s1_fix)
                {
                    if (_s_mult > 1.01 && (!variable_instance_exists(id, "coop_hp_scaled") || !coop_hp_scaled))
                    {
                        Hp[2] = max(1, round(Hp[2] * _s_mult));
                        Hp[1] = Hp[2];
                        coop_hp_scaled = true;
                    }
                    violent = true;
                    visible = true;
                    NoMotion = false;
                    atkable = true;
                    if (instance_exists(objBobo)) { TARGET = objBobo.id; }
                }
                _s_total_hp += max(0, _s1_fix.Hp[1]);
            }
            if (instance_exists(_s2_fix))
            {
                with (_s2_fix)
                {
                    if (_s_mult > 1.01 && (!variable_instance_exists(id, "coop_hp_scaled") || !coop_hp_scaled))
                    {
                        Hp[2] = max(1, round(Hp[2] * _s_mult));
                        Hp[1] = Hp[2];
                        coop_hp_scaled = true;
                    }
                    violent = true;
                    visible = true;
                    NoMotion = false;
                    atkable = true;
                    if (instance_exists(objBobo)) { TARGET = objBobo.id; }
                }
                _s_total_hp += max(0, _s2_fix.Hp[1]);
            }
            with (_sfb_fix)
            {
                slabber[0] = _s1_fix;
                slabber[1] = _s2_fix;
                BOSS_STARTED = true;
                fightSTARTED = true;
                if (_s_total_hp > 0)
                {
                    Hp[2] = max(Hp[2], _s_total_hp);
                    Hp[1] = _s_total_hp;
                }
            }
            if (_s_total_hp > 0)
            {
                scrCoopEnsureBossHPForInstance(_sfb_fix, _sfb_fix.Hp[1], _sfb_fix.Hp[2], "warp_slab_setup");
            }
        }
    }
    return 1;
}

function scrCoopResetRoomBossFlag(arg0)
{
    var rm_id = arg0;
    var rname = (rm_id >= 0 && room_exists(rm_id)) ? room_get_name(rm_id) : "";
    var reset_tag = "none";
    if (rname == "rm_20_10") { global.boss[0] = false; reset_tag = "boss[0]=0(Slak)"; }
    else if (rname == "rm_15_12" || rname == "rm_22_12")
    {
        global.boss[1] = false;
        global.Quest[1] = max(global.Quest[1], 2);
        global.Quest[4] = max(global.Quest[4], 1);
        reset_tag = "boss[1]=0,Quest[4]=1(Fishyboss)";
    }
    else if (rname == "rm_18_9")
    {
        global.boss[2] = false;
        global.boss[4] = false;
        global.RVAR[1] = max(global.RVAR[1], 3);
        global.RVAR[3] = 0;
        global.RVAR[4] = 0;
        reset_tag = "boss[2]=0,boss[4]=0(SpierBlione)";
    }
    else if (rname == "rm_19_12")
    {
        global.boss[3] = false;
        global.Quest[5] = max(global.Quest[5], 1);
        reset_tag = "boss[3]=0,Quest[5]=1(Blendbjick)";
    }
    else if (rname == "rm_9_13") { global.boss[4] = false; reset_tag = "boss[4]=0(Blafknoft)"; }
    else if (rname == "rm_13_12") { global.boss[5] = false; reset_tag = "boss[5]=0(KingCone)"; }
    else if (rname == "rm_11_8") { global.boss[6] = false; reset_tag = "boss[6]=0(Dustboss)"; }
    else if (rname == "rm_2_12") { global.boss[7] = false; reset_tag = "boss[7]=0(Stoplight/TLWF)"; }
    else if (rname == "rm_8_205") { global.boss[8] = false; reset_tag = "boss[8]=0(Murk)"; }
    else if (rname == "rm_24_399")
    {
        global.boss[9] = false;
        global.CurrentWorld = 8;
        var pstage = scrPopostadStoryStage();
        if (pstage >= 1 && pstage <= 3)
        {
            global.RVAR[104] = 1;
        }
        reset_tag = "boss[9]=0(Vermin)";
    }
    else if (rname == "rm_18_404") { global.boss[10] = false; reset_tag = "boss[10]=0(Breevis/Knevis)"; }
    else if (rname == "rm_42_402")
    {
        global.boss[11] = false;
        global.boss[13] = false;
        global.boss[14] = true;
        global.RVAR[43] = false;
        global.RVAR[44] = false;
        global.RVAR[94] = true;
        if (instance_exists(objDSfnakkerDeathSequence))
        {
            with (objDSfnakkerDeathSequence) { instance_destroy(); }
        }
        reset_tag = "boss[11]=0(BibFnakkers)";
    }
    else if (rname == "rm_38_402")
    {
        global.boss[11] = false;
        global.boss[13] = true;
        global.boss[14] = true;
        global.RVAR[43] = false;
        global.RVAR[44] = false;
        global.RVAR[94] = true;
        reset_tag = "boss[11]=0(BibFnakkersAlt)";
    }
    else if (rname == "rm_45_398") { global.boss[12] = false; global.RVAR[38] = -1050; reset_tag = "boss[12]=0(ChurchFnak)"; }
    else if (rname == "rm_43_394")
    {
        global.boss[13] = false;
        global.RVAR[45] = 1;
        global.RVAR[46] = 1;
        global.RVAR[47] = 1;
        global.RVAR[49] = 1;
        reset_tag = "boss[13]=0(Chefnaquer+Basket3)";
    }
    else if (rname == "rm_44_395") { global.boss[14] = false; reset_tag = "boss[14]=0(FnakkerFriends)"; }
    else if (rname == "rm_39_402") { global.boss[15] = false; global.boss[14] = true; global.boss[13] = true; reset_tag = "boss[15]=0(BankkrentP1)"; }
    else if (rname == "rm_1002_8") { global.boss[16] = false; global.CurrentWorld = 98; reset_tag = "boss[16]=0(BankkrentP2)"; }
    else if (instance_exists(objHarft)) { global.boss[19] = false; reset_tag = "boss[19]=0(Zwepel/Harft)"; }
    return reset_tag;
}

function scrCoopStopResidualRoomLoopSounds()
{
    if (instance_exists(objFnakkerDrumcirkelController))
    {
        with (objFnakkerDrumcirkelController)
        {
            if (variable_instance_exists(id, "SFDC_SAMPLE") && SFDC_SAMPLE != -1 && scrSoundIsPlaying(SFDC_SAMPLE))
            {
                scrSoundStop(SFDC_SAMPLE);
            }
            SFDC_SAMPLE = -1;
        }
    }
    if (instance_exists(objChefnaquerDoor))
    {
        with (objChefnaquerDoor)
        {
            if (variable_instance_exists(id, "SOUND") && SOUND != -1)
            {
                audio_stop_sound(SOUND);
                scrSoundStop(SOUND);
                SOUND = -1;
            }
            M = 0;
            vsp = 0;
        }
    }
    audio_stop_sound(106);
    if (instance_exists(objDSbliekMovie2Controller))
    {
        with (objDSbliekMovie2Controller)
        {
            if (variable_instance_exists(id, "SCHUIF_SOUND") && SCHUIF_SOUND != -1)
            {
                audio_stop_sound(SCHUIF_SOUND);
                scrSoundStop(SCHUIF_SOUND);
                SCHUIF_SOUND = -1;
            }
        }
    }
    audio_stop_sound(316);
    if (instance_exists(objBliekdoor))
    {
        with (objBliekdoor)
        {
            if (variable_instance_exists(id, "SOUND") && SOUND != -1)
            {
                audio_stop_sound(SOUND);
                scrSoundStop(SOUND);
                SOUND = -1;
            }
        }
    }
    if (instance_exists(objDustboss))
    {
        with (objDustboss)
        {
            scrSoundStop(2);
            scrSoundStop(0);
        }
    }
    if (instance_exists(objKnevis))
    {
        with (objKnevis)
        {
            scrSoundStop(3);
        }
    }
    if (instance_exists(objKnevisSuckin))
    {
        with (objKnevisSuckin)
        {
            scrSoundStop(0);
        }
    }
    if (instance_exists(objBankkrentBossController))
    {
        with (objBankkrentBossController)
        {
            if (variable_instance_exists(id, "SOUND_BASH") && SOUND_BASH != -1)
            {
                scrSoundStop(SOUND_BASH);
            }
            scrSoundStop(1);
        }
    }
    if (instance_exists(objBankkrentDefinitiveController))
    {
        with (objBankkrentDefinitiveController)
        {
            scrSoundStop(372);
            scrSoundStop(315);
            if (variable_instance_exists(id, "sound_id") && sound_id != -1)
            {
                scrSoundStop(sound_id);
            }
        }
    }
    if (instance_exists(objBobo))
    {
        with (objBobo)
        {
            if (variable_instance_exists(id, "braad_sound_snd") && braad_sound_snd != -1)
            {
                audio_stop_sound(braad_sound_snd);
                scrSoundStop(braad_sound_snd);
                braad_sound_snd = -1;
            }
            audio_stop_sound(270);
            if (variable_instance_exists(id, "poison_sound_snd") && poison_sound_snd != -1)
            {
                audio_stop_sound(poison_sound_snd);
                scrSoundStop(poison_sound_snd);
                poison_sound_snd = -1;
            }
            audio_stop_sound(83);
            if (variable_instance_exists(id, "buis_sound_snd") && buis_sound_snd != -1)
            {
                audio_stop_sound(buis_sound_snd);
                scrSoundStop(buis_sound_snd);
                buis_sound_snd = -1;
            }
            audio_stop_sound(473);
            if (variable_instance_exists(id, "swim_sound1_id") && swim_sound1_id != -1 && audio_is_playing(swim_sound1_id))
            {
                audio_stop_sound(swim_sound1_id);
            }
            if (variable_instance_exists(id, "swim_sound2_id") && swim_sound2_id != -1 && audio_is_playing(swim_sound2_id))
            {
                audio_stop_sound(swim_sound2_id);
            }
            if (variable_instance_exists(id, "walking_sound_id") && walking_sound_id != -1 && audio_is_playing(walking_sound_id))
            {
                audio_stop_sound(walking_sound_id);
            }
            if (variable_instance_exists(id, "walking_sound2_id") && walking_sound2_id != -1 && audio_is_playing(walking_sound2_id))
            {
                audio_stop_sound(walking_sound2_id);
            }
            if (variable_instance_exists(id, "heath_obj") && heath_obj != -1)
            {
                if (instance_exists(heath_obj))
                {
                    with (heath_obj) { instance_destroy(); }
                }
                heath_obj = -1;
            }
            col_w_water = false;
            heath = 0;
            poison = 0;
        }
    }
    return 1;
}

function scrCoopDebugWarpBossRoom(arg0)
{
    if (!instance_exists(objCoopManager))
    {
        return 0;
    }
    var step_dir = (arg0 < 0) ? -1 : 1;
    var total_warps = 16;
    var next_idx = 0;
    if (objCoopManager.debug_boss_warp_idx < 0)
    {
        next_idx = (step_dir < 0) ? (total_warps - 1) : 0;
    }
    else
    {
        next_idx = objCoopManager.debug_boss_warp_idx + step_dir;
        if (next_idx >= total_warps || next_idx < 0)
        {
            next_idx = (next_idx + total_warps) mod total_warps;
        }
    }
    objCoopManager.debug_boss_warp_idx = next_idx;

    var meta = scrCoopGetBossWarpEntry(next_idx);
    var rname = meta[0];
    var label = meta[1];
    var rx = meta[2];
    var ry = meta[3];
    var wx = meta[4];
    var wy = meta[5];

    var target_rm = asset_get_index(rname);
    if (target_rm < 0 || !room_exists(target_rm))
    {
        scrCoopShowDebugToast("Warp failed: room not found " + rname);
        return 0;
    }
    if (variable_global_exists("coop_downed") && global.coop_downed)
    {
        scrCoopReviveLocalPlayer(1.0, false);
    }
    scrCancelAllDialoguesAndChoices();
    scrCoopStopResidualRoomLoopSounds();
    audio_stop_all();
    if (instance_exists(objMusic))
    {
        with (objMusic)
        {
            CHANGE_ODIO_GROUP[0] = true;
            CHANGE_ODIO_GROUP[1] = true;
        }
    }
    scrMusicEvent(-1);
    scrResetKillAllPersistentObjects();
    scrCoopResetBossCamerasAndView();
    if (instance_exists(objBossHP))
    {
        with (objBossHP) { instance_destroy(); }
    }

    global.room_x_previous = rx;
    global.room_y_previous = ry;
    global.room_x = rx;
    global.room_y = ry;
    scrCoopInferRoomWorldFallback(target_rm, rx, ry);
    if (rname == "rm_9_13")
    {
        global.raylight_alpha = 0;
    }
    scrCoopRefreshRoomLightingBaseline();
    if (rname != "rm_9_13" && rname != "rm_8_205")
    {
        scrCoopClearDarkRoomDebugGlow();
    }
    objCoopManager.debug_dark_glow_active = (rname == "rm_9_13" || rname == "rm_8_205");

    var rtag = scrCoopResetRoomBossFlag(target_rm);
    var ltag = scrCoopGrantBossTestLoadout(rname);

    objCoopManager.debug_pending_warp_rm = target_rm;
    objCoopManager.debug_pending_warp_x = wx;
    objCoopManager.debug_pending_warp_y = wy;

    if (instance_exists(objBobo))
    {
        objBobo.x = wx;
        objBobo.y = wy;
        objBobo.xprevious = wx;
        objBobo.yprevious = wy;
        objBobo.xstart = wx;
        objBobo.ystart = wy;
        objBobo.wspeed = 0;
        objBobo.vsp = 0;
        objBobo.fhsp = 0;
        objBobo.fvsp = 0;
        objBobo.d_hspeed = 0;
        objBobo.d_vspeed = 0;
        objBobo.DEAD = 0;
        objBobo.visible = true;
    }
    if (instance_exists(objCamera))
    {
        objCamera.x = wx;
        objCamera.y = wy;
    }
    var dir_lbl = (step_dir < 0) ? scrCoopText("上个Boss", "PrevBoss") : scrCoopText("下个Boss", "NextBoss");
    scrCoopShowDebugToast(dir_lbl + " [" + string(next_idx + 1) + "/" + string(total_warps) + "] -> " + label + " [" + rname + "] (" + ltag + " | " + rtag + ")");
    room_goto(target_rm);
    return 1;
}

function scrCoopFindBossWarpEntryByRoomName(arg0)
{
    var rname = string(arg0);
    if (string_length(rname) <= 0)
    {
        return -1;
    }
    for (var wi = 0; wi < 16; wi += 1)
    {
        var meta = scrCoopGetBossWarpEntry(wi);
        if (meta[0] == rname)
        {
            return wi;
        }
    }
    return -1;
}

function scrCoopNeedsBossTestBootstrap(arg0, arg1)
{
    var target_rm = arg0;
    var rname = string(arg1);
    if (!scrCoopIsLocalBossPrereqMet(target_rm, 0))
    {
        return true;
    }
    if (rname == "rm_42_402")
    {
        return (!global.boss[14] || global.boss[13] || global.boss[11] || global.RVAR[43] || global.RVAR[44] || !global.RVAR[94]);
    }
    if (rname == "rm_38_402")
    {
        return (!global.boss[14] || !global.boss[13] || global.boss[11] || global.RVAR[43] || global.RVAR[44]);
    }
    if (rname == "rm_45_398")
    {
        return (global.RVAR[38] != -1050 || global.boss[12]);
    }
    if (rname == "rm_43_394")
    {
        return (global.RVAR[45] != 1 || global.RVAR[46] != 1 || global.RVAR[47] != 1 || global.RVAR[49] != 1 || global.boss[13]);
    }
    if (rname == "rm_44_395")
    {
        return (global.boss[14] != 0);
    }
    if (rname == "rm_18_9")
    {
        return (global.RVAR[1] <= 0 || global.RVAR[3] != 0 || global.RVAR[4] != 0 || global.boss[2]);
    }
    if (rname == "rm_15_12")
    {
        return (global.Quest[4] == 0 || global.boss[1]);
    }
    if (rname == "rm_19_12")
    {
        return (global.Quest[5] == 0 || global.boss[3]);
    }
    if (rname == "rm_24_399")
    {
        return (global.CurrentWorld != 8 || global.boss[9]);
    }
    if (rname == "rm_39_402")
    {
        return (!global.boss[14] || !global.boss[13] || global.boss[15]);
    }
    if (rname == "rm_1002_8")
    {
        return (global.CurrentWorld != 98 || global.boss[16]);
    }
    if (rname == "rm_9_13" && global.boss[4]) { return true; }
    if (rname == "rm_13_12" && global.boss[5]) { return true; }
    if (rname == "rm_11_8" && global.boss[6]) { return true; }
    if (rname == "rm_2_12" && global.boss[7]) { return true; }
    if (rname == "rm_8_205" && global.boss[8]) { return true; }
    if (rname == "rm_18_404" && global.boss[10]) { return true; }
    return false;
}

function scrCoopFindPrimaryTeleportPeer()
{
    if (!instance_exists(objCoopManager) || !variable_global_exists("coop_mode") || global.coop_mode == 0)
    {
        return 0;
    }
    if (global.coop_local_pid != 1 && objCoopManager.slot_active[1] && objCoopManager.slot_room[1] >= 0)
    {
        return 1;
    }
    for (var i = 1; i <= 4; i += 1)
    {
        if (i != global.coop_local_pid && objCoopManager.slot_active[i] && objCoopManager.slot_room[i] >= 0)
        {
            return i;
        }
    }
    return 0;
}

function scrCoopCloseLiveCoopMenuForTeleport()
{
    if (instance_exists(objCoopMenu))
    {
        with (objCoopMenu)
        {
            if (edit_field != -1)
            {
                scrCoopCommitEditField();
            }
            instance_destroy();
        }
    }
    if (instance_exists(objPause))
    {
        with (objPause)
        {
            if (variable_instance_exists(id, "coop_live_pause") && coop_live_pause)
            {
                ResumeGame = true;
                instance_destroy();
            }
            else
            {
                ResumeGame = true;
            }
        }
    }
    return 1;
}

function scrCoopTeleportToPeer(arg0)
{
    if (!instance_exists(objCoopManager) || !variable_global_exists("coop_mode") || global.coop_mode == 0 || scrCoopIsInTitleScreen())
    {
        return 0;
    }
    var t_pid = arg0;
    if (t_pid < 1 || t_pid > 4 || t_pid == global.coop_local_pid || !objCoopManager.slot_active[t_pid] || objCoopManager.slot_room[t_pid] < 0)
    {
        t_pid = scrCoopFindPrimaryTeleportPeer();
    }
    if (t_pid <= 0)
    {
        scrCoopShowNetToast(scrCoopText("暂无处于游戏房间内的队友可传送", "No teammate in a world room to teleport to"), 1);
        scrSound(1);
        return 0;
    }

    var target_rm = objCoopManager.slot_room[t_pid];
    if (target_rm < 0 || !room_exists(target_rm))
    {
        scrCoopShowNetToast(scrCoopText("队友所在房间无效", "Teammate room unavailable"), 1);
        scrSound(1);
        return 0;
    }

    var rname = room_get_name(target_rm);
    var warp_idx = scrCoopFindBossWarpEntryByRoomName(rname);
    var wx = instance_exists(objBobo) ? objBobo.x : 240;
    var wy = instance_exists(objBobo) ? objBobo.y : 260;
    var rx = global.room_x;
    var ry = global.room_y;

    if (warp_idx >= 0)
    {
        var wmeta = scrCoopGetBossWarpEntry(warp_idx);
        rx = wmeta[2];
        ry = wmeta[3];
        wx = wmeta[4];
        wy = wmeta[5];
    }
    else
    {
        var parsed_xy = scrCoopParseAnyRoomXY(target_rm);
        if (parsed_xy[0])
        {
            rx = parsed_xy[1];
            ry = parsed_xy[2];
        }
    }

    var av = objCoopManager.slot_avatar[t_pid];
    if (av != noone && instance_exists(av) && av.has_first_pos && av.remote_room == target_rm && av.net_x > 16 && av.net_y > 16)
    {
        wx = av.net_x;
        wy = av.net_y;
    }

    var peer_nm = string(objCoopManager.slot_name[t_pid]);
    if (string_length(peer_nm) <= 0) { peer_nm = "P" + string(t_pid); }

    scrSound(3);
    scrCoopCloseLiveCoopMenuForTeleport();

    if (target_rm == scrCoopGetActualRoom())
    {
        if (variable_global_exists("coop_downed") && global.coop_downed)
        {
            scrCoopReviveLocalPlayer(1.0, true);
        }
        if (instance_exists(objBobo))
        {
            objBobo.x = wx;
            objBobo.y = wy;
            objBobo.xprevious = wx;
            objBobo.yprevious = wy;
            objBobo.wspeed = 0;
            objBobo.vsp = 0;
            objBobo.fhsp = 0;
            objBobo.fvsp = 0;
            objBobo.PARALYZED = 0;
        }
        if (instance_exists(objCamera))
        {
            objCamera.x = wx;
            objCamera.y = wy;
        }
        scrCoopShowNetToast(scrCoopText("已传送至 " + peer_nm + " 身边", "Teleported to " + peer_nm), 0);
        return 1;
    }

    if (variable_global_exists("coop_downed") && global.coop_downed)
    {
        scrCoopReviveLocalPlayer(1.0, false);
    }
    scrCancelAllDialoguesAndChoices();
    scrCoopStopResidualRoomLoopSounds();
    audio_stop_all();
    if (instance_exists(objMusic))
    {
        with (objMusic)
        {
            CHANGE_ODIO_GROUP[0] = true;
            CHANGE_ODIO_GROUP[1] = true;
        }
    }
    scrMusicEvent(-1);
    scrResetKillAllPersistentObjects();
    scrCoopResetBossCamerasAndView();
    if (instance_exists(objBossHP))
    {
        with (objBossHP) { instance_destroy(); }
    }

    global.room_x_previous = rx;
    global.room_y_previous = ry;
    global.room_x = rx;
    global.room_y = ry;
    scrCoopInferRoomWorldFallback(target_rm, rx, ry);
    if (rname == "rm_9_13")
    {
        global.raylight_alpha = 0;
    }
    scrCoopRefreshRoomLightingBaseline();
    if (rname != "rm_9_13" && rname != "rm_8_205")
    {
        scrCoopClearDarkRoomDebugGlow();
    }
    objCoopManager.debug_dark_glow_active = (rname == "rm_9_13" || rname == "rm_8_205");

    var boot_note = "";
    if (scrCoopIsDebugHotkeysAllowed() && variable_global_exists("coop_debug_hotkeys") && global.coop_debug_hotkeys)
    {
        if (scrCoopNeedsBossTestBootstrap(target_rm, rname))
        {
            var r_boot = scrCoopResetRoomBossFlag(target_rm);
            var l_boot = scrCoopGrantBossTestLoadout(rname);
            boot_note = " + " + r_boot + " / " + l_boot;
        }
        else if (warp_idx >= 0 || rname == "rm_38_402")
        {
            scrCoopGrantBossTestLoadout(rname);
        }
    }

    objCoopManager.debug_pending_warp_rm = target_rm;
    objCoopManager.debug_pending_warp_x = wx;
    objCoopManager.debug_pending_warp_y = wy;
    if (warp_idx >= 0)
    {
        objCoopManager.debug_boss_warp_idx = warp_idx;
    }

    if (instance_exists(objBobo))
    {
        objBobo.x = wx;
        objBobo.y = wy;
        objBobo.xprevious = wx;
        objBobo.yprevious = wy;
        objBobo.xstart = wx;
        objBobo.ystart = wy;
        objBobo.wspeed = 0;
        objBobo.vsp = 0;
        objBobo.fhsp = 0;
        objBobo.fvsp = 0;
        objBobo.d_hspeed = 0;
        objBobo.d_vspeed = 0;
        objBobo.DEAD = 0;
        objBobo.visible = true;
    }
    if (instance_exists(objCamera))
    {
        objCamera.x = wx;
        objCamera.y = wy;
    }
    scrCoopShowDebugToast(scrCoopText("已传送至 " + peer_nm + " 房间 " + rname + boot_note, "Teleported to " + peer_nm + " @ " + rname + boot_note));
    room_goto(target_rm);
    return 1;
}

function scrCoopDebugMenuTeleportStep()
{
    if (!visible || sub_page != 0 || edit_field != -1 || ui_time <= 2)
    {
        return 0;
    }
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0 || scrCoopIsInTitleScreen() || !instance_exists(objCoopManager))
    {
        return 0;
    }
    var def_pid = scrCoopFindPrimaryTeleportPeer();
    if (def_pid <= 0)
    {
        return 0;
    }

    if (keyboard_check_pressed(ord("T")))
    {
        return scrCoopTeleportToPeer(def_pid);
    }
    if (!global.menu_select)
    {
        return 0;
    }

    var curx = global.CursorXgui;
    var cury = global.CursorYgui;
    var btn_x1 = x + panel_w - 110;
    var btn_y1 = y + 44;
    var btn_x2 = x + panel_w - 18;
    var btn_y2 = y + 59;
    if (curx >= btn_x1 && curx <= btn_x2 && cury >= btn_y1 && cury <= btn_y2)
    {
        return scrCoopTeleportToPeer(def_pid);
    }

    var cell_idx = 0;
    for (var i = 1; i <= 4; i += 1)
    {
        if (objCoopManager.slot_active[i])
        {
            var g_col = cell_idx mod 2;
            var g_row = cell_idx div 2;
            var cell_x = (g_col == 0) ? (x + 20) : (x + 184);
            var cell_y = (g_row == 0) ? (y + 63) : (y + 80);
            if (i != global.coop_local_pid && objCoopManager.slot_room[i] >= 0)
            {
                if (curx >= cell_x && curx <= (cell_x + 156) && cury >= cell_y && cury <= (cell_y + 16))
                {
                    return scrCoopTeleportToPeer(i);
                }
            }
            cell_idx += 1;
        }
    }
    return 0;
}

function scrCoopDebugMenuOverlayDraw()
{
    if (!visible || sub_page != 0 || !variable_global_exists("coop_mode") || global.coop_mode == 0 || scrCoopIsInTitleScreen() || !instance_exists(objCoopManager))
    {
        return 0;
    }
    var def_pid = scrCoopFindPrimaryTeleportPeer();
    if (def_pid <= 0)
    {
        return 0;
    }

    var curx = global.CursorXgui;
    var cury = global.CursorYgui;
    var btn_x1 = x + panel_w - 110;
    var btn_y1 = y + 44;
    var btn_x2 = x + panel_w - 18;
    var btn_y2 = y + 59;
    var btn_hot = (edit_field == -1 && curx >= btn_x1 && curx <= btn_x2 && cury >= btn_y1 && cury <= btn_y2);

    draw_set_alpha_optimalised(btn_hot ? 0.92 : 0.72);
    draw_set_kolor_optimalised(btn_hot ? make_colour_rgb(55, 145, 110) : make_colour_rgb(35, 90, 115));
    scrDrawRectangle(btn_x1, btn_y1, btn_x2, btn_y2, false);
    draw_set_alpha_optimalised(1);
    var tp_lbl = (def_pid == 1 && global.coop_local_pid != 1)
        ? scrCoopText("传送至房主 T", "TP to Host T")
        : scrCoopText("传送至队友 T", "TP to Peer T");
    scrCoopDrawText((btn_x1 + btn_x2) * 0.5, btn_y1 + 2, tp_lbl, fa_center, btn_hot ? make_colour_rgb(255, 250, 185) : make_colour_rgb(215, 248, 255), 0.64);

    var cell_idx = 0;
    for (var i = 1; i <= 4; i += 1)
    {
        if (objCoopManager.slot_active[i])
        {
            var g_col = cell_idx mod 2;
            var g_row = cell_idx div 2;
            var cell_x = (g_col == 0) ? (x + 20) : (x + 184);
            var cell_y = (g_row == 0) ? (y + 63) : (y + 80);
            if (i != global.coop_local_pid && objCoopManager.slot_room[i] >= 0 && edit_field == -1)
            {
                if (curx >= cell_x && curx <= (cell_x + 156) && cury >= cell_y && cury <= (cell_y + 16))
                {
                    draw_set_alpha_optimalised(0.22);
                    draw_set_kolor_optimalised(make_colour_rgb(120, 255, 200));
                    scrDrawRectangle(cell_x, cell_y, cell_x + 156, cell_y + 15, false);
                    draw_set_alpha_optimalised(1);
                }
            }
            cell_idx += 1;
        }
    }
    draw_set_alpha_optimalised(1);
    draw_set_kolor_optimalised(16777215);
    return 1;
}

function scrCoopExecuteLocalInstantKill()
{
    if (scrCoopIsInTitleScreen())
    {
        return "in_title";
    }
    if (is_message())
    {
        scrCancelAllDialoguesAndChoices();
    }

    var _kb_ik_rm = scrCoopGetActualRoom();
    var _kb_ik_kind = scrCoopBossKernelFindActiveV2Kind(_kb_ik_rm);
    if (_kb_ik_kind <= 0)
    {
        var _kb_ik_cand = scrCoopBossResolveKindByObject(_kb_ik_rm, 0);
        if (scrCoopBossIsKindV2(_kb_ik_cand))
        {
            _kb_ik_kind = _kb_ik_cand;
        }
    }
    if (_kb_ik_kind > 0)
    {
        var _kb_ik_res = scrCoopBossKernelExecuteInstantKill(_kb_ik_kind);
        if (is_string(_kb_ik_res) && string_length(_kb_ik_res) > 0)
        {
            return _kb_ik_res;
        }
    }

    // 普通房间清怪兜底：秒杀当前房间内所有可战斗普通敌怪
    var killed_mobs = 0;
    if (instance_exists(parEnemy))
    {
        with (parEnemy)
        {
            if (object_index == objBlione1 && variable_instance_exists(id, "CONVERSATION") && CONVERSATION != "")
            {
                continue;
            }
            if (object_index == objSpierBlione || object_index == objSpierBlione2_blafknoft)
            {
                continue;
            }
            if (variable_instance_exists(id, "Hp") && Hp[1] > 0)
            {
                var _old_hp = Hp[1];
                Hp[1] = 0;
                scrCoopOnLocalEnemyDamaged(id, noone, max(1, round(_old_hp)), x, y);
                scrEnemyDie();
                killed_mobs += 1;
            }
        }
    }
    if (killed_mobs > 0)
    {
        return "普通敌怪 x" + string(killed_mobs);
    }
    return "none";
}

function scrCoopSendDebugInstaKill(arg0)
{
    var rm_id = arg0;
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0 || rm_id < 0)
    {
        return 0;
    }
    with (objCoopManager)
    {
        buffer_seek(tx_buf, buffer_seek_start, 0);
        buffer_write(tx_buf, buffer_u16, 22352);
        buffer_write(tx_buf, buffer_u8, 40);
        buffer_write(tx_buf, buffer_u8, global.coop_local_pid);
        buffer_write(tx_buf, buffer_s16, rm_id);
        scrCoopSendTxBufToRoomPeers(rm_id, false);
    }
    return 1;
}

function scrCoopHandleDebugInstaKillPacket(arg0, arg1)
{
    var buf = arg0;
    var bsize = arg1;
    var s_pid = buffer_read(buf, buffer_u8);
    var rm_id = buffer_read(buf, buffer_s16);

    if (!scrCoopIsDebugHotkeysAllowed() || !variable_global_exists("coop_debug_hotkeys") || !global.coop_debug_hotkeys)
    {
        return 0;
    }
    if (s_pid <= 0 || s_pid > 4 || s_pid == global.coop_local_pid)
    {
        return 0;
    }
    if (global.coop_mode == 1)
    {
        scrCoopRelayPacketToRoomPeers(s_pid, rm_id, buf, bsize);
    }
    if (scrCoopIsInTitleScreen() || scrCoopGetActualRoom() != rm_id || scrCoopIsWipeFrozen())
    {
        return 0;
    }
    var has_boss_here = (scrCoopFindAnyLiveBoss() != noone || instance_exists(objFishyCreator) || instance_exists(objDUSTBALL) || instance_exists(objMurk));
    var am_auth = has_boss_here ? scrCoopAmIBossAuthority(rm_id) : scrCoopAmIRoomAuthority(rm_id);
    if (!am_auth)
    {
        return 0;
    }
    var ktag = scrCoopExecuteLocalInstantKill();
    if (ktag != "none" && ktag != "in_title")
    {
        if (scrCoopSameRoomCount() > 0 && scrCoopAmIRoomAuthority(rm_id))
        {
            scrCoopSendEnemySnapshotFullTcpNow();
        }
        scrCoopShowDebugToast(scrCoopText("收到 P" + string(s_pid) + " 的 F3 秒杀指令 -> 已秒杀 " + ktag, "P" + string(s_pid) + " F3 InstaKill -> " + ktag));
    }
    return 1;
}

function scrCoopTriggerDebugInstantKill()
{
    var my_rm = scrCoopGetActualRoom();
    if (my_rm < 0 || scrCoopIsInTitleScreen())
    {
        return 0;
    }
    var is_online_same = (variable_global_exists("coop_mode") && global.coop_mode != 0 && scrCoopSameRoomCount() > 0);
    if (is_online_same)
    {
        var has_boss_here = (scrCoopFindAnyLiveBoss() != noone || instance_exists(objFishyCreator) || instance_exists(objDUSTBALL) || instance_exists(objMurk));
        var am_auth = has_boss_here ? scrCoopAmIBossAuthority(my_rm) : scrCoopAmIRoomAuthority(my_rm);
        if (!am_auth)
        {
            scrCoopSendDebugInstaKill(my_rm);
            scrCoopShowDebugToast(scrCoopText("F3: 已向当前房间控怪端发送秒杀指令", "F3: Sent InstaKill command to room/Boss authority"));
            return 1;
        }
    }
    var ktag = scrCoopExecuteLocalInstantKill();
    if (ktag == "none")
    {
        scrCoopShowDebugToast(scrCoopText("F3: 当前房间没有可秒杀的存活 Boss 或敌怪", "F3: No active Boss or hostile enemy in current room"));
    }
    else
    {
        if (is_online_same && scrCoopAmIRoomAuthority(my_rm))
        {
            scrCoopSendEnemySnapshotFullTcpNow();
        }
        scrCoopShowDebugToast(scrCoopText("F3 秒杀成功 -> " + ktag, "F3 InstaKill -> " + ktag));
    }
    return 1;
}

function scrCoopUpdateDebugHotkeys()
{
    if (!scrCoopIsDebugHotkeysAllowed())
    {
        return 0;
    }
    if (!window_has_focus())
    {
        return 0;
    }
    if (instance_exists(objCoopMenu) && objCoopMenu.edit_field != -1)
    {
        return 0;
    }
    var ctrl_held = keyboard_check(vk_control);
    var shift_held = keyboard_check(vk_shift);

    if (ctrl_held && shift_held && keyboard_check_pressed(vk_f9))
    {
        if (!variable_global_exists("coop_debug_hotkeys"))
        {
            global.coop_debug_hotkeys = false;
        }
        global.coop_debug_hotkeys = !global.coop_debug_hotkeys;
        scrCoopSaveConfig();
        if (global.coop_debug_hotkeys)
        {
            scrCoopShowDebugToast(scrCoopText("调试热键已开启: F3秒杀 | F6上个Boss | F7下个Boss | F9自杀 | F10复活 | F11重进 | Shift+F11重置", "DEBUG_HOTKEYS ON: F3=InstaKill | F6=PrevBoss | F7=NextBoss | F9=Suicide | F10=Revive | F11=Reload | Shift+F11=Reset"));
        }
        else
        {
            scrCoopShowDebugToast(scrCoopText("调试热键已关闭 (Ctrl+Shift+F9 可重新开启)", "DEBUG_HOTKEYS OFF (Ctrl+Shift+F9 to enable)"));
        }
        return 1;
    }

    if (!variable_global_exists("coop_debug_hotkeys") || !global.coop_debug_hotkeys)
    {
        return 0;
    }
    if (scrCoopIsInTitleScreen() || scrCoopIsGameFrozenByPause())
    {
        return 0;
    }

    if ((!ctrl_held && !shift_held && keyboard_check_pressed(vk_f3)) || (!ctrl_held && shift_held && keyboard_check_pressed(vk_f9)))
    {
        scrCoopTriggerDebugInstantKill();
        return 1;
    }

    if (!ctrl_held && !shift_held && keyboard_check_pressed(vk_f5))
    {
        scrCoopTeleportToPeer(0);
        return 1;
    }

    if (keyboard_check_pressed(vk_f6) || (ctrl_held && !shift_held && keyboard_check_pressed(vk_f10)))
    {
        scrCoopDebugWarpBossRoom(-1);
        return 1;
    }

    if (keyboard_check_pressed(vk_f7) || (ctrl_held && !shift_held && keyboard_check_pressed(vk_f11)))
    {
        scrCoopDebugWarpBossRoom(1);
        return 1;
    }

    if (!ctrl_held && !shift_held && keyboard_check_pressed(vk_f9))
    {
        if (instance_exists(objBobo))
        {
            if (variable_global_exists("coop_downed") && global.coop_downed)
            {
                scrCoopShowDebugToast(scrCoopText("F9: 当前已处于倒地观战状态 (按 F10 可立刻复活)", "F9: Already downed/spectating (Press F10 to revive)"));
            }
            else if (objBobo.DEAD == 0)
            {
                if (instance_exists(objDSboboCantDie))
                {
                    with (objDSboboCantDie) { instance_destroy(); }
                }
                scrCoopShowDebugToast(scrCoopText("F9: 触发快速自杀 -> 检测观战拦截", "F9: Triggering suicide -> testing death-to-spectate intercept"));
                with (objBobo)
                {
                    Hp[1] = 0;
                    visible = true;
                    scrBoboDead();
                }
            }
        }
        return 1;
    }

    if (!ctrl_held && !shift_held && keyboard_check_pressed(vk_f10))
    {
        var _had_dark_glow = ((instance_exists(objCoopManager) && variable_instance_exists(objCoopManager, "debug_dark_glow_active") && objCoopManager.debug_dark_glow_active) || instance_exists(objDSfoodeffectMain) || (instance_exists(objBobo) && (objBobo.col[1] != 16777215 || scrCheckWehaQ(105) > 0)));
        if (variable_global_exists("coop_downed") && global.coop_downed)
        {
            scrCoopReviveLocalPlayer(1.0, true);
            scrCoopShowDebugToast(scrCoopText("F10: 已从倒地观战满血复活", "F10: Revived from downed/spectate at 100% HP"));
        }
        else if (instance_exists(objBobo))
        {
            objBobo.Hp[1] = max(objBobo.Hp[2], 10);
            objBobo.heath = 0;
            objBobo.poison = 0;
            objBobo.PARALYZED = 0;
            objBobo.visible = true;
            scrCoopShowDebugToast(scrCoopText("F10: 本地血量与异常状态已回满", "F10: Local HP restored & status cleared"));
        }
        if (_had_dark_glow && (room == rm_9_13 || room == rm_8_205))
        {
            scrCoopEnsureDarkRoomDebugGlow();
        }
        return 1;
    }

    if (!ctrl_held && keyboard_check_pressed(vk_f11))
    {
        if (variable_global_exists("coop_downed") && global.coop_downed)
        {
            scrCoopReviveLocalPlayer(1.0, false);
        }
        scrCancelAllDialoguesAndChoices();
        scrCoopStopResidualRoomLoopSounds();
        audio_stop_all();
        if (instance_exists(objMusic))
        {
            with (objMusic)
            {
                CHANGE_ODIO_GROUP[0] = true;
                CHANGE_ODIO_GROUP[1] = true;
            }
        }
        scrMusicEvent(-1);
        scrCoopResetBossCamerasAndView();
        if (instance_exists(objBossHP))
        {
            with (objBossHP) { instance_destroy(); }
        }
        var cur_parsed = scrCoopParseAnyRoomXY(room);
        if (cur_parsed[0])
        {
            global.room_x = cur_parsed[1];
            global.room_y = cur_parsed[2];
            global.room_x_previous = cur_parsed[1];
            global.room_y_previous = cur_parsed[2];
        }
        scrCoopInferRoomWorldFallback(room, global.room_x, global.room_y);
        scrCoopRefreshRoomLightingBaseline();
        if (shift_held)
        {
            var rtag2 = scrCoopResetRoomBossFlag(room);
            var cur_rname = room_get_name(room);
            var match_wi = scrCoopFindBossWarpEntryByRoomName(cur_rname);
            var swx = instance_exists(objBobo) ? objBobo.x : 240;
            var swy = instance_exists(objBobo) ? objBobo.y : 260;
            if (match_wi >= 0)
            {
                var smeta = scrCoopGetBossWarpEntry(match_wi);
                swx = smeta[4];
                swy = smeta[5];
                scrCoopGrantBossTestLoadout(cur_rname);
            }
            if (instance_exists(objCoopManager))
            {
                objCoopManager.debug_pending_warp_rm = room;
                objCoopManager.debug_pending_warp_x = swx;
                objCoopManager.debug_pending_warp_y = swy;
            }
            if (room == rm_45_398 && instance_exists(objFnakkerDrumcirkelController))
            {
                with (objFnakkerDrumcirkelController)
                {
                    if (variable_instance_exists(id, "SFDC_SAMPLE") && SFDC_SAMPLE != -1 && scrSoundIsPlaying(SFDC_SAMPLE))
                    {
                        scrSoundStop(SFDC_SAMPLE);
                    }
                    instance_destroy();
                }
            }
            scrCoopShowDebugToast(scrCoopText("Shift+F11: 重置当前房间 Boss 并重进 (" + rtag2 + ")", "Shift+F11: Reset room Boss & reload (" + rtag2 + ")"));
        }
        else
        {
            scrCoopShowDebugToast(scrCoopText("F11: 重新进入当前房间 (测试晚进房同步)", "F11: Re-entering current room (late-join sync test)"));
        }
        room_goto(room);
        return 1;
    }

    return 0;
}

function scrCoopRecordRm43SfxFire(arg0, arg1, arg2, arg3, arg4)
{
    if (room != rm_43_394 || !instance_exists(objCoopManager))
    {
        return 0;
    }
    var _api = string(arg0);
    var _oid = round(arg1);
    var _sid = round(arg2);
    var _lp = (arg3 != 0 && arg3 != -1) ? 1 : 0;
    var _stag = string(arg4);

    var _onm = (_oid >= 0 && object_exists(_oid)) ? object_get_name(_oid) : ("obj" + string(_oid));
    var _snm = (_sid >= 0 && audio_exists(_sid)) ? audio_get_name(_sid) : ("snd" + string(_sid));
    var _bkey = _onm + "#" + string(_oid) + "->" + string(_sid) + ":" + _snm + "[" + _api + (_lp ? ",loop" : "") + ((string_length(_stag) > 0) ? ("," + _stag) : "") + "]";

    with (objCoopManager)
    {
        if (!variable_instance_exists(id, "rm43_sfx_cnt"))
        {
            rm43_sfx_cnt = 0;
            rm43_sfx_last_ms = current_time;
        }
        var _found = -1;
        for (var _bi = 0; _bi < rm43_sfx_cnt; _bi += 1)
        {
            if (rm43_sfx_key[_bi] == _bkey)
            {
                _found = _bi;
                break;
            }
        }
        if (_found >= 0)
        {
            rm43_sfx_hits[_found] += 1;
        }
        else if (rm43_sfx_cnt < 40)
        {
            var _ni = rm43_sfx_cnt;
            rm43_sfx_key[_ni] = _bkey;
            rm43_sfx_hits[_ni] = 1;
            rm43_sfx_cnt += 1;
        }
    }
    return 1;
}

function scrCoopAuditRm43ActiveAudioTick()
{
    if (room != rm_43_394)
    {
        return 0;
    }
    if (!variable_instance_exists(id, "rm43_audio_audit_tick"))
    {
        rm43_audio_audit_tick = 0;
    }
    if (!variable_instance_exists(id, "rm43_sfx_cnt"))
    {
        rm43_sfx_cnt = 0;
        rm43_sfx_last_ms = current_time;
    }

    rm43_audio_audit_tick += 1;
    if (rm43_audio_audit_tick >= 30)
    {
        rm43_audio_audit_tick = 0;
        var _act_cnt = 0;
        var _act_line = "";
        for (var _sid = 0; _sid < 951; _sid += 1)
        {
            if (audio_exists(_sid) && audio_is_playing(_sid))
            {
                _act_cnt += 1;
                var _nm = audio_get_name(_sid);
                var _gn = audio_sound_get_gain(_sid);
                var _pt = audio_sound_get_pitch(_sid);
                if (string_length(_act_line) > 0)
                {
                    _act_line += " | ";
                }
                _act_line += "#" + string(_sid) + ":" + string(_nm) + "(g=" + string_format(_gn, 1, 2) + ",p=" + string_format(_pt, 1, 2) + ")";
            }
        }
        var _bobo_info = "";
        if (instance_exists(objBobo))
        {
            _bobo_info = " bobo=(" + string(round(objBobo.x)) + "," + string(round(objBobo.y)) + ",h=" + string_format(objBobo.heath, 1, 2) + ",braad=" + string(objBobo.braad_sound_snd) + ",walk=" + string(objBobo.walking_sound_id) + "/" + string(objBobo.walking_sound2_id) + ",swim=" + string(objBobo.swim_sound1_id) + "/" + string(objBobo.swim_sound2_id) + ")";
        }
        scrCoopLog("[RM43_AUDIO_ACTIVE] playing=" + string(_act_cnt) + _bobo_info + " -> " + ((_act_cnt > 0) ? _act_line : "NONE"));
    }

    if ((current_time - rm43_sfx_last_ms) >= 1000)
    {
        rm43_sfx_last_ms = current_time;
        if (rm43_sfx_cnt > 0)
        {
            var _fire_tot = 0;
            var _fire_line = "";
            for (var _fi = 0; _fi < rm43_sfx_cnt; _fi += 1)
            {
                _fire_tot += rm43_sfx_hits[_fi];
                if (string_length(_fire_line) > 0)
                {
                    _fire_line += " | ";
                }
                _fire_line += rm43_sfx_key[_fi] + " x" + string(rm43_sfx_hits[_fi]);
            }
            rm43_sfx_cnt = 0;
            scrCoopLog("[RM43_SFX_FIRE] 1s_total=" + string(_fire_tot) + " -> " + _fire_line);
        }
    }
    return 1;
}
