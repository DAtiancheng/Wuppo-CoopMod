// 发版单一总开关：默认 false 关闭全部调试热键与调试 HUD 提示（开发构建可通过 -EnableDebugHotkeys 开启）
global.COOP_DEBUG_HOTKEYS = false;
if (global.COOP_DEBUG_HOTKEYS)
{
    global.coop_debug_hotkeys = true;
}

function scrCoopIsAudioRadarActive()
{
    return (variable_global_exists("coop_mode") && global.coop_mode != 0)
        || (variable_global_exists("COOP_DEBUG_HOTKEYS") && global.COOP_DEBUG_HOTKEYS);
}

function scrCoopAudioRadarEnsureInit()
{
    if (variable_global_exists("coop_ar_inited") && global.coop_ar_inited)
    {
        return 1;
    }
    global.coop_ar_inited = true;
    if (!variable_global_exists("coop_audio_radar_hud"))
    {
        global.coop_audio_radar_hud = false;
    }
    for (var _i = 0; _i < 16; _i += 1)
    {
        global.coop_ar_snd[_i] = -1;
        global.coop_ar_last_ms[_i] = -99999;
        global.coop_ar_win_ms[_i] = -99999;
        global.coop_ar_cnt500[_i] = 0;
        global.coop_ar_rate_ps[_i] = 0;
        global.coop_ar_frame_ms[_i] = -99999;
        global.coop_ar_frame_cnt[_i] = 0;
        global.coop_ar_buzz_log_ms[_i] = -99999;
        global.coop_ar_caller[_i] = -1;
        global.coop_ar_vol[_i] = 1.0;
        global.coop_ar_pitch[_i] = 1.0;
        global.coop_ar_last_inst[_i] = -1;
        global.coop_ar_hb_cnt[_i] = 0;
    }
    global.coop_ar_hb_ticks = 0;
    global.coop_ar_rol_win_ms = -99999;
    global.coop_ar_rol_cnt = 0;
    global.coop_ar_rol_inst = -1;
    global.coop_ar_coin_win_ms = -99999;
    global.coop_ar_coin_cnt = 0;
    global.coop_ar_coin_inst = -1;
    global.coop_ar_dia_win_ms = -99999;
    global.coop_ar_t56_ms = -99999;
    global.coop_ar_t177_ms = -99999;
    global.coop_ar_t190_ms = -99999;
    global.coop_ar_t558_ms = -99999;
    global.coop_ar_t559_ms = -99999;
    global.coop_ar_t560_ms = -99999;
    for (var _di = 0; _di < 10; _di += 1)
    {
        global.coop_ar_drop_ms[_di] = -99999;
    }
    for (var _mi = 0; _mi < 12; _mi += 1)
    {
        global.coop_ar_mburst_ms[_mi] = -99999;
    }
    for (var _bi = 0; _bi < 4; _bi += 1)
    {
        global.coop_ar_bgm_line[_bi] = "";
        global.coop_ar_bgm_ms[_bi] = -99999;
    }
    global.coop_ar_bgm_last_caller = "none";
    global.coop_ar_bgm_restart_until_ms = -99999;
    global.coop_ar_bgm_restart_song = -1;
    global.coop_ar_buzz_total_cnt = 0;
    global.coop_ar_bgm_restart_cnt = 0;
    if (!variable_global_exists("coop_ar_exc_cnt"))
    {
        global.coop_ar_exc_cnt = 0;
    }
    return 1;
}

function scrCoopAudioSafeName(arg0)
{
    var _s = round(arg0);
    if (_s >= 0 && audio_exists(_s))
    {
        return audio_get_name(_s);
    }
    return "snd#" + string(_s);
}

function scrCoopObjSafeName(arg0)
{
    var _o = round(arg0);
    if (_o >= 0 && object_exists(_o))
    {
        return object_get_name(_o);
    }
    return "obj#" + string(_o);
}

function scrCoopRoomSafeName(arg0)
{
    var _r = round(arg0);
    if (_r >= 0 && room_exists(_r))
    {
        return room_get_name(_r);
    }
    return "rm#" + string(_r);
}

