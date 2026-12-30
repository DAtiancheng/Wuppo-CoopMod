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

function scrCoopHandleDebugInstaKillPacket(arg0, arg1, arg2)
{
    var n_id = arg0;
    var buf = arg1;
    var bsize = arg2;
    if (bsize < 6)
    {
        return 0;
    }
    var s_pid = buffer_read(buf, buffer_u8);
    if (!scrCoopVerifyPeerPacketOrigin(n_id, s_pid))
    {
        return 0;
    }
    var rm_id = buffer_read(buf, buffer_s16);

    if (!scrCoopIsDebugHotkeysAllowed() || !variable_global_exists("coop_debug_hotkeys") || !global.coop_debug_hotkeys)
    {
        return 0;
    }
    if (rm_id < 0 || !room_exists(rm_id))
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
    global.coop_autotest_suppress_udp = false;
    global.coop_autotest_suppress_all_tx = false;
    global.coop_at_probe5_sock = -1;
    global.coop_at_probe5_kicked255 = false;
    global.coop_at_legacy_probe_active = false;
    global.coop_at_legacy_probe_kicked = false;
    global.coop_at_legacy_probe_done = false;
    global.coop_at_core_inited = false;
    global.coop_at_core_step = 0;
    global.coop_at_quad_inited = false;
    global.coop_at_quad_step = 0;
    global.coop_at_quad_role_idx = 0;
    global.coop_at_peer_barrier_cache = 0;
    for (var _qi = 1; _qi <= 4; _qi += 1)
    {
        global.coop_at_qbar_cache[_qi] = 0;
    }

    if (!scrCoopIsDebugHotkeysAllowed())
    {
        return 0;
    }
    var _role = string_upper(scrCoopAutoTestReadEnvTrim("WUPPO_AUTOTEST_ROLE"));
    if (_role != "HOST" && _role != "CLIENT" && _role != "P1" && _role != "P2" && _role != "P3" && _role != "P4")
    {
        return 0;
    }
    var _mode = string_upper(scrCoopAutoTestReadEnvTrim("WUPPO_AUTOTEST_MODE"));
    if (_mode != "PATROL" && _mode != "CORE" && _mode != "QUAD" && _mode != "STAGE")
    {
        _mode = "STAGE";
    }
    var _qidx = 0;
    if (_role == "P1") { _qidx = 1; }
    else if (_role == "P2") { _qidx = 2; }
    else if (_role == "P3") { _qidx = 3; }
    else if (_role == "P4") { _qidx = 4; }
    global.coop_at_quad_role_idx = _qidx;

    var _port_s = scrCoopAutoTestReadEnvTrim("WUPPO_AUTOTEST_PORT");
    var _port = 25777;
    if (string_length(_port_s) > 0 && string_digits(_port_s) == _port_s)
    {
        _port = clamp(round(real(_port_s)), 1024, 65500);
    }
    var _def_save = (_qidx >= 1) ? _qidx : ((_role == "HOST") ? 1 : 2);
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
    global.coop_autotest_patrol_active = (_mode == "PATROL" || _mode == "CORE" || _mode == "QUAD");
    var _own_sync_fn = "coop_autotest_sync_" + _role + ".tmp";
    if (file_exists(_own_sync_fn))
    {
        file_delete(_own_sync_fn);
    }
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
    if (_role == "HOST" || _qidx == 1)
    {
        global.coop_nickname = "AutoP1";
        global.coop_color_idx = 1;
    }
    else if (_qidx == 3)
    {
        global.coop_nickname = "AutoP3";
        global.coop_color_idx = 4;
    }
    else if (_qidx == 4)
    {
        global.coop_nickname = "AutoP4";
        global.coop_color_idx = 5;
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

function scrCoopAutoTestWriteBarrier(arg0)
{
    var _val = round(arg0);
    var _fn = "coop_autotest_sync_" + global.coop_autotest_role + ".tmp";
    for (var _t = 0; _t < 4; _t += 1)
    {
        var _f = file_text_open_write(_fn);
        if (_f >= 0)
        {
            file_text_write_string(_f, string(_val));
            file_text_writeln(_f);
            file_text_close(_f);
            return 1;
        }
    }
    return 0;
}

function scrCoopAutoTestPeerReached(arg0)
{
    var _need = round(arg0);
    if (global.coop_at_peer_barrier_cache >= _need)
    {
        return true;
    }
    var _p_role = (global.coop_autotest_role == "HOST") ? "CLIENT" : "HOST";
    var _fn = "coop_autotest_sync_" + _p_role + ".tmp";
    if (!file_exists(_fn))
    {
        return false;
    }
    var _f = file_text_open_read(_fn);
    if (_f >= 0)
    {
        var _s = file_text_read_string(_f);
        file_text_close(_f);
        var _dg = string_digits(_s);
        if (string_length(_dg) > 0)
        {
            var _v = round(real(_dg));
            if (_v > global.coop_at_peer_barrier_cache)
            {
                global.coop_at_peer_barrier_cache = _v;
            }
        }
    }
    return (global.coop_at_peer_barrier_cache >= _need);
}

function scrCoopAutoTestGotoPlainRoom(arg0, arg1, arg2, arg3, arg4)
{
    var _trm = arg0;
    var _rx = arg1;
    var _ry = arg2;
    var _wx = arg3;
    var _wy = arg4;
    if (_trm < 0 || !room_exists(_trm) || !instance_exists(objCoopManager))
    {
        return 0;
    }
    global.coop_debug_warp_target_name = room_get_name(_trm);
    if (variable_global_exists("coop_downed") && global.coop_downed)
    {
        scrCoopReviveLocalPlayer(1.0, false);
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
    global.room_x = _rx;
    global.room_y = _ry;
    global.room_x_previous = _rx;
    global.room_y_previous = _ry;
    scrCoopInferRoomWorldFallback(_trm, _rx, _ry);
    scrCoopRefreshRoomLightingBaseline();
    objCoopManager.debug_pending_warp_rm = _trm;
    objCoopManager.debug_pending_warp_x = _wx;
    objCoopManager.debug_pending_warp_y = _wy;
    room_goto(_trm);
    return 1;
}

function scrCoopAutoTestPlaceBoboOpenAir(arg0, arg1)
{
    var _tx = arg0;
    var _ty = arg1;
    if (!instance_exists(objBobo))
    {
        return 0;
    }
    with (objBobo)
    {
        mask_index = sprBoboMask;
        x = _tx;
        y = _ty;
        if (place_meeting(x, y, parSolid))
        {
            var _found = false;
            for (var _dy = 0; _dy <= 180; _dy += 12)
            {
                if (!place_meeting(_tx, _ty - _dy, parSolid))
                {
                    x = _tx;
                    y = _ty - _dy;
                    _found = true;
                    break;
                }
                if (!place_meeting(_tx, _ty + _dy, parSolid))
                {
                    x = _tx;
                    y = _ty + _dy;
                    _found = true;
                    break;
                }
            }
            if (!_found)
            {
                for (var _dx = 24; _dx <= 160; _dx += 24)
                {
                    if (!place_meeting(_tx + _dx, 260, parSolid))
                    {
                        x = _tx + _dx;
                        y = 260;
                        break;
                    }
                    if (!place_meeting(_tx - _dx, 260, parSolid))
                    {
                        x = _tx - _dx;
                        y = 260;
                        break;
                    }
                }
            }
        }
        xprevious = x;
        yprevious = y;
        wspeed = 0;
        vsp = 0;
        fhsp = 0;
        fvsp = 0;
    }
    if (instance_exists(objCamera))
    {
        objCamera.x = objBobo.x;
        objCamera.y = objBobo.y;
    }
    return 1;
}

function scrCoopAutoTestResetCoreMetrics()
{
    global.coop_at_core_ticks = 0;
    global.coop_at_core_start_ms = current_time;
    global.coop_at_core_buzz_base = global.coop_ar_buzz_total_cnt;
    global.coop_at_core_rst_base = global.coop_ar_bgm_restart_cnt;
    global.coop_at_core_exc_base = global.coop_ar_exc_cnt;
    for (var _m = 0; _m < 24; _m += 1)
    {
        global.coop_at_cm[_m] = 0;
    }
    return 1;
}

function scrCoopAutoTestEmitCoreResult(arg0, arg1, arg2)
{
    var _case_id = string(arg0);
    var _logic_ok = arg1;
    var _detail = string(arg2);
    var _buzz_n = max(0, global.coop_ar_buzz_total_cnt - global.coop_at_core_buzz_base);
    var _rst_n = max(0, global.coop_ar_bgm_restart_cnt - global.coop_at_core_rst_base);
    var _exc_n = max(0, global.coop_ar_exc_cnt - global.coop_at_core_exc_base);
    var _pass = (_logic_ok && _buzz_n == 0 && _rst_n == 0 && _exc_n == 0);
    if (_pass)
    {
        global.coop_autotest_pass_cnt += 1;
    }
    else
    {
        global.coop_autotest_fail_cnt += 1;
    }
    var _st_s = _pass ? "PASS" : "FAIL";
    var _line = "[AUTOTEST_CORE_RESULT] case=" + _case_id
        + " role=" + global.coop_autotest_role
        + " status=" + _st_s
        + " detail=" + _detail
        + ",buzz=" + string(_buzz_n)
        + ",bgm_rst=" + string(_rst_n)
        + ",exc=" + string(_exc_n);
    scrCoopAutoTestAppendReportLine(_line);
    return _pass;
}

function scrCoopAutoTestFireLocalWeaponProj(arg0, arg1, arg2, arg3, arg4)
{
    var _pt = arg0;
    var _px = arg1;
    var _py = arg2;
    var _tx = arg3;
    var _ty = arg4;
    if (_pt == 1)
    {
        var _p1 = instance_create(_px, _py, objBoboGumball);
        if (instance_exists(_p1))
        {
            _p1.glow = false;
            _p1.fire = false;
            _p1.in_water = false;
            _p1.Tx = _tx;
            _p1.Ty = _ty;
        }
    }
    else if (_pt == 2)
    {
        var _p2 = instance_create(_px, _py, objBoboBazGumball);
        if (instance_exists(_p2))
        {
            _p2.glow = false;
            _p2.fire = false;
            _p2.in_water = false;
            _p2.cluster = 3;
            _p2.upgrade = 1;
            _p2.Tx = _tx;
            _p2.Ty = _ty;
            _p2.coop_at_local_baz_ttl = 3;
        }
    }
    else if (_pt == 3)
    {
        var _p3 = instance_create(_px, _py, objBoboBluswaterShot3);
        if (instance_exists(_p3))
        {
            _p3.Tx = _tx;
            _p3.Ty = _ty;
        }
    }
    else if (_pt == 4)
    {
        var _p4 = instance_create(_px, _py, objBoboShockball);
        if (instance_exists(_p4))
        {
            _p4.glow = false;
            _p4.fire = false;
            _p4.in_water = false;
            _p4.Tx = _tx;
            _p4.Ty = _ty;
        }
    }
    else if (_pt == 5)
    {
        var _p5 = instance_create(_px, _py, objBoboKrantShot);
        if (instance_exists(_p5))
        {
            _p5.Tx = _tx;
            _p5.Ty = _ty;
        }
    }
    else if (_pt == 6)
    {
        instance_create(_px, _py, objBoboPopoATK);
    }
    else if (_pt == 7)
    {
        var _p7 = instance_create(_px, _py, objBoboTrap1);
        if (instance_exists(_p7))
        {
            _p7.vsp = -3;
            scrCoopSendProjectile(7, _p7.x, _p7.y, 0, -3, 0.5, 16777215, sprBoboTrap1, 1, 0);
        }
    }
    return 1;
}

function scrCoopAutoTestClearRoomEnemies()
{
    if (instance_exists(parEnemy))
    {
        with (parEnemy)
        {
            scrCoopSilentRemoveClearedEnemy(id);
        }
    }
    if (instance_exists(objSpom))
    {
        with (objSpom)
        {
            scrCoopSilentRemoveClearedEnemy(id);
        }
    }
    if (instance_exists(objWaterBlock))
    {
        with (objWaterBlock)
        {
            if (variable_instance_exists(id, "coop_at_temp_wb") && coop_at_temp_wb)
            {
                instance_destroy();
            }
        }
    }
    return 1;
}

function scrCoopAutoTestEquipBoboItem(arg0)
{
    var _it = round(arg0);
    if (!instance_exists(objBobo))
    {
        return 0;
    }
    with (objBobo)
    {
        if (curItem != _it)
        {
            curItem = _it;
            scrWepAdObj();
        }
    }
    return 1;
}

function scrCoopAutoTestSpawnCore04Enemies(arg0)
{
    var _is_h = arg0;
    scrCoopAutoTestClearRoomEnemies();
    scrCoopAutoTestPlaceBoboOpenAir(_is_h ? 110 : 150, 200);
    global.RVAR[4] = 0;
    global.boss[4] = 0;

    var _e1 = instance_create(240, 280, objFnakker1);
    _e1.FNAKBAL = false;
    _e1.violent = true;
    _e1.Hp[2] = 60;
    _e1.Hp[1] = 60;

    var _e2 = instance_create(280, 280, objBlione1);
    _e2.CONVERSATION = "";
    _e2.carry = 0;
    _e2.Hp[2] = 60;
    _e2.Hp[1] = 60;

    var _k_hostile = scrCoopEnemyGetSyncKind(_e2);
    global.RVAR[4] = 1;
    var _k_peace = scrCoopEnemyGetSyncKind(_e2);
    global.RVAR[4] = 0;
    var _k_back = scrCoopEnemyGetSyncKind(_e2);
    if (_k_hostile == 2 && _k_peace == 0 && _k_back == 2)
    {
        global.coop_at_cm[1] = 1;
    }

    var _e3 = instance_create(320, 280, objKnijp);
    _e3.Hp[2] = 60;
    _e3.Hp[1] = 60;

    var _e4 = instance_create(360, 280, objBulga);
    _e4.Hp[2] = 60;
    _e4.Hp[1] = 60;
    _e4.ultra_puke = 1;

    var _e5a = instance_create(400, 280, objOldTwnKneft1);
    _e5a.Hp[2] = 60;
    _e5a.Hp[1] = 60;
    _e5a.spit = 1;

    if (!instance_exists(objWaterBlock))
    {
        var _wb4 = instance_create(440, 260, objWaterBlock);
        if (instance_exists(_wb4))
        {
            _wb4.bigwave = false;
            _wb4.visible = false;
            _wb4.coop_at_temp_wb = true;
        }
    }
    var _saved_pt4 = global.playtimeS;
    global.playtimeS = 0;
    var _e5b = instance_create(440, 240, objWaterKneft);
    global.playtimeS = _saved_pt4;
    if (instance_exists(_e5b))
    {
        _e5b.Hp[2] = 60;
        _e5b.Hp[1] = 60;
    }

    var _e6 = instance_create(480, 240, objWorm1);
    _e6.Hp[2] = 60;
    _e6.Hp[1] = 60;

    var _e7 = instance_create(520, 240, objSpom);
    _e7.Hp[2] = 60;
    _e7.Hp[1] = 60;

    objCoopManager.eid_assigned_room = -99;
    objCoopManager.eid_init_count = 0;
    scrCoopEnsureRoomEnemyIds();
    return 1;
}

function scrCoopAutoTestSpawnCore05Fnak(arg0)
{
    var _bx = arg0;
    scrCoopAutoTestClearRoomEnemies();
    scrCoopAutoTestPlaceBoboOpenAir(_bx, 240);
    objCoopManager.eid_assigned_room = -99;
    objCoopManager.eid_init_count = 0;
    var _ef = instance_create(320, 260, objFnakker1);
    _ef.FNAKBAL = false;
    _ef.violent = false;
    _ef.Hp[2] = 90;
    _ef.Hp[1] = 90;
    scrCoopEnsureRoomEnemyIds();
    return 1;
}

function scrCoopAutoTestTickCoreMode()
{
    var _role = global.coop_autotest_role;
    var _is_host = (_role == "HOST");
    var _peer_pid = _is_host ? 2 : 1;
    var _now = current_time;

    if (!global.coop_at_core_inited)
    {
        global.coop_at_core_inited = true;
        global.coop_at_core_step = 10;
        scrCoopAutoTestResetCoreMetrics();
    }

    var _cs = global.coop_at_core_step;
    global.coop_at_core_ticks += 1;
    var _ct = global.coop_at_core_ticks;

    // Keep Bobo alive except during deliberate damage/watchdog/death steps (CORE_03 & CORE_09) and TitleScreen step (CORE_10)
    if (_cs != 31 && _cs != 32 && _cs != 92 && _cs != 93 && _cs != 96 && _cs != 97 && _cs != 98 && _cs != 104 && _cs != 105)
    {
        if (!scrCoopIsInTitleScreen())
        {
            scrCoopAutoTestKeepBoboAlive();
        }
    }

    // =========================================================================
    // CORE_01: Protocol v2 64B Actor Block, Color/curItem(65,75,118,300) & 2.5s UDP->TCP->UDP
    // =========================================================================
    if (_cs == 10)
    {
        scrCoopAutoTestResetCoreMetrics();
        global.coop_autotest_suppress_udp = false;
        if (_is_host)
        {
            objCoopManager.slot_ping[2] = -1;
        }
        else
        {
            objCoopManager.slot_ping[1] = -1;
            objCoopManager.slot_ping[2] = -1;
        }
        objCoopManager.ping_tick = 86;
        scrCoopAutoTestGotoPlainRoom(rm_16_12, 16, 12, _is_host ? 240 : 320, 320);
        global.coop_at_core_step = 11;
        global.coop_at_core_ticks = 0;
        return 1;
    }
    if (_cs == 11)
    {
        var _here1 = (scrCoopGetActualRoom() == rm_16_12 && objCoopManager.debug_pending_warp_rm < 0 && instance_exists(objBobo));
        var _peer1 = (objCoopManager.slot_active[_peer_pid] && objCoopManager.slot_room[_peer_pid] == rm_16_12);
        if (_here1 && _ct == 4)
        {
            scrCoopAutoTestPlaceBoboOpenAir(_is_host ? 240 : 320, 300);
        }
        if ((_ct mod 30) == 15 && (_is_host ? (objCoopManager.slot_ping[2] < 0) : (objCoopManager.slot_ping[1] < 0)))
        {
            objCoopManager.ping_tick = 89;
        }
        var _proto_ok = _is_host ? (objCoopManager.slot_proto_ok[2] == true) : (objCoopManager.client_tcp_connected && global.coop_local_pid == 2);
        var _ping_ok = _is_host ? (objCoopManager.slot_ping[2] >= 0) : (objCoopManager.slot_ping[1] >= 0);
        var _udp_ok = _is_host ? (objCoopManager.slot_udp_verified[2] == true) : (objCoopManager.client_udp_ready == true);
        if (_proto_ok) { global.coop_at_cm[0] = 1; }
        if (_ping_ok) { global.coop_at_cm[1] = 1; }
        if (_udp_ok) { global.coop_at_cm[2] = 1; }

        if (_here1 && _peer1 && _proto_ok && _ping_ok && _udp_ok)
        {
            scrCoopAutoTestWriteBarrier(11);
            if (scrCoopAutoTestPeerReached(11))
            {
                global.coop_at_core_step = 12;
                global.coop_at_core_ticks = 0;
            }
        }
        else if ((_now - global.coop_at_core_start_ms) > 15000)
        {
            scrCoopAutoTestEmitCoreResult("CORE_01", false, "timeout_handshake_udp_ping");
            global.coop_at_core_step = 20;
        }
        return 1;
    }
    if (_cs == 12)
    {
        if (!_is_host)
        {
            if (_ct == 1)
            {
                global.coop_color_idx = 5;
                scrCoopSendClientHello();
                scrCoopAutoTestPlaceBoboOpenAir(336, 280);
                global.coop_at_cm[10] = objBobo.x;
                global.coop_at_cm[11] = objBobo.y;
            }
            if (instance_exists(objBobo))
            {
                objBobo.x = global.coop_at_cm[10];
                objBobo.y = global.coop_at_cm[11];
                objBobo.wspeed = 0;
                objBobo.vsp = 0;
                objBobo.dir = -1;
                if (_ct <= 12) { scrCoopAutoTestEquipBoboItem(65); }
                else if (_ct <= 24) { scrCoopAutoTestEquipBoboItem(75); }
                else if (_ct <= 36) { scrCoopAutoTestEquipBoboItem(118); }
                else if (_ct <= 48) { scrCoopAutoTestEquipBoboItem(300); objBobo.FRwear = 2; }
                else { scrCoopAutoTestEquipBoboItem(1); }
            }
            var _av_h = objCoopManager.slot_avatar[1];
            if (_av_h != noone && instance_exists(_av_h) && _av_h.remote_room == rm_16_12)
            {
                global.coop_at_cm[3] = 1;
            }
            if (_ct >= 52)
            {
                scrCoopAutoTestWriteBarrier(12);
                if (scrCoopAutoTestPeerReached(12))
                {
                    global.coop_at_core_step = 13;
                    global.coop_at_core_ticks = 0;
                }
            }
        }
        else
        {
            var _av2 = objCoopManager.slot_avatar[2];
            if (_av2 != noone && instance_exists(_av2) && _av2.remote_room == rm_16_12)
            {
                if (_av2.dir == -1 && point_distance(_av2.x, _av2.y, 336, 280) < 160)
                {
                    global.coop_at_cm[3] = 1;
                }
                if (objCoopManager.slot_color_idx[2] == 5 && _av2.remote_color_idx == 5)
                {
                    global.coop_at_cm[4] = 1;
                }
                if (_av2.curItem == 65) { global.coop_at_cm[5] = 1; }
                if (_av2.curItem == 75) { global.coop_at_cm[6] = 1; }
                if (_av2.curItem == 118) { global.coop_at_cm[7] = 1; }
                if (_av2.curItem == 300 && _av2.FRwear == 2) { global.coop_at_cm[8] = 1; }
            }
            var _all_items = (global.coop_at_cm[3] == 1 && global.coop_at_cm[4] == 1 && global.coop_at_cm[5] == 1 && global.coop_at_cm[6] == 1 && global.coop_at_cm[7] == 1 && global.coop_at_cm[8] == 1);
            if (_all_items || _ct >= 75)
            {
                scrCoopAutoTestWriteBarrier(12);
                if (scrCoopAutoTestPeerReached(12))
                {
                    global.coop_at_core_step = 13;
                    global.coop_at_core_ticks = 0;
                }
            }
        }
        return 1;
    }
    if (_cs == 13)
    {
        // Step 13: Client mutes UDP TX for ~2.6s so Host slot_udp_watchdog[2] > 150 naturally trips
        if (!_is_host)
        {
            global.coop_autotest_suppress_udp = true;
            if (scrCoopAutoTestPeerReached(13) || _ct >= 175)
            {
                scrCoopAutoTestWriteBarrier(13);
                global.coop_at_core_step = 14;
                global.coop_at_core_ticks = 0;
            }
        }
        else
        {
            if (objCoopManager.slot_udp_watchdog[2] > global.coop_at_cm[12])
            {
                global.coop_at_cm[12] = objCoopManager.slot_udp_watchdog[2];
            }
            if (!objCoopManager.slot_udp_verified[2] && global.coop_at_cm[12] > 150)
            {
                global.coop_at_cm[13] = 1;
                global.coop_autotest_suppress_udp = true;
                scrCoopAutoTestWriteBarrier(13);
                if (scrCoopAutoTestPeerReached(13))
                {
                    global.coop_at_core_step = 14;
                    global.coop_at_core_ticks = 0;
                }
            }
            else if (_ct >= 185)
            {
                global.coop_autotest_suppress_udp = true;
                scrCoopAutoTestWriteBarrier(13);
                global.coop_at_core_step = 14;
                global.coop_at_core_ticks = 0;
            }
        }
        return 1;
    }
    if (_cs == 14)
    {
        // Step 14: Both UDP TX muted -> Client udp_rx_watchdog > 120 trips -> pure TCP fallback seq continuity
        global.coop_autotest_suppress_udp = true;
        if (!_is_host)
        {
            if (objCoopManager.udp_rx_watchdog > global.coop_at_cm[12])
            {
                global.coop_at_cm[12] = objCoopManager.udp_rx_watchdog;
            }
            if (!objCoopManager.client_udp_ready && global.coop_at_cm[12] > 120)
            {
                if (global.coop_at_cm[13] == 0)
                {
                    global.coop_at_cm[13] = 1;
                    global.coop_at_cm[14] = objCoopManager.host_last_seq;
                    global.coop_at_cm[15] = _ct;
                }
                else if ((_ct - global.coop_at_cm[15]) >= 24)
                {
                    if (objCoopManager.client_tcp_connected && objCoopManager.host_last_seq >= (global.coop_at_cm[14] + 6))
                    {
                        global.coop_at_cm[16] = 1;
                    }
                    scrCoopAutoTestWriteBarrier(14);
                }
            }
        }
        else
        {
            if (global.coop_at_cm[14] == 0 && _ct >= 126)
            {
                global.coop_at_cm[14] = objCoopManager.slot_last_seq[2];
            }
            if (_ct >= 152)
            {
                if (!objCoopManager.slot_udp_verified[2] && objCoopManager.slot_last_seq[2] >= (global.coop_at_cm[14] + 6))
                {
                    global.coop_at_cm[16] = 1;
                }
                scrCoopAutoTestWriteBarrier(14);
            }
        }
        if ((scrCoopAutoTestPeerReached(14) && global.coop_at_cm[16] == 1) || _ct >= 200)
        {
            scrCoopAutoTestWriteBarrier(14);
            global.coop_autotest_suppress_udp = false;
            global.coop_at_core_step = 15;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }
    if (_cs == 15)
    {
        global.coop_autotest_suppress_udp = false;
        var _rec_ok = _is_host ? (objCoopManager.slot_udp_verified[2] == true) : (objCoopManager.client_udp_ready == true);
        if (_rec_ok)
        {
            global.coop_at_cm[17] = 1;
            scrCoopAutoTestWriteBarrier(15);
        }
        if ((global.coop_at_cm[17] == 1 && scrCoopAutoTestPeerReached(15)) || _ct >= 110)
        {
            var _ok1 = false;
            var _det1 = "";
            if (_is_host)
            {
                var _items_ok = (global.coop_at_cm[5] == 1 && global.coop_at_cm[6] == 1 && global.coop_at_cm[7] == 1 && global.coop_at_cm[8] == 1);
                _ok1 = (global.coop_at_cm[0] == 1 && global.coop_at_cm[1] == 1 && global.coop_at_cm[3] == 1 && global.coop_at_cm[4] == 1 && _items_ok && global.coop_at_cm[13] == 1 && global.coop_at_cm[16] == 1 && global.coop_at_cm[17] == 1);
                _det1 = "proto=" + string(global.coop_at_cm[0]) + ",ping=" + string(global.coop_at_cm[1]) + ",av_items=" + string(_items_ok ? 1 : 0) + ",udp_wd=" + string(global.coop_at_cm[12]) + ",tcp_fb=" + string(global.coop_at_cm[16]) + ",udp_rec=" + string(global.coop_at_cm[17]);
            }
            else
            {
                _ok1 = (global.coop_at_cm[0] == 1 && global.coop_at_cm[1] == 1 && global.coop_at_cm[3] == 1 && global.coop_at_cm[13] == 1 && global.coop_at_cm[16] == 1 && global.coop_at_cm[17] == 1);
                _det1 = "proto=" + string(global.coop_at_cm[0]) + ",ping=" + string(global.coop_at_cm[1]) + ",av_sync=" + string(global.coop_at_cm[3]) + ",udp_wd=" + string(global.coop_at_cm[12]) + ",tcp_fb=" + string(global.coop_at_cm[16]) + ",udp_rec=" + string(global.coop_at_cm[17]);
            }
            scrCoopAutoTestEmitCoreResult("CORE_01", _ok1, _det1);
            scrCoopAutoTestWriteBarrier(16);
            global.coop_at_core_step = 16;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }
    if (_cs == 16)
    {
        if (scrCoopAutoTestPeerReached(16) || _ct >= 30)
        {
            global.coop_at_core_step = 20;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }

    // =========================================================================
    // CORE_02: All 7 Weapon Projectiles pkt=20, Muzzle Flash, Baz Cluster Anti-Double-Dmg & Unique Dedup
    // =========================================================================
    if (_cs == 20)
    {
        scrCoopAutoTestResetCoreMetrics();
        scrCoopAutoTestClearRoomEnemies();
        scrCoopAutoTestPlaceBoboOpenAir(_is_host ? 210 : 370, 260);
        scrCoopAutoTestWriteBarrier(20);
        global.coop_at_core_step = 21;
        global.coop_at_core_ticks = 0;
        return 1;
    }
    if (_cs == 21)
    {
        if (!scrCoopAutoTestPeerReached(20) && _ct < 30)
        {
            global.coop_at_core_ticks = 0;
            return 1;
        }
        // Silently expire our own local BazGumball after it sends pkt=20 so it never triggers local AOE
        if (instance_exists(objBoboBazGumball))
        {
            with (objBoboBazGumball)
            {
                if ((!variable_instance_exists(id, "coop_is_remote") || !coop_is_remote) && variable_instance_exists(id, "coop_at_local_baz_ttl"))
                {
                    coop_at_local_baz_ttl -= 1;
                    if (coop_at_local_baz_ttl <= 0)
                    {
                        plop = 0;
                        instance_destroy();
                    }
                }
            }
        }
        var _bx = instance_exists(objBobo) ? objBobo.x : 260;
        var _by = instance_exists(objBobo) ? (objBobo.y - 24) : 230;
        var _dir_s = _is_host ? 1 : -1;
        if (_ct == 2) { scrCoopAutoTestFireLocalWeaponProj(1, _bx, _by, _bx + (90 * _dir_s), _by - 50); }
        else if (_ct == 6) { scrCoopAutoTestFireLocalWeaponProj(2, _bx, _by, _bx + (90 * _dir_s), _by - 50); }
        else if (_ct == 12) { scrCoopAutoTestFireLocalWeaponProj(3, _bx, _by, _bx + (80 * _dir_s), _by - 40); }
        else if (_ct == 16) { scrCoopAutoTestFireLocalWeaponProj(4, _bx, _by, _bx + (90 * _dir_s), _by - 50); }
        else if (_ct == 20) { scrCoopAutoTestFireLocalWeaponProj(5, _bx, _by, _bx + (90 * _dir_s), _by - 40); }
        else if (_ct == 24) { scrCoopAutoTestFireLocalWeaponProj(6, _bx, _by, _bx + (40 * _dir_s), _by); }
        else if (_ct == 28) { scrCoopAutoTestFireLocalWeaponProj(7, _bx, _by, _bx, _by - 20); }

        if (instance_exists(objGumballFire))
        {
            with (objGumballFire)
            {
                if (variable_instance_exists(id, "coop_owner") && coop_owner != noone && instance_exists(coop_owner) && coop_owner.object_index == obj_remote_wum)
                {
                    global.coop_at_cm[8] = 1;
                }
            }
        }
        if (instance_exists(objBoboGumball))
        {
            with (objBoboGumball)
            {
                if (object_index == objBoboGumball && variable_instance_exists(id, "coop_is_remote") && coop_is_remote && dmg == 0)
                {
                    global.coop_at_cm[1] = 1;
                }
            }
        }
        if (instance_exists(objBoboBazGumball) && global.coop_at_cm[2] == 0)
        {
            var _rem_baz = noone;
            with (objBoboBazGumball)
            {
                if (variable_instance_exists(id, "coop_is_remote") && coop_is_remote && dmg == 0 && cluster == 3)
                {
                    _rem_baz = id;
                }
            }
            if (_rem_baz != noone && instance_exists(_rem_baz))
            {
                global.coop_at_cm[2] = 1;
                if (instance_exists(objDSboboAtkAllEnemiesOnce))
                {
                    with (objDSboboAtkAllEnemiesOnce) { instance_destroy(); }
                }
                var _pre_gb = 0;
                with (objBoboGumball)
                {
                    if (object_index == objBoboGumball)
                    {
                        coop_at_pre_existing = true;
                        _pre_gb += 1;
                    }
                }
                var _vx_c = variable_global_exists("view0_left") ? (global.view0_left + 200) : _bx;
                var _vy_c = variable_global_exists("view0_top") ? (global.view0_top + 180) : _by;
                with (_rem_baz)
                {
                    x = _vx_c;
                    y = _vy_c;
                    upgrade = 1;
                    plop = 1;
                    instance_destroy();
                }
                var _child_cnt = 0;
                var _all_child_rem = true;
                with (objBoboGumball)
                {
                    if (object_index == objBoboGumball && (!variable_instance_exists(id, "coop_at_pre_existing") || !coop_at_pre_existing))
                    {
                        _child_cnt += 1;
                        if (!variable_instance_exists(id, "coop_is_remote") || !coop_is_remote)
                        {
                            _all_child_rem = false;
                        }
                    }
                }
                if (_child_cnt >= 3 && _all_child_rem && !instance_exists(objDSboboAtkAllEnemiesOnce))
                {
                    global.coop_at_cm[9] = 1;
                }
            }
        }
        if (instance_exists(objBoboBluswaterShot3))
        {
            with (objBoboBluswaterShot3)
            {
                if (variable_instance_exists(id, "coop_is_remote") && coop_is_remote && dmg == 0)
                {
                    global.coop_at_cm[3] = 1;
                }
            }
        }
        if (instance_exists(objBoboShockball))
        {
            with (objBoboShockball)
            {
                if (variable_instance_exists(id, "coop_is_remote") && coop_is_remote && dmg == 0)
                {
                    global.coop_at_cm[4] = 1;
                }
            }
        }
        if (instance_exists(objBoboKrantShot))
        {
            with (objBoboKrantShot)
            {
                if (variable_instance_exists(id, "coop_is_remote") && coop_is_remote && dmg == 0)
                {
                    global.coop_at_cm[5] = 1;
                }
            }
        }
        if (instance_exists(objBoboPopoATK))
        {
            with (objBoboPopoATK)
            {
                if (variable_instance_exists(id, "coop_is_remote") && coop_is_remote && dmg == 0)
                {
                    global.coop_at_cm[6] = 1;
                    instance_destroy();
                }
            }
        }
        if (instance_exists(objBoboTrap1))
        {
            with (objBoboTrap1)
            {
                if (variable_instance_exists(id, "coop_is_remote") && coop_is_remote && dmg == 0)
                {
                    global.coop_at_cm[7] = 1;
                    instance_destroy();
                }
            }
        }

        var _p_all = (global.coop_at_cm[1] == 1 && global.coop_at_cm[2] == 1 && global.coop_at_cm[3] == 1 && global.coop_at_cm[4] == 1 && global.coop_at_cm[5] == 1 && global.coop_at_cm[6] == 1 && global.coop_at_cm[7] == 1 && global.coop_at_cm[8] == 1 && global.coop_at_cm[9] == 1);
        if ((_p_all && _ct >= 34) || _ct >= 75)
        {
            global.coop_at_core_step = 22;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }
    if (_cs == 22)
    {
        if (_ct == 1 && instance_exists(objBobo))
        {
            scrAddItemToInventory(1, 16777215, 1);
            var _wp_a = instance_create(objBobo.x, objBobo.y, objWehaPickup);
            if (instance_exists(_wp_a))
            {
                _wp_a.WEAPON = 1;
                _wp_a.col2 = 16777215;
                _wp_a.quantity = 1;
                _wp_a.pick_up_able = 1;
            }
            var _wp_b = instance_create(objBobo.x, objBobo.y, objWehaPickup);
            if (instance_exists(_wp_b))
            {
                _wp_b.WEAPON = 1;
                _wp_b.col2 = 16777215;
                _wp_b.quantity = 1;
                _wp_b.pick_up_able = 1;
                _wp_b.coop_picked_once = true;
            }
            scrAddItemToInventory(1, 16777215, 5);
            scrAddItemToInventory(1, 16777215, 5);
        }
        if (_ct >= 6)
        {
            var _w1_slots = 0;
            var _w1_q = 0;
            if (instance_exists(objBobo))
            {
                for (var _wi = 0; _wi <= global.totalweha; _wi += 1)
                {
                    if (objBobo.wep[_wi] == 1 && objBobo.wepCol[_wi] == 16777215)
                    {
                        _w1_slots += 1;
                        _w1_q = objBobo.wepQ[_wi];
                    }
                }
            }
            if (_w1_slots == 1 && _w1_q == 1 && !instance_exists(objWehaPickup))
            {
                global.coop_at_cm[10] = 1;
            }
            if (instance_exists(objBoboTrap1)) { with (objBoboTrap1) { instance_destroy(); } }
            if (instance_exists(objBoboPopoATK)) { with (objBoboPopoATK) { instance_destroy(); } }
            var _p7_sum = global.coop_at_cm[1] + global.coop_at_cm[2] + global.coop_at_cm[3] + global.coop_at_cm[4] + global.coop_at_cm[5] + global.coop_at_cm[6] + global.coop_at_cm[7];
            var _ok2 = (_p7_sum == 7 && global.coop_at_cm[8] == 1 && global.coop_at_cm[9] == 1 && global.coop_at_cm[10] == 1);
            var _det2 = "proj7=" + string(_p7_sum) + "/7,muzzle=" + string(global.coop_at_cm[8]) + ",baz_cluster=" + string(global.coop_at_cm[9]) + ",uniq_wep1=" + string(global.coop_at_cm[10]);
            scrCoopAutoTestEmitCoreResult("CORE_02", _ok2, _det2);
            scrCoopAutoTestWriteBarrier(25);
            global.coop_at_core_step = 25;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }
    if (_cs == 25)
    {
        if (scrCoopAutoTestPeerReached(25) || _ct >= 30)
        {
            global.coop_at_core_step = 30;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }

    // =========================================================================
    // CORE_03: Hurt Floating Damage pkt=23 + hitable Stuck-Invincible Watchdog
    // =========================================================================
    if (_cs == 30)
    {
        scrCoopAutoTestResetCoreMetrics();
        if (instance_exists(objDmg))
        {
            with (objDmg) { instance_destroy(); }
        }
        if (_is_host)
        {
            var _av_p2 = objCoopManager.slot_avatar[2];
            if (_av_p2 != noone && instance_exists(_av_p2))
            {
                _av_p2.remote_hp1 = 999;
            }
        }
        else if (instance_exists(objBobo))
        {
            with (objBobo)
            {
                Hp[2] = 100;
                Hp[1] = 90;
                Hp[3] = 0;
                DEAD = 0;
                visible = true;
                hitable = 1;
                alarm[5] = -1;
                if (curItem != 1) { curItem = 1; scrWepAdObj(); }
            }
        }
        scrCoopAutoTestWriteBarrier(30);
        global.coop_at_core_step = 31;
        global.coop_at_core_ticks = 0;
        return 1;
    }
    if (_cs == 31)
    {
        if (!scrCoopAutoTestPeerReached(30) && _ct < 30)
        {
            global.coop_at_core_ticks = 0;
            return 1;
        }
        if (!_is_host)
        {
            if (_ct == 2 && instance_exists(objBobo))
            {
                with (objCoopManager)
                {
                    x = objBobo.x + 16;
                    y = objBobo.y;
                    dmg = 5;
                    dmgPlus = 0;
                    with (objBobo)
                    {
                        hitable = 1;
                        DEAD = 0;
                        Hp[3] = 0;
                        scrBoboHurt(1, 1);
                    }
                }
            }
            if (_ct == 8 && instance_exists(objBobo))
            {
                with (objBobo)
                {
                    hitable = 1;
                    alarm[5] = -1;
                    DEAD = 0;
                    scrBoboHurtSmall(2, 1);
                }
                if (objBobo.Hp[1] == 83)
                {
                    global.coop_at_cm[0] = 1;
                }
            }
            if (scrCoopAutoTestPeerReached(31) || _ct >= 95)
            {
                scrCoopAutoTestWriteBarrier(31);
                global.coop_at_core_step = 32;
                global.coop_at_core_ticks = 0;
            }
        }
        else
        {
            if (instance_exists(objDmg))
            {
                global.coop_at_cm[1] = 1;
            }
            else if (global.coop_at_cm[1] == 1)
            {
                global.coop_at_cm[2] = 1;
            }
            var _av2_h = objCoopManager.slot_avatar[2];
            if (_av2_h != noone && instance_exists(_av2_h) && _av2_h.remote_hp1 == 83)
            {
                global.coop_at_cm[3] = 1;
            }
            if ((global.coop_at_cm[1] == 1 && global.coop_at_cm[2] == 1 && global.coop_at_cm[3] == 1) || _ct >= 90)
            {
                scrCoopAutoTestWriteBarrier(31);
                global.coop_at_core_step = 32;
                global.coop_at_core_ticks = 0;
            }
        }
        return 1;
    }
    if (_cs == 32)
    {
        if (_ct == 1 && instance_exists(objBobo))
        {
            if (instance_exists(objDSboboInvincibleEffect)) { with (objDSboboInvincibleEffect) { instance_destroy(); } }
            if (instance_exists(objDSblarbEffect)) { with (objDSblarbEffect) { instance_destroy(); } }
            if (instance_exists(objDemoPortal)) { with (objDemoPortal) { instance_destroy(); } }
            objCoopManager.bobo_hitable_heal_ticks = 0;
            with (objBobo)
            {
                DEAD = 0;
                visible = true;
                hitable = 0;
                alarm[5] = -1;
                mask_index = sprNothing;
                move = 4;
            }
        }
        if (_ct >= 4 && _ct <= 9 && instance_exists(objBobo))
        {
            if (objBobo.hitable == 1 && objBobo.mask_index == sprBoboMask && objBobo.move != 4)
            {
                global.coop_at_cm[4] = 1;
            }
        }
        if (_ct == 9)
        {
            scrCoopAutoTestKeepBoboAlive();
            var _ok3 = _is_host
                ? (global.coop_at_cm[1] == 1 && global.coop_at_cm[2] == 1 && global.coop_at_cm[3] == 1 && global.coop_at_cm[4] == 1)
                : (global.coop_at_cm[0] == 1 && global.coop_at_cm[4] == 1);
            var _det3 = _is_host
                ? ("dmg_spawn=" + string(global.coop_at_cm[1]) + ",dmg_decay=" + string(global.coop_at_cm[2]) + ",rhp83=" + string(global.coop_at_cm[3]) + ",wd_heal=" + string(global.coop_at_cm[4]))
                : ("hurt_tx=" + string(global.coop_at_cm[0]) + ",wd_heal=" + string(global.coop_at_cm[4]));
            scrCoopAutoTestEmitCoreResult("CORE_03", _ok3, _det3);
            scrCoopAutoTestWriteBarrier(35);
            global.coop_at_core_step = 35;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }
    if (_cs == 35)
    {
        if (scrCoopAutoTestPeerReached(35) || _ct >= 30)
        {
            global.coop_at_core_step = 40;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }

    // =========================================================================
    // CORE_04: Overworld Enemies kind 1..7, Enemy Proj pkt=31, Peaceful Blione & Cross-Peer Kill pkt=21
    // =========================================================================
    if (_cs == 40)
    {
        scrCoopAutoTestResetCoreMetrics();
        global.coop_at_saved_rvar4 = global.RVAR[4];
        global.coop_at_saved_boss4 = global.boss[4];
        global.RVAR[4] = 0;
        global.boss[4] = 0;
        if (_is_host)
        {
            scrCoopAutoTestGotoPlainRoom(rm_16_12, 16, 12, 140, 220);
            global.coop_at_core_step = 41;
            global.coop_at_core_ticks = 0;
        }
        else
        {
            scrCoopAutoTestGotoPlainRoom(rm_17_12, 17, 12, 180, 220);
            global.coop_at_core_step = 41;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }
    if (_cs == 41)
    {
        // Ensure HOST enters rm_16_12 and spawns all 8 enemies BEFORE CLIENT enters rm_16_12, so no empty full snapshot purges CLIENT puppets
        if (_is_host)
        {
            if (scrCoopGetActualRoom() == rm_16_12 && objCoopManager.debug_pending_warp_rm < 0)
            {
                if (global.coop_at_cm[0] == 0)
                {
                    global.coop_at_cm[0] = 1;
                    scrCoopAutoTestSpawnCore04Enemies(true);
                }
                scrCoopAutoTestWriteBarrier(40);
                if (objCoopManager.slot_room[2] == rm_16_12 && scrCoopAutoTestPeerReached(41))
                {
                    global.coop_at_core_step = 42;
                    global.coop_at_core_ticks = 0;
                }
            }
        }
        else
        {
            if (global.coop_at_cm[0] == 0 && scrCoopAutoTestPeerReached(40) && objCoopManager.slot_room[1] == rm_16_12 && scrCoopGetActualRoom() == rm_17_12 && objCoopManager.debug_pending_warp_rm < 0)
            {
                global.coop_at_cm[0] = 1;
                scrCoopAutoTestGotoPlainRoom(rm_16_12, 16, 12, 180, 220);
            }
            else if (global.coop_at_cm[0] == 1 && scrCoopGetActualRoom() == rm_16_12 && objCoopManager.debug_pending_warp_rm < 0)
            {
                scrCoopAutoTestSpawnCore04Enemies(false);
                scrCoopAutoTestWriteBarrier(41);
                global.coop_at_core_step = 42;
                global.coop_at_core_ticks = 0;
            }
        }
        return 1;
    }
    if (_cs == 42)
    {
        if (_ct == 1)
        {
            scrCoopAutoTestWriteBarrier(42);
        }
        if (!scrCoopAutoTestPeerReached(42) && _ct < 35)
        {
            return 1;
        }
        global.coop_at_cm[9] += 1;
        var _pt42 = global.coop_at_cm[9];
        if (_is_host)
        {
            if (_pt42 == 2 || _pt42 == 10 || _pt42 == 18)
            {
                scrCoopSendEnemySnapshotFullTcpNow();
            }
            if (global.coop_at_cm[8] == 0 && _pt42 >= 4)
            {
                global.coop_at_cm[8] = 1;
                if (scrCoopAmIRoomAuthority(rm_16_12))
                {
                    global.coop_at_cm[2] = 1;
                }
                scrCoopSendEnemySnapshotFullTcpNow();
                var _rk = instance_create(240, 260, objFnakRock);
                _rk.FRIENDLY = false;
                _rk.Tx = 180;
                _rk.Ty = 260;
                if (instance_exists(objBlione1))
                {
                    with (instance_find(objBlione1, 0))
                    {
                        carry = 0;
                        alarmSet(2, 1);
                    }
                }
                if (instance_exists(objBulga))
                {
                    with (instance_find(objBulga, 0))
                    {
                        ultra_puke = 1;
                        alarmSet(4, 1);
                    }
                }
                if (instance_exists(objOldTwnKneft1))
                {
                    with (instance_find(objOldTwnKneft1, 0))
                    {
                        spit = 1;
                        alarmSet(6, 1);
                    }
                }
                instance_create(440, 240, objEnemyProjectileMain);
            }
            if (scrCoopAutoTestPeerReached(43) || _pt42 >= 75)
            {
                global.coop_at_core_step = 43;
                global.coop_at_core_ticks = 0;
            }
        }
        else
        {
            var _pup_mask = 0;
            if (instance_exists(objFnakker1)) { with (instance_find(objFnakker1, 0)) { if (scrCoopIsEnemyPuppet()) { _pup_mask = _pup_mask | 1; } } }
            if (instance_exists(objBlione1)) { with (instance_find(objBlione1, 0)) { if (scrCoopIsEnemyPuppet()) { _pup_mask = _pup_mask | 2; } } }
            if (instance_exists(objKnijp)) { with (instance_find(objKnijp, 0)) { if (scrCoopIsEnemyPuppet()) { _pup_mask = _pup_mask | 4; } } }
            if (instance_exists(objBulga)) { with (instance_find(objBulga, 0)) { if (scrCoopIsEnemyPuppet()) { _pup_mask = _pup_mask | 8; } } }
            if (instance_exists(objOldTwnKneft1) && instance_exists(objWaterKneft))
            {
                var _p5a = false;
                var _p5b = false;
                with (instance_find(objOldTwnKneft1, 0)) { _p5a = scrCoopIsEnemyPuppet(); }
                with (instance_find(objWaterKneft, 0)) { _p5b = scrCoopIsEnemyPuppet(); }
                if (_p5a && _p5b) { _pup_mask = _pup_mask | 16; }
            }
            if (instance_exists(objWorm1)) { with (instance_find(objWorm1, 0)) { if (scrCoopIsEnemyPuppet()) { _pup_mask = _pup_mask | 32; } } }
            if (instance_exists(objSpom)) { with (instance_find(objSpom, 0)) { if (scrCoopIsEnemyPuppet()) { _pup_mask = _pup_mask | 64; } } }
            if (_pup_mask == 127)
            {
                global.coop_at_cm[2] = 1;
            }

            if (instance_exists(objFnakRock)) { with (objFnakRock) { if (variable_instance_exists(id, "coop_is_remote") && coop_is_remote) { global.coop_at_cm[3] = 1; } } }
            if (instance_exists(objBlioneSlash)) { with (objBlioneSlash) { if (variable_instance_exists(id, "coop_is_remote") && coop_is_remote) { global.coop_at_cm[4] = 1; } } }
            if (instance_exists(objBulgaWave)) { with (objBulgaWave) { if (variable_instance_exists(id, "coop_is_remote") && coop_is_remote) { global.coop_at_cm[5] = 1; } } }
            if (instance_exists(objVerminBlopBounce)) { with (objVerminBlopBounce) { if (variable_instance_exists(id, "coop_is_remote") && coop_is_remote) { global.coop_at_cm[6] = 1; } } }
            if (instance_exists(objEnemyProjectileMain)) { with (objEnemyProjectileMain) { if (variable_instance_exists(id, "coop_is_remote") && coop_is_remote) { global.coop_at_cm[7] = 1; } } }

            var _ep_sum = global.coop_at_cm[3] + global.coop_at_cm[4] + global.coop_at_cm[5] + global.coop_at_cm[6] + global.coop_at_cm[7];
            if ((global.coop_at_cm[2] == 1 && _ep_sum == 5) || _pt42 >= 70)
            {
                scrCoopAutoTestWriteBarrier(43);
                global.coop_at_core_step = 43;
                global.coop_at_core_ticks = 0;
            }
        }
        return 1;
    }
    if (_cs == 43)
    {
        // Step 43: Keep only objFnakker1, then Puppet CLIENT kills it via real gumball -> pkt=21 -> HOST destroys too
        if (_ct == 1 && _is_host)
        {
            if (instance_exists(objBlione1)) { with (objBlione1) { scrCoopSilentRemoveClearedEnemy(id); } }
            if (instance_exists(objKnijp)) { with (objKnijp) { scrCoopSilentRemoveClearedEnemy(id); } }
            if (instance_exists(objBulga)) { with (objBulga) { scrCoopSilentRemoveClearedEnemy(id); } }
            if (instance_exists(objOldTwnKneft1)) { with (objOldTwnKneft1) { scrCoopSilentRemoveClearedEnemy(id); } }
            if (instance_exists(objWaterKneft)) { with (objWaterKneft) { scrCoopSilentRemoveClearedEnemy(id); } }
            if (instance_exists(objWorm1)) { with (objWorm1) { scrCoopSilentRemoveClearedEnemy(id); } }
            if (instance_exists(objSpom)) { with (objSpom) { scrCoopSilentRemoveClearedEnemy(id); } }
            if (instance_exists(objFnakker1))
            {
                with (instance_find(objFnakker1, 0))
                {
                    x = 280;
                    y = 260;
                    wspeed = 0;
                    vsp = 0;
                    Hp[2] = 18;
                    Hp[1] = 18;
                }
            }
            scrCoopSendEnemySnapshotFullTcpNow();
            scrCoopAutoTestWriteBarrier(44);
        }
        if (!_is_host && scrCoopAutoTestPeerReached(44) && global.coop_at_cm[10] == 0 && _ct >= 8)
        {
            if (instance_exists(objFnakker1))
            {
                global.coop_at_cm[10] = 1;
                scrCoopAutoTestSpawnProbeGumball(instance_find(objFnakker1, 0), 80);
            }
        }
        if (_ct >= 12 && (_is_host || global.coop_at_cm[10] == 1) && !instance_exists(objFnakker1))
        {
            global.coop_at_cm[11] = 1;
            scrCoopAutoTestWriteBarrier(45);
        }
        if ((global.coop_at_cm[11] == 1 && scrCoopAutoTestPeerReached(45)) || _ct >= 65)
        {
            scrCoopAutoTestClearRoomEnemies();
            global.RVAR[4] = global.coop_at_saved_rvar4;
            global.boss[4] = global.coop_at_saved_boss4;
            var _ok4 = false;
            var _det4 = "";
            if (_is_host)
            {
                _ok4 = (global.coop_at_cm[1] == 1 && global.coop_at_cm[2] == 1 && global.coop_at_cm[11] == 1);
                _det4 = "peace_iso=" + string(global.coop_at_cm[1]) + ",auth=" + string(global.coop_at_cm[2]) + ",pkt21_kill=" + string(global.coop_at_cm[11]);
            }
            else
            {
                var _ep_cnt = global.coop_at_cm[3] + global.coop_at_cm[4] + global.coop_at_cm[5] + global.coop_at_cm[6] + global.coop_at_cm[7];
                _ok4 = (global.coop_at_cm[1] == 1 && global.coop_at_cm[2] == 1 && _ep_cnt == 5 && global.coop_at_cm[11] == 1);
                _det4 = "peace_iso=" + string(global.coop_at_cm[1]) + ",kinds1_7_pup=" + string(global.coop_at_cm[2]) + ",eproj=" + string(_ep_cnt) + "/5,pkt21_kill=" + string(global.coop_at_cm[11]);
            }
            scrCoopAutoTestEmitCoreResult("CORE_04", _ok4, _det4);
            scrCoopAutoTestWriteBarrier(46);
            global.coop_at_core_step = 46;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }
    if (_cs == 46)
    {
        if (scrCoopAutoTestPeerReached(46) || _ct >= 30)
        {
            global.coop_at_core_step = 50;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }

    // =========================================================================
    // CORE_05: RoomAuthority Entry-Order Dynamic Handover & Anti-Steal-Back (slot_room_seq)
    // =========================================================================
    if (_cs == 50)
    {
        scrCoopAutoTestResetCoreMetrics();
        if (_is_host)
        {
            scrCoopAutoTestGotoPlainRoom(rm_17_12, 17, 12, 240, 260);
        }
        global.coop_at_core_step = 51;
        global.coop_at_core_ticks = 0;
        return 1;
    }
    if (_cs == 51)
    {
        if (_is_host)
        {
            if (global.coop_at_cm[0] == 0 && scrCoopGetActualRoom() == rm_17_12 && objCoopManager.debug_pending_warp_rm < 0)
            {
                global.coop_at_cm[0] = 1;
                scrCoopAutoTestSpawnCore05Fnak(200);
                scrCoopAutoTestWriteBarrier(50);
            }
            if (global.coop_at_cm[0] == 1 && objCoopManager.slot_room[2] == rm_17_12)
            {
                if (scrCoopGetRoomAuthorityPid(rm_17_12) == 1)
                {
                    global.coop_at_cm[1] = 1;
                }
                if ((_ct mod 6) == 0)
                {
                    scrCoopSendEnemySnapshotFullTcpNow();
                }
                if (scrCoopAutoTestPeerReached(51))
                {
                    scrCoopAutoTestWriteBarrier(51);
                    global.coop_at_core_step = 52;
                    global.coop_at_core_ticks = 0;
                }
            }
        }
        else
        {
            if (global.coop_at_cm[0] == 0 && scrCoopAutoTestPeerReached(50) && objCoopManager.slot_room[1] == rm_17_12)
            {
                global.coop_at_cm[0] = 1;
                scrCoopAutoTestGotoPlainRoom(rm_17_12, 17, 12, 260, 260);
            }
            else if (global.coop_at_cm[0] == 1 && scrCoopGetActualRoom() == rm_17_12 && objCoopManager.debug_pending_warp_rm < 0)
            {
                if (global.coop_at_cm[10] == 0)
                {
                    global.coop_at_cm[10] = 1;
                    scrCoopAutoTestSpawnCore05Fnak(260);
                }
                if (scrCoopGetRoomAuthorityPid(rm_17_12) == 1 && instance_exists(objFnakker1))
                {
                    var _is_p = false;
                    with (instance_find(objFnakker1, 0)) { _is_p = scrCoopIsEnemyPuppet(); }
                    if (_is_p)
                    {
                        global.coop_at_cm[1] = 1;
                        scrCoopAutoTestWriteBarrier(51);
                        global.coop_at_core_step = 52;
                        global.coop_at_core_ticks = 0;
                    }
                }
            }
        }
        if (_ct >= 120)
        {
            scrCoopAutoTestWriteBarrier(51);
            global.coop_at_core_step = 52;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }
    if (_cs == 52)
    {
        // HOST leaves Room A (rm_17_12) -> Room B (rm_16_12); CLIENT stays in rm_17_12 and takes RoomAuthority
        if (_is_host)
        {
            if (_ct == 1)
            {
                scrCoopAutoTestGotoPlainRoom(rm_16_12, 16, 12, 240, 260);
            }
            if (scrCoopGetActualRoom() == rm_16_12 && objCoopManager.debug_pending_warp_rm < 0 && scrCoopAutoTestPeerReached(52))
            {
                global.coop_at_cm[2] = 1;
                global.coop_at_cm[9] = objCoopManager.enemy_rx_seq[2];
                global.coop_at_core_step = 53;
                global.coop_at_core_ticks = 0;
            }
        }
        else
        {
            if (objCoopManager.slot_room[1] == rm_16_12 && scrCoopAmIRoomAuthority(rm_17_12) && instance_exists(objFnakker1))
            {
                var _still_pup = true;
                with (instance_find(objFnakker1, 0)) { _still_pup = scrCoopIsEnemyPuppet(); }
                if (!_still_pup)
                {
                    global.coop_at_cm[2] = 1;
                    scrCoopAutoTestWriteBarrier(52);
                    global.coop_at_core_step = 53;
                    global.coop_at_core_ticks = 0;
                }
            }
        }
        if (_ct >= 100)
        {
            scrCoopAutoTestWriteBarrier(52);
            global.coop_at_core_step = 53;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }
    if (_cs == 53)
    {
        // HOST re-enters Room A (rm_17_12) -> slot_room_seq[2] < slot_room_seq[1] -> P2 keeps authority, P1 is Puppet & receives pkt=30
        if (_is_host)
        {
            if (_ct == 1)
            {
                scrCoopAutoTestGotoPlainRoom(rm_17_12, 17, 12, 200, 240);
            }
            if (scrCoopGetActualRoom() == rm_17_12 && objCoopManager.debug_pending_warp_rm < 0)
            {
                if (global.coop_at_cm[11] == 0)
                {
                    global.coop_at_cm[11] = 1;
                    scrCoopAutoTestSpawnCore05Fnak(200);
                }
                var _seq_ok = (objCoopManager.slot_room_seq[2] > 0 && objCoopManager.slot_room_seq[2] < objCoopManager.slot_room_seq[1]);
                var _p2_auth = (scrCoopGetRoomAuthorityPid(rm_17_12) == 2 && !scrCoopAmIRoomAuthority(rm_17_12));
                var _rx_pkt = (objCoopManager.enemy_rx_seq[2] > global.coop_at_cm[9]);
                var _p1_pup = false;
                if (instance_exists(objFnakker1))
                {
                    with (instance_find(objFnakker1, 0)) { _p1_pup = scrCoopIsEnemyPuppet(); }
                }
                if (_seq_ok && _p2_auth && _rx_pkt && _p1_pup)
                {
                    global.coop_at_cm[3] = 1;
                    scrCoopAutoTestWriteBarrier(53);
                }
            }
        }
        else
        {
            if (objCoopManager.slot_room[1] == rm_17_12)
            {
                var _seq_ok_c = (objCoopManager.slot_room_seq[2] > 0 && objCoopManager.slot_room_seq[2] < objCoopManager.slot_room_seq[1]);
                if (_seq_ok_c && scrCoopAmIRoomAuthority(rm_17_12))
                {
                    global.coop_at_cm[3] = 1;
                    if ((_ct mod 6) == 1)
                    {
                        scrCoopSendEnemySnapshotFullTcpNow();
                    }
                    scrCoopAutoTestWriteBarrier(53);
                }
            }
        }
        if ((global.coop_at_cm[3] == 1 && scrCoopAutoTestPeerReached(53)) || _ct >= 110)
        {
            scrCoopAutoTestClearRoomEnemies();
            var _ok5 = (global.coop_at_cm[1] == 1 && global.coop_at_cm[2] == 1 && global.coop_at_cm[3] == 1);
            var _det5 = "p1_init_auth=" + string(global.coop_at_cm[1]) + ",p2_takeover=" + string(global.coop_at_cm[2]) + ",no_steal_back=" + string(global.coop_at_cm[3]);
            scrCoopAutoTestEmitCoreResult("CORE_05", _ok5, _det5);
            scrCoopAutoTestWriteBarrier(55);
            global.coop_at_core_step = 55;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }
    if (_cs == 55)
    {
        if (scrCoopAutoTestPeerReached(55) || _ct >= 30)
        {
            global.coop_at_core_step = 60;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }

    // =========================================================================
    // CORE_06: Host Env Day/Night/Rain/Light Sync + True Dark Room (rm_24_402) Support Lights & Clean Exit
    // =========================================================================
    if (_cs == 60)
    {
        scrCoopAutoTestResetCoreMetrics();
        if (_is_host)
        {
            if (instance_exists(objThunderStorm))
            {
                with (objThunderStorm) { X = (global.room_x * 700) + 2500; }
            }
            global.Time = 180;
            global.it_is_raining = false;
            global.RKlight = false;
            global.lightsavings = false;
            objCoopManager.last_tx_env_flags = -1;
            objCoopManager.env_sync_tick = 0;
            scrCoopAutoTestWriteBarrier(60);
        }
        global.coop_at_core_step = 61;
        global.coop_at_core_ticks = 0;
        return 1;
    }
    if (_cs == 61)
    {
        if (_is_host)
        {
            if (scrCoopAutoTestPeerReached(61) && global.coop_at_cm[0] == 0)
            {
                global.coop_at_cm[0] = 1;
                if (instance_exists(objThunderStorm))
                {
                    with (objThunderStorm)
                    {
                        RAIN = true;
                        X = (global.room_x * 700) - 900;
                    }
                }
                global.Time = 540;
                global.it_is_raining = true;
                global.RKlight = true;
                global.lightsavings = true;
                objCoopManager.last_tx_env_flags = -1;
                objCoopManager.env_sync_tick = 60;
            }
            if (global.coop_at_cm[0] == 1 && !scrCoopAutoTestPeerReached(62))
            {
                if (instance_exists(objThunderStorm))
                {
                    with (objThunderStorm)
                    {
                        RAIN = true;
                        X = (global.room_x * 700) - 900;
                    }
                }
                global.it_is_raining = true;
                global.RKlight = true;
                global.lightsavings = true;
            }
            if (global.coop_at_cm[0] == 1 && scrCoopAutoTestPeerReached(62))
            {
                global.coop_at_cm[1] = 1;
                if (instance_exists(objThunderStorm))
                {
                    with (objThunderStorm) { X = (global.room_x * 700) + 2500; }
                }
                audio_stop_sound(bgsRainstorm);
                global.it_is_raining = false;
                objCoopManager.last_tx_env_flags = -1;
                scrCoopAutoTestGotoPlainRoom(rm_24_402, 24, 402, 240, 260);
                global.coop_at_core_step = 62;
                global.coop_at_core_ticks = 0;
            }
        }
        else
        {
            if (global.coop_at_cm[0] == 0 && scrCoopAutoTestPeerReached(60))
            {
                global.coop_at_cm[0] = 1;
                if (instance_exists(objThunderStorm))
                {
                    with (objThunderStorm) { X = (global.room_x * 700) + 2500; }
                }
                objCoopManager.host_env_raining = false;
                objCoopManager.host_env_raining_valid = false;
                global.Time = 120;
                global.it_is_raining = false;
                global.RKlight = false;
                global.lightsavings = false;
                objCoopManager.last_env_sync_rm = -99;
                scrCoopAutoTestWriteBarrier(61);
            }
            if (global.coop_at_cm[0] == 1 && abs(global.Time - 540) <= 8 && global.it_is_raining && global.RKlight && global.lightsavings)
            {
                global.coop_at_cm[1] = 1;
                audio_stop_sound(bgsRainstorm);
                scrCoopAutoTestWriteBarrier(62);
                scrCoopAutoTestGotoPlainRoom(rm_24_402, 24, 402, 280, 260);
                global.coop_at_core_step = 62;
                global.coop_at_core_ticks = 0;
            }
        }
        if (_ct >= 110)
        {
            audio_stop_sound(bgsRainstorm);
            scrCoopAutoTestGotoPlainRoom(rm_24_402, 24, 402, _is_host ? 240 : 280, 260);
            global.coop_at_core_step = 62;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }
    if (_cs == 62)
    {
        var _in_dk = (scrCoopGetActualRoom() == rm_24_402 && objCoopManager.debug_pending_warp_rm < 0 && objCoopManager.slot_room[_peer_pid] == rm_24_402);
        if (global.coop_at_cm[10] == 0 && !_in_dk)
        {
            if (_ct >= 150)
            {
                scrCoopAutoTestGotoPlainRoom(rm_16_12, 16, 12, _is_host ? 240 : 300, 260);
                global.coop_at_core_step = 63;
                global.coop_at_core_ticks = 0;
            }
            return 1;
        }
        if (global.coop_at_cm[10] == 0)
        {
            global.coop_at_cm[10] = _ct;
            scrCoopAutoTestPlaceBoboOpenAir(_is_host ? 240 : 280, 240);
        }
        var _dt = _ct - global.coop_at_cm[10];
        if (!_is_host && instance_exists(objBobo))
        {
            if (_dt <= 10) { scrCoopAutoTestEquipBoboItem(13); objBobo.swimming = false; }
            else if (_dt <= 20) { scrCoopAutoTestEquipBoboItem(5); objBobo.swimming = false; }
            else if (_dt <= 32) { scrCoopAutoTestEquipBoboItem(42); objBobo.swimming = true; }
            else { scrCoopAutoTestEquipBoboItem(1); objBobo.swimming = false; }
            if (_dt >= 28 && variable_global_exists("lightSurface") && surface_exists(global.lightSurface))
            {
                global.coop_at_cm[2] = 1;
            }
        }
        else if (_is_host)
        {
            var _av_dk = objCoopManager.slot_avatar[2];
            if (_av_dk != noone && instance_exists(_av_dk))
            {
                if (_av_dk.curItem == 13) { global.coop_at_cm[3] = 1; }
                if (_av_dk.curItem == 5) { global.coop_at_cm[4] = 1; }
                if (_av_dk.curItem == 42)
                {
                    _av_dk.swimming = true;
                    global.coop_at_cm[5] = 1;
                }
            }
            if (global.coop_at_cm[3] == 1 && global.coop_at_cm[4] == 1 && global.coop_at_cm[5] == 1 && variable_global_exists("lightSurface") && surface_exists(global.lightSurface))
            {
                global.coop_at_cm[2] = 1;
            }
        }
        if (_dt >= 40)
        {
            if (instance_exists(objBobo))
            {
                objBobo.coop_pre_debug_glow_col1 = 16777215;
                objBobo.col[1] = make_colour_rgb(255, 240, 195);
                objCoopManager.debug_dark_glow_active = true;
            }
            scrCoopAutoTestGotoPlainRoom(rm_16_12, 16, 12, _is_host ? 240 : 300, 260);
            global.coop_at_core_step = 63;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }
    if (_cs == 63)
    {
        if (scrCoopGetActualRoom() != rm_16_12 && objCoopManager.debug_pending_warp_rm < 0 && _ct == 15)
        {
            scrCoopAutoTestGotoPlainRoom(rm_16_12, 16, 12, _is_host ? 240 : 300, 260);
        }
        if (scrCoopGetActualRoom() == rm_16_12 && objCoopManager.debug_pending_warp_rm < 0 && _ct >= 6)
        {
            var _no_tint = (!objCoopManager.debug_dark_glow_active && !instance_exists(objDSfoodeffectMain) && instance_exists(objBobo) && objBobo.col[1] == 16777215);
            if (_no_tint)
            {
                global.coop_at_cm[6] = 1;
            }
            var _ok6 = (global.coop_at_cm[1] == 1 && global.coop_at_cm[2] == 1 && global.coop_at_cm[6] == 1);
            var _det6 = "env_sync=" + string(global.coop_at_cm[1]) + ",dark_lights=" + string(global.coop_at_cm[2]) + ",glow_cleared=" + string(global.coop_at_cm[6]);
            scrCoopAutoTestEmitCoreResult("CORE_06", _ok6, _det6);
            scrCoopAutoTestWriteBarrier(65);
            global.coop_at_core_step = 65;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }
    if (_cs == 65)
    {
        if (scrCoopAutoTestPeerReached(65) || _ct >= 30)
        {
            global.coop_at_core_step = 70;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }

    // =========================================================================
    // CORE_07: Wumhouse Lift Anti-Crush scrCoopGuardLiftCrush & #1337 scrCoopPreRoomChangeGuard
    // =========================================================================
    if (_cs == 70)
    {
        scrCoopAutoTestResetCoreMetrics();
        scrCoopAutoTestGotoPlainRoom(rm_12_12, 12, 12, 250, 398);
        global.coop_at_core_step = 71;
        global.coop_at_core_ticks = 0;
        return 1;
    }
    if (_cs == 71)
    {
        if (scrCoopGetActualRoom() != rm_12_12 || objCoopManager.debug_pending_warp_rm >= 0 || !instance_exists(objBobo))
        {
            return 1;
        }
        if (_ct == 4)
        {
            global.room_x = 12;
            global.room_y = 12;
            if (!instance_exists(objTheLift))
            {
                instance_create(344, 334, objTheLift);
            }
            var _lift = instance_find(objTheLift, 0);
            if (instance_exists(_lift))
            {
                _lift.BOBO_INSIDE = 0;
                _lift.lift_M = 2;
                _lift.lift_y = 72;
                _lift.lift_yto = 240;
                _lift.lift_spd = 8;
                _lift.y = 406;
                _lift.REAL_YPREVIOUS = 398;

                with (objBobo)
                {
                    mask_index = sprBoboMask;
                    x = _lift.x - 6;
                    y = 436;
                    xprevious = x;
                    yprevious = y;
                }
                // Drive the real guard with descending lift_vsp = 8 > 0 (and verify objTheLift step remains clean)
                scrCoopGuardLiftCrush(_lift, 8);
                _lift.lift_M = 0;
                _lift.lift_spd = 0;
                _lift.lift_y = 0;
                _lift.lift_yto = 0;
                audio_stop_all();

                var _pushed_side = (objBobo.x <= (_lift.bbox_left - 10) || objBobo.x >= (_lift.bbox_right + 10));
                if (_pushed_side && objBobo.y <= 398 && !place_meeting(objBobo.x, objBobo.y, parSolid))
                {
                    global.coop_at_cm[1] = 1;
                }
            }

            // Now drift global.room_x = 99 and invoke scrRoomChange(4) -> must intercept, heal (12,12), and stay in rm_12_12
            global.room_x = 99;
            with (objBobo)
            {
                scrRoomChange(4);
            }
        }
        if (_ct >= 8)
        {
            if (room == rm_12_12 && global.room_x == 12 && global.room_y == 12 && objBobo.y <= 398)
            {
                global.coop_at_cm[2] = 1;
            }
            var _ok7 = (global.coop_at_cm[1] == 1 && global.coop_at_cm[2] == 1);
            var _det7 = "lift_rescue=" + string(global.coop_at_cm[1]) + ",rm1337_guard=" + string(global.coop_at_cm[2]);
            scrCoopAutoTestEmitCoreResult("CORE_07", _ok7, _det7);
            scrCoopAutoTestWriteBarrier(74);
            global.coop_at_core_step = 74;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }
    if (_cs == 74)
    {
        if (scrCoopAutoTestPeerReached(74) || _ct >= 30)
        {
            global.coop_at_core_step = 80;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }

    // =========================================================================
    // CORE_08: Live ESC Pause, Boss Inv/Quickslot No Time-Stop, Menu Dialogue Hide + 3f CD, whostalking=-1 & Minimap Peers
    // =========================================================================
    if (_cs == 80)
    {
        scrCoopAutoTestResetCoreMetrics();
        if (_is_host)
        {
            scrCoopAutoTestGotoPlainRoom(rm_16_12, 16, 12, 240, 280);
        }
        else
        {
            scrCoopAutoTestGotoPlainRoom(rm_17_12, 17, 12, 260, 280);
        }
        global.coop_at_core_step = 81;
        global.coop_at_core_ticks = 0;
        return 1;
    }
    if (_cs == 81)
    {
        var _want_rm8 = _is_host ? rm_16_12 : rm_17_12;
        var _peer_rm8 = _is_host ? rm_17_12 : rm_16_12;
        if (scrCoopGetActualRoom() == _want_rm8 && objCoopManager.debug_pending_warp_rm < 0 && objCoopManager.slot_room[_peer_pid] == _peer_rm8)
        {
            scrCoopAutoTestWriteBarrier(80);
            if (scrCoopAutoTestPeerReached(80))
            {
                global.coop_at_core_step = 82;
                global.coop_at_core_ticks = 0;
            }
        }
        return 1;
    }
    if (_cs == 82)
    {
        // Live ESC Pause + 22 frames packet continuity + Minimap Peer Rendering (P1 @ rm_16_12, P2 @ rm_17_12)
        if (_ct == 1)
        {
            global.coop_at_cm[10] = _is_host ? objCoopManager.slot_last_seq[2] : objCoopManager.host_last_seq;
            if (!instance_exists(objMinimap))
            {
                instance_create(0, 0, objMinimap);
            }
            instance_create(0, 0, objPause);
        }
        if (_ct == 3 && instance_exists(objPause) && variable_instance_exists(objPause, "coop_live_pause") && objPause.coop_live_pause)
        {
            global.coop_at_cm[1] = 1;
        }
        if (_ct == 24)
        {
            var _seq_now = _is_host ? objCoopManager.slot_last_seq[2] : objCoopManager.host_last_seq;
            if (_seq_now > global.coop_at_cm[10] && room != rm_pause)
            {
                global.coop_at_cm[2] = 1;
            }
            if (instance_exists(objMinimap) && objMinimap.time >= 14)
            {
                global.coop_at_cm[3] = 1;
            }
            if (instance_exists(objPauseGameWindow)) { with (objPauseGameWindow) { instance_destroy(); } }
            if (instance_exists(objPause)) { with (objPause) { ResumeGame = true; instance_destroy(); } }
            global.coop_at_core_step = 83;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }
    if (_cs == 83)
    {
        // Boss fight objINVitems / objQuickslotWindow game_speed == 1 check
        if (_ct == 1)
        {
            var _bhp = instance_create(0, 0, objBossHP);
            _bhp.LightChanges = false;
            _bhp.MusicChanges = false;
            var _inv = instance_create(0, 0, objINVitems);
            _inv.M = 0;
            _inv.SAVE_ITEMS = false;
            global.coop_at_cm[4] = 1;
        }
        if (_ct >= 2 && _ct <= 5)
        {
            if (abs(global.game_speed - 1) > 0.01)
            {
                global.coop_at_cm[4] = 0;
            }
        }
        if (_ct == 5)
        {
            if (instance_exists(objINVitems)) { with (objINVitems) { SAVE_ITEMS = false; instance_destroy(); } }
            global.gp_check_inv_items_quick = true;
            var _qs = instance_create(0, 0, objQuickslotWindow);
            _qs.update_items = false;
            global.coop_at_cm[5] = 1;
        }
        if (_ct >= 6 && _ct <= 9)
        {
            global.gp_check_inv_items_quick = true;
            if (abs(global.game_speed - 1) > 0.01)
            {
                global.coop_at_cm[5] = 0;
            }
        }
        if (_ct == 10)
        {
            global.gp_check_inv_items_quick = false;
            if (instance_exists(objQuickslotWindow)) { with (objQuickslotWindow) { instance_destroy(); } }
            if (instance_exists(objBossHP)) { with (objBossHP) { instance_destroy(); } }
            global.game_speed = 1;
            global.coop_at_core_step = 84;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }
    if (_cs == 84)
    {
        // Menu dialogue hide + 3-frame dialogue_block_cd + whostalking = -1 crash protection
        if (_ct == 1)
        {
            if (!instance_exists(objDialogueAll))
            {
                instance_create(0, 0, objDialogueAll);
            }
            objDialogueAll.visible = true;
            instance_create_depth(0.5 * global.view_width, 0.5 * global.view_height, -1500, objCoopMenu);
        }
        if (_ct == 3)
        {
            if (scrCoopIsMenuHidingDialogue() && scrCoopIsDialogueInputBlocked() && objCoopManager.dialogue_block_cd >= 2)
            {
                global.coop_at_cm[6] = 1;
            }
            if (instance_exists(objCoopMenu))
            {
                with (objCoopMenu) { instance_destroy(); }
            }
        }
        if (_ct == 4)
        {
            if (!scrCoopIsMenuHidingDialogue() && objCoopManager.dialogue_block_cd > 0 && scrCoopIsDialogueInputBlocked())
            {
                global.coop_at_cm[7] = 1;
            }
            if (instance_exists(objDialogueAll))
            {
                with (objDialogueAll)
                {
                    whostalking = -1;
                    visible = true;
                    alarmSet(1, 1);
                    alarmSet(2, 1);
                    scrGotTalkMouth();
                    scrTalkMouthImg();
                }
            }
        }
        if (_ct == 9)
        {
            scrCancelAllDialoguesAndChoices();
            if ((global.coop_ar_exc_cnt - global.coop_at_core_exc_base) == 0)
            {
                global.coop_at_cm[8] = 1;
            }
            var _ok8 = (global.coop_at_cm[1] == 1 && global.coop_at_cm[2] == 1 && global.coop_at_cm[3] == 1 && global.coop_at_cm[4] == 1 && global.coop_at_cm[5] == 1 && global.coop_at_cm[6] == 1 && global.coop_at_cm[7] == 1 && global.coop_at_cm[8] == 1);
            var _det8 = "live_pause=" + string(global.coop_at_cm[1] & global.coop_at_cm[2]) + ",inv_qs_spd=" + string(global.coop_at_cm[4] & global.coop_at_cm[5]) + ",dlg_cd=" + string(global.coop_at_cm[6] & global.coop_at_cm[7]) + ",whostalk=" + string(global.coop_at_cm[8]) + ",minimap=" + string(global.coop_at_cm[3]);
            scrCoopAutoTestEmitCoreResult("CORE_08", _ok8, _det8);
            scrCoopAutoTestWriteBarrier(86);
            global.coop_at_core_step = 86;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }
    if (_cs == 86)
    {
        if (scrCoopAutoTestPeerReached(86) || _ct >= 30)
        {
            global.coop_at_core_step = 90;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }

    // =========================================================================
    // CORE_09: Life/Death Loop (Overworld Solo Bypass + Boss Downed Spectate + Auth Handover + 45% Auto-Revive + PartyWipe)
    // =========================================================================
    if (_cs == 90)
    {
        scrCoopAutoTestResetCoreMetrics();
        if (instance_exists(objBobo))
        {
            var _icp_res = true;
            with (objBobo)
            {
                if (curItem != 1) { curItem = 1; scrWepAdObj(); }
                _icp_res = scrCoopInterceptBoboDead();
            }
            if (!_icp_res)
            {
                global.coop_at_cm[1] = 1;
            }
        }
        if (_is_host)
        {
            scrCoopAutoTestWarpRoom("rm_15_12");
        }
        global.coop_at_core_step = 91;
        global.coop_at_core_ticks = 0;
        return 1;
    }
    if (_cs == 91)
    {
        if ((_ct mod 12) == 0 && (is_message() || instance_exists(objDialogueChoice)))
        {
            scrCancelAllDialoguesAndChoices();
        }
        if (_is_host)
        {
            if (scrCoopGetActualRoom() == rm_15_12 && objCoopManager.debug_pending_warp_rm < 0)
            {
                scrCoopAutoTestWriteBarrier(90);
                if (objCoopManager.slot_room[2] == rm_15_12)
                {
                    global.coop_at_cm[16] += 1;
                    if (global.coop_at_cm[16] >= 15 && !instance_exists(objFishyboss) && instance_exists(objFishyCreator) && instance_exists(objBobo) && (global.coop_at_cm[16] mod 15) == 0)
                    {
                        objBobo.x = objFishyCreator.x;
                        objBobo.y = objFishyCreator.y;
                    }
                    if (instance_exists(objFishyboss) && scrCoopGetBossAuthorityPid(rm_15_12) == 1)
                    {
                        scrCoopAutoTestWriteBarrier(91);
                        if (scrCoopAutoTestPeerReached(91))
                        {
                            global.coop_at_core_step = 92;
                            global.coop_at_core_ticks = 0;
                        }
                    }
                }
            }
        }
        else
        {
            if (global.coop_at_cm[10] == 0 && scrCoopAutoTestPeerReached(90) && objCoopManager.slot_room[1] == rm_15_12)
            {
                global.coop_at_cm[10] = 1;
                scrCoopAutoTestWarpRoom("rm_15_12");
            }
            else if (global.coop_at_cm[10] == 1 && scrCoopGetActualRoom() == rm_15_12 && objCoopManager.debug_pending_warp_rm < 0)
            {
                if (!instance_exists(objFishyboss) && instance_exists(objFishyCreator) && instance_exists(objBobo) && point_distance(objBobo.x, objBobo.y, objFishyCreator.x, objFishyCreator.y) < 96)
                {
                    scrCoopAutoTestPlaceBoboOpenAir(max(96, objFishyCreator.x - 140), objBobo.y);
                }
                if (instance_exists(objFishyboss) && scrCoopGetBossAuthorityPid(rm_15_12) == 1)
                {
                    scrCoopAutoTestWriteBarrier(91);
                    if (scrCoopAutoTestPeerReached(91))
                    {
                        global.coop_at_core_step = 92;
                        global.coop_at_core_ticks = 0;
                    }
                }
            }
        }
        if (_ct >= 360)
        {
            scrCoopAutoTestEmitCoreResult("CORE_09", false, "timeout_wake_fishyboss_91");
            scrCoopAutoTestWriteBarrier(99);
            global.coop_at_core_step = 99;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }
    if (_cs == 92)
    {
        // Sub-item B: P1 dies -> spectates P2 & hands BossAuthority over to surviving P2 -> P2 gets pkt=36 & defeats Fishyboss -> P1 auto-revives at 45% HP
        if (_is_host)
        {
            if (_ct == 2 && instance_exists(objBobo))
            {
                with (objBobo)
                {
                    if (curItem != 1) { curItem = 1; scrWepAdObj(); }
                    Hp[2] = 100;
                    Hp[1] = 0;
                    DEAD = 0;
                    visible = true;
                    scrBoboDead();
                }
            }
            if (_ct >= 4 && global.coop_at_cm[2] == 0)
            {
                var _sp_t = scrCoopGetSpectateTarget();
                if (global.coop_downed && objBobo.DEAD == 1 && !objBobo.visible && _sp_t == objCoopManager.slot_avatar[2] && scrCoopGetBossAuthorityPid(rm_15_12) == 2)
                {
                    global.coop_at_cm[2] = 1;
                    scrCoopAutoTestWriteBarrier(92);
                }
            }
            if (scrCoopAutoTestPeerReached(93))
            {
                global.coop_at_core_step = 93;
                global.coop_at_core_ticks = 0;
            }
        }
        else
        {
            scrCoopAutoTestKeepBoboAlive();
            if (scrCoopAutoTestPeerReached(92) && objCoopManager.slot_dead[1] && scrCoopAmIBossAuthority(rm_15_12))
            {
                if (global.coop_at_cm[18] == 0 && instance_exists(objFishyboss))
                {
                    global.coop_at_cm[18] = _ct;
                    global.coop_at_cm[2] = 1;
                    scrCoopAutoTestSpawnProbeGumball(instance_find(objFishyboss, 0), 9999);
                }
                else if (global.coop_at_cm[18] > 0)
                {
                    if (instance_exists(objFishyboss) && (_ct - global.coop_at_cm[18]) == 10)
                    {
                        scrCoopExecuteLocalInstantKill();
                    }
                    if (!instance_exists(objFishyboss) || objFishyboss.Hp[1] <= 0 || (_ct - global.coop_at_cm[18]) >= 18)
                    {
                        scrCoopAutoTestWriteBarrier(93);
                        global.coop_at_core_step = 93;
                        global.coop_at_core_ticks = 0;
                    }
                }
            }
        }
        if (_ct >= 120)
        {
            scrCoopAutoTestWriteBarrier(93);
            global.coop_at_core_step = 93;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }
    if (_cs == 93)
    {
        // P1 must auto-revive within <= 130 frames at >= 45% HP
        if (_is_host)
        {
            if (_ct <= 130 && !global.coop_downed && instance_exists(objBobo) && objBobo.DEAD == 0 && objBobo.visible && objBobo.Hp[1] >= round(objBobo.Hp[2] * 0.45))
            {
                global.coop_at_cm[3] = 1;
                scrCoopAutoTestWriteBarrier(94);
            }
        }
        else
        {
            scrCoopAutoTestKeepBoboAlive();
            if (!objCoopManager.slot_dead[1])
            {
                global.coop_at_cm[3] = 1;
                scrCoopAutoTestWriteBarrier(94);
            }
        }
        if ((global.coop_at_cm[3] == 1 && scrCoopAutoTestPeerReached(94)) || _ct >= 140)
        {
            scrCoopAutoTestGotoPlainRoom(rm_16_12, 16, 12, _is_host ? 240 : 300, 260);
            global.coop_at_core_step = 95;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }
    if (_cs == 95)
    {
        // Sub-item C setup: fresh entry into rm_15_12 for PartyWipe
        if ((_ct mod 12) == 0 && (is_message() || instance_exists(objDialogueChoice)))
        {
            scrCancelAllDialoguesAndChoices();
        }
        if (global.coop_at_cm[11] == 0 && scrCoopGetActualRoom() == rm_16_12 && objCoopManager.debug_pending_warp_rm < 0)
        {
            global.coop_at_cm[11] = 1;
            scrCoopAutoTestWriteBarrier(95);
        }
        if (global.coop_at_cm[11] == 1 && scrCoopAutoTestPeerReached(95))
        {
            if (_is_host && global.coop_at_cm[12] == 0)
            {
                global.coop_at_cm[12] = 1;
                scrCoopAutoTestWarpRoom("rm_15_12");
            }
            else if (!_is_host && global.coop_at_cm[12] == 0 && objCoopManager.slot_room[1] == rm_15_12 && _ct >= 15)
            {
                global.coop_at_cm[12] = 1;
                scrCoopAutoTestWarpRoom("rm_15_12");
            }
        }
        if (global.coop_at_cm[12] == 1 && scrCoopGetActualRoom() == rm_15_12 && objCoopManager.debug_pending_warp_rm < 0)
        {
            if (!_is_host && !instance_exists(objFishyboss) && instance_exists(objFishyCreator) && instance_exists(objBobo) && point_distance(objBobo.x, objBobo.y, objFishyCreator.x, objFishyCreator.y) < 96)
            {
                scrCoopAutoTestPlaceBoboOpenAir(max(96, objFishyCreator.x - 140), objBobo.y);
            }
            if (objCoopManager.slot_room[_peer_pid] == rm_15_12)
            {
                global.coop_at_cm[17] += 1;
                if (_is_host && global.coop_at_cm[17] >= 15 && !instance_exists(objFishyboss) && instance_exists(objFishyCreator) && instance_exists(objBobo) && (global.coop_at_cm[17] mod 15) == 0)
                {
                    objBobo.x = objFishyCreator.x;
                    objBobo.y = objFishyCreator.y;
                }
                if (instance_exists(objFishyboss) && objFishyboss.Hp[1] > 0)
                {
                    scrCoopAutoTestWriteBarrier(96);
                    if (scrCoopAutoTestPeerReached(96))
                    {
                        global.coop_at_core_step = 96;
                        global.coop_at_core_ticks = 0;
                    }
                }
            }
        }
        if (_ct >= 360)
        {
            scrCoopAutoTestEmitCoreResult("CORE_09", false, "timeout_wake_fishyboss_95");
            scrCoopAutoTestWriteBarrier(99);
            global.coop_at_core_step = 99;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }
    if (_cs == 96)
    {
        // Sub-item C: P1 dies into coop_downed, then last survivor P2 dies -> triggers pkt=38 PartyWipe on both ends!
        if (_is_host)
        {
            if (_ct == 2 && instance_exists(objBobo))
            {
                with (objBobo)
                {
                    if (curItem != 1) { curItem = 1; scrWepAdObj(); }
                    Hp[1] = 0;
                    DEAD = 0;
                    visible = true;
                    scrBoboDead();
                }
            }
            if (_ct >= 4 && global.coop_downed && global.coop_at_cm[13] == 0)
            {
                global.coop_at_cm[13] = 1;
                scrCoopAutoTestWriteBarrier(97);
            }
        }
        else
        {
            if (global.coop_at_cm[13] == 0)
            {
                if (scrCoopAutoTestPeerReached(97) && objCoopManager.slot_dead[1] && instance_exists(objBobo))
                {
                    global.coop_at_cm[13] = 1;
                    with (objBobo)
                    {
                        if (curItem != 1) { curItem = 1; scrWepAdObj(); }
                        Hp[1] = 0;
                        DEAD = 0;
                        visible = true;
                        scrBoboDead();
                    }
                }
                else
                {
                    scrCoopAutoTestKeepBoboAlive();
                }
            }
        }

        if (instance_exists(objDSreturntocheckpoint) && !instance_exists(objFishyboss) && !instance_exists(objBossHP))
        {
            global.coop_at_cm[4] = 1;
            global.coop_at_core_step = 98;
            global.coop_at_core_ticks = 0;
        }
        else if (_ct >= 110)
        {
            global.coop_at_core_step = 98;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }
    if (_cs == 98)
    {
        // Let objDSreturntocheckpoint finish reloading checkpoint save (read-only save isolation active)
        if (!instance_exists(objDSreturntocheckpoint) && room != rm_loadgame && !scrCoopIsInTitleScreen() && instance_exists(objBobo) && objBobo.DEAD == 0 && _ct >= 20)
        {
            objCoopManager.wipe_freeze_timer = 0;
            scrCancelAllDialoguesAndChoices();
            var _ok9 = (global.coop_at_cm[1] == 1 && global.coop_at_cm[2] == 1 && global.coop_at_cm[3] == 1 && global.coop_at_cm[4] == 1);
            var _det9 = "solo_iso=" + string(global.coop_at_cm[1]) + ",down_auth_swap=" + string(global.coop_at_cm[2]) + ",win_rev45=" + string(global.coop_at_cm[3]) + ",party_wipe=" + string(global.coop_at_cm[4]);
            scrCoopAutoTestEmitCoreResult("CORE_09", _ok9, _det9);
            scrCoopAutoTestWriteBarrier(99);
            global.coop_at_core_step = 99;
            global.coop_at_core_ticks = 0;
        }
        else if (_ct >= 320)
        {
            if (instance_exists(objDSreturntocheckpoint)) { with (objDSreturntocheckpoint) { instance_destroy(); } }
            objCoopManager.wipe_freeze_timer = 0;
            scrCoopAutoTestEmitCoreResult("CORE_09", false, "timeout_waiting_checkpoint_reload");
            scrCoopAutoTestWriteBarrier(99);
            global.coop_at_core_step = 99;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }
    if (_cs == 99)
    {
        if (scrCoopAutoTestPeerReached(99) || _ct >= 30)
        {
            global.coop_at_core_step = 100;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }

    // =========================================================================
    // CORE_10: Host Difficulty Sync, Client Save Difficulty Protection & Soft Return to Title Screen + Rejoin
    // =========================================================================
    if (_cs == 100)
    {
        scrCoopAutoTestResetCoreMetrics();
        if (_is_host)
        {
            global.difficulty_style = 1;
            global.difficulty = 3;
            scrCoopBroadcastRoster();
        }
        scrCoopAutoTestGotoPlainRoom(rm_16_12, 16, 12, _is_host ? 240 : 300, 260);
        global.coop_at_core_step = 101;
        global.coop_at_core_ticks = 0;
        return 1;
    }
    if (_cs == 101)
    {
        if (scrCoopGetActualRoom() != rm_16_12 || objCoopManager.debug_pending_warp_rm >= 0 || objCoopManager.slot_room[_peer_pid] != rm_16_12)
        {
            return 1;
        }
        if (_is_host)
        {
            scrCoopAutoTestWriteBarrier(100);
            if (scrCoopAutoTestPeerReached(101))
            {
                global.difficulty_style = 3;
                global.difficulty = 9;
                scrCoopBroadcastRoster();
                scrCoopAutoTestWriteBarrier(102);
                global.coop_at_core_step = 102;
                global.coop_at_core_ticks = 0;
            }
        }
        else
        {
            if (scrCoopAutoTestPeerReached(100) && global.coop_at_cm[0] == 0)
            {
                global.coop_at_cm[0] = 1;
                objCoopManager.host_diff_valid = 0;
                objCoopManager.has_saved_local_diff = false;
                global.difficulty_style = 1;
                global.difficulty = 3;
                scrCoopOnLocalDifficultyLoaded();
                scrCoopAutoTestWriteBarrier(101);
            }
            if (global.coop_at_cm[0] == 1 && scrCoopAutoTestPeerReached(102))
            {
                global.coop_at_core_step = 102;
                global.coop_at_core_ticks = 0;
            }
        }
        return 1;
    }
    if (_cs == 102)
    {
        if (_is_host)
        {
            if (global.difficulty_style == 3 && global.difficulty == 9 && scrCoopGetSaveDifficultyStyle() == 3 && scrCoopGetSaveDifficulty() == 9)
            {
                global.coop_at_cm[1] = 1;
                scrCoopAutoTestWriteBarrier(103);
            }
        }
        else
        {
            if (global.difficulty_style == 3 && global.difficulty == 9 && objCoopManager.has_saved_local_diff && scrCoopGetSaveDifficultyStyle() == 1 && scrCoopGetSaveDifficulty() == 3)
            {
                global.coop_at_cm[1] = 1;
                scrCoopAutoTestWriteBarrier(103);
            }
        }
        if ((global.coop_at_cm[1] == 1 && scrCoopAutoTestPeerReached(103)) || _ct >= 60)
        {
            global.coop_at_core_step = 104;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }
    if (_cs == 104)
    {
        // CLIENT invokes scrRestartToTitleScreen() -> scrCoopSoftReturnToTitleScreen() while staying connected
        if (!_is_host)
        {
            if (_ct == 2)
            {
                scrRestartToTitleScreen();
            }
            if (_ct >= 28 && scrCoopIsInTitleScreen() && instance_exists(objTitleScreen) && global.coop_mode == 2 && objCoopManager.client_tcp_connected && global.coop_local_pid == 2)
            {
                global.coop_at_cm[2] = 1;
                scrCoopAutoTestWriteBarrier(104);
                if (scrCoopAutoTestPeerReached(104))
                {
                    global.coop_at_core_step = 105;
                    global.coop_at_core_ticks = 0;
                }
            }
        }
        else
        {
            if (objCoopManager.slot_active[2] && objCoopManager.slot_proto_ok[2] && objCoopManager.slot_room[2] == -1)
            {
                global.coop_at_cm[2] = 1;
                scrCoopAutoTestWriteBarrier(104);
                if (scrCoopAutoTestPeerReached(104))
                {
                    global.coop_at_core_step = 105;
                    global.coop_at_core_ticks = 0;
                }
            }
        }
        if (_ct >= 120)
        {
            scrCoopAutoTestWriteBarrier(104);
            global.coop_at_core_step = 105;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }
    if (_cs == 105)
    {
        // CLIENT reloads save via objDSloadgame on Title Screen, enters world, and teleports back to HOST
        if (!_is_host)
        {
            if (global.coop_at_cm[10] == 0 && scrCoopIsInTitleScreen() && instance_exists(objTitleScreen) && instance_exists(objBobo) && !instance_exists(objDSloadgame) && _ct >= 12)
            {
                global.coop_at_cm[10] = 1;
                var _slot10 = scrCoopAutoTestPickSaveSlot(global.coop_autotest_pref_save);
                global.save_file = _slot10;
                global.autosave = false;
                if (instance_exists(objMenuWindow)) { with (objMenuWindow) { instance_destroy(); } }
                if (instance_exists(objIntroLogo2)) { objIntroLogo2.Close = true; }
                instance_create(0, 0, objDSloadgame);
            }
            else if (global.coop_at_cm[10] == 1 && global.coop_at_cm[11] == 0 && !scrCoopIsInTitleScreen() && room != rm_loadgame && !instance_exists(objDSloadgame) && instance_exists(objBobo))
            {
                global.coop_at_cm[12] += 1;
                if (global.coop_at_cm[12] >= 20)
                {
                    global.coop_at_cm[11] = 1;
                    scrCancelAllDialoguesAndChoices();
                    scrCoopTeleportToPeer(1);
                }
            }
        }

        if (!scrCoopIsInTitleScreen() && scrCoopGetActualRoom() == rm_16_12 && objCoopManager.debug_pending_warp_rm < 0 && objCoopManager.slot_room[1] == rm_16_12 && objCoopManager.slot_room[2] == rm_16_12 && scrCoopSameRoomCount() == 1 && instance_exists(obj_remote_wum))
        {
            var _av_re = objCoopManager.slot_avatar[_peer_pid];
            if (_av_re != noone && instance_exists(_av_re) && _av_re.remote_room == rm_16_12)
            {
                global.coop_at_cm[3] = 1;
                scrCoopAutoTestWriteBarrier(106);
            }
        }
        if ((global.coop_at_cm[3] == 1 && scrCoopAutoTestPeerReached(106)) || _ct >= 280)
        {
            var _ok10 = (global.coop_at_cm[1] == 1 && global.coop_at_cm[2] == 1 && global.coop_at_cm[3] == 1);
            var _det10 = "diff_protect=" + string(global.coop_at_cm[1]) + ",soft_title=" + string(global.coop_at_cm[2]) + ",reload_rejoin=" + string(global.coop_at_cm[3]);
            scrCoopAutoTestEmitCoreResult("CORE_10", _ok10, _det10);
            scrCoopAutoTestWriteBarrier(109);
            global.coop_at_core_step = 109;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }
    if (_cs == 109)
    {
        if (scrCoopAutoTestPeerReached(109) || _ct >= 25)
        {
            global.coop_autotest_state = 9;
            global.coop_autotest_wait_ticks = 0;
        }
        return 1;
    }

    return 0;
}

function scrCoopAutoTestQuadPeerReached(arg0, arg1)
{
    var _qpid = clamp(round(arg0), 1, 4);
    var _need = round(arg1);
    if (global.coop_at_qbar_cache[_qpid] >= _need)
    {
        return true;
    }
    var _fn = "coop_autotest_sync_P" + string(_qpid) + ".tmp";
    if (!file_exists(_fn))
    {
        return false;
    }
    var _f = file_text_open_read(_fn);
    if (_f >= 0)
    {
        var _s = file_text_read_string(_f);
        file_text_close(_f);
        var _dg = string_digits(_s);
        if (string_length(_dg) > 0)
        {
            var _v = round(real(_dg));
            if (_v > global.coop_at_qbar_cache[_qpid])
            {
                global.coop_at_qbar_cache[_qpid] = _v;
            }
        }
    }
    return (global.coop_at_qbar_cache[_qpid] >= _need);
}

function scrCoopAutoTestQuadAllReached(arg0, arg1)
{
    var _need = round(arg0);
    var _mask = round(arg1);
    for (var _qp = 1; _qp <= 4; _qp += 1)
    {
        if (((_mask >> (_qp - 1)) & 1) != 0)
        {
            if (_qp != global.coop_at_quad_role_idx && !scrCoopAutoTestQuadPeerReached(_qp, _need))
            {
                return false;
            }
        }
    }
    return true;
}

function scrCoopAutoTestEmitQuadResult(arg0, arg1, arg2)
{
    var _case_id = string(arg0);
    var _logic_ok = arg1;
    var _detail = string(arg2);
    var _buzz_n = max(0, global.coop_ar_buzz_total_cnt - global.coop_at_core_buzz_base);
    var _rst_n = max(0, global.coop_ar_bgm_restart_cnt - global.coop_at_core_rst_base);
    var _exc_n = max(0, global.coop_ar_exc_cnt - global.coop_at_core_exc_base);
    var _pass = (_logic_ok && _buzz_n == 0 && _rst_n == 0 && _exc_n == 0);
    if (_pass)
    {
        global.coop_autotest_pass_cnt += 1;
    }
    else
    {
        global.coop_autotest_fail_cnt += 1;
    }
    var _st_s = _pass ? "PASS" : "FAIL";
    var _line = "[AUTOTEST_QUAD_RESULT] case=" + _case_id
        + " role=" + global.coop_autotest_role
        + " status=" + _st_s
        + " detail=" + _detail
        + ",buzz=" + string(_buzz_n)
        + ",bgm_rst=" + string(_rst_n)
        + ",exc=" + string(_exc_n);
    scrCoopAutoTestAppendReportLine(_line);
    return _pass;
}

function scrCoopAutoTestTickQuadMode()
{
    var _qidx = global.coop_at_quad_role_idx;
    if (!global.coop_at_quad_inited)
    {
        global.coop_at_quad_inited = true;
        global.coop_at_quad_step = 10;
        scrCoopAutoTestResetCoreMetrics();
    }

    var _qs = global.coop_at_quad_step;
    global.coop_at_core_ticks += 1;
    var _qt = global.coop_at_core_ticks;

    // Keep Bobo alive except during deliberate P1 downed steps in QUAD_03 (_qs 32..34)
    if (!(_qidx == 1 && (_qs == 32 || _qs == 33 || _qs == 34)) && !scrCoopIsInTitleScreen())
    {
        scrCoopAutoTestKeepBoboAlive();
    }
    if ((_qt mod 15) == 0 && (is_message() || instance_exists(objDialogueChoice)))
    {
        scrCancelAllDialoguesAndChoices();
    }

    // =========================================================================
    // QUAD_01: 4/4 Handshake, 268B pkt=11 Sync, 3 Avatars, 5th TCP pkt=7 who=255 Kick & Minimap grp_cnt==3 Triangle
    // =========================================================================
    if (_qs == 10)
    {
        scrCoopAutoTestResetCoreMetrics();
        global.coop_minimap_last_max_grp = 0;
        global.coop_at_probe5_kicked255 = false;
        scrCoopAutoTestGotoPlainRoom(rm_16_12, 16, 12, 140 + (_qidx * 48), 280);
        global.coop_at_quad_step = 11;
        global.coop_at_core_ticks = 0;
        return 1;
    }
    if (_qs == 11)
    {
        var _in16 = (scrCoopGetActualRoom() == rm_16_12 && objCoopManager.debug_pending_warp_rm < 0 && instance_exists(objBobo));
        if (_in16 && _qt == 4)
        {
            scrCoopAutoTestPlaceBoboOpenAir(140 + (_qidx * 48), 280);
        }
        var _p11_bytes = (_qidx == 1) ? global.coop_last_pkt11_tx_bytes : global.coop_last_pkt11_rx_bytes;
        var _av3_ok = (instance_number(obj_remote_wum) == 3);
        for (var _ap = 1; _ap <= 4; _ap += 1)
        {
            if (_ap != _qidx)
            {
                var _av_chk = objCoopManager.slot_avatar[_ap];
                if (_av_chk == noone || !instance_exists(_av_chk) || _av_chk.remote_room != rm_16_12)
                {
                    _av3_ok = false;
                }
            }
        }
        if (_in16 && global.coop_local_pid == _qidx && scrCoopOnlineCount() == 4 && scrCoopSameRoomCount() == 3 && _av3_ok && _p11_bytes == 268)
        {
            global.coop_at_cm[1] = 1;
            scrCoopAutoTestWriteBarrier(111);
        }
        if ((global.coop_at_cm[1] == 1 && scrCoopAutoTestQuadAllReached(111, 15)) || _qt >= 240)
        {
            global.coop_at_quad_step = 12;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }
    if (_qs == 12)
    {
        // P4 opens a 5th native GMS2 TCP socket to Host while 4/4 full -> must receive pkt=7 who=255 without dropping P1..P4
        if (_qidx == 4)
        {
            if (_qt == 2)
            {
                global.coop_at_cm[10] = objCoopManager.host_last_seq;
                global.coop_at_probe5_kicked255 = false;
                global.coop_at_probe5_sock = network_create_socket(network_socket_tcp);
                if (global.coop_at_probe5_sock >= 0)
                {
                    network_connect_async(global.coop_at_probe5_sock, "127.0.0.1", global.coop_autotest_port);
                }
            }
            if (global.coop_at_probe5_kicked255 && objCoopManager.client_tcp_connected && scrCoopOnlineCount() == 4 && objCoopManager.host_last_seq > global.coop_at_cm[10])
            {
                global.coop_at_cm[2] = 1;
                scrCoopAutoTestWriteBarrier(112);
                scrCoopAutoTestWriteBarrier(113);
            }
        }
        else
        {
            if (scrCoopAutoTestQuadPeerReached(4, 112) && scrCoopOnlineCount() == 4 && objCoopManager.slot_active[2] && objCoopManager.slot_active[3] && objCoopManager.slot_active[4])
            {
                global.coop_at_cm[2] = 1;
                scrCoopAutoTestWriteBarrier(113);
            }
        }
        if ((global.coop_at_cm[2] == 1 && scrCoopAutoTestQuadAllReached(113, 15)) || _qt >= 180)
        {
            if (global.coop_at_probe5_sock >= 0)
            {
                network_destroy(global.coop_at_probe5_sock);
                global.coop_at_probe5_sock = -1;
            }
            if (_qidx >= 2)
            {
                scrCoopAutoTestGotoPlainRoom(rm_17_12, 17, 12, 180 + (_qidx * 36), 260);
            }
            global.coop_at_quad_step = 13;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }
    if (_qs == 13)
    {
        // P1 in rm_16_12 views P2+P3+P4 co-located in rm_17_12 -> executes !center_busy && grp_cnt == 3 triangle minimap draw!
        var _want_m13 = (_qidx == 1) ? rm_16_12 : rm_17_12;
        var _ready13 = (scrCoopGetActualRoom() == _want_m13 && objCoopManager.debug_pending_warp_rm < 0
            && objCoopManager.slot_room[1] == rm_16_12 && objCoopManager.slot_room[2] == rm_17_12 && objCoopManager.slot_room[3] == rm_17_12 && objCoopManager.slot_room[4] == rm_17_12);
        if (_ready13 && global.coop_at_cm[11] == 0)
        {
            global.coop_at_cm[11] = _qt;
            global.coop_minimap_last_max_grp = 0;
            if (!instance_exists(objMinimap)) { instance_create(0, 0, objMinimap); }
            if (!instance_exists(objPause)) { instance_create(0, 0, objPause); }
        }
        if (global.coop_at_cm[11] > 0 && (_qt - global.coop_at_cm[11]) >= 22)
        {
            var _need_grp = (_qidx == 1) ? 3 : 2;
            if (instance_exists(objMinimap) && objMinimap.time >= 14 && global.coop_minimap_last_max_grp >= _need_grp)
            {
                global.coop_at_cm[3] = 1;
            }
            if (instance_exists(objPauseGameWindow)) { with (objPauseGameWindow) { instance_destroy(); } }
            if (instance_exists(objPause)) { with (objPause) { ResumeGame = true; instance_destroy(); } }
            if (instance_exists(objMinimap)) { with (objMinimap) { instance_destroy(); } }
            var _ok_q1 = (global.coop_at_cm[1] == 1 && global.coop_at_cm[2] == 1 && global.coop_at_cm[3] == 1);
            var _det_q1 = "pkt11_268b_av3=" + string(global.coop_at_cm[1]) + ",kick5_255=" + string(global.coop_at_cm[2]) + ",minimap_grp=" + string(global.coop_minimap_last_max_grp);
            scrCoopAutoTestEmitQuadResult("QUAD_01", _ok_q1, _det_q1);
            scrCoopAutoTestWriteBarrier(119);
            global.coop_at_quad_step = 19;
            global.coop_at_core_ticks = 0;
        }
        else if (_qt >= 220)
        {
            if (instance_exists(objPauseGameWindow)) { with (objPauseGameWindow) { instance_destroy(); } }
            if (instance_exists(objPause)) { with (objPause) { ResumeGame = true; instance_destroy(); } }
            if (instance_exists(objMinimap)) { with (objMinimap) { instance_destroy(); } }
            scrCoopAutoTestEmitQuadResult("QUAD_01", false, "timeout_minimap_quad01");
            scrCoopAutoTestWriteBarrier(119);
            global.coop_at_quad_step = 19;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }
    if (_qs == 19)
    {
        if (scrCoopAutoTestQuadAllReached(119, 15) || _qt >= 40)
        {
            global.coop_at_quad_step = 20;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }

    // =========================================================================
    // QUAD_02: Host-Absent Pure-Client Star-Topology Relay (P1/P4 @ rm_16_12; P2 Auth -> P1 Relay -> P3 Puppet @ rm_17_12 & rm_15_12)
    // =========================================================================
    if (_qs == 20)
    {
        scrCoopAutoTestResetCoreMetrics();
        if (_qidx == 2)
        {
            scrCoopAutoTestGotoPlainRoom(rm_17_12, 17, 12, 190, 240);
        }
        else
        {
            scrCoopAutoTestGotoPlainRoom(rm_16_12, 16, 12, 150 + (_qidx * 45), 280);
        }
        global.coop_at_quad_step = 21;
        global.coop_at_core_ticks = 0;
        return 1;
    }
    if (_qs == 21)
    {
        // P2 enters rm_17_12 first (RoomAuthority == 2), then P3 enters rm_17_12 second (Puppet), while P1 & P4 remain in rm_16_12
        if (_qidx == 2)
        {
            if (global.coop_at_cm[10] == 0 && scrCoopGetActualRoom() == rm_17_12 && objCoopManager.debug_pending_warp_rm < 0
                && objCoopManager.slot_room[1] == rm_16_12 && objCoopManager.slot_room[3] == rm_16_12 && objCoopManager.slot_room[4] == rm_16_12)
            {
                global.coop_at_cm[10] = 1;
                scrCoopAutoTestSpawnCore05Fnak(180);
                if (instance_exists(objFnakker1))
                {
                    with (instance_find(objFnakker1, 0)) { x = 340; y = 260; wspeed = 0; vsp = 0; Hp[2] = 90; Hp[1] = 90; }
                }
                objCoopManager.enemy_rx_seq[2] = 0;
                scrCoopAutoTestWriteBarrier(211);
            }
            if (global.coop_at_cm[10] == 1 && scrCoopAutoTestQuadAllReached(212, 13))
            {
                scrCoopAutoTestWriteBarrier(212);
                global.coop_at_quad_step = 22;
                global.coop_at_core_ticks = 0;
            }
        }
        else if (_qidx == 3)
        {
            if (global.coop_at_cm[10] == 0 && scrCoopAutoTestQuadPeerReached(2, 211) && objCoopManager.slot_room[2] == rm_17_12 && scrCoopGetActualRoom() == rm_16_12 && objCoopManager.debug_pending_warp_rm < 0)
            {
                global.coop_at_cm[10] = 1;
                objCoopManager.enemy_rx_seq[2] = 0;
                scrCoopAutoTestGotoPlainRoom(rm_17_12, 17, 12, 220, 240);
            }
            else if (global.coop_at_cm[10] == 1 && scrCoopGetActualRoom() == rm_17_12 && objCoopManager.debug_pending_warp_rm < 0)
            {
                if (global.coop_at_cm[18] == 0)
                {
                    global.coop_at_cm[18] = 1;
                    scrCoopAutoTestSpawnCore05Fnak(215);
                }
                scrCoopAutoTestWriteBarrier(212);
                if (scrCoopAutoTestQuadAllReached(212, 15))
                {
                    global.coop_at_quad_step = 22;
                    global.coop_at_core_ticks = 0;
                }
            }
        }
        else
        {
            if (scrCoopGetActualRoom() == rm_16_12 && objCoopManager.debug_pending_warp_rm < 0 && scrCoopAutoTestQuadPeerReached(2, 211))
            {
                scrCoopAutoTestWriteBarrier(212);
                if (scrCoopAutoTestQuadAllReached(212, 15))
                {
                    global.coop_at_quad_step = 22;
                    global.coop_at_core_ticks = 0;
                }
            }
        }
        if (_qt >= 480)
        {
            scrCoopAutoTestWriteBarrier(212);
            global.coop_at_quad_step = 22;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }
    if (_qs == 22)
    {
        // P2 (RoomAuthority) waits until Host Roster confirms slot_room[3] == rm_17_12, then pushes pkt=30 + pkt=31 (objFnakRock) + pkt=20 (Gumball) via P1 relay -> P3 receives all 3 & kills Fnakker via pkt=21!
        if (_qidx == 2)
        {
            if (objCoopManager.slot_room[3] == rm_17_12)
            {
                global.coop_at_cm[17] += 1;
                var _rt22 = global.coop_at_cm[17];
                if (scrCoopAmIRoomAuthority(rm_17_12))
                {
                    global.coop_at_cm[1] = 1;
                }
                if (!scrCoopAutoTestQuadPeerReached(3, 214) && instance_exists(objFnakker1))
                {
                    with (instance_find(objFnakker1, 0)) { x = 340; wspeed = 0; Hp[1] = max(Hp[1], 60); }
                }
                if (_rt22 == 2 || (_rt22 > 2 && (_rt22 mod 16) == 0 && !scrCoopAutoTestQuadPeerReached(3, 214)))
                {
                    scrCoopSendEnemySnapshotFullTcpNow();
                }
                if (_rt22 == 4 || (_rt22 > 4 && (_rt22 mod 20) == 0 && !scrCoopAutoTestQuadPeerReached(3, 214)))
                {
                    var _ox22 = instance_exists(objBobo) ? objBobo.x : 180;
                    var _oy22 = instance_exists(objBobo) ? (objBobo.y - 28) : 210;
                    var _rkx22 = _ox22 + 92;
                    var _rky22 = _oy22 - 42;
                    var _qrk = instance_create(_rkx22, _rky22, objFnakRock);
                    if (instance_exists(_qrk))
                    {
                        _qrk.FRIENDLY = false;
                        _qrk.Tx = _rkx22 - 64;
                        _qrk.Ty = _rky22 - 36;
                    }
                    scrCoopAutoTestFireLocalWeaponProj(1, _ox22, _oy22, _ox22 - 80, _oy22 - 28);
                    global.coop_at_cm[2] = 1;
                    global.coop_at_cm[3] = 1;
                }
                if (scrCoopAutoTestQuadPeerReached(3, 214) && !instance_exists(objFnakker1))
                {
                    global.coop_at_cm[4] = 1;
                    scrCoopAutoTestWriteBarrier(215);
                }
            }
        }
        else if (_qidx == 3)
        {
            if (scrCoopGetRoomAuthorityPid(rm_17_12) == 2 && objCoopManager.enemy_rx_seq[2] > 0 && instance_exists(objFnakker1))
            {
                var _p3_epup = false;
                with (instance_find(objFnakker1, 0)) { _p3_epup = scrCoopIsEnemyPuppet(); }
                if (_p3_epup) { global.coop_at_cm[1] = 1; }
            }
            if (instance_exists(objFnakRock))
            {
                with (objFnakRock) { if (variable_instance_exists(id, "coop_is_remote") && coop_is_remote) { global.coop_at_cm[2] = 1; } }
            }
            if (instance_exists(objBoboGumball))
            {
                with (objBoboGumball) { if (object_index == objBoboGumball && variable_instance_exists(id, "coop_is_remote") && coop_is_remote) { global.coop_at_cm[3] = 1; } }
            }
            if (global.coop_at_cm[11] == 0 && global.coop_at_cm[1] == 1 && global.coop_at_cm[2] == 1 && global.coop_at_cm[3] == 1 && instance_exists(objFnakker1))
            {
                global.coop_at_cm[11] = _qt;
                scrCoopAutoTestWriteBarrier(214);
                scrCoopAutoTestSpawnProbeGumball(instance_find(objFnakker1, 0), 250);
            }
            else if (global.coop_at_cm[11] > 0 && ((_qt - global.coop_at_cm[11]) mod 20) == 0 && instance_exists(objFnakker1))
            {
                scrCoopAutoTestSpawnProbeGumball(instance_find(objFnakker1, 0), 250);
            }
            if (global.coop_at_cm[11] > 0 && !instance_exists(objFnakker1))
            {
                global.coop_at_cm[4] = 1;
                scrCoopAutoTestWriteBarrier(215);
            }
        }
        else
        {
            // P1 (Host) & P4 remain in rm_16_12 with zero cross-room entity leakage
            if (scrCoopGetActualRoom() == rm_16_12 && !instance_exists(objFnakRock))
            {
                global.coop_at_cm[1] = 1;
                global.coop_at_cm[2] = 1;
                global.coop_at_cm[3] = 1;
                if (scrCoopAutoTestQuadPeerReached(2, 215) && scrCoopAutoTestQuadPeerReached(3, 215))
                {
                    global.coop_at_cm[4] = 1;
                    scrCoopAutoTestWriteBarrier(215);
                }
            }
        }
        if ((global.coop_at_cm[4] == 1 && scrCoopAutoTestQuadAllReached(215, 15)) || _qt >= 480)
        {
            if (_qidx == 2 || _qidx == 3)
            {
                scrCoopAutoTestClearRoomEnemies();
            }
            global.coop_at_quad_step = 24;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }
    if (_qs == 24)
    {
        // P1 & P4 stay in rm_16_12; P2 enters rm_15_12 first (BossAuthority == 2), P3 enters rm_15_12 second (Puppet), P2 wakes Fishyboss!
        if (_qidx == 2)
        {
            if (global.coop_at_cm[13] == 0)
            {
                global.coop_at_cm[13] = 1;
                objCoopManager.boss_rx_seq[2] = 0;
                scrCoopAutoTestWarpRoom("rm_15_12");
            }
            else if (scrCoopGetActualRoom() == rm_15_12 && objCoopManager.debug_pending_warp_rm < 0)
            {
                if (!scrCoopAutoTestQuadPeerReached(3, 221) && !instance_exists(objFishyboss) && instance_exists(objFishyCreator) && instance_exists(objBobo) && point_distance(objBobo.x, objBobo.y, objFishyCreator.x, objFishyCreator.y) < 96)
                {
                    scrCoopAutoTestPlaceBoboOpenAir(max(96, objFishyCreator.x - 140), objBobo.y);
                }
                scrCoopAutoTestWriteBarrier(220);
                if (scrCoopAutoTestQuadPeerReached(3, 221) && objCoopManager.slot_room[3] == rm_15_12)
                {
                    global.coop_at_cm[14] += 1;
                    if (global.coop_at_cm[14] >= 10 && !instance_exists(objFishyboss) && instance_exists(objFishyCreator) && instance_exists(objBobo) && (global.coop_at_cm[14] mod 12) == 0)
                    {
                        objBobo.x = objFishyCreator.x;
                        objBobo.y = objFishyCreator.y;
                    }
                    if (instance_exists(objFishyboss) && scrCoopGetBossAuthorityPid(rm_15_12) == 2)
                    {
                        global.coop_at_cm[12] = objFishyboss.Hp[1];
                        scrCoopAutoTestWriteBarrier(222);
                    }
                }
            }
        }
        else if (_qidx == 3)
        {
            if (global.coop_at_cm[13] == 0 && scrCoopAutoTestQuadPeerReached(2, 220) && objCoopManager.slot_room[2] == rm_15_12)
            {
                global.coop_at_cm[13] = 1;
                objCoopManager.boss_rx_seq[2] = 0;
                scrCoopAutoTestWarpRoom("rm_15_12");
            }
            else if (global.coop_at_cm[13] == 1 && scrCoopGetActualRoom() == rm_15_12 && objCoopManager.debug_pending_warp_rm < 0)
            {
                if (!instance_exists(objFishyboss) && instance_exists(objFishyCreator) && instance_exists(objBobo) && point_distance(objBobo.x, objBobo.y, objFishyCreator.x, objFishyCreator.y) < 96)
                {
                    scrCoopAutoTestPlaceBoboOpenAir(max(96, objFishyCreator.x - 140), objBobo.y);
                }
                scrCoopAutoTestWriteBarrier(221);
                if (instance_exists(objFishyboss) && scrCoopGetBossAuthorityPid(rm_15_12) == 2)
                {
                    global.coop_at_cm[12] = objFishyboss.Hp[1];
                    scrCoopAutoTestWriteBarrier(222);
                }
            }
        }
        else
        {
            if (scrCoopGetActualRoom() == rm_16_12 && scrCoopAutoTestQuadPeerReached(2, 222) && scrCoopAutoTestQuadPeerReached(3, 222))
            {
                if (_qidx == 1 && objCoopManager.slot_in_boss[2])
                {
                    global.coop_at_cm[5] = 1;
                }
                else if (_qidx == 4)
                {
                    global.coop_at_cm[5] = 1;
                }
                scrCoopAutoTestWriteBarrier(222);
            }
        }
        if (scrCoopAutoTestQuadAllReached(222, 15) && (_qidx == 1 || _qidx == 4 || instance_exists(objFishyboss)))
        {
            global.coop_at_quad_step = 25;
            global.coop_at_core_ticks = 0;
        }
        else if (_qt >= 1200)
        {
            scrCoopAutoTestEmitQuadResult("QUAD_02", false, "timeout_wake_fishy_quad02");
            scrCoopAutoTestWriteBarrier(229);
            global.coop_at_quad_step = 29;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }
    if (_qs == 25)
    {
        // Verify pkt=35/33/34/21/22/39 relayed P2 <-> P1 (in rm_16_12) <-> P3!
        if (_qidx == 2)
        {
            if (instance_exists(objFishyboss) && scrCoopAmIBossAuthority(rm_15_12))
            {
                global.coop_at_cm[5] = 1;
                if (_qt == 3 || _qt == 14)
                {
                    with (instance_find(objFishyboss, 0))
                    {
                        move = 2;
                        sprite_index = sprSuperFishySpew;
                        alarmSet(1, 1);
                    }
                    scrCoopSendBossSnapshotNow(false, 0);
                }
                if (instance_exists(objFishyBossBlop))
                {
                    global.coop_at_cm[6] = 1;
                }
                if (global.coop_at_cm[12] > 0 && objFishyboss.Hp[1] < (global.coop_at_cm[12] - 5))
                {
                    global.coop_at_cm[7] = 1;
                }
            }
            if (global.coop_at_cm[15] == 0 && scrCoopAutoTestQuadPeerReached(3, 225) && global.coop_at_cm[7] == 1)
            {
                global.coop_at_cm[15] = 1;
                scrCoopExecuteLocalInstantKill();
            }
            if (global.coop_at_cm[15] == 1 && (!instance_exists(objFishyboss) || objFishyboss.Hp[1] <= 0) && global.boss[1] == 1)
            {
                global.coop_at_cm[8] = 1;
                scrCoopAutoTestWriteBarrier(228);
            }
        }
        else if (_qidx == 3)
        {
            if (instance_exists(objFishyboss) && scrCoopGetBossAuthorityPid(rm_15_12) == 2 && objCoopManager.boss_rx_seq[2] > 0)
            {
                global.coop_at_cm[5] = 1;
            }
            if (instance_exists(objFishyBossBlop))
            {
                global.coop_at_cm[6] = 1;
            }
            if (global.coop_at_cm[16] == 0 && global.coop_at_cm[5] == 1 && global.coop_at_cm[6] == 1 && _qt >= 10 && instance_exists(objFishyboss))
            {
                global.coop_at_cm[16] = 1;
                var _chip_d = max(12, round(objFishyboss.Hp[2] * 0.2));
                scrCoopAutoTestSpawnProbeGumball(instance_find(objFishyboss, 0), _chip_d);
            }
            if (global.coop_at_cm[16] == 1 && instance_exists(objFishyboss) && global.coop_at_cm[12] > 0 && objFishyboss.Hp[1] < (global.coop_at_cm[12] - 5))
            {
                global.coop_at_cm[7] = 1;
                scrCoopAutoTestWriteBarrier(225);
            }
            if (global.coop_at_cm[7] == 1 && (!instance_exists(objFishyboss) || objFishyboss.Hp[1] <= 0) && global.boss[1] == 1)
            {
                global.coop_at_cm[8] = 1;
                scrCoopAutoTestWriteBarrier(228);
            }
        }
        else
        {
            if (scrCoopGetActualRoom() == rm_16_12 && !instance_exists(objFishyboss) && scrCoopAutoTestQuadPeerReached(2, 228) && scrCoopAutoTestQuadPeerReached(3, 228))
            {
                global.coop_at_cm[6] = 1;
                global.coop_at_cm[7] = 1;
                if (_qidx == 1 && !objCoopManager.slot_in_boss[2])
                {
                    global.coop_at_cm[8] = 1;
                }
                else if (_qidx == 4)
                {
                    global.coop_at_cm[8] = 1;
                }
                scrCoopAutoTestWriteBarrier(228);
            }
        }
        if ((global.coop_at_cm[8] == 1 && scrCoopAutoTestQuadAllReached(228, 15)) || _qt >= 480)
        {
            var _ok_q2 = (global.coop_at_cm[1] == 1 && global.coop_at_cm[2] == 1 && global.coop_at_cm[3] == 1 && global.coop_at_cm[4] == 1
                && global.coop_at_cm[5] == 1 && global.coop_at_cm[6] == 1 && global.coop_at_cm[7] == 1 && global.coop_at_cm[8] == 1);
            var _det_q2 = "ow_relay=" + string(global.coop_at_cm[1] & global.coop_at_cm[2] & global.coop_at_cm[3] & global.coop_at_cm[4])
                + "(" + string(global.coop_at_cm[1]) + string(global.coop_at_cm[2]) + string(global.coop_at_cm[3]) + string(global.coop_at_cm[4]) + ")"
                + ",boss_trig_snap=" + string(global.coop_at_cm[5])
                + ",bproj34=" + string(global.coop_at_cm[6])
                + ",dmg21_22=" + string(global.coop_at_cm[7])
                + ",clear39=" + string(global.coop_at_cm[8]);
            scrCoopAutoTestEmitQuadResult("QUAD_02", _ok_q2, _det_q2);
            scrCoopAutoTestWriteBarrier(229);
            global.coop_at_quad_step = 29;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }
    if (_qs == 29)
    {
        if (scrCoopAutoTestQuadAllReached(229, 15) || _qt >= 40)
        {
            global.coop_at_quad_step = 30;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }

    // =========================================================================
    // QUAD_03: 4P BossAuthority 3-Stage Baton Pass (P1 Downed -> P2 Disconnects -> P3 Kills & P1 45% Auto-Revives)
    // =========================================================================
    if (_qs == 30)
    {
        scrCoopAutoTestResetCoreMetrics();
        global.coop_at_cm[19] = current_time;
        // Reset everyone to rm_16_12 first so rm_15_12 entry order P1 -> P2 -> P3 -> P4 is 100% fresh
        scrCoopAutoTestGotoPlainRoom(rm_16_12, 16, 12, 150 + (_qidx * 45), 280);
        global.coop_at_quad_step = 31;
        global.coop_at_core_ticks = 0;
        return 1;
    }
    if (_qs == 31)
    {
        if (global.coop_at_cm[10] == 0 && scrCoopGetActualRoom() == rm_16_12 && objCoopManager.debug_pending_warp_rm < 0)
        {
            scrCoopAutoTestWriteBarrier(305);
            var _all_reset_16 = (scrCoopAutoTestQuadAllReached(305, 15)
                && objCoopManager.slot_room[1] == rm_16_12 && objCoopManager.slot_room[2] == rm_16_12
                && objCoopManager.slot_room[3] == rm_16_12 && objCoopManager.slot_room[4] == rm_16_12);
            if (_qidx == 1 && _all_reset_16)
            {
                global.coop_at_cm[10] = 1;
                scrCoopAutoTestWarpRoom("rm_15_12");
            }
            else if (_qidx == 2 && scrCoopAutoTestQuadPeerReached(1, 311) && objCoopManager.slot_room[1] == rm_15_12)
            {
                global.coop_at_cm[10] = 1;
                scrCoopAutoTestWarpRoom("rm_15_12");
            }
            else if (_qidx == 3 && scrCoopAutoTestQuadPeerReached(2, 312) && objCoopManager.slot_room[2] == rm_15_12)
            {
                global.coop_at_cm[10] = 1;
                scrCoopAutoTestWarpRoom("rm_15_12");
            }
            else if (_qidx == 4 && scrCoopAutoTestQuadPeerReached(3, 313) && objCoopManager.slot_room[3] == rm_15_12)
            {
                global.coop_at_cm[10] = 1;
                scrCoopAutoTestWarpRoom("rm_15_12");
            }
        }
        if (global.coop_at_cm[10] == 1 && scrCoopGetActualRoom() == rm_15_12 && objCoopManager.debug_pending_warp_rm < 0)
        {
            if (!instance_exists(objFishyboss) && instance_exists(objFishyCreator) && instance_exists(objBobo) && (_qidx >= 2 || !scrCoopAutoTestQuadPeerReached(4, 314)))
            {
                if (point_distance(objBobo.x, objBobo.y, objFishyCreator.x, objFishyCreator.y) < 96)
                {
                    scrCoopAutoTestPlaceBoboOpenAir(max(96, objFishyCreator.x - 160 + (_qidx * 12)), objBobo.y);
                }
            }
            if (global.coop_at_cm[11] == 0)
            {
                global.coop_at_cm[11] = 1;
                objCoopManager.boss_rx_seq[2] = 0;
                objCoopManager.boss_rx_seq[3] = 0;
                scrCoopAutoTestWriteBarrier(310 + _qidx);
            }
            if (_qidx == 1 && scrCoopAutoTestQuadPeerReached(4, 314)
                && objCoopManager.slot_room[2] == rm_15_12 && objCoopManager.slot_room[3] == rm_15_12 && objCoopManager.slot_room[4] == rm_15_12)
            {
                global.coop_at_cm[12] += 1;
                if (global.coop_at_cm[12] >= 10 && !instance_exists(objFishyboss) && instance_exists(objFishyCreator) && instance_exists(objBobo) && (global.coop_at_cm[12] mod 12) == 0)
                {
                    objBobo.x = objFishyCreator.x;
                    objBobo.y = objFishyCreator.y;
                }
            }
            if (instance_exists(objFishyboss) && scrCoopGetBossAuthorityPid(rm_15_12) == 1)
            {
                global.coop_at_cm[1] = 1;
                scrCoopAutoTestWriteBarrier(316);
            }
        }
        if (global.coop_at_cm[1] == 1 && scrCoopAutoTestQuadAllReached(316, 15))
        {
            global.coop_at_quad_step = 32;
            global.coop_at_core_ticks = 0;
        }
        else if ((current_time - global.coop_at_cm[19]) >= 32000)
        {
            scrCoopAutoTestEmitQuadResult("QUAD_03", false, "timeout_wake_fishy_quad03");
            scrCoopAutoTestWriteBarrier(345);
            global.coop_at_quad_step = 39;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }
    if (_qs == 32)
    {
        // Hop 1: P1 dies into coop_downed -> BossAuthority seamlessly hands over to P2 while P3 & P4 remain Puppets!
        if (_qidx == 1)
        {
            if (_qt == 2 && instance_exists(objBobo))
            {
                with (objBobo)
                {
                    if (curItem != 1) { curItem = 1; scrWepAdObj(); }
                    Hp[2] = 100;
                    Hp[1] = 0;
                    DEAD = 0;
                    visible = true;
                    scrBoboDead();
                }
            }
            if (_qt >= 4 && global.coop_downed && objBobo.DEAD == 1 && !objBobo.visible && scrCoopGetBossAuthorityPid(rm_15_12) == 2 && objCoopManager.boss_rx_seq[2] > 0)
            {
                global.coop_at_cm[2] = 1;
                scrCoopAutoTestWriteBarrier(320);
            }
        }
        else if (_qidx == 2)
        {
            if (objCoopManager.slot_dead[1] && scrCoopAmIBossAuthority(rm_15_12) && scrCoopGetBossAuthorityPid(rm_15_12) == 2)
            {
                if ((_qt mod 6) == 0)
                {
                    scrCoopSendBossSnapshotNow(true, 0);
                }
                global.coop_at_cm[2] = 1;
                scrCoopAutoTestWriteBarrier(320);
            }
        }
        else
        {
            if (objCoopManager.slot_dead[1] && scrCoopGetBossAuthorityPid(rm_15_12) == 2 && !scrCoopAmIBossAuthority(rm_15_12) && objCoopManager.boss_rx_seq[2] > 0)
            {
                global.coop_at_cm[2] = 1;
                scrCoopAutoTestWriteBarrier(320);
            }
        }
        if ((global.coop_at_cm[2] == 1 && scrCoopAutoTestQuadAllReached(320, 15)) || _qt >= 480)
        {
            global.coop_at_quad_step = 33;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }
    if (_qs == 33)
    {
        // Hop 2: Current BossAuthority P2 disconnects -> sticky owner_pid=2 immediately releases & hands over to surviving P3 without false PartyWipe; then P2 rejoins!
        if (_qidx == 2)
        {
            if (_qt == 2)
            {
                scrCoopDisconnect("");
            }
            if (global.coop_at_cm[14] == 0 && _qt >= 8 && scrCoopAutoTestQuadAllReached(330, 13))
            {
                global.coop_at_cm[14] = 1;
                scrCoopAutoTestGotoPlainRoom(rm_16_12, 16, 12, 220, 280);
                scrCoopStartJoinDirect("127.0.0.1", global.coop_autotest_port, false, "");
            }
            if (global.coop_at_cm[14] == 1 && objCoopManager.client_tcp_connected && global.coop_local_pid == 2 && scrCoopOnlineCount() == 4)
            {
                global.coop_at_cm[3] = 1;
                scrCoopAutoTestWriteBarrier(332);
            }
        }
        else
        {
            if (!objCoopManager.slot_active[2] && !instance_exists(objDSreturntocheckpoint) && scrCoopGetBossAuthorityPid(rm_15_12) == 3)
            {
                if (_qidx == 3 && scrCoopAmIBossAuthority(rm_15_12))
                {
                    if ((_qt mod 6) == 0)
                    {
                        scrCoopSendBossSnapshotNow(true, 0);
                    }
                    global.coop_at_cm[15] = 1;
                    scrCoopAutoTestWriteBarrier(330);
                }
                else if (_qidx != 3 && objCoopManager.boss_rx_seq[3] > 0)
                {
                    global.coop_at_cm[15] = 1;
                    scrCoopAutoTestWriteBarrier(330);
                }
            }
            if (global.coop_at_cm[15] == 1 && scrCoopAutoTestQuadPeerReached(2, 332) && objCoopManager.slot_active[2] && scrCoopOnlineCount() == 4 && scrCoopGetBossAuthorityPid(rm_15_12) == 3 && !instance_exists(objDSreturntocheckpoint))
            {
                global.coop_at_cm[3] = 1;
                scrCoopAutoTestWriteBarrier(332);
            }
        }
        if ((global.coop_at_cm[3] == 1 && scrCoopAutoTestQuadAllReached(332, 15)) || _qt >= 720)
        {
            if (_qidx == 2 && global.coop_mode == 0)
            {
                scrCoopStartJoinDirect("127.0.0.1", global.coop_autotest_port, false, "");
            }
            global.coop_at_quad_step = 34;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }
    if (_qs == 34)
    {
        // Finale: P3 (BossAuthority) kills Fishyboss -> pkt=39 relayed via P1 -> downed P1 auto-revives at 45% HP!
        if (_qidx == 3 && (_qt == 2 || (_qt == 20 && instance_exists(objFishyboss) && objFishyboss.Hp[1] > -900)))
        {
            scrCoopExecuteLocalInstantKill();
        }
        if (_qidx == 1)
        {
            if (!global.coop_downed && instance_exists(objBobo) && objBobo.DEAD == 0 && objBobo.visible && objBobo.Hp[1] >= round(objBobo.Hp[2] * 0.45))
            {
                global.coop_at_cm[4] = 1;
                scrCoopAutoTestWriteBarrier(339);
            }
        }
        else if (_qidx == 2)
        {
            if (scrCoopAutoTestQuadPeerReached(1, 339) && !objCoopManager.slot_dead[1] && scrCoopOnlineCount() == 4)
            {
                global.coop_at_cm[4] = 1;
                scrCoopAutoTestWriteBarrier(339);
            }
        }
        else
        {
            if ((!instance_exists(objFishyboss) || objFishyboss.Hp[1] <= 0) && global.boss[1] == 1 && scrCoopAutoTestQuadPeerReached(1, 339) && !objCoopManager.slot_dead[1])
            {
                global.coop_at_cm[4] = 1;
                scrCoopAutoTestWriteBarrier(339);
            }
        }
        if ((global.coop_at_cm[4] == 1 && scrCoopAutoTestQuadAllReached(339, 15)) || _qt >= 480)
        {
            var _ok_q3 = (global.coop_at_cm[1] == 1 && global.coop_at_cm[2] == 1 && global.coop_at_cm[3] == 1 && global.coop_at_cm[4] == 1);
            var _det_q3 = "init_p1=" + string(global.coop_at_cm[1])
                + ",hop1_down_to_p2=" + string(global.coop_at_cm[2])
                + ",hop2_dc_to_p3=" + string(global.coop_at_cm[3])
                + ",p3_kill_p1_rev45=" + string(global.coop_at_cm[4]);
            scrCoopAutoTestEmitQuadResult("QUAD_03", _ok_q3, _det_q3);
            scrCoopAutoTestWriteBarrier(345);
            global.coop_at_quad_step = 39;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }
    if (_qs == 39)
    {
        if (scrCoopAutoTestQuadAllReached(345, 15) || _qt >= 40)
        {
            global.coop_at_quad_step = 40;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }

    // =========================================================================
    // QUAD_04: Mid-Fight 3rd/4th Player Room Entry/Exit Dynamic Boss HP Scaling (1.5x -> 2.0x -> 2.5x -> 2.0x) + 4P Barrage Cap == 5
    // =========================================================================
    if (_qs == 40)
    {
        scrCoopAutoTestResetCoreMetrics();
        if (_qidx == 1)
        {
            global.coop_boss_scale_mode = 1;
            scrCoopBroadcastRoster();
            global.coop_debug_warp_target_name = "rm_11_8";
            scrCoopAutoTestWarpRoom("rm_11_8");
        }
        else
        {
            scrCoopAutoTestGotoPlainRoom(rm_16_12, 16, 12, 160 + (_qidx * 45), 280);
        }
        global.coop_at_quad_step = 41;
        global.coop_at_core_ticks = 0;
        return 1;
    }
    if (_qs == 41)
    {
        // Step 41: P1 + P2 in rm_11_8 while P3 + P4 are in rm_16_12 -> wake objDustboss -> verify 1.5x (NOT 2.5x!)
        if (_qidx == 1)
        {
            if (scrCoopGetActualRoom() == rm_11_8 && objCoopManager.debug_pending_warp_rm < 0)
            {
                scrCoopAutoTestWriteBarrier(410);
                if (objCoopManager.slot_room[2] == rm_11_8 && objCoopManager.slot_room[3] == rm_16_12 && objCoopManager.slot_room[4] == rm_16_12)
                {
                    if (!instance_exists(objDustboss) && instance_exists(objDUSTBALL) && (_qt mod 15) == 5)
                    {
                        scrCoopAutoTestSpawnProbeGumball(instance_find(objDUSTBALL, 0), 35);
                    }
                    if (instance_exists(objDustboss) && instance_exists(objBossHP) && abs(scrCoopGetBossHpMultiplier() - 1.5) < 0.02)
                    {
                        objCoopManager.boss_sync_tick = 20;
                        var _b15 = objDustboss.coop_base_hp2;
                        if (_b15 > 0 && abs(objBossHP.HpMax - round(_b15 * 1.5)) <= 2)
                        {
                            global.coop_at_cm[10] = _b15;
                            global.coop_at_cm[1] = 1;
                            scrCoopAutoTestWriteBarrier(415);
                        }
                    }
                }
            }
        }
        else if (_qidx == 2)
        {
            if (global.coop_at_cm[11] == 0 && scrCoopAutoTestQuadPeerReached(1, 410) && objCoopManager.slot_room[1] == rm_11_8 && scrCoopGetActualRoom() == rm_16_12 && objCoopManager.debug_pending_warp_rm < 0)
            {
                global.coop_at_cm[11] = 1;
                global.coop_debug_warp_target_name = "rm_11_8";
                scrCoopAutoTestWarpRoom("rm_11_8");
            }
            else if (global.coop_at_cm[11] == 1 && scrCoopGetActualRoom() == rm_11_8 && objCoopManager.debug_pending_warp_rm < 0)
            {
                if (instance_exists(objDustboss) && instance_exists(objBossHP) && abs(scrCoopGetBossHpMultiplier() - 1.5) < 0.02 && objBossHP.HpMax > 0)
                {
                    var _b15_c = round(objBossHP.HpMax / 1.5);
                    if (_b15_c > 0 && abs(objBossHP.HpMax - round(_b15_c * 1.5)) <= 2)
                    {
                        global.coop_at_cm[10] = _b15_c;
                        global.coop_at_cm[1] = 1;
                        scrCoopAutoTestWriteBarrier(415);
                    }
                }
            }
        }
        else
        {
            if (scrCoopGetActualRoom() == rm_16_12 && objCoopManager.debug_pending_warp_rm < 0 && scrCoopAutoTestQuadPeerReached(1, 415) && scrCoopAutoTestQuadPeerReached(2, 415))
            {
                global.coop_at_cm[1] = 1;
                scrCoopAutoTestWriteBarrier(415);
            }
        }
        if ((global.coop_at_cm[1] == 1 && scrCoopAutoTestQuadAllReached(415, 15)) || _qt >= 720)
        {
            if (_qidx == 3)
            {
                global.coop_debug_warp_target_name = "rm_11_8";
                scrCoopAutoTestWarpRoom("rm_11_8");
            }
            global.coop_at_quad_step = 42;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }
    if (_qs == 42)
    {
        // Step 42: P3 joins rm_11_8 mid-fight -> dynamic scaling 1.5x -> 2.0x across P1, P2, P3
        if (_qidx <= 3)
        {
            if (scrCoopGetActualRoom() == rm_11_8 && objCoopManager.debug_pending_warp_rm < 0 && objCoopManager.slot_room[3] == rm_11_8)
            {
                if (_qidx == 1 && (_qt mod 8) == 2)
                {
                    objCoopManager.boss_sync_tick = 20;
                }
                if (instance_exists(objDustboss) && instance_exists(objBossHP) && abs(scrCoopGetBossHpMultiplier() - 2.0) < 0.02)
                {
                    var _b20 = (global.coop_at_cm[10] > 0) ? global.coop_at_cm[10] : round(objBossHP.HpMax / 2.0);
                    if (_qidx == 3 && global.coop_at_cm[10] == 0 && variable_instance_exists(objDustboss, "coop_base_hp2") && objDustboss.coop_base_hp2 > 0)
                    {
                        _b20 = objDustboss.coop_base_hp2;
                        global.coop_at_cm[10] = _b20;
                    }
                    else if (global.coop_at_cm[10] == 0)
                    {
                        global.coop_at_cm[10] = _b20;
                    }
                    if (_b20 > 0 && abs(objBossHP.HpMax - round(_b20 * 2.0)) <= 3)
                    {
                        global.coop_at_cm[2] = 1;
                        scrCoopAutoTestWriteBarrier(420);
                    }
                }
            }
        }
        else
        {
            if (scrCoopGetActualRoom() == rm_16_12 && scrCoopAutoTestQuadAllReached(420, 7))
            {
                global.coop_at_cm[2] = 1;
                scrCoopAutoTestWriteBarrier(420);
            }
        }
        if ((global.coop_at_cm[2] == 1 && scrCoopAutoTestQuadAllReached(420, 15)) || _qt >= 540)
        {
            if (_qidx == 4)
            {
                global.coop_debug_warp_target_name = "rm_11_8";
                scrCoopAutoTestWarpRoom("rm_11_8");
            }
            global.coop_at_quad_step = 43;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }
    if (_qs == 43)
    {
        // Step 43: P4 joins rm_11_8 mid-fight -> dynamic scaling 2.0x -> 2.5x + 4P living barrage cap scrCoopCalcBankkrentMinikrentPairs() == 5
        if (scrCoopGetActualRoom() == rm_11_8 && objCoopManager.debug_pending_warp_rm < 0
            && objCoopManager.slot_room[1] == rm_11_8 && objCoopManager.slot_room[2] == rm_11_8 && objCoopManager.slot_room[3] == rm_11_8 && objCoopManager.slot_room[4] == rm_11_8)
        {
            if (_qidx == 1 && (_qt mod 8) == 2)
            {
                objCoopManager.boss_sync_tick = 20;
            }
            if (instance_exists(objDustboss) && instance_exists(objBossHP) && abs(scrCoopGetBossHpMultiplier() - 2.5) < 0.02)
            {
                var _b25 = (global.coop_at_cm[10] > 0) ? global.coop_at_cm[10] : ((variable_instance_exists(objDustboss, "coop_base_hp2") && objDustboss.coop_base_hp2 > 0) ? objDustboss.coop_base_hp2 : round(objBossHP.HpMax / 2.5));
                if (global.coop_at_cm[10] == 0) { global.coop_at_cm[10] = _b25; }
                if (_b25 > 0 && abs(objBossHP.HpMax - round(_b25 * 2.5)) <= 3)
                {
                    global.coop_at_cm[3] = 1;
                }
            }
            if (scrCoopCountBankkrentLivingPlayers() == 4 && scrCoopCalcBankkrentMinikrentPairs() == 5)
            {
                global.coop_at_cm[5] = 1;
            }
            if (global.coop_at_cm[3] == 1 && global.coop_at_cm[5] == 1)
            {
                scrCoopAutoTestWriteBarrier(430);
            }
        }
        if ((global.coop_at_cm[3] == 1 && global.coop_at_cm[5] == 1 && scrCoopAutoTestQuadAllReached(430, 15)) || _qt >= 540)
        {
            if (_qidx == 4)
            {
                scrCoopAutoTestGotoPlainRoom(rm_16_12, 16, 12, 300, 280);
            }
            global.coop_at_quad_step = 44;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }
    if (_qs == 44)
    {
        // Step 44: P4 leaves rm_11_8 -> dynamic down-scaling 2.5x -> 2.0x across P1, P2, P3
        if (_qidx <= 3)
        {
            if (objCoopManager.slot_room[4] == rm_16_12)
            {
                if (_qidx == 1 && (_qt mod 8) == 2)
                {
                    objCoopManager.boss_sync_tick = 20;
                }
                if (instance_exists(objBossHP) && abs(scrCoopGetBossHpMultiplier() - 2.0) < 0.02 && global.coop_at_cm[10] > 0 && abs(objBossHP.HpMax - round(global.coop_at_cm[10] * 2.0)) <= 3)
                {
                    global.coop_at_cm[4] = 1;
                    scrCoopAutoTestWriteBarrier(440);
                }
            }
        }
        else
        {
            if (scrCoopGetActualRoom() == rm_16_12 && objCoopManager.debug_pending_warp_rm < 0 && scrCoopAutoTestQuadAllReached(440, 7))
            {
                global.coop_at_cm[4] = 1;
                scrCoopAutoTestWriteBarrier(440);
            }
        }
        if ((global.coop_at_cm[4] == 1 && scrCoopAutoTestQuadAllReached(440, 15)) || _qt >= 540)
        {
            if (_qidx == 1 && instance_exists(objDustboss))
            {
                scrCoopExecuteLocalInstantKill();
            }
            var _ok_q4 = (global.coop_at_cm[1] == 1 && global.coop_at_cm[2] == 1 && global.coop_at_cm[3] == 1 && global.coop_at_cm[4] == 1 && global.coop_at_cm[5] == 1);
            var _det_q4 = "m15=" + string(global.coop_at_cm[1])
                + ",m20_up=" + string(global.coop_at_cm[2])
                + ",m25_up=" + string(global.coop_at_cm[3])
                + ",m20_down=" + string(global.coop_at_cm[4])
                + ",barrage4p_5=" + string(global.coop_at_cm[5]);
            scrCoopAutoTestEmitQuadResult("QUAD_04", _ok_q4, _det_q4);
            scrCoopAutoTestWriteBarrier(449);
            global.coop_at_quad_step = 49;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }
    if (_qs == 49)
    {
        if (scrCoopAutoTestQuadAllReached(449, 15) || _qt >= 40)
        {
            global.coop_at_quad_step = 50;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }

    // =========================================================================
    // QUAD_05: Abnormal 18s Heartbeat Timeout Slot Eviction (PID=3 Hole) + Empty-PID Slot Reuse & 4-Peer Roster Consistency
    // =========================================================================
    if (_qs == 50)
    {
        scrCoopAutoTestResetCoreMetrics();
        global.coop_autotest_suppress_all_tx = false;
        scrCoopAutoTestGotoPlainRoom(rm_16_12, 16, 12, 140 + (_qidx * 48), 280);
        global.coop_at_quad_step = 51;
        global.coop_at_core_ticks = 0;
        return 1;
    }
    if (_qs == 51)
    {
        var _all16 = (scrCoopGetActualRoom() == rm_16_12 && objCoopManager.debug_pending_warp_rm < 0 && scrCoopOnlineCount() == 4
            && objCoopManager.slot_room[1] == rm_16_12 && objCoopManager.slot_room[2] == rm_16_12 && objCoopManager.slot_room[3] == rm_16_12 && objCoopManager.slot_room[4] == rm_16_12);
        if (_all16 && global.coop_at_cm[10] == 0)
        {
            global.coop_at_cm[10] = 1;
            scrCoopAutoTestWriteBarrier(510);
        }
        if (global.coop_at_cm[10] == 1 && scrCoopAutoTestQuadAllReached(510, 15))
        {
            global.coop_at_cm[19] = current_time;
            global.coop_at_quad_step = 52;
            global.coop_at_core_ticks = 0;
        }
        else if (_qt >= 480)
        {
            scrCoopAutoTestWriteBarrier(510);
            global.coop_at_cm[19] = current_time;
            global.coop_at_quad_step = 52;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }
    if (_qs == 52)
    {
        // P3 simulates dead/frozen peer (zero TCP/UDP TX without pkt=7) -> Host 18000ms watchdog evicts slot P3 while P2 & P4 stay online!
        if (_qidx == 3)
        {
            global.coop_autotest_suppress_all_tx = true;
            if (scrCoopAutoTestQuadAllReached(520, 11))
            {
                global.coop_autotest_suppress_all_tx = false;
                global.coop_at_cm[1] = 1;
                scrCoopAutoTestWriteBarrier(521);
                global.coop_at_quad_step = 53;
                global.coop_at_core_ticks = 0;
            }
        }
        else
        {
            if (!objCoopManager.slot_active[3] && objCoopManager.slot_active[1] && objCoopManager.slot_active[2] && objCoopManager.slot_active[4]
                && scrCoopOnlineCount() == 3 && objCoopManager.slot_avatar[3] == noone)
            {
                global.coop_at_cm[1] = 1;
                scrCoopAutoTestWriteBarrier(520);
            }
            if (global.coop_at_cm[1] == 1 && scrCoopAutoTestQuadPeerReached(3, 521))
            {
                global.coop_at_quad_step = 53;
                global.coop_at_core_ticks = 0;
            }
        }
        if ((current_time - global.coop_at_cm[19]) >= 28000)
        {
            global.coop_autotest_suppress_all_tx = false;
            scrCoopAutoTestWriteBarrier(521);
            global.coop_at_quad_step = 53;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }
    if (_qs == 53)
    {
        // P3 reconnects via scrCoopStartJoinDirect -> reclaims mid-array hole PID=3 -> all 4 peers verify full Roster & 3 avatars!
        if (_qidx == 3 && _qt == 2)
        {
            global.coop_autotest_suppress_all_tx = false;
            scrCoopStartJoinDirect("127.0.0.1", global.coop_autotest_port, false, "");
        }
        var _pid_match = (global.coop_local_pid == _qidx);
        var _roster4 = (_pid_match && scrCoopOnlineCount() == 4
            && objCoopManager.slot_active[1] && objCoopManager.slot_active[2] && objCoopManager.slot_active[3] && objCoopManager.slot_active[4]
            && objCoopManager.slot_room[1] == rm_16_12 && objCoopManager.slot_room[2] == rm_16_12 && objCoopManager.slot_room[3] == rm_16_12 && objCoopManager.slot_room[4] == rm_16_12
            && scrCoopSameRoomCount() == 3 && instance_number(obj_remote_wum) == 3);
        if (_roster4)
        {
            global.coop_at_cm[2] = 1;
            scrCoopAutoTestWriteBarrier(545);
        }
        if ((global.coop_at_cm[2] == 1 && scrCoopAutoTestQuadAllReached(545, 15)) || _qt >= 600)
        {
            var _ok_q5 = (global.coop_at_cm[1] == 1 && global.coop_at_cm[2] == 1);
            var _det_q5 = "hb_evict_p3=" + string(global.coop_at_cm[1]) + ",reuse_pid3_roster4=" + string(global.coop_at_cm[2]);
            scrCoopAutoTestEmitQuadResult("QUAD_05", _ok_q5, _det_q5);
            scrCoopAutoTestWriteBarrier(549);
            global.coop_at_quad_step = 59;
            global.coop_at_core_ticks = 0;
        }
        return 1;
    }
    if (_qs == 59)
    {
        if (scrCoopAutoTestQuadAllReached(549, 15) || _qt >= 35)
        {
            global.coop_autotest_state = 9;
            global.coop_autotest_wait_ticks = 0;
        }
        return 1;
    }

    return 0;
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
        if (_mode == "QUAD")
        {
            var _qidx_c = global.coop_at_quad_role_idx;
            if (_qidx_c == 1)
            {
                if (global.coop_mode != 1)
                {
                    global.coop_host_port = global.coop_autotest_port;
                    global.coop_autotest_force_lan = true;
                    scrCoopStartHost();
                    scrCoopLog("[AUTOTEST_NET] role=P1 hosting_lan_port=" + string(global.coop_actual_host_port));
                }
                else
                {
                    scrCoopAutoTestWriteBarrier(1);
                    if (objCoopManager.slot_active[2] && objCoopManager.slot_proto_ok[2] && objCoopManager.slot_room[2] >= 0
                        && objCoopManager.slot_active[3] && objCoopManager.slot_proto_ok[3] && objCoopManager.slot_room[3] >= 0
                        && objCoopManager.slot_active[4] && objCoopManager.slot_proto_ok[4] && objCoopManager.slot_room[4] >= 0
                        && scrCoopAutoTestQuadAllReached(5, 14))
                    {
                        global.coop_autotest_wait_ticks += 1;
                        if (global.coop_autotest_wait_ticks >= 12)
                        {
                            scrCoopLog("[AUTOTEST_NET] role=P1 quad_4_of_4_connected");
                            scrCoopAutoTestWriteBarrier(6);
                            global.coop_autotest_cursor = 0;
                            global.coop_autotest_state = 4;
                            global.coop_autotest_wait_ticks = 0;
                            global.coop_autotest_phase_ms = _now;
                        }
                    }
                }
            }
            else
            {
                var _prev_q = _qidx_c - 1;
                if (!scrCoopAutoTestQuadPeerReached(_prev_q, _prev_q))
                {
                    return 1;
                }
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
                else if (objCoopManager.client_tcp_connected && global.coop_local_pid == _qidx_c && objCoopManager.slot_active[1] && objCoopManager.slot_room[1] >= 0)
                {
                    if (_qidx_c == 2 || _qidx_c == 3)
                    {
                        scrCoopAutoTestWriteBarrier(_qidx_c);
                    }
                    if (scrCoopOnlineCount() == 4)
                    {
                        scrCoopAutoTestWriteBarrier(5);
                        if (scrCoopAutoTestQuadPeerReached(1, 6))
                        {
                            scrCoopLog("[AUTOTEST_NET] role=" + _role + " joined_as_P" + string(global.coop_local_pid) + " quad_ready=1");
                            global.coop_autotest_cursor = 0;
                            global.coop_autotest_state = 4;
                            global.coop_autotest_wait_ticks = 0;
                            global.coop_autotest_phase_ms = _now;
                        }
                    }
                }
            }
            return 1;
        }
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
            if (_mode == "CORE" && !global.coop_at_legacy_probe_done)
            {
                if (global.coop_at_legacy_probe_kicked && (global.coop_mode != 2 || (!objCoopManager.client_connecting && !objCoopManager.client_tcp_connected)))
                {
                    global.coop_at_legacy_probe_done = true;
                    global.coop_autotest_wait_ticks = 18;
                    return 1;
                }
                if (global.coop_mode != 2 || (!objCoopManager.client_connecting && !objCoopManager.client_tcp_connected))
                {
                    if (global.coop_autotest_wait_ticks <= 0)
                    {
                        global.coop_at_legacy_probe_active = true;
                        global.coop_join_addr = "127.0.0.1:" + string(global.coop_autotest_port);
                        scrCoopStartJoinDirect("127.0.0.1", global.coop_autotest_port, false, "");
                        global.coop_autotest_wait_ticks = 120;
                    }
                    else
                    {
                        global.coop_autotest_wait_ticks -= 1;
                    }
                }
                return 1;
            }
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
                scrCoopLog("[AUTOTEST_NET] role=CLIENT joined_as_P" + string(global.coop_local_pid) + " host_rm=" + string(objCoopManager.slot_room[1]) + " legacy_kick_254_rx=" + string(global.coop_at_legacy_probe_kicked ? 1 : 0));
                global.coop_autotest_cursor = 0;
                global.coop_autotest_state = 4;
                global.coop_autotest_wait_ticks = 0;
                global.coop_autotest_phase_ms = _now;
            }
        }
        return 1;
    }

    // Phase 4D (PATROL / CORE / QUAD): Write Summary & Exit Process Cleanly
    if (_st == 9)
    {
        global.coop_autotest_wait_ticks += 1;
        var _exit_delay = (_role == "CLIENT") ? 18 : 8;
        if (_mode == "QUAD")
        {
            // Let clients P4->P3->P2 exit slightly before Host P1 so no shutdown disconnect toast fires
            _exit_delay = (global.coop_at_quad_role_idx == 1) ? 26 : (6 + ((5 - global.coop_at_quad_role_idx) * 4));
        }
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

    if (_mode == "QUAD" && _st >= 4 && _st < 9)
    {
        return scrCoopAutoTestTickQuadMode();
    }

    if (_mode == "CORE" && _st >= 4 && _st < 9)
    {
        return scrCoopAutoTestTickCoreMode();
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
