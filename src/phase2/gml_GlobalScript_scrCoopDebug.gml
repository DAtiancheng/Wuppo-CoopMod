// 发版单一总开关：默认 false 关闭全部调试热键与调试 HUD 提示（开发构建可通过 -EnableDebugHotkeys 开启）
global.COOP_DEBUG_HOTKEYS = false;
if (global.COOP_DEBUG_HOTKEYS)
{
    global.coop_debug_hotkeys = true;
}

function scrCoopIsDebugHotkeysAllowed()
{
    return variable_global_exists("COOP_DEBUG_HOTKEYS") && global.COOP_DEBUG_HOTKEYS;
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

function scrCoopTickAudioRadarHeartbeat()
{
    if (!scrCoopIsDebugHotkeysAllowed())
    {
        return 0;
    }
    scrCoopAudioRadarEnsureInit();
    if (scrCoopIsInTitleScreen())
    {
        global.coop_ar_hb_ticks = 0;
        return 0;
    }
    global.coop_ar_hb_ticks += 1;
    if (global.coop_ar_hb_ticks < 180)
    {
        return 0;
    }
    global.coop_ar_hb_ticks = 0;
    var _cur_rm = scrCoopGetActualRoom();
    if (_cur_rm < 0)
    {
        return 0;
    }
    var _rname = scrCoopRoomSafeName(_cur_rm);
    var _in_boss_ctx = instance_exists(objBossHP)
        || scrCoopIsLocalInActiveBossFight()
        || (scrCoopBossResolveKindByObject(_cur_rm, 0) > 0)
        || (scrCoopFindBossWarpEntryByRoomName(_rname) >= 0);
    if (!_in_boss_ctx)
    {
        for (var _ci = 0; _ci < 16; _ci += 1)
        {
            global.coop_ar_hb_cnt[_ci] = 0;
        }
        return 0;
    }
    var _now = current_time;
    var _top_s0 = -1;
    var _top_c0 = 0;
    var _top_s1 = -1;
    var _top_c1 = 0;
    var _top_s2 = -1;
    var _top_c2 = 0;
    for (var _si = 0; _si < 16; _si += 1)
    {
        var _hc = global.coop_ar_hb_cnt[_si];
        global.coop_ar_hb_cnt[_si] = 0;
        if (global.coop_ar_snd[_si] >= 0 && _hc > 0 && (_now - global.coop_ar_last_ms[_si]) <= 3600)
        {
            if (_hc > _top_c0)
            {
                _top_s2 = _top_s1;
                _top_c2 = _top_c1;
                _top_s1 = _top_s0;
                _top_c1 = _top_c0;
                _top_s0 = _si;
                _top_c0 = _hc;
            }
            else if (_hc > _top_c1)
            {
                _top_s2 = _top_s1;
                _top_c2 = _top_c1;
                _top_s1 = _si;
                _top_c1 = _hc;
            }
            else if (_hc > _top_c2)
            {
                _top_s2 = _si;
                _top_c2 = _hc;
            }
        }
    }
    var _top_str = "NONE";
    if (_top_s0 >= 0)
    {
        _top_str = scrCoopAudioSafeName(global.coop_ar_snd[_top_s0]) + "x" + string(_top_c0);
        if (_top_s1 >= 0)
        {
            _top_str += "," + scrCoopAudioSafeName(global.coop_ar_snd[_top_s1]) + "x" + string(_top_c1);
        }
        if (_top_s2 >= 0)
        {
            _top_str += "," + scrCoopAudioSafeName(global.coop_ar_snd[_top_s2]) + "x" + string(_top_c2);
        }
    }
    var _role_str = scrCoopAmIBossAuthority(_cur_rm) ? "AUTH" : "PUP";
    var _me_val = variable_global_exists("music_event") ? global.music_event : -1;
    var _msong_val = variable_global_exists("music_event_song_playing") ? global.music_event_song_playing : -1;
    var _mid_val = variable_global_exists("music_event_id") ? global.music_event_id : -1;
    var _m_playing = (_mid_val != -1 && audio_is_playing(_mid_val)) ? 1 : 0;
    var _m_pos = (_m_playing == 1) ? audio_sound_get_track_position(_mid_val) : 0;
    var _i764 = audio_is_playing(764) ? 1 : 0;
    scrCoopLog("[AUDIO_RADAR_HB] rm=" + _rname + " role=" + _role_str + " me=" + string(_me_val) + " song=" + string(_msong_val) + "(playing=" + string(_m_playing) + ",pos=" + string_format(_m_pos, 1, 2) + "s) intro764=" + string(_i764) + " top_sfx=" + _top_str);
    return 1;
}

function scrCoopDrawAudioRadarHud()
{
    if (!variable_global_exists("coop_audio_radar_hud") || !global.coop_audio_radar_hud)
    {
        return 0;
    }
    scrCoopAudioRadarEnsureInit();
    var _now = current_time;
    var _act_idx;
    var _act_rate;
    var _act_n = 0;
    for (var _s = 0; _s < 16; _s += 1)
    {
        if (global.coop_ar_snd[_s] >= 0)
        {
            var _age = _now - global.coop_ar_last_ms[_s];
            if (_age >= 0 && _age <= 2500)
            {
                var _r = 1;
                if (_age <= 650)
                {
                    if ((_now - global.coop_ar_win_ms[_s]) <= 550)
                    {
                        _r = max(global.coop_ar_rate_ps[_s], global.coop_ar_cnt500[_s] * 2);
                    }
                    else
                    {
                        _r = max(1, global.coop_ar_cnt500[_s] * 2);
                    }
                }
                _act_idx[_act_n] = _s;
                _act_rate[_act_n] = _r;
                _act_n += 1;
            }
        }
    }
    for (var _a = 0; _a < (_act_n - 1); _a += 1)
    {
        for (var _b = _a + 1; _b < _act_n; _b += 1)
        {
            var _bz_a = (_act_rate[_a] >= 10) ? 1 : 0;
            var _bz_b = (_act_rate[_b] >= 10) ? 1 : 0;
            var _swap = false;
            if (_bz_b > _bz_a)
            {
                _swap = true;
            }
            else if (_bz_b == _bz_a)
            {
                if (_act_rate[_b] > _act_rate[_a])
                {
                    _swap = true;
                }
                else if (_act_rate[_b] == _act_rate[_a] && global.coop_ar_last_ms[_act_idx[_b]] > global.coop_ar_last_ms[_act_idx[_a]])
                {
                    _swap = true;
                }
            }
            if (_swap)
            {
                var _ti = _act_idx[_a];
                _act_idx[_a] = _act_idx[_b];
                _act_idx[_b] = _ti;
                var _tr = _act_rate[_a];
                _act_rate[_a] = _act_rate[_b];
                _act_rate[_b] = _tr;
            }
        }
    }
    var _show_n = min(8, _act_n);
    var _rows = 2 + max(1, _show_n);
    var _pw = 294;
    var _ph = 10 + (_rows * 12);
    var _px2 = global.view_width - 8;
    var _px1 = _px2 - _pw;
    var _py1 = 22;
    var _py2 = _py1 + _ph;
    var _rst_hot = (_now < global.coop_ar_bgm_restart_until_ms);

    draw_set_alpha_optimalised(0.76);
    draw_set_kolor_optimalised(_rst_hot ? make_colour_rgb(56, 16, 20) : make_colour_rgb(12, 18, 28));
    scrDrawRectangle(_px1, _py1, _px2, _py2, false);
    draw_set_alpha_optimalised(1);
    draw_set_kolor_optimalised(16777215);

    var _me_txt = "OFF";
    if (variable_global_exists("music_event") && global.music_event == 1 && variable_global_exists("music_event_id") && global.music_event_id != -1 && audio_is_playing(global.music_event_id))
    {
        var _msong = variable_global_exists("music_event_song_playing") ? global.music_event_song_playing : -1;
        var _mpos = audio_sound_get_track_position(global.music_event_id);
        var _mgain = audio_sound_get_gain(global.music_event_id);
        _me_txt = string(_msong) + ":" + scrCoopAudioSafeName(_msong) + " " + string_format(_mpos, 1, 1) + "s g=" + string_format(_mgain, 1, 2);
    }
    if (audio_is_playing(764))
    {
        _me_txt += " | 764:ON";
    }
    var _hdr_col = make_colour_rgb(130, 235, 255);
    if (_rst_hot)
    {
        _hdr_col = (((_now div 160) mod 2) == 0) ? make_colour_rgb(255, 75, 75) : make_colour_rgb(255, 200, 120);
    }
    scrCoopDrawText(_px1 + 6, _py1 + 4, "[AUDIO RADAR] " + _me_txt, fa_left, _hdr_col, 0.56);

    var _line2 = "BGM<- " + global.coop_ar_bgm_last_caller;
    var _line2_col = _rst_hot ? _hdr_col : make_colour_rgb(180, 210, 225);
    scrCoopDrawText(_px1 + 6, _py1 + 16, _line2, fa_left, _line2_col, 0.54);

    if (_show_n <= 0)
    {
        scrCoopDrawText(_px1 + 6, _py1 + 28, "(no SFX in last 2.5s)", fa_left, make_colour_rgb(145, 165, 180), 0.54);
    }
    else
    {
        for (var _k = 0; _k < _show_n; _k += 1)
        {
            var _si = _act_idx[_k];
            var _sr = _act_rate[_k];
            var _ssnd = global.coop_ar_snd[_si];
            var _scaller = global.coop_ar_caller[_si];
            var _is_bz = (_sr >= 10);
            var _prefix = _is_bz ? "[BUZZ!] " : "";
            var _row_txt = _prefix + string(_sr) + "/s | " + scrCoopAudioSafeName(_ssnd) + "(#" + string(_ssnd) + ") | " + scrCoopObjSafeName(_scaller);
            var _rcol = _is_bz
                ? make_colour_rgb(255, 80, 80)
                : ((_sr >= 6) ? make_colour_rgb(255, 220, 125) : make_colour_rgb(210, 238, 245));
            scrCoopDrawText(_px1 + 6, _py1 + 28 + (_k * 12), _row_txt, fa_left, _rcol, 0.54);
        }
    }
    draw_set_alpha_optimalised(1);
    draw_set_kolor_optimalised(16777215);
    return 1;
}

function scrCoopDebugHudDraw()
{
    if (!scrCoopIsDebugHotkeysAllowed())
    {
        return 0;
    }
    var dbg_on = (variable_global_exists("coop_debug_hotkeys") && global.coop_debug_hotkeys);
    if (dbg_on && !instance_exists(objCoopMenu))
    {
        scrCoopDrawAudioRadarHud();
    }
    if ((dbg_on || debug_toast_timer > 0) && !instance_exists(objCoopMenu))
    {
        if (dbg_on && scrCoopIsEscMapMenuOpen())
        {
            var dbg_bar = scrCoopText("DBG热键 [F3秒杀 | F4音雷 | F5传送 | F6上个Boss F7下个Boss | F9自杀 F10复活 F11重进 Shift+F11重置]", "DBG [F3:InstaKill | F4:AudioRadar | F5:TP | F6:PrevBoss F7:NextBoss | F9:Kill F10:Heal F11:Reload S+F11:Reset]");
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

    var is_mid_late = (rname == "rm_2_12" || rname == "rm_8_205" || rname == "rm_24_399" || rname == "rm_18_404" || rname == "rm_44_395" || rname == "rm_42_402" || rname == "rm_38_402" || rname == "rm_11_8_bram" || rname == "rm_45_398" || rname == "rm_43_394" || rname == "rm_39_402" || rname == "rm_1002_8");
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
        visible = (rname == "rm_dream" && room == rm_dream) ? false : true;
        mask_index = sprBoboMask;
        if (!variable_global_exists("coop_downed") || !global.coop_downed)
        {
            if (hitable == 0 && alarm[5] <= 0) { hitable = 1; image_alpha = 1; }
            if (move == 4) { move = 0; }
        }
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

function scrCoopResolveBossWarpRoomAsset(arg0)
{
    var _rn = string(arg0);
    if (_rn == "rm_11_8_bram")
    {
        return rm_11_8;
    }
    if (_rn == "rm_dream")
    {
        return rm_dream;
    }
    var _rid = asset_get_index(_rn);
    if (_rid >= 0 && room_exists(_rid))
    {
        return _rid;
    }
    return -1;
}

function scrCoopIsBramWarpSubmode()
{
    if (variable_global_exists("coop_debug_warp_target_name") && string_length(global.coop_debug_warp_target_name) > 0)
    {
        return (global.coop_debug_warp_target_name == "rm_11_8_bram");
    }
    if (instance_exists(objCoopManager) && objCoopManager.debug_boss_warp_idx == 18)
    {
        return true;
    }
    return false;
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
            if (!variable_global_exists("coop_downed") || !global.coop_downed)
            {
                mask_index = sprBoboMask;
                if (hitable == 0 && alarm[5] <= 0) { hitable = 1; image_alpha = 1; }
                if (move == 4) { move = 0; }
            }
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
                swimming = false;
                swim_splash = false;
                swim_float = true;
                col_w_water = false;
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
    if (room == rm_dream)
    {
        camera_set_view_pos(view_camera[0], 0, 0);
        global.view0_left = 0;
        global.view0_top = 0;
        if (variable_global_exists("view_width") && global.view_width > 0)
        {
            global.view0_width = global.view_width;
        }
        if (variable_global_exists("view_height") && global.view_height > 0)
        {
            global.view0_height = global.view_height;
        }
        if (instance_exists(objCamera))
        {
            objCamera.x = 0;
            objCamera.y = 0;
        }
        global.CurrentWorld = 0;
        global.RVAR[165] = 0;
        if (instance_exists(objBobo))
        {
            with (objBobo)
            {
                visible = false;
                x = 32;
                y = 32;
                xprevious = 32;
                yprevious = 32;
            }
        }
        if (!instance_exists(objDreamBossController))
        {
            instance_create(0, 0, objDreamBossController);
        }
        return 1;
    }
    if (room == rm_11_8)
    {
        if (scrCoopIsBramWarpSubmode())
        {
            global.boss[6] = 1;
            if (instance_exists(objDUSTBALL))
            {
                with (objDUSTBALL)
                {
                    if (variable_instance_exists(id, "DustWall") && DustWall != -1 && instance_exists(DustWall))
                    {
                        with (DustWall) { instance_destroy(); }
                    }
                    instance_destroy();
                }
            }
            if (instance_exists(objDustboss))
            {
                with (objDustboss)
                {
                    if (variable_instance_exists(id, "DustWall") && DustWall != -1 && instance_exists(DustWall))
                    {
                        with (DustWall) { instance_destroy(); }
                    }
                    instance_destroy();
                }
            }
            if (!instance_exists(objBram) && !instance_exists(objBramFight))
            {
                instance_create(223, 389, objBram);
            }
        }
        else if (!global.boss[6])
        {
            if (instance_exists(objBram))
            {
                with (objBram) { instance_destroy(); }
            }
            if (instance_exists(objBramFight))
            {
                with (objBramFight)
                {
                    if (variable_instance_exists(id, "DustWall") && DustWall != -1 && instance_exists(DustWall))
                    {
                        with (DustWall) { instance_destroy(); }
                    }
                    instance_destroy();
                }
            }
        }
    }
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
    if ((room == rm_42_402 || room == rm_38_402) && !global.boss[11])
    {
        global.RVAR[94] = true;
        global.boss[14] = true;
        global.RVAR[43] = false;
        global.RVAR[44] = false;
        if (room == rm_38_402)
        {
            global.boss[13] = true;
        }
        else
        {
            global.boss[13] = false;
        }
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
    else if (rname == "rm_11_8")
    {
        if (scrCoopIsBramWarpSubmode())
        {
            global.boss[6] = true;
            reset_tag = "boss[6]=1(BramFight)";
        }
        else
        {
            global.boss[6] = false;
            reset_tag = "boss[6]=0(Dustboss)";
        }
    }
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
    else if (rname == "rm_dream" || rm_id == rm_dream || instance_exists(objHarft))
    {
        global.RVAR[165] = 0;
        global.boss[19] = false;
        reset_tag = "RVAR[165]=0(Harft)";
    }
    return reset_tag;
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

function scrCoopDebugWarpBossRoom(arg0)
{
    if (!instance_exists(objCoopManager))
    {
        return 0;
    }
    var step_dir = (arg0 < 0) ? -1 : 1;
    var total_warps = 20;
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
    global.coop_debug_warp_target_name = rname;

    var target_rm = scrCoopResolveBossWarpRoomAsset(rname);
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
    objCoopManager.last_synced_room = -99;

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
            DEAD = 0;
            visible = true;
            if (!variable_global_exists("coop_downed") || !global.coop_downed)
            {
                mask_index = sprBoboMask;
                if (hitable == 0 && alarm[5] <= 0) { hitable = 1; image_alpha = 1; }
                if (move == 4) { move = 0; }
            }
        }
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
    if (rname == "rm_11_8" && (scrCoopIsBramWarpSubmode() || instance_exists(objBramFight)))
    {
        return 18;
    }
    for (var wi = 0; wi < 20; wi += 1)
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
    if (rname == "rm_15_12" || rname == "rm_22_12")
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
    if (rname == "rm_11_8_bram")
    {
        return (!global.boss[6]);
    }
    if (rname == "rm_dream")
    {
        return (global.RVAR[165] != 0);
    }
    if (rname == "rm_9_13" && global.boss[4]) { return true; }
    if (rname == "rm_13_12" && global.boss[5]) { return true; }
    if (rname == "rm_11_8")
    {
        return scrCoopIsBramWarpSubmode() ? (!global.boss[6]) : (global.boss[6] != 0);
    }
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
    if (target_rm == rm_11_8)
    {
        var _tp_bram = (variable_global_exists("coop_autotest_active") && global.coop_autotest_active && global.coop_autotest_cursor < global.coop_autotest_target_cnt && global.coop_autotest_targets[global.coop_autotest_cursor] == "rm_11_8_bram")
            || (instance_exists(objCoopManager) && objCoopManager.pending_boss_rm == rm_11_8 && (objCoopManager.pending_boss_obj == objBramFight || objCoopManager.pending_boss_obj == objBram))
            || (global.coop_kboss_room == rm_11_8 && global.coop_kboss_kind == 14);
        global.coop_debug_warp_target_name = _tp_bram ? "rm_11_8_bram" : "rm_11_8";
        rname = global.coop_debug_warp_target_name;
    }
    else
    {
        global.coop_debug_warp_target_name = rname;
    }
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
    if (target_rm != rm_dream && av != noone && instance_exists(av) && av.has_first_pos && av.remote_room == target_rm && av.net_x > 16 && av.net_y > 16)
    {
        wx = av.net_x;
        wy = av.net_y;
    }
    if (target_rm == rm_dream)
    {
        wx = 32;
        wy = 32;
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
            if (target_rm == rm_dream)
            {
                objBobo.visible = false;
            }
        }
        if (instance_exists(objCamera))
        {
            objCamera.x = (target_rm == rm_dream) ? 0 : wx;
            objCamera.y = (target_rm == rm_dream) ? 0 : wy;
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
            DEAD = 0;
            visible = (target_rm != rm_dream);
            if (!variable_global_exists("coop_downed") || !global.coop_downed)
            {
                mask_index = sprBoboMask;
                if (hitable == 0 && alarm[5] <= 0) { hitable = 1; image_alpha = 1; }
                if (move == 4) { move = 0; }
            }
        }
    }
    if (instance_exists(objCamera))
    {
        objCamera.x = (target_rm == rm_dream) ? 0 : wx;
        objCamera.y = (target_rm == rm_dream) ? 0 : wy;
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
    var m_click = window_has_focus() && (mouse_check_button_pressed(mb_left) || (global.SYSTEM == 2 && global.menu_select));
    if (!m_click)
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
            scrCoopShowDebugToast(scrCoopText("调试热键已开启: F3秒杀 | F4音雷 | F5传送 | F6上个Boss | F7下个Boss | F9自杀 | F10复活 | F11重进 | Shift+F11重置", "DEBUG_HOTKEYS ON: F3=InstaKill | F4=AudioRadar | F5=TP | F6=PrevBoss | F7=NextBoss | F9=Suicide | F10=Revive | F11=Reload | Shift+F11=Reset"));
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
    if (!ctrl_held && !shift_held && keyboard_check_pressed(vk_f4))
    {
        scrCoopAudioRadarEnsureInit();
        global.coop_audio_radar_hud = !global.coop_audio_radar_hud;
        scrCoopShowDebugToast(global.coop_audio_radar_hud
            ? scrCoopText("F4 声音雷达 HUD: 已开启", "F4 Audio Radar HUD: ON")
            : scrCoopText("F4 声音雷达 HUD: 已关闭", "F4 Audio Radar HUD: OFF"));
        return 1;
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
        keyboard_clear(vk_f5);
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
            with (objBobo)
            {
                Hp[1] = max(Hp[2], 10);
                heath = 0;
                poison = 0;
                PARALYZED = 0;
                DEAD = 0;
                visible = true;
                mask_index = sprBoboMask;
                if (hitable == 0 && alarm[5] <= 0) { hitable = 1; image_alpha = 1; }
                if (move == 4) { move = 0; }
            }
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

function scrCoopSyncDebugWindowCaption()
{
    if (!scrCoopIsDebugHotkeysAllowed())
    {
        return 0;
    }
    if (!variable_global_exists("coop_last_win_caption"))
    {
        global.coop_last_win_caption = "";
    }
    var _rm_s = scrCoopRoomSafeName(room);
    var _cap = "Wuppo [DEV]";
    if (variable_global_exists("coop_mode") && global.coop_mode == 1)
    {
        _cap = "Wuppo [P1-HOST] " + _rm_s;
    }
    else if (variable_global_exists("coop_mode") && global.coop_mode == 2)
    {
        var _cpid = variable_global_exists("coop_local_pid") ? max(2, round(global.coop_local_pid)) : 2;
        _cap = "Wuppo [P" + string(_cpid) + "-CLIENT] " + _rm_s;
    }
    else if (variable_global_exists("coop_autotest_role") && string_length(global.coop_autotest_role) > 0)
    {
        _cap = "Wuppo [DEV-" + string(global.coop_autotest_role) + "] " + _rm_s;
    }
    if (_cap != global.coop_last_win_caption)
    {
        global.coop_last_win_caption = _cap;
        window_set_caption(_cap);
    }
    return 1;
}

function scrCoopAutoTestReadEnvTrim(arg0)
{
    var _raw = environment_get_variable(string(arg0));
    if (!is_string(_raw))
    {
        return "";
    }
    var _s = _raw;
    while (string_length(_s) > 0)
    {
        var _c1 = string_char_at(_s, 1);
        if (_c1 == " " || _c1 == "\t" || _c1 == "\r" || _c1 == "\n")
        {
            _s = string_delete(_s, 1, 1);
        }
        else
        {
            break;
        }
    }
    while (string_length(_s) > 0)
    {
        var _len = string_length(_s);
        var _c2 = string_char_at(_s, _len);
        if (_c2 == " " || _c2 == "\t" || _c2 == "\r" || _c2 == "\n")
        {
            _s = string_delete(_s, _len, 1);
        }
        else
        {
            break;
        }
    }
    return _s;
}

function scrCoopAutoTestAppendReportLine(arg0)
{
    var _line = string(arg0);
    scrCoopLog(_line);
    var _role_fn = "coop_autotest_report_" + (string_length(global.coop_autotest_role) > 0 ? global.coop_autotest_role : "DEV") + ".log";
    var _fr = file_text_open_append(_role_fn);
    if (_fr >= 0)
    {
        file_text_write_string(_fr, _line);
        file_text_writeln(_fr);
        file_text_close(_fr);
    }
    for (var _try = 0; _try < 5; _try += 1)
    {
        var _f = file_text_open_append("coop_autotest_report.log");
        if (_f >= 0)
        {
            file_text_write_string(_f, _line);
            file_text_writeln(_f);
            file_text_close(_f);
            break;
        }
    }
    return 1;
}

function scrCoopAutoTestPickSaveSlot(arg0)
{
    var _pref = clamp(round(arg0), 1, 5);
    var _p_rel = "savedata\\" + string(_pref) + "\\savefile.ini";
    if (file_exists(_p_rel))
    {
        return _pref;
    }
    for (var _k = 1; _k <= 5; _k += 1)
    {
        var _k_rel = "savedata\\" + string(_k) + "\\savefile.ini";
        if (file_exists(_k_rel))
        {
            return _k;
        }
    }
    return _pref;
}

function scrCoopAutoTestParseTargets(arg0)
{
    var _spec = scrCoopAutoTestReadEnvTrim(arg0);
    if (string_length(_spec) <= 0)
    {
        _spec = "rm_9_13";
    }
    global.coop_autotest_target_cnt = 0;
    if (string_upper(_spec) == "ALL")
    {
        for (var _wi = 0; _wi < 20; _wi += 1)
        {
            var _m = scrCoopGetBossWarpEntry(_wi);
            global.coop_autotest_targets[global.coop_autotest_target_cnt] = _m[0];
            global.coop_autotest_target_cnt += 1;
        }
        return global.coop_autotest_target_cnt;
    }
    var _rem = _spec;
    while (string_length(_rem) > 0)
    {
        var _cpos = string_pos(",", _rem);
        var _tok = "";
        if (_cpos > 0)
        {
            _tok = string_copy(_rem, 1, _cpos - 1);
            _rem = string_delete(_rem, 1, _cpos);
        }
        else
        {
            _tok = _rem;
            _rem = "";
        }
        _tok = string_replace_all(_tok, " ", "");
        if (string_length(_tok) <= 0)
        {
            continue;
        }
        var _resolved = "";
        if (string_digits(_tok) == _tok && string_length(_tok) <= 2)
        {
            var _idx1 = round(real(_tok));
            if (_idx1 >= 1 && _idx1 <= 20)
            {
                var _em = scrCoopGetBossWarpEntry(_idx1 - 1);
                _resolved = _em[0];
            }
        }
        else
        {
            var _rm_idx = scrCoopResolveBossWarpRoomAsset(_tok);
            if (_rm_idx >= 0 && room_exists(_rm_idx))
            {
                _resolved = _tok;
            }
        }
        if (string_length(_resolved) > 0)
        {
            global.coop_autotest_targets[global.coop_autotest_target_cnt] = _resolved;
            global.coop_autotest_target_cnt += 1;
        }
    }
    if (global.coop_autotest_target_cnt <= 0)
    {
        global.coop_autotest_targets[0] = "rm_9_13";
        global.coop_autotest_target_cnt = 1;
    }
    return global.coop_autotest_target_cnt;
}

function scrCoopAutoTestEnsureInit()
{
    global.coop_last_win_caption = "";
    global.coop_autotest_active = false;
    global.coop_autotest_patrol_active = false;
    global.coop_autotest_mute = false;
    global.coop_autotest_force_lan = false;
    global.coop_autotest_role = "";
    global.coop_autotest_mode = "";
    global.coop_autotest_port = 25777;
    global.coop_autotest_pref_save = 1;
    global.coop_autotest_state = 0;
    global.coop_autotest_wait_ticks = 0;
    global.coop_autotest_phase_ms = 0;
    global.coop_autotest_cursor = 0;
    global.coop_autotest_target_cnt = 0;
    global.coop_autotest_pass_cnt = 0;
    global.coop_autotest_fail_cnt = 0;

    if (!scrCoopIsDebugHotkeysAllowed())
    {
        return 0;
    }
    var _role = string_upper(scrCoopAutoTestReadEnvTrim("WUPPO_AUTOTEST_ROLE"));
    if (_role != "HOST" && _role != "CLIENT")
    {
        return 0;
    }
    var _mode = string_upper(scrCoopAutoTestReadEnvTrim("WUPPO_AUTOTEST_MODE"));
    if (_mode != "PATROL" && _mode != "STAGE")
    {
        _mode = "STAGE";
    }
    var _port_s = scrCoopAutoTestReadEnvTrim("WUPPO_AUTOTEST_PORT");
    var _port = 25777;
    if (string_length(_port_s) > 0 && string_digits(_port_s) == _port_s)
    {
        _port = clamp(round(real(_port_s)), 1024, 65500);
    }
    var _def_save = (_role == "HOST") ? 1 : 2;
    var _save_s = scrCoopAutoTestReadEnvTrim("WUPPO_AUTOTEST_SAVE");
    var _pref_save = _def_save;
    if (string_length(_save_s) > 0 && string_digits(_save_s) == _save_s)
    {
        _pref_save = clamp(round(real(_save_s)), 1, 5);
    }
    var _mute_s = string_upper(scrCoopAutoTestReadEnvTrim("WUPPO_AUTOTEST_MUTE"));
    var _mute = (_mute_s == "1" || _mute_s == "TRUE");

    scrCoopAutoTestParseTargets("WUPPO_AUTOTEST_BOSS");
    scrCoopAudioRadarEnsureInit();

    global.coop_autotest_active = true;
    global.coop_autotest_role = _role;
    global.coop_autotest_mode = _mode;
    global.coop_autotest_patrol_active = (_mode == "PATROL");
    global.coop_autotest_mute = _mute;
    global.coop_autotest_force_lan = true;
    global.coop_autotest_port = _port;
    global.coop_autotest_pref_save = _pref_save;
    global.coop_autotest_state = 1;
    global.coop_autotest_wait_ticks = 0;
    global.coop_autotest_phase_ms = current_time;
    global.coop_debug_hotkeys = true;
    global.coop_log_level = 2;
    global.coop_host_port = _port;
    global.coop_join_addr = "127.0.0.1:" + string(_port);
    if (_role == "HOST")
    {
        global.coop_nickname = "AutoP1";
        global.coop_color_idx = 1;
    }
    else
    {
        global.coop_nickname = "AutoP2";
        global.coop_color_idx = 3;
    }
    if (_mute)
    {
        audio_master_gain(0);
    }
    scrCoopLog("[AUTOTEST_INIT] role=" + _role + " mode=" + _mode + " port=" + string(_port) + " pref_save=" + string(_pref_save) + " mute=" + string(_mute ? 1 : 0) + " targets=" + string(global.coop_autotest_target_cnt) + " first=" + string(global.coop_autotest_targets[0]));
    return 1;
}

function scrCoopAutoTestWarpRoom(arg0)
{
    var _rname = string(arg0);
    global.coop_debug_warp_target_name = _rname;
    var _wi = scrCoopFindBossWarpEntryByRoomName(_rname);
    if (_wi >= 0 && instance_exists(objCoopManager))
    {
        objCoopManager.debug_boss_warp_idx = (_wi == 0) ? 19 : (_wi - 1);
        return scrCoopDebugWarpBossRoom(1);
    }
    var _trm = scrCoopResolveBossWarpRoomAsset(_rname);
    if (_trm < 0 || !room_exists(_trm) || !instance_exists(objCoopManager))
    {
        return 0;
    }
    scrCancelAllDialoguesAndChoices();
    scrCoopStopResidualRoomLoopSounds();
    audio_stop_all();
    scrMusicEvent(-1);
    scrResetKillAllPersistentObjects();
    scrCoopResetBossCamerasAndView();
    if (instance_exists(objBossHP))
    {
        with (objBossHP) { instance_destroy(); }
    }
    var _pxy = scrCoopParseAnyRoomXY(_trm);
    if (_pxy[0])
    {
        global.room_x = _pxy[1];
        global.room_y = _pxy[2];
        global.room_x_previous = _pxy[1];
        global.room_y_previous = _pxy[2];
    }
    scrCoopInferRoomWorldFallback(_trm, global.room_x, global.room_y);
    scrCoopRefreshRoomLightingBaseline();
    scrCoopResetRoomBossFlag(_trm);
    scrCoopGrantBossTestLoadout(_rname);
    objCoopManager.debug_pending_warp_rm = _trm;
    objCoopManager.debug_pending_warp_x = 320;
    objCoopManager.debug_pending_warp_y = 300;
    room_goto(_trm);
    return 1;
}

function scrCoopAutoTestFindCombatTarget()
{
    if (instance_exists(objBKrock))
    {
        return instance_find(objBKrock, 0);
    }
    if (instance_exists(objMurkMask) && instance_exists(objMurk) && objMurk.LIVE && !objMurk.DEAD)
    {
        return instance_find(objMurkMask, 0);
    }
    if (instance_exists(objSlabFnakkerBoss) || room == rm_42_402 || room == rm_38_402)
    {
        if (instance_exists(objFnakSlab1))
        {
            var _s1 = instance_find(objFnakSlab1, 0);
            if (instance_exists(_s1) && (!variable_instance_exists(_s1, "Hp") || _s1.Hp[1] > 0))
            {
                return _s1;
            }
        }
        if (instance_exists(objFnakSlab2))
        {
            var _s2 = instance_find(objFnakSlab2, 0);
            if (instance_exists(_s2) && (!variable_instance_exists(_s2, "Hp") || _s2.Hp[1] > 0))
            {
                return _s2;
            }
        }
    }
    if (instance_exists(objAllFnakkersAreAMiniBossController) || room == rm_44_395 || room == rm_45_398)
    {
        var _best_fnak = noone;
        var _fn_cnt = instance_number(parFnak);
        for (var _fi = 0; _fi < _fn_cnt; _fi += 1)
        {
            var _fc = instance_find(parFnak, _fi);
            if (instance_exists(_fc) && _fc.object_index != objFnakSlab1 && _fc.object_index != objFnakSlab2 && variable_instance_exists(_fc, "Hp") && _fc.Hp[1] > 0)
            {
                var _f_exiting = (variable_instance_exists(_fc, "move") && _fc.move == 10) || (_fc.x < 48) || (_fc.x > (room_width - 72));
                if (!_f_exiting)
                {
                    if (_fc.object_index == objFnakTrommel || _fc.object_index == objFnakKnarf1 || _fc.object_index == objFnakPelvin1 || _fc.object_index == objFnakker1)
                    {
                        return _fc;
                    }
                    if (_best_fnak == noone)
                    {
                        _best_fnak = _fc;
                    }
                }
            }
        }
        if (_best_fnak != noone)
        {
            return _best_fnak;
        }
    }
    if (instance_exists(objVerminCreator) || room == rm_24_399)
    {
        if (instance_exists(objBulga))
        {
            var _bg = instance_find(objBulga, 0);
            if (instance_exists(_bg) && (!variable_instance_exists(_bg, "Hp") || _bg.Hp[1] > 0))
            {
                return _bg;
            }
        }
        var _vn_cnt = instance_number(parSewerVermin);
        var _best_vm = noone;
        var _best_vd = 999999;
        var _ref_vx = instance_exists(objBobo) ? objBobo.x : 525;
        var _vl = variable_global_exists("view0_left") ? global.view0_left : 0;
        var _vr = _vl + (variable_global_exists("view0_width") ? max(320, global.view0_width) : 640);
        for (var _vi = 0; _vi < _vn_cnt; _vi += 1)
        {
            var _vc = instance_find(parSewerVermin, _vi);
            if (instance_exists(_vc) && (!variable_instance_exists(_vc, "Hp") || _vc.Hp[1] > 0))
            {
                var _in_v = (_vc.x >= (_vl + 16) && _vc.x <= (_vr - 16));
                var _vd = abs(_vc.x - _ref_vx) + (_in_v ? 0 : 5000);
                if (_vd < _best_vd)
                {
                    _best_vd = _vd;
                    _best_vm = _vc;
                }
            }
        }
        if (_best_vm != noone)
        {
            return _best_vm;
        }
    }
    if (instance_exists(objBankkrentDefinitivePhase1Controller))
    {
        return instance_find(objBankkrentDefinitivePhase1Controller, 0);
    }
    if (instance_exists(objBankkrentDefinitiveController))
    {
        return instance_find(objBankkrentDefinitiveController, 0);
    }
    if (room == rm_39_402 && instance_exists(objBankkrentBossController))
    {
        return instance_find(objBankkrentBossController, 0);
    }
    if (instance_exists(objBossHP) && variable_instance_exists(objBossHP, "target") && objBossHP.target != noone && instance_exists(objBossHP.target))
    {
        return objBossHP.target;
    }
    var _lb = scrCoopFindAnyLiveBoss();
    if (_lb != noone && instance_exists(_lb))
    {
        return _lb;
    }
    if (instance_exists(objDUSTBALL))
    {
        return instance_find(objDUSTBALL, 0);
    }
    if (instance_exists(parEnemy))
    {
        return instance_find(parEnemy, 0);
    }
    return noone;
}

function scrCoopAutoTestSpawnProbeGumball(arg0, arg1)
{
    var _tgt = arg0;
    var _dmg = max(1, round(arg1));
    if (_tgt == noone || !instance_exists(_tgt))
    {
        return 0;
    }
    var _tobj = _tgt.object_index;
    if (_tobj == objHarft)
    {
        with (_tgt)
        {
            if ((!variable_instance_exists(id, "ATTACK") || ATTACK < 99) && !visible)
            {
                visible = true;
                if (sprite_index == sprHarft_disappear)
                {
                    sprite_index = sprHarft_idle;
                    img = 0;
                }
            }
        }
        for (var _dgi = 0; _dgi < 2; _dgi += 1)
        {
            var _dgb = instance_create(_tgt.x, _tgt.y, objDreamBoboGumball);
            if (instance_exists(_dgb))
            {
                with (_dgb)
                {
                    speed = 0;
                    hspeed = 0;
                    vspeed = 0;
                    alarm[0] = 15;
                }
            }
        }
        return 1;
    }
    if (_tobj == objBramFight && variable_instance_exists(_tgt, "hitable"))
    {
        _tgt.hitable = 1;
    }
    var _life_frames = 10;
    var _px = (_tgt.bbox_left + _tgt.bbox_right) * 0.5;
    var _py = (_tgt.bbox_top + _tgt.bbox_bottom) * 0.5;
    if ((_tobj == objBankkrentDefinitivePhase1Controller || _tobj == objBankkrentDefinitiveController || _tobj == objBankkrentBossController) && instance_exists(objBankkrent))
    {
        with (objBankkrent)
        {
            if (AniBlink == 1 || AniBlink == 2 || AniBlink == 7 || AniBlink == 8)
            {
                AniBlink = 0;
            }
        }
        _px = variable_instance_exists(objBankkrent, "LEFT_EYE_X") ? objBankkrent.LEFT_EYE_X : (objBankkrent.x - 25);
        _py = variable_instance_exists(objBankkrent, "LEFT_EYE_Y") ? objBankkrent.LEFT_EYE_Y : (objBankkrent.y - 30);
        _life_frames = 16;
    }
    else if (_tobj == parFnak || object_is_ancestor(_tobj, parFnak))
    {
        var _fdir = (variable_instance_exists(_tgt, "dir") && _tgt.dir < 0) ? -1 : 1;
        _px = _tgt.x - (_fdir * 3);
        _py = (_tgt.bbox_top + _tgt.bbox_bottom) * 0.5;
    }
    else
    {
        if ((_tobj == parSewerVermin || object_is_ancestor(_tobj, parSewerVermin)) && _tobj != objBulga && _tobj != objBulgaSelfdestruct)
        {
            if (variable_instance_exists(_tgt, "Hp") && _tgt.Hp[1] > 0)
            {
                _dmg = max(_dmg, round(_tgt.Hp[1] + 25));
            }
            if (instance_exists(objCamera))
            {
                objCamera.x = _tgt.x;
                objCamera.y = _tgt.y;
            }
        }
        var _bw = max(4, _tgt.bbox_right - _tgt.bbox_left);
        var _bh = max(4, _tgt.bbox_bottom - _tgt.bbox_top);
        var _found_pt = false;
        for (var _yi = 1; _yi <= 4; _yi += 1)
        {
            var _cy = _tgt.bbox_top + (_bh * (0.18 * _yi));
            for (var _xi = 1; _xi <= 3; _xi += 1)
            {
                var _cx = _tgt.bbox_left + (_bw * (0.25 * _xi));
                if (position_meeting(_cx, _cy, _tgt) && !position_meeting(_cx, _cy, parSolid))
                {
                    _px = _cx;
                    _py = _cy;
                    _found_pt = true;
                    break;
                }
            }
            if (_found_pt)
            {
                break;
            }
        }
        if (!_found_pt && position_meeting(_px, _py, parSolid))
        {
            _py = _tgt.bbox_top + min(24, _bh * 0.3);
        }
    }
    var _gb = instance_create(_px, _py, objBoboGumball);
    if (instance_exists(_gb))
    {
        with (_gb)
        {
            glow = false;
            fire = false;
            in_water = false;
            alarm[0] = -1;
            alarm[1] = _life_frames;
            cGRAV = 0;
            Xspd = 0;
            Yspd = 0;
            dmg = _dmg;
            Hp = _dmg;
        }
        return 1;
    }
    return 0;
}

function scrCoopAutoTestIsBossAwake(arg0)
{
    var _rname = string(arg0);
    if (_rname == "rm_11_8_bram")
    {
        return (instance_exists(objBramFight) && instance_exists(objBossHP));
    }
    if (_rname == "rm_dream")
    {
        return (global.coop_autotest_wait_ticks >= 18 && instance_exists(objHarft) && (!variable_instance_exists(objHarft, "TALKING") || !objHarft.TALKING) && instance_exists(objDreamBossController) && objDreamBossController.STARTED);
    }
    if (instance_exists(objBossHP))
    {
        return true;
    }
    if ((_rname == "rm_15_12" || _rname == "rm_22_12") && instance_exists(objFishyboss))
    {
        return true;
    }
    return false;
}

function scrCoopAutoTestIsBossCleared(arg0)
{
    var _rname = string(arg0);
    if (instance_exists(objDSendgameController))
    {
        return true;
    }
    if (_rname == "rm_15_12" || _rname == "rm_22_12")
    {
        return (!instance_exists(objFishyboss) || objFishyboss.Hp[1] <= 0);
    }
    if (_rname == "rm_11_8_bram")
    {
        return (!instance_exists(objBramFight) && !instance_exists(objBossHP));
    }
    if (_rname == "rm_dream")
    {
        return (!instance_exists(objHarft) && instance_exists(objDreamReward));
    }
    if (!instance_exists(objBossHP))
    {
        return true;
    }
    if (objBossHP.HpCur <= 0 || objBossHP.y < -8)
    {
        return true;
    }
    if (variable_global_exists("coop_kboss_phase") && (global.coop_kboss_phase == 3 || global.coop_kboss_phase == 4))
    {
        if (instance_exists(objBlafknoft) && objBlafknoft.DEAD)
        {
            return true;
        }
        if (instance_exists(objMurk) && objMurk.DEAD)
        {
            return true;
        }
    }
    return false;
}

function scrCoopAutoTestKeepBoboAlive()
{
    if (variable_global_exists("coop_downed") && global.coop_downed)
    {
        scrCoopReviveLocalPlayer(1.0, false);
    }
    if (room == rm_dream)
    {
        if (instance_exists(objBobo))
        {
            with (objBobo)
            {
                Hp[2] = max(Hp[2], 100);
                Hp[1] = Hp[2];
                DEAD = 0;
                PARALYZED = 0;
                heath = 0;
                poison = 0;
                visible = false;
            }
        }
        if (instance_exists(objDreamBobo))
        {
            var _drm_started = (instance_exists(objDreamBossController) && variable_instance_exists(objDreamBossController, "STARTED") && objDreamBossController.STARTED);
            var _drm_rew = instance_exists(objDreamReward);
            with (objDreamBobo)
            {
                DEAD = false;
                visible = true;
                hitable = true;
                shields = max(1, shields);
                alarm[9] = -1;
                alarm[10] = -1;
                if (_drm_started)
                {
                    PARALYZED = false;
                }
                if (_drm_rew)
                {
                    hsp = 0;
                    vsp = 0;
                }
            }
        }
        return 1;
    }
    if (instance_exists(objBobo))
    {
        with (objBobo)
        {
            Hp[2] = max(Hp[2], 100);
            Hp[1] = Hp[2];
            DEAD = 0;
            PARALYZED = 0;
            heath = 0;
            poison = 0;
            visible = true;
            if (mask_index == sprNothing)
            {
                mask_index = sprBoboMask;
            }
            if (move == 4)
            {
                move = 0;
            }
        }
    }
    if (instance_exists(objDSboboMoveToX) && global.coop_autotest_wait_ticks > 35)
    {
        with (objDSboboMoveToX)
        {
            instance_destroy();
        }
    }
    return 1;
}

function scrCoopAutoTestSampleCombatMetrics(arg0)
{
    var _rname = string(arg0);
    if ((variable_global_exists("music_event_id") && global.music_event_id != -1 && audio_is_playing(global.music_event_id))
        || audio_is_playing(764)
        || audio_is_playing(849)
        || (variable_global_exists("music_event") && global.music_event == 1 && variable_global_exists("music_event_song_playing") && global.music_event_song_playing > 0 && audio_is_playing(global.music_event_song_playing)))
    {
        global.coop_at_rm_bgm_ok = 1;
    }
    if (global.coop_at_rm_bgm_ok == 0 && instance_exists(objDSLayeredMusicEvent))
    {
        with (objDSLayeredMusicEvent)
        {
            if (variable_instance_exists(id, "odio_group") && odio_group != -1 && (!variable_instance_exists(id, "fadeout") || !fadeout))
            {
                global.coop_at_rm_bgm_ok = 1;
            }
            else if (variable_global_exists("music_event") && global.music_event == 2 && (!variable_instance_exists(id, "fadeout") || !fadeout))
            {
                global.coop_at_rm_bgm_ok = 1;
            }
        }
    }
    if (instance_exists(objBossHP) && objBossHP.HpMax > 0)
    {
        global.coop_at_rm_bosshp_ok = 1;
        var _cur_h = objBossHP.HpCur;
        if (global.coop_at_rm_init_hp < 0)
        {
            global.coop_at_rm_init_hp = _cur_h;
            global.coop_at_rm_min_hp = _cur_h;
        }
        else
        {
            if (_cur_h > global.coop_at_rm_init_hp && global.coop_at_rm_dmg_sync_ok == 0)
            {
                global.coop_at_rm_init_hp = _cur_h;
                global.coop_at_rm_min_hp = _cur_h;
            }
            if (_cur_h < global.coop_at_rm_min_hp)
            {
                global.coop_at_rm_min_hp = _cur_h;
            }
            if (global.coop_at_rm_init_hp > 0 && global.coop_at_rm_min_hp < (global.coop_at_rm_init_hp - 0.5))
            {
                global.coop_at_rm_dmg_sync_ok = 1;
            }
        }
    }
    else if ((_rname == "rm_15_12" || _rname == "rm_22_12") && instance_exists(objFishyboss))
    {
        global.coop_at_rm_bosshp_ok = 1;
        var _fh = objFishyboss.Hp[1];
        if (global.coop_at_rm_init_hp < 0)
        {
            global.coop_at_rm_init_hp = _fh;
            global.coop_at_rm_min_hp = _fh;
        }
        else
        {
            if (_fh > global.coop_at_rm_init_hp && global.coop_at_rm_dmg_sync_ok == 0)
            {
                global.coop_at_rm_init_hp = _fh;
                global.coop_at_rm_min_hp = _fh;
            }
            if (_fh < global.coop_at_rm_min_hp)
            {
                global.coop_at_rm_min_hp = _fh;
            }
            if (global.coop_at_rm_init_hp > 0 && global.coop_at_rm_min_hp < (global.coop_at_rm_init_hp - 0.5))
            {
                global.coop_at_rm_dmg_sync_ok = 1;
            }
        }
    }
    else if (_rname == "rm_dream" && instance_exists(objHarft))
    {
        global.coop_at_rm_bosshp_ok = 1;
        if (!variable_instance_exists(objHarft, "ATTACK") || objHarft.ATTACK < 99)
        {
            var _hh = variable_instance_exists(objHarft, "hp") ? objHarft.hp : (variable_instance_exists(objHarft, "Hp") ? objHarft.Hp[1] : -1);
            if (_hh >= 0)
            {
                if (global.coop_at_rm_init_hp < 0)
                {
                    global.coop_at_rm_init_hp = _hh;
                    global.coop_at_rm_min_hp = _hh;
                }
                else
                {
                    if (_hh > global.coop_at_rm_init_hp && global.coop_at_rm_dmg_sync_ok == 0)
                    {
                        global.coop_at_rm_init_hp = _hh;
                        global.coop_at_rm_min_hp = _hh;
                    }
                    if (_hh < global.coop_at_rm_min_hp)
                    {
                        global.coop_at_rm_min_hp = _hh;
                    }
                    if (global.coop_at_rm_init_hp > 0 && global.coop_at_rm_min_hp < (global.coop_at_rm_init_hp - 0.5))
                    {
                        global.coop_at_rm_dmg_sync_ok = 1;
                    }
                }
            }
        }
    }
    return 1;
}

function scrCoopAutoTestTick()
{
    if (!scrCoopIsDebugHotkeysAllowed())
    {
        return 0;
    }
    if (variable_global_exists("coop_autotest_mute") && global.coop_autotest_mute)
    {
        audio_master_gain(0);
    }
    if (!variable_global_exists("coop_autotest_active") || !global.coop_autotest_active)
    {
        return 0;
    }
    if (!instance_exists(objCoopManager))
    {
        return 0;
    }

    var _role = global.coop_autotest_role;
    var _mode = global.coop_autotest_mode;
    var _st = global.coop_autotest_state;
    var _now = current_time;

    // Phase 1A: TitleScreen -> Pick Save & Spawn objDSloadgame
    if (_st == 1)
    {
        if (room != rm_startgame && scrCoopIsInTitleScreen() && instance_exists(objTitleScreen) && instance_exists(objBobo) && !instance_exists(objDSloadgame))
        {
            global.coop_autotest_wait_ticks += 1;
            if (global.coop_autotest_wait_ticks >= 30)
            {
                var _slot = scrCoopAutoTestPickSaveSlot(global.coop_autotest_pref_save);
                global.save_file = _slot;
                global.autosave = false;
                if (instance_exists(objMenuWindow))
                {
                    with (objMenuWindow) { instance_destroy(); }
                }
                if (instance_exists(objIntroLogo2))
                {
                    objIntroLogo2.Close = true;
                }
                instance_create(0, 0, objDSloadgame);
                scrCoopLog("[AUTOTEST_LOAD] role=" + _role + " save_slot=" + string(_slot));
                global.coop_autotest_state = 2;
                global.coop_autotest_wait_ticks = 0;
                global.coop_autotest_phase_ms = _now;
            }
        }
        return 1;
    }

    // Phase 1B: Wait for World Room after Save Load
    if (_st == 2)
    {
        if (!scrCoopIsInTitleScreen() && room != rm_loadgame && !instance_exists(objDSloadgame) && instance_exists(objBobo))
        {
            if (is_message() || instance_exists(objDialogueChoice))
            {
                scrCancelAllDialoguesAndChoices();
            }
            global.coop_autotest_wait_ticks += 1;
            if (global.coop_autotest_wait_ticks >= 25)
            {
                global.coop_autotest_state = 3;
                global.coop_autotest_wait_ticks = 0;
                global.coop_autotest_phase_ms = _now;
            }
        }
        return 1;
    }

    // Phase 2: Pure Localhost 127.0.0.1 Direct Connect (NO Steam Lobby)
    if (_st == 3)
    {
        if (_role == "HOST")
        {
            if (global.coop_mode != 1)
            {
                global.coop_host_port = global.coop_autotest_port;
                global.coop_autotest_force_lan = true;
                scrCoopStartHost();
                scrCoopLog("[AUTOTEST_NET] role=HOST hosting_lan_port=" + string(global.coop_actual_host_port));
            }
            else if (objCoopManager.slot_active[2] && objCoopManager.slot_proto_ok[2] && objCoopManager.slot_room[2] >= 0)
            {
                global.coop_autotest_wait_ticks += 1;
                if (global.coop_autotest_wait_ticks >= 15)
                {
                    scrCoopLog("[AUTOTEST_NET] role=HOST peer_P2_connected rm=" + string(objCoopManager.slot_room[2]));
                    global.coop_autotest_cursor = 0;
                    global.coop_autotest_state = 4;
                    global.coop_autotest_wait_ticks = 0;
                    global.coop_autotest_phase_ms = _now;
                }
            }
        }
        else
        {
            if (global.coop_mode != 2 || (!objCoopManager.client_connecting && !objCoopManager.client_tcp_connected))
            {
                if (global.coop_autotest_wait_ticks <= 0)
                {
                    global.coop_join_addr = "127.0.0.1:" + string(global.coop_autotest_port);
                    scrCoopStartJoinDirect("127.0.0.1", global.coop_autotest_port, false, "");
                    global.coop_autotest_wait_ticks = 90;
                }
                else
                {
                    global.coop_autotest_wait_ticks -= 1;
                }
            }
            else if (objCoopManager.client_tcp_connected && global.coop_local_pid >= 2 && objCoopManager.slot_active[1] && objCoopManager.slot_room[1] >= 0)
            {
                scrCoopLog("[AUTOTEST_NET] role=CLIENT joined_as_P" + string(global.coop_local_pid) + " host_rm=" + string(objCoopManager.slot_room[1]));
                global.coop_autotest_cursor = 0;
                global.coop_autotest_state = 4;
                global.coop_autotest_wait_ticks = 0;
                global.coop_autotest_phase_ms = _now;
            }
        }
        return 1;
    }

    // Phase 4D (PATROL): Write Summary & Exit Process Cleanly
    if (_st == 9)
    {
        global.coop_autotest_wait_ticks += 1;
        var _exit_delay = (_role == "CLIENT") ? 18 : 8;
        if (global.coop_autotest_wait_ticks == _exit_delay)
        {
            scrCoopAutoTestAppendReportLine("[AUTOTEST_DONE] role=" + _role + " pass=" + string(global.coop_autotest_pass_cnt) + " fail=" + string(global.coop_autotest_fail_cnt));
        }
        if (global.coop_autotest_wait_ticks >= (_exit_delay + 6))
        {
            global.coop_autotest_active = false;
            game_end();
        }
        return 1;
    }

    if (global.coop_autotest_cursor >= global.coop_autotest_target_cnt)
    {
        global.coop_autotest_state = 9;
        global.coop_autotest_wait_ticks = 0;
        return 1;
    }

    var _trname = global.coop_autotest_targets[global.coop_autotest_cursor];
    var _trm = scrCoopResolveBossWarpRoomAsset(_trname);

    // Phase 3A: Trigger Boss Room Warp (HOST warps directly, CLIENT waits for HOST slot_room == _trm then teleports)
    if (_st == 4)
    {
        if (_role == "HOST")
        {
            scrCoopLog("[AUTOTEST_WARP] role=HOST warping_to=" + _trname);
            scrCoopAutoTestWarpRoom(_trname);
            global.coop_autotest_state = 5;
            global.coop_autotest_wait_ticks = 0;
            global.coop_autotest_phase_ms = _now;
        }
        else
        {
            if (objCoopManager.slot_active[1] && objCoopManager.slot_room[1] == _trm)
            {
                global.coop_autotest_wait_ticks += 1;
                if (global.coop_autotest_wait_ticks >= 25)
                {
                    global.coop_debug_warp_target_name = _trname;
                    if (scrCoopGetActualRoom() == _trm || _trname == "rm_11_8_bram" || _trname == "rm_dream")
                    {
                        scrCoopLog("[AUTOTEST_WARP] role=CLIENT direct_warping_target=" + _trname);
                        scrCoopAutoTestWarpRoom(_trname);
                    }
                    else
                    {
                        scrCoopLog("[AUTOTEST_WARP] role=CLIENT teleporting_to_host=" + _trname);
                        scrCoopTeleportToPeer(1);
                    }
                    global.coop_autotest_state = 5;
                    global.coop_autotest_wait_ticks = 0;
                    global.coop_autotest_phase_ms = _now;
                }
            }
        }
        return 1;
    }

    // Phase 3B: Confirm Both Peers Co-located in Target Boss Room
    if (_st == 5)
    {
        var _my_here = (scrCoopGetActualRoom() == _trm && objCoopManager.debug_pending_warp_rm < 0 && instance_exists(objBobo));
        var _peer_pid = (_role == "HOST") ? 2 : 1;
        var _peer_here = (objCoopManager.slot_active[_peer_pid] && objCoopManager.slot_room[_peer_pid] == _trm);
        if (_role == "CLIENT" && !_my_here && (_now - global.coop_autotest_phase_ms) > 3000 && objCoopManager.slot_room[1] == _trm)
        {
            global.coop_debug_warp_target_name = _trname;
            if (_trname == "rm_11_8_bram" || _trname == "rm_dream")
            {
                scrCoopAutoTestWarpRoom(_trname);
            }
            else
            {
                scrCoopTeleportToPeer(1);
            }
            global.coop_autotest_phase_ms = _now;
        }
        if (_my_here && _peer_here)
        {
            global.coop_autotest_wait_ticks += 1;
            if (global.coop_autotest_wait_ticks >= 20)
            {
                if (_mode == "STAGE")
                {
                    scrCoopLog("[AUTOTEST_STAGE_READY] rm=" + _trname + " role=" + _role);
                    scrCoopShowDebugToast("自动双开联机已就位: " + _trname);
                    global.coop_autotest_active = false;
                    global.coop_autotest_patrol_active = false;
                    return 1;
                }
                global.coop_at_rm_wake_ok = 0;
                global.coop_at_rm_bosshp_ok = 0;
                global.coop_at_rm_init_hp = -1;
                global.coop_at_rm_min_hp = 999999999;
                global.coop_at_rm_dmg_sync_ok = 0;
                global.coop_at_rm_clear_ok = 0;
                global.coop_at_rm_bgm_ok = 0;
                global.coop_at_rm_shot4_done = false;
                global.coop_at_rm_shot8_done = false;
                global.coop_at_rm_shot10_done = false;
                global.coop_at_rm_kill_cnt = 0;
                global.coop_at_rm_clear_ms = -1;
                global.coop_at_rm_buzz_base = global.coop_ar_buzz_total_cnt;
                global.coop_at_rm_bgm_rst_base = global.coop_ar_bgm_restart_cnt;
                global.coop_at_rm_exc_base = global.coop_ar_exc_cnt;
                global.coop_autotest_state = 6;
                global.coop_autotest_wait_ticks = 0;
                global.coop_autotest_phase_ms = _now;
                scrCoopLog("[AUTOTEST_PATROL_START] rm=" + _trname + " role=" + _role);
            }
        }
        return 1;
    }

    // Phase 4A (PATROL): Auto-Wake Boss (up to 20000ms)
    if (_st == 6)
    {
        global.coop_autotest_wait_ticks += 1;
        scrCoopAutoTestKeepBoboAlive();
        if ((global.coop_autotest_wait_ticks mod 15) == 0 && (is_message() || instance_exists(objDialogueChoice)))
        {
            scrCancelAllDialoguesAndChoices();
        }
        scrCoopAutoTestSampleCombatMetrics(_trname);

        if (_trname == "rm_dream")
        {
            var _drm_wake_tick = (_role == "HOST") ? 6 : 14;
            if ((global.coop_autotest_wait_ticks mod 20) == _drm_wake_tick)
            {
                scrCancelAllDialoguesAndChoices();
                objCoopManager.dialogue_grace_ticks = 0;
                camera_set_view_pos(view_camera[0], 0, 0);
                global.view0_left = 0;
                global.view0_top = 0;
                global.CurrentWorld = 0;
                if (!instance_exists(objDreamBossController))
                {
                    instance_create(0, 0, objDreamBossController);
                }
                if (!instance_exists(objHarft))
                {
                    instance_create(global.view0_left + (0.5 * global.view0_width), global.view0_top + (0.5 * global.view0_height), objHarft);
                }
                if (instance_exists(objDreamBossController))
                {
                    with (objDreamBossController)
                    {
                        INTRO_SCENE = 99;
                        alarm[0] = -1;
                        STARTED = true;
                    }
                }
                if (instance_exists(objHarft))
                {
                    with (objHarft)
                    {
                        TALKING = false;
                        if (ATTACK == 3 && M == 3 && !visible)
                        {
                            visible = true;
                        }
                    }
                }
                if (instance_exists(objDreamBobo))
                {
                    objDreamBobo.PARALYZED = false;
                }
                if (!variable_global_exists("music_event_song_playing") || global.music_event_song_playing != 747 || !variable_global_exists("music_event_id") || global.music_event_id == -1 || !audio_is_playing(global.music_event_id))
                {
                    scrMusicEvent(747);
                }
                if (_role == "HOST" && instance_exists(objHarft))
                {
                    with (objHarft)
                    {
                        scrCoopScaleHarftHpTick();
                        scrCoopOnLocalBossTriggered();
                        scrCoopSendBossSnapshotNow(true, 1);
                    }
                }
            }
        }

        if (scrCoopAutoTestIsBossAwake(_trname))
        {
            global.coop_at_rm_wake_ok = 1;
            scrCoopAutoTestSampleCombatMetrics(_trname);
            global.coop_autotest_state = 7;
            global.coop_autotest_wait_ticks = 0;
            global.coop_autotest_phase_ms = _now;
            scrCoopLog("[AUTOTEST_AWAKE] rm=" + _trname + " role=" + _role + " init_hp=" + string(global.coop_at_rm_init_hp));
            return 1;
        }

        if (_role == "HOST")
        {
            if (_trname == "rm_9_13" && instance_exists(objBobo) && objBobo.x > 960)
            {
                global.holdL = true;
            }
            if ((global.coop_autotest_wait_ticks mod 20) == 10)
            {
                if (_trname == "rm_2_12" && instance_exists(objTLWF))
                {
                    scrCoopWakeUpStoplightBoss(0, 0);
                }
                else if (_trname == "rm_8_205" && instance_exists(objMurk))
                {
                    scrCoopWakeUpMurkBoss(0, 0);
                }
                else if (_trname == "rm_18_404")
                {
                    scrCoopWakeUpKnevisArena();
                }
                else if (_trname == "rm_11_8_bram")
                {
                    scrCancelAllDialoguesAndChoices();
                    global.boss[6] = 1;
                    if (!instance_exists(objBramFight))
                    {
                        var _bf_wake = scrCoopWakeOrSpawnBramFight(223, 389, -1, -1);
                        if (_bf_wake != noone && instance_exists(_bf_wake))
                        {
                            scrCoopBossKernelOnLocalTriggered(14, _bf_wake);
                            scrCoopBossKernelSendSnapshot(true, 1, 14);
                        }
                    }
                }
                else if (_trname == "rm_18_9")
                {
                    scrCancelAllDialoguesAndChoices();
                    var _sb_wake = scrCoopEnsureSpierBlioneOutOfHouse();
                    if (_sb_wake != noone && instance_exists(_sb_wake) && !instance_exists(objBossHP))
                    {
                        with (_sb_wake)
                        {
                            INTRO = 1;
                            alarmSet(11, 1);
                        }
                    }
                }
                else if (_trname == "rm_24_399")
                {
                    scrCancelAllDialoguesAndChoices();
                    if (!instance_exists(objVerminCreator))
                    {
                        if (instance_exists(objVerminDoor))
                        {
                            with (objVerminDoor) { M = 1; }
                        }
                        global.coop_force_spawning_boss = true;
                        var _vc_wake = instance_create(256, 399, objVerminCreator);
                        global.coop_force_spawning_boss = false;
                        if (instance_exists(_vc_wake))
                        {
                            with (_vc_wake) { alarmSet(0, 2); }
                            scrCoopBossKernelOnLocalTriggered(15, _vc_wake);
                        }
                    }
                    if (instance_exists(objVerminCreator))
                    {
                        scrCoopBossKernelSendHpSync(15);
                    }
                }
                else if (_trname == "rm_39_402")
                {
                    scrCancelAllDialoguesAndChoices();
                    if (instance_exists(objBankkrent))
                    {
                        with (objBankkrent) { alarm[1] = -1; }
                    }
                    if (!instance_exists(objBossHP) && !instance_exists(objBankkrentDefinitivePhase1Controller))
                    {
                        if (variable_global_exists("definitive_edition") && global.definitive_edition)
                        {
                            var _bkp1_x = instance_exists(objBankkrent) ? objBankkrent.x : 352;
                            var _bkp1_y = instance_exists(objBankkrent) ? objBankkrent.y : 240;
                            instance_create(_bkp1_x, _bkp1_y, objBankkrentDefinitivePhase1Controller);
                        }
                        else
                        {
                            scrCoopWakeUpBankkrentPhase1(0, 0);
                        }
                    }
                }
                else if (_trname == "rm_44_395" && instance_exists(objFnakkerVriendenCreator) && !instance_exists(objAllFnakkersAreAMiniBossController))
                {
                    if (instance_exists(objBobo) && scrIsFnakhat(objBobo.curItem))
                    {
                        with (objBobo)
                        {
                            curItem = 1;
                            scrWepAdObj();
                            scrWEAPTO(1);
                        }
                    }
                    with (objFnakkerVriendenCreator)
                    {
                        if (time < 65)
                        {
                            time = 65;
                        }
                        if (STAGE >= 0 && STAGE < 2)
                        {
                            STAGE = 2;
                        }
                    }
                }
                var _wtgt = (_trname == "rm_18_9" || _trname == "rm_24_399" || _trname == "rm_39_402" || _trname == "rm_11_8_bram" || _trname == "rm_dream") ? noone : scrCoopAutoTestFindCombatTarget();
                if (_wtgt != noone && instance_exists(_wtgt))
                {
                    var _wdmg = 20;
                    if (variable_instance_exists(_wtgt, "Hp") && _wtgt.Hp[2] > 0)
                    {
                        _wdmg = max(15, round(_wtgt.Hp[2] * 0.28));
                    }
                    scrCoopAutoTestSpawnProbeGumball(_wtgt, _wdmg);
                }
                else if ((_trname == "rm_15_12" || _trname == "rm_22_12") && instance_exists(objFishyCreator) && instance_exists(objBobo))
                {
                    objBobo.x = objFishyCreator.x;
                    objBobo.y = objFishyCreator.y;
                }
            }
        }

        if ((_now - global.coop_autotest_phase_ms) >= 20000)
        {
            scrCoopLog("[AUTOTEST_WAKE_TIMEOUT] rm=" + _trname + " role=" + _role);
            global.coop_autotest_state = 8;
            global.coop_autotest_wait_ticks = 0;
            global.coop_autotest_phase_ms = _now;
        }
        return 1;
    }

    // Phase 4B (PATROL): 12-Second Active Combat, Cross-Peer Damage Sync & Audio Radar Soak
    if (_st == 7)
    {
        global.coop_autotest_wait_ticks += 1;
        scrCoopAutoTestKeepBoboAlive();
        if ((global.coop_autotest_wait_ticks mod 15) == 0 && (is_message() || instance_exists(objDialogueChoice)))
        {
            scrCancelAllDialoguesAndChoices();
        }
        var _el7 = _now - global.coop_autotest_phase_ms;
        if (_trname == "rm_dream" && _el7 >= 3600 && _el7 <= 8600 && instance_exists(objHarft))
        {
            with (objHarft)
            {
                if ((!variable_instance_exists(id, "ATTACK") || ATTACK < 99) && !visible)
                {
                    visible = true;
                    if (_role == "HOST")
                    {
                        sprite_index = sprHarft_idle;
                        img = 0;
                        M = 0;
                        prog = 0;
                        ATTACK = 5;
                        scrCoopSendBossSnapshotNow(false, 0);
                    }
                    else if (sprite_index == sprHarft_disappear)
                    {
                        sprite_index = sprHarft_idle;
                        img = 0;
                    }
                }
            }
        }
        scrCoopAutoTestSampleCombatMetrics(_trname);

        // At t = 4.0s, CLIENT fires a non-lethal probe shot to verify 2P -> 1P Boss damage sync
        if (_el7 >= 4000 && !global.coop_at_rm_shot4_done)
        {
            global.coop_at_rm_shot4_done = true;
            if (_role == "CLIENT")
            {
                var _ctgt4 = scrCoopAutoTestFindCombatTarget();
                if (_ctgt4 != noone && instance_exists(_ctgt4))
                {
                    var _max4 = instance_exists(objBossHP) ? max(1, objBossHP.HpMax) : ((variable_instance_exists(_ctgt4, "Hp") && _ctgt4.Hp[2] > 0) ? _ctgt4.Hp[2] : 150);
                    var _cur4 = instance_exists(objBossHP) ? objBossHP.HpCur : ((_ctgt4.object_index == objHarft && variable_instance_exists(_ctgt4, "hp")) ? _ctgt4.hp : ((variable_instance_exists(_ctgt4, "Hp")) ? _ctgt4.Hp[1] : _max4));
                    if (_cur4 > (_max4 * 0.35))
                    {
                        var _dmg4 = max(10, round(_max4 * 0.16));
                        if (variable_instance_exists(_ctgt4, "Hp") && _ctgt4.Hp[1] > 4)
                        {
                            _dmg4 = min(_dmg4, max(2, floor(_ctgt4.Hp[1] * 0.45)));
                        }
                        if (_ctgt4.object_index == objBKrock)
                        {
                            _dmg4 = max(15, round(_max4 * 0.45));
                        }
                        scrCoopAutoTestSpawnProbeGumball(_ctgt4, _dmg4);
                        scrCoopLog("[AUTOTEST_PROBE_HIT] role=CLIENT t=4s dmg=" + string(_dmg4) + " pre_hp=" + string(_cur4));
                    }
                }
            }
        }
        // At t = 8.0s, HOST fires a non-lethal probe shot to verify 1P -> 2P Boss damage sync
        if (_el7 >= 8000 && !global.coop_at_rm_shot8_done)
        {
            global.coop_at_rm_shot8_done = true;
            if (_role == "HOST")
            {
                var _ctgt8 = scrCoopAutoTestFindCombatTarget();
                if (_ctgt8 != noone && instance_exists(_ctgt8))
                {
                    var _max8 = instance_exists(objBossHP) ? max(1, objBossHP.HpMax) : ((variable_instance_exists(_ctgt8, "Hp") && _ctgt8.Hp[2] > 0) ? _ctgt8.Hp[2] : 150);
                    var _cur8 = instance_exists(objBossHP) ? objBossHP.HpCur : ((_ctgt8.object_index == objHarft && variable_instance_exists(_ctgt8, "hp")) ? _ctgt8.hp : ((variable_instance_exists(_ctgt8, "Hp")) ? _ctgt8.Hp[1] : _max8));
                    if (_cur8 > (_max8 * 0.32))
                    {
                        var _dmg8 = max(10, round(_max8 * 0.15));
                        if (variable_instance_exists(_ctgt8, "Hp") && _ctgt8.Hp[1] > 4)
                        {
                            _dmg8 = min(_dmg8, max(2, floor(_ctgt8.Hp[1] * 0.45)));
                        }
                        if (_ctgt8.object_index == objBKrock)
                        {
                            _dmg8 = max(15, round(_max8 * 0.40));
                        }
                        scrCoopAutoTestSpawnProbeGumball(_ctgt8, _dmg8);
                        scrCoopLog("[AUTOTEST_PROBE_HIT] role=HOST t=8s dmg=" + string(_dmg8) + " pre_hp=" + string(_cur8));
                    }
                }
            }
        }
        // Fallback chip at t = 10.0s for gimmick Bosses whose masks ignore standard gumballs
        if (_el7 >= 10000 && !global.coop_at_rm_shot10_done)
        {
            global.coop_at_rm_shot10_done = true;
            if (_role == "HOST" && global.coop_at_rm_dmg_sync_ok == 0)
            {
                var _ctgt10 = scrCoopAutoTestFindCombatTarget();
                if (_ctgt10 != noone && instance_exists(_ctgt10) && variable_instance_exists(_ctgt10, "Hp") && _ctgt10.Hp[1] > 3)
                {
                    var _chip10 = max(2, round(_ctgt10.Hp[1] * 0.16));
                    with (_ctgt10)
                    {
                        if (object_index == objKnevis && variable_instance_exists(id, "length") && length > 4)
                        {
                            length = max(4, length - 2);
                            with (objKnevisLimb)
                            {
                                if (number >= other.length)
                                {
                                    instance_destroy();
                                }
                            }
                            Hp[1] = max(1, 1.2 * (length - 2));
                        }
                        else
                        {
                            Hp[1] = max(1, Hp[1] - _chip10);
                        }
                        if (instance_exists(objBossHP))
                        {
                            scrBossHPupdate();
                        }
                    }
                    if (instance_exists(objBossHP))
                    {
                        objBossHP.HpCur = min(objBossHP.HpCur, _ctgt10.Hp[1]);
                    }
                    scrCoopAutoTestSampleCombatMetrics(_trname);
                    var _bk10 = scrCoopBossKernelFindActiveV2Kind(scrCoopGetActualRoom());
                    if (_bk10 > 0)
                    {
                        scrCoopSendBossSnapshotNow(true, 0);
                        scrCoopBossKernelSendHpSync(_bk10);
                    }
                }
            }
        }

        if (_el7 >= 12000)
        {
            global.coop_autotest_state = 8;
            global.coop_autotest_wait_ticks = 0;
            global.coop_autotest_phase_ms = _now;
        }
        return 1;
    }

    // Phase 4C (PATROL): Instant-Kill, Clear Sync & Post-Kill Audio Soak (up to 8500ms)
    if (_st == 8)
    {
        global.coop_autotest_wait_ticks += 1;
        scrCoopAutoTestKeepBoboAlive();
        if ((global.coop_autotest_wait_ticks mod 15) == 0 && (is_message() || instance_exists(objDialogueChoice)))
        {
            scrCancelAllDialoguesAndChoices();
        }
        scrCoopAutoTestSampleCombatMetrics(_trname);

        var _el8 = _now - global.coop_autotest_phase_ms;
        if (_role == "HOST")
        {
            if (global.coop_at_rm_kill_cnt == 0 || (global.coop_at_rm_kill_cnt == 1 && _el8 >= 2200 && global.coop_at_rm_clear_ok == 0))
            {
                var _kres = scrCoopExecuteLocalInstantKill();
                global.coop_at_rm_kill_cnt += 1;
                scrCoopLog("[AUTOTEST_INSTAKILL] rm=" + _trname + " attempt=" + string(global.coop_at_rm_kill_cnt) + " res=" + string(_kres));
            }
        }

        if (global.coop_at_rm_wake_ok == 1 && scrCoopAutoTestIsBossCleared(_trname))
        {
            if (global.coop_at_rm_clear_ok == 0)
            {
                global.coop_at_rm_clear_ok = 1;
                global.coop_at_rm_clear_ms = _now;
                scrCoopLog("[AUTOTEST_CLEARED] rm=" + _trname + " role=" + _role);
            }
        }

        var _soak_done = (global.coop_at_rm_clear_ok == 1 && global.coop_at_rm_clear_ms > 0 && (_now - global.coop_at_rm_clear_ms) >= 3200);
        if (_soak_done || _el8 >= 8500)
        {
            var _buzz_n = max(0, global.coop_ar_buzz_total_cnt - global.coop_at_rm_buzz_base);
            var _rst_n = max(0, global.coop_ar_bgm_restart_cnt - global.coop_at_rm_bgm_rst_base);
            var _exc_n = max(0, global.coop_ar_exc_cnt - global.coop_at_rm_exc_base);
            var _all_ok = (global.coop_at_rm_wake_ok == 1
                && global.coop_at_rm_bosshp_ok == 1
                && global.coop_at_rm_dmg_sync_ok == 1
                && global.coop_at_rm_clear_ok == 1
                && global.coop_at_rm_bgm_ok == 1
                && _buzz_n == 0
                && _rst_n == 0
                && _exc_n == 0);
            var _status_s = _all_ok ? "PASS" : "FAIL";
            if (_all_ok)
            {
                global.coop_autotest_pass_cnt += 1;
            }
            else
            {
                global.coop_autotest_fail_cnt += 1;
            }
            var _rep = "[AUTOTEST_BOSS_RESULT] rm=" + _trname
                + " role=" + _role
                + " status=" + _status_s
                + " wake_ok=" + string(global.coop_at_rm_wake_ok)
                + " bosshp_ok=" + string(global.coop_at_rm_bosshp_ok)
                + " dmg_sync_ok=" + string(global.coop_at_rm_dmg_sync_ok)
                + " clear_ok=" + string(global.coop_at_rm_clear_ok)
                + " bgm_ok=" + string(global.coop_at_rm_bgm_ok)
                + " buzz_cnt=" + string(_buzz_n)
                + " bgm_restart_cnt=" + string(_rst_n)
                + " exc_cnt=" + string(_exc_n);
            scrCoopAutoTestAppendReportLine(_rep);

            global.coop_autotest_cursor += 1;
            if (global.coop_autotest_cursor < global.coop_autotest_target_cnt)
            {
                global.coop_autotest_state = 4;
                global.coop_autotest_wait_ticks = 0;
                global.coop_autotest_phase_ms = _now;
            }
            else
            {
                global.coop_autotest_state = 9;
                global.coop_autotest_wait_ticks = 0;
                global.coop_autotest_phase_ms = _now;
            }
        }
        return 1;
    }

    return 0;
}