function scrCoopAudioRadarFindOrAllocSlot(arg0, arg1)
{
    var _snd = round(arg0);
    var _now = arg1;
    var _empty_idx = -1;
    var _oldest_idx = 0;
    var _oldest_ms = 999999999;
    for (var _i = 0; _i < 16; _i += 1)
    {
        if (global.coop_ar_snd[_i] == _snd)
        {
            return _i;
        }
        if (_empty_idx < 0 && global.coop_ar_snd[_i] < 0)
        {
            _empty_idx = _i;
        }
        if (global.coop_ar_last_ms[_i] < _oldest_ms)
        {
            _oldest_ms = global.coop_ar_last_ms[_i];
            _oldest_idx = _i;
        }
    }
    var _pick = (_empty_idx >= 0) ? _empty_idx : _oldest_idx;
    global.coop_ar_snd[_pick] = _snd;
    global.coop_ar_last_ms[_pick] = _now;
    global.coop_ar_win_ms[_pick] = _now;
    global.coop_ar_cnt500[_pick] = 0;
    global.coop_ar_rate_ps[_pick] = 0;
    global.coop_ar_frame_ms[_pick] = -99999;
    global.coop_ar_frame_cnt[_pick] = 0;
    global.coop_ar_buzz_log_ms[_pick] = -99999;
    global.coop_ar_caller[_pick] = -1;
    global.coop_ar_vol[_pick] = 1.0;
    global.coop_ar_pitch[_pick] = 1.0;
    global.coop_ar_last_inst[_pick] = -1;
    global.coop_ar_hb_cnt[_pick] = 0;
    return _pick;
}

function scrCoopAudioRadarBumpWindow(arg0, arg1, arg2, arg3)
{
    var _sl = arg0;
    var _snd = arg1;
    var _caller = arg2;
    var _now = arg3;
    global.coop_ar_last_ms[_sl] = _now;
    global.coop_ar_caller[_sl] = _caller;
    global.coop_ar_hb_cnt[_sl] += 1;
    var _w_el = _now - global.coop_ar_win_ms[_sl];
    if (_w_el < 0 || _w_el > 500)
    {
        if (_w_el >= 0 && _w_el <= 1000)
        {
            global.coop_ar_rate_ps[_sl] = max(1, global.coop_ar_cnt500[_sl] * 2);
        }
        else
        {
            global.coop_ar_rate_ps[_sl] = 2;
        }
        global.coop_ar_win_ms[_sl] = _now;
        global.coop_ar_cnt500[_sl] = 1;
    }
    else
    {
        global.coop_ar_cnt500[_sl] += 1;
        global.coop_ar_rate_ps[_sl] = max(global.coop_ar_rate_ps[_sl], global.coop_ar_cnt500[_sl] * 2);
    }
    if (global.coop_ar_cnt500[_sl] >= 11)
    {
        var _b_el = _now - global.coop_ar_buzz_log_ms[_sl];
        if (_b_el < 0 || _b_el >= 2000)
        {
            global.coop_ar_buzz_log_ms[_sl] = _now;
            global.coop_ar_buzz_total_cnt += 1;
            var _cur_rm = scrCoopGetActualRoom();
            var _am_auth = (_cur_rm >= 0) ? scrCoopAmIBossAuthority(_cur_rm) : 0;
            scrCoopLog("[AUDIO_RADAR_BUZZ] High-freq SFX! snd=" + string(_snd) + "(" + scrCoopAudioSafeName(_snd) + ") rate_500ms=" + string(global.coop_ar_cnt500[_sl]) + " caller=" + scrCoopObjSafeName(_caller) + "(#" + string(_caller) + ") rm=" + scrCoopRoomSafeName(room) + " boss_auth=" + string(_am_auth));
        }
    }
    return 1;
}

function scrCoopAudioRadarAllowSfx(arg0, arg1, arg2)
{
    var _snd = round(arg0);
    var _is_loop = (arg1 != 0 && arg1 != -1);
    var _caller = round(arg2);
    if (_snd < 0)
    {
        return true;
    }
    scrCoopAudioRadarEnsureInit();
    var _now = current_time;
    if (_snd == 177)
    {
        var _el177 = _now - global.coop_ar_t177_ms;
        if (_el177 < 0 || _el177 >= 60)
        {
            global.coop_ar_t177_ms = _now;
        }
        else
        {
            return false;
        }
    }
    if (_is_loop)
    {
        return true;
    }
    if (_snd == 523 || _snd == 101)
    {
        var _r_el = _now - global.coop_ar_rol_win_ms;
        if (_r_el < 0 || _r_el >= 55)
        {
            global.coop_ar_rol_win_ms = _now;
            global.coop_ar_rol_cnt = 1;
        }
        else
        {
            return false;
        }
    }
    if (_snd >= 51 && _snd <= 60)
    {
        var _dslot = _snd - 51;
        var _el_drp = _now - global.coop_ar_drop_ms[_dslot];
        if (_el_drp < 0 || _el_drp >= 60)
        {
            global.coop_ar_drop_ms[_dslot] = _now;
            if (_snd == 56) { global.coop_ar_t56_ms = _now; }
        }
        else
        {
            return false;
        }
    }
    else if (_snd == 190)
    {
        var _el190 = _now - global.coop_ar_t190_ms;
        if (_el190 < 0 || _el190 >= 60) { global.coop_ar_t190_ms = _now; } else { return false; }
    }
    else if (_snd == 558)
    {
        var _el558 = _now - global.coop_ar_t558_ms;
        if (_el558 < 0 || _el558 >= 60) { global.coop_ar_t558_ms = _now; } else { return false; }
    }
    else if (_snd == 559)
    {
        var _el559 = _now - global.coop_ar_t559_ms;
        if (_el559 < 0 || _el559 >= 60) { global.coop_ar_t559_ms = _now; } else { return false; }
    }
    else if (_snd == 560)
    {
        var _el560 = _now - global.coop_ar_t560_ms;
        if (_el560 < 0 || _el560 >= 60) { global.coop_ar_t560_ms = _now; } else { return false; }
    }
    else
    {
        var _mb_idx = -1;
        switch (_snd)
        {
            case 74:  _mb_idx = 0; break;
            case 95:  _mb_idx = 1; break;
            case 96:  _mb_idx = 2; break;
            case 157: _mb_idx = 3; break;
            case 158: _mb_idx = 4; break;
            case 160: _mb_idx = 5; break;
            case 385: _mb_idx = 6; break;
            case 529: _mb_idx = 7; break;
            case 562: _mb_idx = 8; break;
        }
        if (_mb_idx >= 0)
        {
            var _el_mb = _now - global.coop_ar_mburst_ms[_mb_idx];
            if (_el_mb < 0 || _el_mb >= 60)
            {
                global.coop_ar_mburst_ms[_mb_idx] = _now;
            }
            else
            {
                return false;
            }
        }
    }
    if (_caller == objDialogueSmall || _caller == objDialogueAll)
    {
        var _d_el = _now - global.coop_ar_dia_win_ms;
        if (_d_el < 0 || _d_el >= 55)
        {
            global.coop_ar_dia_win_ms = _now;
        }
        else
        {
            return false;
        }
    }
    if (!scrCoopIsAudioRadarActive())
    {
        return true;
    }
    var _sl = scrCoopAudioRadarFindOrAllocSlot(_snd, _now);
    var _w_el_allow = _now - global.coop_ar_win_ms[_sl];
    if (_w_el_allow >= 0 && _w_el_allow <= 500 && global.coop_ar_cnt500[_sl] >= 10)
    {
        if (_snd != 523 && _snd != 101)
        {
            scrCoopAudioRadarBumpWindow(_sl, _snd, _caller, _now);
        }
        return false;
    }
    var _f_el = _now - global.coop_ar_frame_ms[_sl];
    if (_f_el >= 0 && _f_el <= 2)
    {
        if (global.coop_ar_frame_cnt[_sl] >= 4)
        {
            global.coop_ar_frame_cnt[_sl] += 1;
            if (_snd != 523 && _snd != 101)
            {
                scrCoopAudioRadarBumpWindow(_sl, _snd, _caller, _now);
            }
            return false;
        }
        global.coop_ar_frame_cnt[_sl] += 1;
    }
    else
    {
        global.coop_ar_frame_ms[_sl] = _now;
        global.coop_ar_frame_cnt[_sl] = 1;
    }
    return true;
}

function scrCoopAudioRadarGetFallbackInst(arg0)
{
    var _snd = round(arg0);
    if (_snd < 0)
    {
        return -1;
    }
    scrCoopAudioRadarEnsureInit();
    if ((_snd == 523 || _snd == 101) && global.coop_ar_rol_inst > 0)
    {
        return global.coop_ar_rol_inst;
    }
    if (_snd >= 51 && _snd <= 60 && global.coop_ar_coin_inst > 0)
    {
        return global.coop_ar_coin_inst;
    }
    for (var _i = 0; _i < 16; _i += 1)
    {
        if (global.coop_ar_snd[_i] == _snd && global.coop_ar_last_inst[_i] > 0)
        {
            return global.coop_ar_last_inst[_i];
        }
    }
    return _snd;
}

function scrCoopAudioRadarOnSfx(arg0, arg1, arg2)
{
    var _snd = round(arg0);
    var _inst = arg1;
    var _caller = round(arg2);
    if (_snd < 0)
    {
        return 0;
    }
    scrCoopAudioRadarEnsureInit();
    if ((_snd == 523 || _snd == 101) && _inst > 0)
    {
        global.coop_ar_rol_inst = _inst;
    }
    if (_snd >= 51 && _snd <= 60 && _inst > 0)
    {
        global.coop_ar_coin_inst = _inst;
    }
    if (!scrCoopIsAudioRadarActive())
    {
        return 0;
    }
    var _now = current_time;
    var _sl = scrCoopAudioRadarFindOrAllocSlot(_snd, _now);
    if (_inst > 0)
    {
        global.coop_ar_last_inst[_sl] = _inst;
        global.coop_ar_vol[_sl] = audio_sound_get_gain(_inst);
    }
    else
    {
        global.coop_ar_vol[_sl] = variable_global_exists("lastsoundvolume") ? global.lastsoundvolume : 1.0;
    }
    global.coop_ar_pitch[_sl] = variable_global_exists("lastsoundpitch") ? global.lastsoundpitch : 1.0;
    scrCoopAudioRadarBumpWindow(_sl, _snd, _caller, _now);
    return 1;
}

function scrCoopAudioRadarOnBgm(arg0, arg1, arg2, arg3, arg4, arg5)
{
    if (!scrCoopIsAudioRadarActive())
    {
        return 0;
    }
    scrCoopAudioRadarEnsureInit();
    var _api = string(arg0);
    var _song = round(arg1);
    var _loop = (arg2 != 0 && arg2 != -1) ? 1 : 0;
    var _caller = round(arg3);
    var _prev_song = round(arg4);
    var _prev_pos = max(0, arg5);
    var _is_restart = (_song > 0 && _song == _prev_song && _prev_pos > 0.08 && _prev_pos < 15.0);
    if (_is_restart)
    {
        global.coop_ar_bgm_restart_until_ms = current_time + 3000;
        global.coop_ar_bgm_restart_song = _song;
        global.coop_ar_bgm_restart_cnt += 1;
    }
    var _song_nm = (_song > 0) ? scrCoopAudioSafeName(_song) : ((_song == 0) ? "MUTE_0" : "STOP_-1");
    var _caller_nm = scrCoopObjSafeName(_caller);
    var _pos_s = string_format(_prev_pos, 1, 2);
    var _rm_nm = scrCoopRoomSafeName(room);
    var _rst_tag = _is_restart ? " RESTART_DETECTED=1" : "";
    scrCoopLog("[AUDIO_RADAR_BGM] " + _api + "(" + string(_song) + ":" + _song_nm + ", loop=" + string(_loop) + ") caller=" + _caller_nm + " | prev=" + string(_prev_song) + "(pos=" + _pos_s + "s) rm=" + _rm_nm + _rst_tag);
    for (var _bi = 3; _bi >= 1; _bi -= 1)
    {
        global.coop_ar_bgm_line[_bi] = global.coop_ar_bgm_line[_bi - 1];
        global.coop_ar_bgm_ms[_bi] = global.coop_ar_bgm_ms[_bi - 1];
    }
    global.coop_ar_bgm_line[0] = _api + "(" + string(_song) + ") <- " + _caller_nm + (_is_restart ? " [RESTART!]" : "");
    global.coop_ar_bgm_ms[0] = current_time;
    global.coop_ar_bgm_last_caller = global.coop_ar_bgm_line[0];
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
    if (rm_id == rm_dream)
    {
        return 0;
    }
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
    else if (rname == "rm_1002_8" || rname == "rm_1002_8_undefinitive")
    {
        _explicit_cw = 98;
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

function scrCoopStopResidualRoomLoopSounds()
{
    if (instance_exists(objDreamBossController))
    {
        with (objDreamBossController)
        {
            if (variable_instance_exists(id, "AMBIENCE") && AMBIENCE != -1)
            {
                audio_stop_sound(AMBIENCE);
                scrSoundStop(AMBIENCE);
                AMBIENCE = -1;
            }
        }
    }
    if (instance_exists(objDreamBobo))
    {
        with (objDreamBobo)
        {
            if (variable_instance_exists(id, "SOUND_FLYLOOP") && SOUND_FLYLOOP != -1)
            {
                audio_stop_sound(SOUND_FLYLOOP);
                scrSoundStop(SOUND_FLYLOOP);
                SOUND_FLYLOOP = -1;
            }
        }
    }
    if (instance_exists(objDreamReward))
    {
        with (objDreamReward)
        {
            if (variable_instance_exists(id, "SOUNDLOOP") && SOUNDLOOP != -1)
            {
                audio_stop_sound(SOUNDLOOP);
                scrSoundStop(SOUNDLOOP);
                SOUNDLOOP = -1;
            }
        }
    }
    audio_stop_sound(436);
    audio_stop_sound(437);
    audio_stop_sound(654);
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
            if (variable_instance_exists(id, "swim_sound1_id") && swim_sound1_id != -1)
            {
                if (audio_is_playing(swim_sound1_id)) { audio_stop_sound(swim_sound1_id); }
                swim_sound1_id = -1;
            }
            if (variable_instance_exists(id, "swim_sound2_id") && swim_sound2_id != -1)
            {
                if (audio_is_playing(swim_sound2_id)) { audio_stop_sound(swim_sound2_id); }
                swim_sound2_id = -1;
            }
            audio_stop_sound(255);
            audio_stop_sound(256);
            swimming = false;
            swim_splash = false;
            swim_float = true;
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


// [DEV_STUBS_BEGIN]
function scrCoopIsDebugHotkeysAllowed() { return false; }
function scrCoopAutoTestEnsureInit() { return 0; }
function scrCoopClearDarkRoomDebugGlow() { return 0; }
function scrCoopApplyPostBossWarpSetup() { return 0; }
function scrCoopUpdateDebugHotkeys() { return 0; }
function scrCoopTickAudioRadarHeartbeat() { return 0; }
function scrCoopSyncDebugWindowCaption() { return 0; }
function scrCoopAutoTestTick() { return 0; }
function scrCoopDebugHudDraw() { return 0; }
function scrCoopFindPrimaryTeleportPeer() { return 0; }
function scrCoopDebugMenuOverlayDraw() { return 0; }
function scrCoopDebugMenuTeleportStep() { return 0; }
function scrCoopHandleDebugInstaKillPacket(arg0, arg1, arg2) { return 0; }
// [DEV_STUBS_END]
