function scrCoopFormatLogLine(arg0)
{
    var rname = "unknown";
    if (room >= 0 && room_exists(room))
    {
        rname = room_get_name(room);
    }
    var role_tag = "OFFLINE";
    if (variable_global_exists("coop_mode"))
    {
        if (global.coop_mode == 1)
        {
            role_tag = "HOST:P1";
        }
        else if (global.coop_mode == 2)
        {
            if (variable_global_exists("coop_local_pid") && global.coop_local_pid >= 2)
            {
                role_tag = "CLIENT:P" + string(global.coop_local_pid);
            }
            else
            {
                role_tag = "JOINING";
            }
        }
    }
    var inst_tag = variable_global_exists("coop_inst_tag") ? string(global.coop_inst_tag) : "I0000";
    var save_tag = variable_global_exists("save_file") ? string(global.save_file) : "?";
    return "[t=" + string(current_time) + "ms | " + role_tag + " | " + inst_tag + " | save=" + save_tag + " | rm=" + string(room) + "(" + rname + ")] " + string(arg0);
}

function scrCoopGetEffectiveLogLevel()
{
    var lvl = 1;
    if (variable_global_exists("coop_log_level"))
    {
        lvl = global.coop_log_level;
    }
    if (lvl < 2 && scrCoopIsDebugHotkeysAllowed() && variable_global_exists("coop_debug_hotkeys") && global.coop_debug_hotkeys)
    {
        lvl = 2;
    }
    return lvl;
}

function scrCoopClassifyLogLevel(arg0)
{
    var s = string(arg0);
    if (string_pos("[UNHANDLED_EXCEPTION]", s) == 1 || string_pos("[ERROR]", s) == 1)
    {
        return 0;
    }
    if (string_pos("[Host]", s) == 1 || string_pos("[Join]", s) == 1 || string_pos("[Client]", s) == 1 || string_pos("[Coop]", s) == 1 || string_pos("[Steam]", s) == 1 || string_pos("[AUTOTEST_", s) == 1)
    {
        return 1;
    }
    return 2;
}

function scrCoopLogLevel(arg0, arg1)
{
    var req_lvl = arg1;
    var eff_lvl = scrCoopGetEffectiveLogLevel();
    if (req_lvl > eff_lvl)
    {
        return 0;
    }
    var line = scrCoopFormatLogLine(arg0);
    if (eff_lvl >= 2)
    {
        var log_name = "coop_debug_boot.log";
        if (variable_global_exists("coop_log_file") && string_length(global.coop_log_file) > 0)
        {
            log_name = global.coop_log_file;
        }
        var f = file_text_open_append(log_name);
        if (f >= 0)
        {
            file_text_write_string(f, line);
            file_text_writeln(f);
            file_text_close(f);
        }
        if (log_name != "coop_debug.log")
        {
            var fm = file_text_open_append("coop_debug.log");
            if (fm >= 0)
            {
                file_text_write_string(fm, line);
                file_text_writeln(fm);
                file_text_close(fm);
            }
        }
        if (variable_global_exists("coop_mode") && global.coop_mode == 2 && (!variable_global_exists("coop_local_pid") || global.coop_local_pid == 0))
        {
            if (!variable_global_exists("coop_join_log_cache"))
            {
                global.coop_join_log_cache = "";
            }
            if (string_length(global.coop_join_log_cache) < 16384)
            {
                global.coop_join_log_cache += line + "\n";
            }
        }
    }
    else
    {
        var fm_rel = file_text_open_append("coop_debug.log");
        if (fm_rel >= 0)
        {
            file_text_write_string(fm_rel, line);
            file_text_writeln(fm_rel);
            file_text_close(fm_rel);
        }
    }
    return 1;
}

function scrCoopLog(arg0)
{
    return scrCoopLogLevel(arg0, scrCoopClassifyLogLevel(arg0));
}

function scrCoopLogThrottled(arg0, arg1)
{
    if (scrCoopGetEffectiveLogLevel() < 2)
    {
        return 0;
    }
    var tkey = string(arg0);
    if (instance_exists(objCoopManager))
    {
        if (objCoopManager.diag_drop_last_key == tkey && (current_time - objCoopManager.diag_drop_last_ms) < 3000)
        {
            return 0;
        }
        objCoopManager.diag_drop_last_key = tkey;
        objCoopManager.diag_drop_last_ms = current_time;
    }
    scrCoopLogLevel(arg1, 2);
    return 1;
}

function scrCoopSwitchRoleLog(arg0, arg1)
{
    var rmode = arg0;
    var rpid = arg1;
    var inst_tag = variable_global_exists("coop_inst_tag") ? string(global.coop_inst_tag) : "I0000";
    var verbose_on = (scrCoopGetEffectiveLogLevel() >= 2);
    if (rmode == 1)
    {
        global.coop_log_file = "coop_debug_P1_host.log";
        if (verbose_on)
        {
            var fh = file_text_open_write(global.coop_log_file);
            if (fh >= 0)
            {
                file_text_write_string(fh, "=== Wuppo Coop HOST (P1) Session Log [inst=" + inst_tag + "] ===");
                file_text_writeln(fh);
                file_text_write_string(fh, "actual_log_dir=%LOCALAPPDATA%\\Wuppo\\ | port=" + string(global.coop_host_port) + " | boss_scale=" + string(global.coop_boss_scale_mode));
                file_text_writeln(fh);
                file_text_close(fh);
            }
        }
    }
    else if (rmode == 2 && rpid == 0)
    {
        global.coop_log_file = "coop_debug_client_join.log";
        global.coop_join_log_cache = "";
    }
    else if (rmode == 2 && rpid >= 2)
    {
        global.coop_log_file = "coop_debug_P" + string(rpid) + "_client.log";
        if (verbose_on)
        {
            var _append_reconn = (variable_global_exists("coop_autotest_active") && global.coop_autotest_active && file_exists(global.coop_log_file));
            var fc = _append_reconn ? file_text_open_append(global.coop_log_file) : file_text_open_write(global.coop_log_file);
            if (fc >= 0)
            {
                file_text_write_string(fc, "=== Wuppo Coop CLIENT (P" + string(rpid) + ") Session Log [inst=" + inst_tag + "] ===");
                file_text_writeln(fc);
                file_text_write_string(fc, "actual_log_dir=%LOCALAPPDATA%\\Wuppo\\ | join_addr=" + string(global.coop_join_addr));
                file_text_writeln(fc);
                if (variable_global_exists("coop_join_log_cache") && string_length(global.coop_join_log_cache) > 0)
                {
                    file_text_write_string(fc, global.coop_join_log_cache);
                }
                file_text_close(fc);
            }
        }
        global.coop_join_log_cache = "";
    }
}

function scrCoopOnException(arg0)
{
    if (!variable_global_exists("coop_ar_exc_cnt"))
    {
        global.coop_ar_exc_cnt = 0;
    }
    global.coop_ar_exc_cnt += 1;
    var ex = arg0;
    var msg = "[UNHANDLED_EXCEPTION] ";
    if (is_struct(ex))
    {
        if (variable_struct_exists(ex, "message")) { msg += "msg=" + string(ex.message) + " | "; }
        if (variable_struct_exists(ex, "script")) { msg += "script=" + string(ex.script) + " | "; }
        if (variable_struct_exists(ex, "line")) { msg += "line=" + string(ex.line) + " | "; }
        if (variable_struct_exists(ex, "longMessage")) { msg += "long=" + string(ex.longMessage) + " | "; }
        if (variable_struct_exists(ex, "stacktrace")) { msg += "stack=" + string(ex.stacktrace); }
    }
    else
    {
        msg += string(ex);
    }
    scrCoopLogLevel(msg, 0);
    return 0;
}

function scrCoopBootLogInit()
{
    var _inst_num = ((floor(date_current_datetime() * 86400000) + current_time) mod 9000) + 1000;
    if (_inst_num < 1000) { _inst_num += 9000; }
    global.coop_inst_tag = "I" + string(_inst_num);
    global.coop_log_file = "coop_debug_boot.log";
    global.coop_join_log_cache = "";
    global.coop_debug_hotkeys = false;
    global.coop_log_level = 1;
    global.coop_last_pkt11_tx_bytes = 0;
    global.coop_last_pkt11_rx_bytes = 0;

    if (file_exists("coop_debug.log"))
    {
        var _rot_buf = buffer_load("coop_debug.log");
        if (_rot_buf >= 0)
        {
            var _rot_sz = buffer_get_size(_rot_buf);
            buffer_delete(_rot_buf);
            if (_rot_sz > 524288)
            {
                if (file_exists("coop_debug.prev.log"))
                {
                    file_delete("coop_debug.prev.log");
                }
                file_copy("coop_debug.log", "coop_debug.prev.log");
                file_delete("coop_debug.log");
                scrCoopLogLevel("[Coop] Rotated oversized coop_debug.log (" + string(_rot_sz) + " bytes) -> coop_debug.prev.log", 1);
            }
        }
    }

    gml_release_mode(false);
    exception_unhandled_handler(scrCoopOnException);
}

function scrCoopShowNetToast(arg0, arg1)
{
    var tmsg = string(arg0);
    var tkind = arg1;
    if (string_length(tmsg) <= 0 || !instance_exists(objCoopManager))
    {
        return 0;
    }
    objCoopManager.net_toast_msg = tmsg;
    objCoopManager.net_toast_kind = tkind;
    objCoopManager.net_toast_timer = 195;
    return 1;
}

function scrCoopIsChinese()
{
    if (variable_global_exists("language"))
    {
        if (global.language == "CHI" || global.language == "CHIwg" || global.language == "TRA")
        {
            return true;
        }
    }
    return false;
}

function scrCoopZeroUnfocusedInput()
{
    if (variable_global_exists("coop_autotest_patrol_active") && global.coop_autotest_patrol_active)
    {
        return 0;
    }
    if (variable_global_exists("coop_mode") && global.coop_mode != 0 && !window_has_focus())
    {
        global.pressL = false;
        global.pressR = false;
        global.pressU = false;
        global.pressD = false;
        global.holdL = false;
        global.holdR = false;
        global.holdU = false;
        global.holdD = false;
        global.pressJump = false;
        global.holdJump = false;
        global.CursorClick = false;
        global.CursorHold = false;
        global.CursorRelease = false;
        global.TalkTrigger = false;
        global.TalkTriggerHold = false;
        global.ActionWhistle = false;
        global.ActionWhistleHold = false;
        global.pressMenu = false;
        global.pressPause = false;
        global.pressCancelMenu = false;
        global.menu_up = false;
        global.menu_down = false;
        global.menu_left = false;
        global.menu_right = false;
        global.menu_up_hold = false;
        global.menu_down_hold = false;
        global.menu_left_hold = false;
        global.menu_right_hold = false;
        global.menu_select = false;
        global.menu_select_hold = false;
    }
}

function scrCoopText(arg0, arg1)
{
    if (scrCoopIsChinese())
    {
        return arg0;
    }
    return arg1;
}

function scrCoopLabel()
{
    return scrCoopText("在线联机", "Online Co-op");
}

function scrCoopDrawText(arg0, arg1, arg2, arg3, arg4, arg5)
{
    var tx = arg0;
    var ty = arg1;
    var tstr = string(arg2);
    var thalign = arg3;
    var tcol = arg4;
    var tscale = arg5;
    var is_small = 0;
    if (tscale < 0.85)
    {
        is_small = 1;
    }
    draw_set_halign(thalign);
    draw_set_valign(fa_top);
    draw_set_kolor_optimalised(tcol);
    draw_set_alpha_optimalised(1);
    if (is_small)
    {
        draw_set_font(global.font_small_n_white);
    }
    else
    {
        draw_set_font(global.font_main_n_white);
    }
    if (scrUTR_available())
    {
        draw_text_utr(tx, ty, tstr, thalign, fa_top, tcol, is_small);
        if (instance_exists(objLightNshader))
        {
            if (objLightNshader.utr_list_length >= 0)
            {
                objLightNshader.utr_scaleMultiplier[objLightNshader.utr_list_length] = tscale;
            }
        }
    }
    else
    {
        draw_text(tx, ty, string_hash_to_newline(tstr));
    }
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_kolor_optimalised(16777215);
}

function scrCoopGetColorValue(arg0)
{
    switch (arg0)
    {
        case 1:
            return make_colour_rgb(105, 215, 255);
        case 2:
            return make_colour_rgb(255, 145, 195);
        case 3:
            return make_colour_rgb(125, 245, 175);
        case 4:
            return make_colour_rgb(255, 240, 110);
        case 5:
            return make_colour_rgb(195, 155, 255);
        case 6:
            return make_colour_rgb(255, 160, 105);
        default:
            return 16777215;
    }
}

function scrCoopGetColorName(arg0)
{
    switch (arg0)
    {
        case 1:
            return scrCoopText("天蓝", "Sky Blue");
        case 2:
            return scrCoopText("樱粉", "Sakura Pink");
        case 3:
            return scrCoopText("薄荷绿", "Mint Green");
        case 4:
            return scrCoopText("柠檬黄", "Lemon");
        case 5:
            return scrCoopText("薰衣草紫", "Lavender");
        case 6:
            return scrCoopText("珊瑚橙", "Coral");
        default:
            return scrCoopText("原版默认", "Default");
    }
}

function scrCoopDefaultSlotColorIdx(arg0)
{
    switch (round(arg0))
    {
        case 1:
            return 3;
        case 2:
            return 2;
        case 3:
            return 1;
        case 4:
            return 4;
        default:
            return 1;
    }
}

function scrCoopResolveSlotColorIdx(arg0)
{
    var target_pid = clamp(round(arg0), 1, 4);
    if (!instance_exists(objCoopManager) || !variable_global_exists("coop_mode") || global.coop_mode == 0)
    {
        if (variable_global_exists("coop_color_idx") && global.coop_color_idx > 0)
        {
            return clamp(round(global.coop_color_idx), 1, 6);
        }
        return scrCoopDefaultSlotColorIdx(target_pid);
    }

    var used;
    for (var u = 0; u <= 6; u += 1)
    {
        used[u] = false;
    }

    var fallback_order;
    fallback_order[0] = 3;
    fallback_order[1] = 2;
    fallback_order[2] = 1;
    fallback_order[3] = 4;
    fallback_order[4] = 5;
    fallback_order[5] = 6;

    for (var s = 1; s <= target_pid; s += 1)
    {
        var s_active = (s == 1 || s == target_pid || objCoopManager.slot_active[s]);
        if (!s_active)
        {
            continue;
        }
        var raw_c = 0;
        if (s == global.coop_local_pid && variable_global_exists("coop_color_idx"))
        {
            raw_c = clamp(round(global.coop_color_idx), 0, 6);
        }
        else
        {
            raw_c = clamp(round(objCoopManager.slot_color_idx[s]), 0, 6);
        }

        var def_c = scrCoopDefaultSlotColorIdx(s);
        var pick = (raw_c > 0) ? raw_c : def_c;
        if (used[pick])
        {
            if (!used[def_c])
            {
                pick = def_c;
            }
            else
            {
                for (var fi = 0; fi < 6; fi += 1)
                {
                    var cand = fallback_order[fi];
                    if (!used[cand])
                    {
                        pick = cand;
                        break;
                    }
                }
            }
        }
        used[pick] = true;
        if (s == target_pid)
        {
            return pick;
        }
    }
    return scrCoopDefaultSlotColorIdx(target_pid);
}

function scrCoopGetPlayerHudColor(arg0)
{
    return scrCoopGetColorValue(scrCoopResolveSlotColorIdx(arg0));
}

function scrCoopGetBossScaleName(arg0)
{
    switch (arg0)
    {
        case 0:
            return scrCoopText("关闭 1.0x", "Off 1.0x");
        case 2:
            return scrCoopText("高难 每人+1.0x", "Hard +1.0x/P");
        default:
            return scrCoopText("标准 每人+0.5x", "Auto +0.5x/P");
    }
}

function scrCoopConfigPath()
{
    if (!directory_exists(working_directory + "savedata"))
    {
        directory_create(working_directory + "savedata");
    }
    return working_directory + "savedata\\coop_config.ini";
}

function scrCoopGetActiveHostPort()
{
    if (variable_global_exists("coop_mode") && global.coop_mode == 1 && variable_global_exists("coop_actual_host_port") && global.coop_actual_host_port >= 1024)
    {
        return global.coop_actual_host_port;
    }
    return global.coop_host_port;
}

function scrCoopLoadConfig()
{
    global.coop_nickname = "Wum";
    global.coop_host_port = 25777;
    global.coop_actual_host_port = 25777;
    global.coop_join_addr = "127.0.0.1:25777";
    global.coop_color_idx = 0;
    global.coop_boss_scale_mode = 1;
    global.coop_steam_public = false;
    global.coop_nick_customized = false;
    var _allow_dbg_hk = scrCoopIsDebugHotkeysAllowed();
    global.coop_debug_hotkeys = _allow_dbg_hk;
    if (!variable_global_exists("coop_log_level"))
    {
        global.coop_log_level = 1;
    }

    var cfg = scrCoopConfigPath();
    if (!file_exists(cfg))
    {
        var alt_cfg = program_directory + "coop_config.ini";
        if (file_exists(alt_cfg))
        {
            cfg = alt_cfg;
        }
    }
    if (file_exists(cfg))
    {
        ini_open(cfg);
        global.coop_nickname = ini_read_string("coop", "nickname", "Wum");
        global.coop_host_port = round(real(ini_read_real("coop", "host_port", 25777)));
        global.coop_join_addr = ini_read_string("coop", "join_address", "127.0.0.1:25777");
        global.coop_color_idx = clamp(round(real(ini_read_real("coop", "color_index", 0))), 0, 6);
        global.coop_boss_scale_mode = clamp(round(real(ini_read_real("coop", "boss_hp_scale", 1))), 0, 2);
        global.coop_steam_public = (round(real(ini_read_real("coop", "steam_public", 0))) != 0);
        global.coop_nick_customized = (round(real(ini_read_real("coop", "nick_custom", 0))) != 0);
        if (_allow_dbg_hk)
        {
            global.coop_debug_hotkeys = (round(real(ini_read_real("coop", "debug_hotkeys_dev", 1))) != 0);
        }
        else
        {
            global.coop_debug_hotkeys = false;
        }
        global.coop_log_level = clamp(round(real(ini_read_real("coop", "log_level", 1))), 0, 2);
        ini_close();
    }
    if (!global.coop_nick_customized && string_length(global.coop_nickname) > 0 && global.coop_nickname != "Wum")
    {
        global.coop_nick_customized = true;
    }
    if (string_length(global.coop_nickname) <= 0)
    {
        global.coop_nickname = "Wum";
    }
    if (string_length(global.coop_nickname) > 14)
    {
        global.coop_nickname = string_copy(global.coop_nickname, 1, 14);
    }
    if (global.coop_host_port < 1024 || global.coop_host_port > 65530)
    {
        global.coop_host_port = 25777;
    }
    global.coop_actual_host_port = global.coop_host_port;
    if (string_length(global.coop_join_addr) <= 0)
    {
        global.coop_join_addr = "127.0.0.1:" + string(global.coop_host_port);
    }
}

function scrCoopSaveConfig()
{
    if (variable_global_exists("coop_autotest_active") && global.coop_autotest_active)
    {
        return 0;
    }
    var cfg = scrCoopConfigPath();
    ini_open(cfg);
    ini_write_string("coop", "nickname", global.coop_nickname);
    ini_write_real("coop", "host_port", global.coop_host_port);
    ini_write_string("coop", "join_address", global.coop_join_addr);
    ini_write_real("coop", "color_index", global.coop_color_idx);
    ini_write_real("coop", "boss_hp_scale", global.coop_boss_scale_mode);
    ini_write_real("coop", "steam_public", (variable_global_exists("coop_steam_public") && global.coop_steam_public) ? 1 : 0);
    ini_write_real("coop", "nick_custom", (variable_global_exists("coop_nick_customized") && global.coop_nick_customized) ? 1 : 0);
    if (scrCoopIsDebugHotkeysAllowed())
    {
        ini_write_real("coop", "debug_hotkeys_dev", (variable_global_exists("coop_debug_hotkeys") && global.coop_debug_hotkeys) ? 1 : 0);
    }
    ini_write_real("coop", "log_level", variable_global_exists("coop_log_level") ? clamp(round(global.coop_log_level), 0, 2) : 1);
    ini_close();
}

function scrCoopIsInTitleScreen()
{
    if (room == rm_startgame)
    {
        return true;
    }
    if (instance_exists(objTitleScreen) || instance_exists(objBossModeTitleScreenIntro))
    {
        return true;
    }
    return false;
}

function scrCoopIsGameFrozenByPause()
{
    if (room == rm_pause)
    {
        return true;
    }
    if (instance_exists(objPause))
    {
        if (!variable_instance_exists(objPause, "coop_live_pause") || !objPause.coop_live_pause)
        {
            return true;
        }
    }
    return false;
}

function scrCoopIsMenuHidingDialogue()
{
    if (scrCoopIsInTitleScreen())
    {
        return false;
    }
    if (instance_exists(objPause) || instance_exists(objCoopMenu) || instance_exists(objPauseGameWindow) || instance_exists(objOptionsDE) || instance_exists(objOptionsDE_binding) || instance_exists(objINVoptions) || instance_exists(objProgressWindow))
    {
        return true;
    }
    return false;
}

function scrCoopIsDialogueInputBlocked()
{
    if (scrCoopIsMenuHidingDialogue())
    {
        return true;
    }
    if (instance_exists(objCoopManager) && objCoopManager.dialogue_block_cd > 0)
    {
        return true;
    }
    return false;
}

function scrCoopGetActualRoom()
{
    if (scrCoopIsInTitleScreen())
    {
        return -1;
    }
    if (room == rm_pause)
    {
        if (instance_exists(objPause))
        {
            return objPause.PREV_ROOM;
        }
        return global.coop_last_world_room;
    }
    global.coop_last_world_room = room;
    return room;
}

function scrCoopRoomLabel(arg0)
{
    if (arg0 < 0)
    {
        return scrCoopText("主菜单", "Title");
    }
    if (room_exists(arg0))
    {
        return room_get_name(arg0);
    }
    return "rm#" + string(arg0);
}

function scrCoopEnsureAvatar(arg0)
{
    var pid = arg0;
    if (pid <= 0 || pid > 4 || pid == global.coop_local_pid)
    {
        return noone;
    }
    with (objCoopManager)
    {
        var cur_av = slot_avatar[pid];
        if (cur_av != noone && cur_av > 0 && instance_exists(cur_av))
        {
            return cur_av;
        }
        var av = instance_create_depth(-9999, -9999, 1, obj_remote_wum);
        av.remote_pid = pid;
        slot_avatar[pid] = av;
        return av;
    }
    return noone;
}

function scrCoopClearSlot(arg0)
{
    var pid = arg0;
    with (objCoopManager)
    {
        if (slot_tcp_sock[pid] >= 0)
        {
            network_destroy(slot_tcp_sock[pid]);
            slot_tcp_sock[pid] = -1;
        }
        var cur_av = slot_avatar[pid];
        if (cur_av != noone && cur_av > 0 && instance_exists(cur_av))
        {
            with (cur_av)
            {
                instance_destroy();
            }
        }
        slot_avatar[pid] = noone;
        slot_active[pid] = false;
        slot_proto_ok[pid] = false;
        slot_name[pid] = "P" + string(pid);
        slot_color_idx[pid] = 0;
        slot_room[pid] = -1;
        slot_room_seq[pid] = 0;
        enemy_rx_seq[pid] = 0;
        boss_rx_seq[pid] = 0;
        slot_dead[pid] = false;
        slot_in_boss[pid] = false;
        slot_boss_ready[pid] = true;
        slot_ping[pid] = 0;
        slot_udp_ip[pid] = "";
        slot_udp_port[pid] = -1;
        slot_udp_verified[pid] = false;
        slot_udp_watchdog[pid] = 0;
        slot_token[pid] = 0;
        slot_last_seq[pid] = 0;
        slot_last_seen[pid] = current_time;
    }
}

function scrCoopOnlineCount()
{
    var cnt = 0;
    with (objCoopManager)
    {
        for (var i = 1; i <= 4; i += 1)
        {
            if (slot_active[i])
            {
                cnt += 1;
            }
        }
    }
    return cnt;
}

function scrCoopSameRoomCount()
{
    var my_rm = scrCoopGetActualRoom();
    if (my_rm < 0)
    {
        return 0;
    }
    var cnt = 0;
    with (objCoopManager)
    {
        for (var i = 1; i <= 4; i += 1)
        {
            if (slot_active[i] && i != global.coop_local_pid)
            {
                if (slot_room[i] == my_rm)
                {
                    cnt += 1;
                }
            }
        }
    }
    return cnt;
}

function scrCoopSteamIsReady()
{
    return (wuppo_steam_is_ready() > 0.5);
}

function scrCoopSyncSteamAutoNickname()
{
    if (!instance_exists(objCoopManager))
    {
        return 0;
    }
    if (objCoopManager.steam_auto_nick_done || !scrCoopSteamIsReady())
    {
        return 0;
    }
    objCoopManager.steam_auto_nick_done = true;
    if (!variable_global_exists("coop_nick_customized") || !global.coop_nick_customized)
    {
        if (!variable_global_exists("coop_nickname") || global.coop_nickname == "Wum" || string_length(global.coop_nickname) <= 0)
        {
            var raw_sn = wuppo_steam_get_persona_name();
            var clean_sn = scrCoopFilterChars(raw_sn, 2);
            if (string_length(clean_sn) > 14)
            {
                clean_sn = string_copy(clean_sn, 1, 14);
            }
            if (string_length(clean_sn) > 0)
            {
                global.coop_nickname = clean_sn;
                scrCoopLog("[Steam] Auto-filled default nickname from Steam: " + clean_sn);
            }
        }
    }
    return 1;
}

function scrCoopFormatSteamError(arg0)
{
    var ek = string(arg0);
    if (ek == "self_lobby")
    {
        return scrCoopText("不能加入同账号 Steam 房，本机双开请用 IP 直连", "Cannot join own Steam lobby (use 127.0.0.1 for dual-box)");
    }
    if (ek == "lobby_full")
    {
        return scrCoopText("房间人数已满 4/4", "Lobby is full (4/4)");
    }
    if (ek == "lobby_not_found")
    {
        return scrCoopText("房间已关闭或不存在", "Lobby closed or not found");
    }
    if (ek == "steam_offline")
    {
        return scrCoopText("Steam 未登录或离线", "Steam is offline");
    }
    if (ek == "invalid_lobby_id")
    {
        return scrCoopText("无效的房间号或邀请链接", "Invalid Lobby ID or link");
    }
    if (string_length(ek) <= 0)
    {
        return scrCoopText("加入房间失败", "Failed to join lobby");
    }
    return scrCoopText("加入房间失败: " + ek, "Join failed: " + ek);
}

function scrCoopIsSteamLobbyTargetStr(arg0)
{
    var s = string_replace_all(string(arg0), " ", "");
    var slen = string_length(s);
    if (slen <= 0)
    {
        return false;
    }
    if (string_pos("steam://", s) == 1 || string_pos("joinlobby/", s) > 0 || string_pos("+connect_lobby", s) > 0)
    {
        return true;
    }
    if (slen >= 15 && slen <= 22 && string_digits(s) == s)
    {
        return true;
    }
    return false;
}

function scrCoopTriggerSteamInvite()
{
    if (!scrCoopSteamIsReady())
    {
        global.coop_status_msg = scrCoopText("未检测到 Steam 登录", "Steam is offline");
        scrSound(1);
        return 0;
    }
    if (global.coop_mode == 1 && (!variable_global_exists("coop_steam_transport") || !global.coop_steam_transport))
    {
        global.coop_status_msg = scrCoopText("当前为端口直连，点【重开房间】可重试 Steam 建房", "Direct port mode - Click Re-Host to retry Steam Lobby");
        scrSound(1);
        return 0;
    }
    var lid = wuppo_steam_get_lobby_id_str();
    if (string_length(lid) <= 0)
    {
        global.coop_status_msg = scrCoopText("房间创建中，请稍候", "Lobby creating, please wait");
        scrSound(1);
        return 0;
    }
    var jlink = wuppo_steam_get_join_link();
    if (string_length(jlink) > 0)
    {
        clipboard_set_text(jlink);
    }
    var ov_rc = round(wuppo_steam_open_invite_dialog());
    if (ov_rc == 1)
    {
        global.coop_status_msg = scrCoopText("已打开 Steam 好友邀请", "Steam Invite opened");
        scrCoopShowNetToast(scrCoopText("已打开 Steam 好友邀请", "Steam Invite opened"), 0);
    }
    else
    {
        global.coop_status_msg = scrCoopText("Steam 覆盖未开启，已复制进房链接", "Overlay disabled - Join link copied");
        scrCoopShowNetToast(scrCoopText("已复制进房链接", "Copied Steam join link"), 0);
    }
    scrSound(3);
    return 1;
}

function scrCoopSteamTick()
{
    if (global.coop_mode == 0 && (!variable_global_exists("coop_steam_joining") || !global.coop_steam_joining) && !instance_exists(objCoopMenu))
    {
        if (instance_exists(objCoopManager))
        {
            objCoopManager.steam_idle_poll_tick += 1;
            if (objCoopManager.steam_idle_poll_tick < 15)
            {
                return 0;
            }
            objCoopManager.steam_idle_poll_tick = 0;
        }
    }
    else if (instance_exists(objCoopManager))
    {
        objCoopManager.steam_idle_poll_tick = 0;
    }

    wuppo_steam_poll();
    scrCoopSyncSteamAutoNickname();

    if (global.coop_mode == 1 && variable_global_exists("coop_steam_transport") && global.coop_steam_transport && !host_steam_lobby_announced)
    {
        if (steam_host_timer > 0)
        {
            steam_host_timer -= 1;
        }
        var hst = round(wuppo_steam_get_host_state());
        var hlid = wuppo_steam_get_lobby_id_str();
        if (hst == 2 && string_length(hlid) > 0)
        {
            host_steam_lobby_announced = true;
            var act_p = scrCoopGetActiveHostPort();
            wuppo_steam_host_update_meta(scrCoopOnlineCount(), global.coop_steam_public ? 1 : 0, global.coop_nickname);
            var vis_lbl = global.coop_steam_public ? scrCoopText("公开大厅", "Public") : scrCoopText("仅好友", "Friends");
            global.coop_status_msg = scrCoopText("房间已创建 · 端口 " + string(act_p) + " · " + vis_lbl, "Lobby Ready :" + string(act_p) + " - " + vis_lbl);
            if (act_p != global.coop_host_port)
            {
                scrCoopShowNetToast(scrCoopText("房间已创建 · 自动切换至端口 " + string(act_p), "Lobby Ready · Port " + string(act_p)), 0);
            }
            else
            {
                scrCoopShowNetToast(scrCoopText("房间已创建", "Lobby Ready"), 0);
            }
            scrCoopLog("[Steam] Host lobby ready: id=" + hlid + " port=" + string(act_p) + " public=" + string(global.coop_steam_public));
        }
        else if (hst < 0 || steam_host_timer <= 0)
        {
            var herr = wuppo_steam_get_last_error();
            wuppo_steam_leave();
            global.coop_steam_transport = false;
            host_steam_lobby_announced = true;
            steam_host_timer = 0;
            var fb_port = scrCoopGetActiveHostPort();
            var fb_msg = scrCoopText("Steam 建房超时，已降级为端口 " + string(fb_port) + " 直连", "Steam Lobby failed, fallback to :" + string(fb_port) + " direct");
            global.coop_status_msg = fb_msg;
            scrCoopShowNetToast(fb_msg, 1);
            scrCoopLogLevel("[Steam] CreateLobby failed/timed out (hst=" + string(hst) + " err=" + string(herr) + ") -> fallback to direct port " + string(fb_port), 1);
        }
    }

    if (room != rm_startgame)
    {
        var inv_raw = wuppo_steam_pop_invite();
        if (string_length(inv_raw) > 0)
        {
            var bar = string_pos("|", inv_raw);
            var inv_lob = (bar > 1) ? string_copy(inv_raw, 1, bar - 1) : inv_raw;
            var inv_from = (bar > 0 && bar < string_length(inv_raw)) ? string_copy(inv_raw, bar + 1, string_length(inv_raw) - bar) : "";
            var cur_lid = wuppo_steam_get_lobby_id_str();
            if (global.coop_mode != 0 && string_length(cur_lid) > 0 && cur_lid == inv_lob)
            {
                scrCoopShowNetToast(scrCoopText("你当前已在该 Steam 房间中", "Already in this Steam lobby"), 0);
            }
            else if (global.coop_mode != 0)
            {
                var busy_inv_msg = scrCoopText("当前已在联机房间中，请先断开连接再接受新邀请", "Already in a co-op room - Disconnect before joining another");
                global.coop_status_msg = busy_inv_msg;
                scrCoopShowNetToast(busy_inv_msg, 1);
                scrCoopLog("[Steam] Ignored external invite lobby=" + inv_lob + " while active in coop_mode=" + string(global.coop_mode));
            }
            else if (string_length(inv_lob) > 0)
            {
                var who_lbl = (string_length(inv_from) > 0) ? inv_from : "Steam";
                scrCoopLog("[Steam] Accepted Steam invite/join: lobby=" + inv_lob + " from=" + who_lbl);
                scrCoopJoinSteamLobby(inv_lob, who_lbl);
            }
        }
    }

    if (variable_global_exists("coop_steam_joining") && global.coop_steam_joining)
    {
        steam_join_timer -= 1;
        var jst = round(wuppo_steam_get_join_state());
        if (jst == 2)
        {
            var pport = round(wuppo_steam_get_client_proxy_port());
            var jlbl = variable_global_exists("coop_steam_join_label") ? global.coop_steam_join_label : "Steam";
            global.coop_steam_joining = false;
            scrCoopLog("[Steam] Joined lobby=" + wuppo_steam_get_lobby_id_str() + " -> loopback bridge 127.0.0.1:" + string(pport));
            scrCoopStartJoinDirect("127.0.0.1", pport, true, jlbl);
        }
        else if (jst < 0 || steam_join_timer <= 0)
        {
            var ecode = (jst < 0) ? wuppo_steam_get_last_error() : "lobby_timeout";
            var emsg = (ecode == "lobby_timeout") ? scrCoopText("加入 Steam 大厅超时，请重试", "Joining Steam lobby timed out") : scrCoopFormatSteamError(ecode);
            scrCoopDisconnectExt(emsg, false);
            scrCoopShowNetToast(emsg, 1);
        }
    }
    return 1;
}

function scrCoopDisconnect(arg0)
{
    return scrCoopDisconnectExt(arg0, false);
}

function scrCoopDisconnectExt(arg0, arg1)
{
    var msg = string(arg0);
    var keep_steam = arg1;
    with (objCoopManager)
    {
        if (global.coop_mode == 1)
        {
            for (var i = 2; i <= 4; i += 1)
            {
                if (slot_active[i] && slot_tcp_sock[i] >= 0)
                {
                    buffer_seek(tx_buf, buffer_seek_start, 0);
                    buffer_write(tx_buf, buffer_u16, 22352);
                    buffer_write(tx_buf, buffer_u8, 7);
                    buffer_write(tx_buf, buffer_u8, 1);
                    network_send_packet(slot_tcp_sock[i], tx_buf, buffer_tell(tx_buf));
                }
            }
        }
        else if (global.coop_mode == 2 && tcp_client >= 0 && client_tcp_connected)
        {
            buffer_seek(tx_buf, buffer_seek_start, 0);
            buffer_write(tx_buf, buffer_u16, 22352);
            buffer_write(tx_buf, buffer_u8, 7);
            buffer_write(tx_buf, buffer_u8, global.coop_local_pid);
            network_send_packet(tcp_client, tx_buf, buffer_tell(tx_buf));
        }

        if (!keep_steam && variable_global_exists("coop_steam_transport") && (global.coop_steam_transport || global.coop_steam_joining))
        {
            wuppo_steam_poll();
        }

        for (var i = 1; i <= 4; i += 1)
        {
            scrCoopClearSlot(i);
        }
        if (tcp_server >= 0)
        {
            network_destroy(tcp_server);
            tcp_server = -1;
        }
        if (tcp_client >= 0)
        {
            network_destroy(tcp_client);
            tcp_client = -1;
        }
        if (udp_sock >= 0)
        {
            network_destroy(udp_sock);
            udp_sock = -1;
        }
        var was_online = (global.coop_mode != 0 || client_connecting || client_tcp_connected || (variable_global_exists("coop_steam_joining") && global.coop_steam_joining));
        if (!keep_steam)
        {
            wuppo_steam_leave();
            global.coop_steam_transport = false;
            global.coop_steam_joining = false;
            global.coop_steam_join_label = "";
            host_steam_lobby_announced = false;
            steam_host_timer = 0;
            steam_join_timer = 0;
        }
        global.coop_actual_host_port = global.coop_host_port;
        global.coop_mode = 0;
        global.coop_local_pid = 0;
        scrCoopRestoreLocalDifficulty();
        host_diff_valid = 0;
        last_tx_diff_valid = -1;
        last_tx_diff_style = -999;
        last_tx_diff_val = -999;
        if (variable_global_exists("coop_downed") && global.coop_downed)
        {
            scrCoopReviveLocalPlayer(0.5, false);
        }
        global.coop_downed = false;
        global.coop_wiping = false;
        client_connecting = false;
        client_tcp_connected = false;
        client_udp_ready = false;
        client_host_udp_ip = "";
        udp_rx_watchdog = 0;
        local_seq = 1;
        host_last_seq = 0;
        host_last_seen = current_time;
        client_roster_init = false;
        enemy_tx_seq = 1;
        boss_tx_seq = 1;
        last_synced_room = -99;
        last_req_sync_room = -99;
        prev_local_boss_ready = false;
        phase_merge_cd = 0;
        boss_diag_tick = 0;
        diag_missing_bosshp_ticks = 0;
        diag_missing_bosshp_logged_rm = -99;
        if (string_length(msg) > 0)
        {
            global.coop_status_msg = msg;
            if (was_online)
            {
                scrCoopLogLevel("[Coop] Disconnected: " + msg, 1);
                scrCoopShowNetToast(msg, 1);
            }
        }
        else
        {
            global.coop_status_msg = scrCoopText("已断开联机", "Disconnected");
        }
    }
}

function scrCoopSoftReturnToTitleScreen()
{
    scrCoopLog("[Coop] Soft returning to Title Screen while keeping co-op session alive (mode=" + string(global.coop_mode) + " pid=P" + string(global.coop_local_pid) + ").");
    instance_activate_all();

    if (variable_global_exists("coop_downed") && global.coop_downed)
    {
        global.coop_downed = false;
        scrCoopSendPlayerDownedState(false);
    }
    global.coop_wiping = false;
    global.coop_applying_remote_dmg = false;
    global.coop_force_spawning_boss = false;
    global.coop_silent_boss_cleanup = false;
    global.coop_handling_remote_bosskill = false;
    global.game_speed = 1;

    if (instance_exists(objCoopManager))
    {
        with (objCoopManager)
        {
            downed_timer = 0;
            downed_in_boss = false;
            ko_victory_watchdog = 0;
            stuck_bosshp_watchdog = 0;
            wipe_freeze_timer = 0;
            revive_hold_timer = 0;
            revive_target_pid = 0;
            if (global.coop_local_pid >= 1 && global.coop_local_pid <= 4)
            {
                slot_dead[global.coop_local_pid] = false;
                slot_in_boss[global.coop_local_pid] = false;
            }
        }
    }

    scrCancelAllDialoguesAndChoices();
    scrCloseAllWindows();

    if (instance_exists(objPauseGameWindow)) { with (objPauseGameWindow) { instance_destroy(); } }
    if (instance_exists(parChoiceWindow)) { with (parChoiceWindow) { instance_destroy(); } }
    if (instance_exists(objINVoptions)) { with (objINVoptions) { instance_destroy(); } }
    if (instance_exists(objProgressWindow)) { with (objProgressWindow) { instance_destroy(); } }
    if (instance_exists(objOptionsDE)) { with (objOptionsDE) { instance_destroy(); } }
    if (instance_exists(objPause)) { with (objPause) { instance_destroy(); } }
    if (instance_exists(objDSreturntocheckpoint)) { with (objDSreturntocheckpoint) { instance_destroy(); } }
    if (instance_exists(objDSloadgame)) { with (objDSloadgame) { instance_destroy(); } }
    if (instance_exists(objBossHP)) { with (objBossHP) { instance_destroy(); } }
    if (instance_exists(objBossCameraMini)) { with (objBossCameraMini) { instance_destroy(); } }
    if (instance_exists(objBossCameraV2)) { scrBossCameraEnd(); }
    if (instance_exists(objBossRunController)) { with (objBossRunController) { instance_destroy(); } }

    camera_set_view_size(view_camera[0], global.view_width, global.view_height);
    global.view0_width = global.view_width;
    global.view0_height = global.view_height;

    scrResetKillAllPersistentObjects();

    if (instance_exists(objBoboBirdukus))
    {
        with (objBoboBirdukus) { instance_destroy(); }
    }
    if (instance_exists(objBobo))
    {
        with (objBobo)
        {
            if (variable_instance_exists(id, "wepAdObj") && wepAdObj > 0 && instance_exists(wepAdObj))
            {
                with (wepAdObj) { instance_destroy(); }
            }
            wepAdObj = -1;
            gotGumgumgun = false;
            gotBazooka = false;
            gotUltrabucket = false;
            ON_TRAM = false;
            IN_TUSSEN = false;
            swimming = false;
            col_w_water = false;
            PARALYZED = 0;
            hitable = 1;
            image_alpha = 1;
            alarm[5] = -1;
            move = 0;
            mask_index = sprBoboMask;
            Hp[2] = 100;
            Hp[1] = 100;
            Hp[3] = 0;
            scrBoboAppearenceIni();
            scrBoboClearAllItems();
            curItem = 0;
            curItemQ = 0;
            curItemCol = 16777215;
            prevItem = 0;
            prevItemCol = 16777215;
            curItemID = 0;
            FRwear = 0;
            FRwear2 = 0;
            FRwear3 = -1;
            FRwear4 = -1;
            WEAPTO = -1;
            wspeed = 0;
            vsp = 0;
            fhsp = 0;
            fvsp = 0;
            x = 480;
            y = 373;
            DEAD = 1;
            visible = false;
        }
    }

    if (instance_exists(objMusic))
    {
        with (objMusic)
        {
            scrWorldOdioClear();
        }
    }
    audio_stop_all();
    scrMusicEvent(0);

    global.bossmode_active = false;
    global.demo_active = false;
    global.titlescreen = true;
    scrNewGameAllVariables();

    ini_open("tmp_skip_logos");
    ini_write_real("restart", "tmp", 1);
    ini_close();

    if (instance_exists(objTitleScreen))
    {
        with (objTitleScreen) { instance_destroy(); }
    }
    room_goto(rm_16_12);
    var _ts = instance_create(0, 0, objTitleScreen);
    if (instance_exists(_ts))
    {
        with (_ts)
        {
            alarmSet(6, 1);
        }
    }

    if (instance_exists(objCoopManager))
    {
        with (objCoopManager)
        {
            last_synced_room = -1;
            if (global.coop_mode == 1)
            {
                scrCoopHostUpdateSlotRoom(1, -1);
                scrCoopBroadcastRoster();
            }
            else if (global.coop_local_pid >= 2 && global.coop_local_pid <= 4)
            {
                slot_room[global.coop_local_pid] = -1;
            }
        }
        scrCoopSendRoomChange(-1);
    }
    return 1;
}

function scrCoopHostUpdateSlotRoom(arg0, arg1)
{
    var pid = arg0;
    var new_rm = arg1;
    var changed = false;
    with (objCoopManager)
    {
        if (pid >= 1 && pid <= 4)
        {
            if (slot_room[pid] != new_rm || (new_rm >= 0 && slot_room_seq[pid] <= 0))
            {
                if (slot_room[pid] != new_rm)
                {
                    slot_in_boss[pid] = false;
                }
                slot_room[pid] = new_rm;
                if (new_rm >= 0)
                {
                    host_room_enter_counter += 1;
                    slot_room_seq[pid] = host_room_enter_counter;
                }
                else
                {
                    slot_room_seq[pid] = 0;
                }
                changed = true;
            }
        }
    }
    return changed;
}

function scrCoopNoteSlotEnteredBoss(arg0, arg1)
{
    var pid = arg0;
    var cur_rm = arg1;
    if (!instance_exists(objCoopManager) || pid < 1 || pid > 4 || cur_rm < 0)
    {
        return 0;
    }
    var _need_roster = false;
    with (objCoopManager)
    {
        var _peer_fighting = false;
        var _min_seq = 2000000000;
        var _max_seq = slot_room_seq[pid];
        for (var _bi = 1; _bi <= 4; _bi += 1)
        {
            if (_bi != pid && slot_active[_bi] && slot_room[_bi] == cur_rm && slot_in_boss[_bi])
            {
                _peer_fighting = true;
                var _bseq = (slot_room_seq[_bi] > 0) ? slot_room_seq[_bi] : (1000000000 + _bi);
                if (_bseq < _min_seq)
                {
                    _min_seq = _bseq;
                }
                if (slot_room_seq[_bi] > _max_seq)
                {
                    _max_seq = slot_room_seq[_bi];
                }
            }
        }
        if (_peer_fighting && (slot_room_seq[pid] <= 0 || slot_room_seq[pid] < _min_seq))
        {
            if (global.coop_mode == 1)
            {
                host_room_enter_counter = max(host_room_enter_counter + 1, _max_seq + 1);
                slot_room_seq[pid] = host_room_enter_counter;
                _need_roster = true;
            }
            else if (pid == global.coop_local_pid)
            {
                slot_room_seq[pid] = max(slot_room_seq[pid], _max_seq + 1);
            }
        }
    }
    if (_need_roster)
    {
        scrCoopBroadcastRoster();
    }
    return 1;
}

function scrCoopBroadcastRoster()
{
    with (objCoopManager)
    {
        if (global.coop_mode != 1)
        {
            exit;
        }
        slot_active[1] = true;
        slot_name[1] = global.coop_nickname;
        slot_color_idx[1] = global.coop_color_idx;
        scrCoopHostUpdateSlotRoom(1, scrCoopGetActualRoom());
        slot_ping[1] = 0;

        buffer_seek(tx_buf, buffer_seek_start, 0);
        buffer_write(tx_buf, buffer_u16, 22352);
        buffer_write(tx_buf, buffer_u8, 3);
        buffer_write(tx_buf, buffer_u8, global.coop_boss_scale_mode);
        for (var i = 1; i <= 4; i += 1)
        {
            buffer_write(tx_buf, buffer_u8, slot_active[i] ? 1 : 0);
            if (slot_active[i])
            {
                buffer_write(tx_buf, buffer_string, slot_name[i]);
                buffer_write(tx_buf, buffer_u8, slot_color_idx[i]);
                buffer_write(tx_buf, buffer_s16, slot_room[i]);
                buffer_write(tx_buf, buffer_u16, clamp(slot_ping[i], 0, 9999));
                buffer_write(tx_buf, buffer_u32, slot_room_seq[i]);
            }
        }
        var _h_dvalid = (!scrCoopIsInTitleScreen()) ? 1 : 0;
        var _h_dstyle = variable_global_exists("difficulty_style") ? clamp(round(global.difficulty_style), 0, 3) : 1;
        var _h_ddiff = variable_global_exists("difficulty") ? clamp(round(global.difficulty), 1, 99) : 3;
        host_diff_valid = _h_dvalid;
        host_difficulty_style = _h_dstyle;
        host_difficulty = _h_ddiff;
        last_tx_diff_valid = _h_dvalid;
        last_tx_diff_style = _h_dstyle;
        last_tx_diff_val = _h_ddiff;
        buffer_write(tx_buf, buffer_u8, _h_dvalid);
        buffer_write(tx_buf, buffer_u8, _h_dstyle);
        buffer_write(tx_buf, buffer_u8, _h_ddiff);
        var sz = buffer_tell(tx_buf);
        scrCoopSendTxBufToRoomPeers(-1, false);
        if (variable_global_exists("coop_steam_transport") && global.coop_steam_transport)
        {
            wuppo_steam_host_update_meta(scrCoopOnlineCount(), global.coop_steam_public ? 1 : 0, global.coop_nickname);
        }
    }
}

function scrCoopSendTxBufToRoomPeers(arg0, arg1)
{
    if (scrCoopIsDebugHotkeysAllowed() && variable_global_exists("coop_autotest_suppress_all_tx") && global.coop_autotest_suppress_all_tx)
    {
        return 0;
    }
    var rm_id = arg0;
    var boss_phase_only = arg1;
    if (!instance_exists(objCoopManager))
    {
        return 0;
    }
    with (objCoopManager)
    {
        var sz = buffer_tell(tx_buf);
        if (sz <= 0)
        {
            return 0;
        }
        if (global.coop_mode == 1)
        {
            for (var c = 2; c <= 4; c += 1)
            {
                if (slot_active[c] && slot_proto_ok[c] && slot_tcp_sock[c] >= 0 && (rm_id < 0 || slot_room[c] == rm_id))
                {
                    if (!boss_phase_only || slot_in_boss[c] || slot_boss_ready[c])
                    {
                        network_send_packet(slot_tcp_sock[c], tx_buf, sz);
                    }
                }
            }
        }
        else if (global.coop_mode == 2 && client_tcp_connected && tcp_client >= 0)
        {
            network_send_packet(tcp_client, tx_buf, sz);
        }
    }
    return 1;
}

function scrCoopCollectRoomLivingPlayers(arg0, arg1, arg2)
{
    var include_local = arg0;
    var boss_phase_only = arg1;
    var check_bram_ko = arg2;
    var list;
    var cnt = 0;
    list[0] = 0;

    if (include_local && instance_exists(objBobo))
    {
        var b_inst = instance_find(objBobo, 0);
        var local_dead = (b_inst.DEAD != 0 || !b_inst.visible || (variable_global_exists("coop_downed") && global.coop_downed));
        if (!local_dead && check_bram_ko && instance_exists(objDSboboCantDie) && objDSboboCantDie.DEAD)
        {
            local_dead = true;
        }
        if (!local_dead)
        {
            cnt += 1;
            list[cnt] = b_inst;
        }
    }

    if (variable_global_exists("coop_mode") && global.coop_mode != 0 && instance_exists(objCoopManager) && instance_exists(obj_remote_wum))
    {
        var my_rm = scrCoopGetActualRoom();
        if (my_rm >= 0)
        {
            var rn = instance_number(obj_remote_wum);
            for (var ri = 0; ri < rn; ri += 1)
            {
                var r_inst = instance_find(obj_remote_wum, ri);
                var bram_ko = (check_bram_ko && (instance_exists(objBramFight) || instance_exists(objDSboboCantDie)) && abs(r_inst.move - 5) <= 0.05);
                if (r_inst.remote_active && r_inst.remote_room == my_rm && r_inst.DEAD == 0 && !bram_ko && (!variable_instance_exists(r_inst, "remote_hidden") || !r_inst.remote_hidden))
                {
                    var rpid = r_inst.remote_pid;
                    if (rpid >= 1 && rpid <= 4 && !objCoopManager.slot_dead[rpid])
                    {
                        if (!boss_phase_only || objCoopManager.slot_in_boss[rpid] || objCoopManager.slot_boss_ready[rpid])
                        {
                            cnt += 1;
                            list[cnt] = r_inst;
                        }
                    }
                }
            }
        }
    }

    list[0] = cnt;
    return list;
}

function scrCoopStartHost()
{
    if (!instance_exists(objCoopManager))
    {
        instance_create_depth(0, 0, -1000, objCoopManager);
    }
    scrCoopSaveConfig();
    scrCoopDisconnect("");
    with (objCoopManager)
    {
        var base_port = clamp(round(global.coop_host_port), 1024, 65530);
        var actual_port = -1;
        var max_offset = min(15, 65530 - base_port);
        for (var p_off = 0; p_off <= max_offset; p_off += 1)
        {
            var try_p = base_port + p_off;
            var try_tcp = network_create_server(network_socket_tcp, try_p, 8);
            if (try_tcp < 0)
            {
                continue;
            }
            var try_udp = network_create_socket_ext(network_socket_udp, try_p);
            if (try_udp < 0)
            {
                network_destroy(try_tcp);
                continue;
            }
            tcp_server = try_tcp;
            udp_sock = try_udp;
            actual_port = try_p;
            break;
        }
        if (actual_port < 0)
        {
            var end_p = base_port + max_offset;
            scrCoopLog("[Host] Failed to bind TCP/UDP on ports " + string(base_port) + ".." + string(end_p));
            scrCoopDisconnect(scrCoopText("创建失败: 端口 " + string(base_port) + "-" + string(end_p) + " 均被占用", "Host failed: ports " + string(base_port) + "-" + string(end_p) + " busy"));
            exit;
        }
        global.coop_actual_host_port = actual_port;
        global.coop_mode = 1;
        global.coop_local_pid = 1;
        scrCoopSwitchRoleLog(1, 1);
        host_room_enter_counter = 1;
        slot_active[1] = true;
        slot_proto_ok[1] = true;
        slot_name[1] = global.coop_nickname;
        slot_color_idx[1] = global.coop_color_idx;
        slot_room[1] = -1;
        slot_room_seq[1] = 0;
        scrCoopHostUpdateSlotRoom(1, scrCoopGetActualRoom());
        slot_ping[1] = 0;
        local_seq = 1;
        host_steam_lobby_announced = false;
        steam_host_timer = 0;
        global.coop_steam_transport = false;
        var shifted_port = (actual_port != base_port);
        if (shifted_port)
        {
            scrCoopLogLevel("[Host] Preferred port " + string(base_port) + " busy -> auto-bound port " + string(actual_port), 1);
        }
        if (scrCoopSteamIsReady() && (!variable_global_exists("coop_autotest_force_lan") || !global.coop_autotest_force_lan))
        {
            if (wuppo_steam_host_start(actual_port, global.coop_steam_public ? 1 : 0, global.coop_nickname, string(scrCoopProtocolVersion())) > 0.5)
            {
                global.coop_steam_transport = true;
                steam_host_timer = 600;
                if (shifted_port)
                {
                    var sp_msg = scrCoopText("端口 " + string(base_port) + " 被占用，已切换至 " + string(actual_port) + " · 正在创建房间...", "Port " + string(base_port) + " busy -> :" + string(actual_port) + " · Creating Lobby...");
                    global.coop_status_msg = sp_msg;
                    scrCoopShowNetToast(scrCoopText("端口被占用，已自动切换至 " + string(actual_port), "Auto-switched to port " + string(actual_port)), 0);
                }
                else
                {
                    global.coop_status_msg = scrCoopText("正在创建房间...", "Creating Lobby...");
                }
                scrCoopLog("[Steam] Started CreateLobby (port=" + string(actual_port) + ", public=" + string(global.coop_steam_public) + ")");
            }
            else
            {
                global.coop_status_msg = scrCoopText("房间已创建 · 端口 " + string(actual_port), "Hosting on :" + string(actual_port));
                if (shifted_port)
                {
                    scrCoopShowNetToast(scrCoopText("端口被占用，已自动切换至 " + string(actual_port), "Auto-switched to port " + string(actual_port)), 0);
                }
            }
        }
        else
        {
            global.coop_status_msg = scrCoopText("房间已创建 · 端口 " + string(actual_port), "Hosting on :" + string(actual_port));
            if (shifted_port)
            {
                scrCoopShowNetToast(scrCoopText("端口被占用，已自动切换至 " + string(actual_port), "Auto-switched to port " + string(actual_port)), 0);
            }
        }
        scrCoopLog("[Host] Hosting started on port " + string(actual_port) + " (cfg=" + string(base_port) + ") tcp=" + string(tcp_server) + " udp=" + string(udp_sock));
    }
    if (instance_exists(objPause))
    {
        with (objPause)
        {
            if (!variable_instance_exists(id, "coop_live_pause") || !coop_live_pause)
            {
                ResumeGame = true;
            }
        }
    }
}

function scrCoopIsValidHostAddress(arg0)
{
    var s = string(arg0);
    var slen = string_length(s);
    if (slen <= 0 || slen > 64)
    {
        return false;
    }
    var only_digits_dots = true;
    var has_alnum = false;
    for (var i = 1; i <= slen; i += 1)
    {
        var ch = string_char_at(s, i);
        var c = ord(ch);
        var is_num = (c >= 48 && c <= 57);
        var is_let = ((c >= 65 && c <= 90) || (c >= 97 && c <= 122));
        if (is_num || is_let)
        {
            has_alnum = true;
        }
        if (!is_num && ch != ".")
        {
            only_digits_dots = false;
        }
        if (!is_num && !is_let && ch != "." && ch != "-")
        {
            return false;
        }
    }
    if (!has_alnum)
    {
        return false;
    }
    if (only_digits_dots)
    {
        var dots = 0;
        var part = "";
        for (var i = 1; i <= (slen + 1); i += 1)
        {
            var ch = (i <= slen) ? string_char_at(s, i) : ".";
            if (ch == ".")
            {
                if (string_length(part) <= 0 || string_length(part) > 3)
                {
                    return false;
                }
                var oct = round(real(part));
                if (oct < 0 || oct > 255)
                {
                    return false;
                }
                part = "";
                if (i <= slen)
                {
                    dots += 1;
                }
            }
            else
            {
                part += ch;
            }
        }
        if (dots != 3)
        {
            return false;
        }
    }
    return true;
}

function scrCoopIsNumericIpv4(arg0)
{
    var s = string(arg0);
    var slen = string_length(s);
    if (slen < 7 || slen > 15 || !scrCoopIsValidHostAddress(s))
    {
        return false;
    }
    for (var i = 1; i <= slen; i += 1)
    {
        var ch = string_char_at(s, i);
        var c = ord(ch);
        if (ch != "." && (c < 48 || c > 57))
        {
            return false;
        }
    }
    return true;
}

function scrCoopVerifyPeerPacketOrigin(arg0, arg1)
{
    var n_id = arg0;
    var s_pid = arg1;
    if (!instance_exists(objCoopManager) || s_pid <= 0 || s_pid > 4 || s_pid == global.coop_local_pid)
    {
        return false;
    }
    with (objCoopManager)
    {
        if (global.coop_mode == 1)
        {
            if (s_pid < 2 || s_pid > 4 || !slot_active[s_pid] || !slot_proto_ok[s_pid])
            {
                return false;
            }
            if (n_id == slot_tcp_sock[s_pid] && n_id >= 0)
            {
                return true;
            }
            if (n_id == udp_sock && udp_sock >= 0 && slot_udp_port[s_pid] > 0 && string_length(slot_udp_ip[s_pid]) > 0)
            {
                var rx_ip = string(ds_map_find_value(async_load, "ip"));
                var rx_port = round(real(ds_map_find_value(async_load, "port")));
                return (rx_port == slot_udp_port[s_pid] && rx_ip == slot_udp_ip[s_pid]);
            }
            return false;
        }
        else if (global.coop_mode == 2)
        {
            if (n_id == tcp_client && tcp_client >= 0 && client_tcp_connected)
            {
                return true;
            }
            if (n_id == udp_sock && udp_sock >= 0)
            {
                var rx_ip2 = string(ds_map_find_value(async_load, "ip"));
                var rx_port2 = round(real(ds_map_find_value(async_load, "port")));
                if (rx_port2 != target_port)
                {
                    return false;
                }
                if (string_length(client_host_udp_ip) > 0)
                {
                    return (rx_ip2 == client_host_udp_ip);
                }
                return (rx_ip2 == target_ip);
            }
            return false;
        }
    }
    return false;
}

function scrCoopParseJoinAddr(arg0)
{
    var raw = string_replace_all(string(arg0), " ", "");
    var colon = string_pos(":", raw);
    var res;
    if (colon > 1)
    {
        res[0] = string_copy(raw, 1, colon - 1);
        var pstr = string_digits(string_copy(raw, colon + 1, string_length(raw) - colon));
        if (string_length(pstr) > 0)
        {
            res[1] = clamp(round(real(pstr)), 1024, 65530);
        }
        else
        {
            res[1] = global.coop_host_port;
        }
    }
    else
    {
        res[0] = raw;
        res[1] = global.coop_host_port;
    }
    if (string_length(res[0]) <= 0)
    {
        res[0] = "127.0.0.1";
    }
    return res;
}

function scrCoopJoinSteamLobby(arg0, arg1)
{
    var lob_target = string(arg0);
    var lob_label = string(arg1);
    if (string_length(lob_label) <= 0)
    {
        lob_label = "Steam";
    }
    if (!instance_exists(objCoopManager))
    {
        instance_create_depth(0, 0, -1000, objCoopManager);
    }
    scrCoopSaveConfig();
    scrCoopDisconnectExt("", false);

    if (!scrCoopSteamIsReady())
    {
        var no_st_msg = scrCoopText("Steam 未就绪或未登录，无法通过 Steam 加入房间!", "Steam not ready! Cannot join Steam lobby.");
        global.coop_status_msg = no_st_msg;
        scrCoopShowNetToast(no_st_msg, 1);
        exit;
    }
    if (wuppo_steam_join_start(lob_target) < 0.5)
    {
        var jerr = scrCoopFormatSteamError(wuppo_steam_get_last_error());
        global.coop_status_msg = jerr;
        scrCoopShowNetToast(jerr, 1);
        exit;
    }
    global.coop_steam_joining = true;
    global.coop_steam_transport = true;
    global.coop_steam_join_label = lob_label;
    with (objCoopManager)
    {
        steam_join_timer = 480;
    }
    global.coop_status_msg = scrCoopText("正在加入 " + lob_label + " 的 Steam 房间...", "Joining " + lob_label + "'s Steam lobby...");
    scrCoopShowNetToast(global.coop_status_msg, 0);
    scrCoopLog("[Steam] Joining Steam lobby=" + lob_target + " label=" + lob_label);

    if (instance_exists(objPause))
    {
        with (objPause)
        {
            if (!variable_instance_exists(id, "coop_live_pause") || !coop_live_pause)
            {
                ResumeGame = true;
            }
        }
    }
}

function scrCoopStartJoin()
{
    if (scrCoopIsSteamLobbyTargetStr(global.coop_join_addr))
    {
        scrCoopJoinSteamLobby(global.coop_join_addr, "Steam");
        exit;
    }
    var parsed = scrCoopParseJoinAddr(global.coop_join_addr);
    scrCoopStartJoinDirect(parsed[0], parsed[1], false, "");
}

function scrCoopStartJoinDirect(arg0, arg1, arg2, arg3)
{
    var tip = string(arg0);
    var tport = round(real(arg1));
    var via_steam = arg2;
    var steam_lbl = string(arg3);

    if (!instance_exists(objCoopManager))
    {
        instance_create_depth(0, 0, -1000, objCoopManager);
    }
    scrCoopSaveConfig();
    scrCoopDisconnectExt("", via_steam);
    if (!scrCoopIsValidHostAddress(tip))
    {
        scrCoopDisconnect(scrCoopText("IP 地址格式错误: " + tip, "Invalid IP address: " + tip));
        exit;
    }
    global.coop_steam_transport = via_steam;
    scrCoopSwitchRoleLog(2, 0);
    scrCoopLog("[Join] Connecting to " + tip + ":" + string(tport) + " via_steam=" + string(via_steam));

    with (objCoopManager)
    {
        target_ip = tip;
        target_port = tport;
        network_set_config(network_config_connect_timeout, via_steam ? 10000 : 4500);
        network_set_config(network_config_use_non_blocking_socket, 1);
        tcp_client = network_create_socket(network_socket_tcp);
        if (tcp_client < 0)
        {
            scrCoopDisconnect(scrCoopText("创建客户端套接字失败!", "Failed to create TCP socket!"));
            exit;
        }
        udp_sock = -1;
        local_udp_port = -1;
        for (var offset = 1; offset <= 80; offset += 1)
        {
            var try_p = tport + offset;
            if (try_p > 65530)
            {
                try_p = 24000 + offset;
            }
            udp_sock = network_create_socket_ext(network_socket_udp, try_p);
            if (udp_sock >= 0)
            {
                local_udp_port = try_p;
                break;
            }
        }
        if (udp_sock < 0)
        {
            for (var r_try = 0; r_try < 16; r_try += 1)
            {
                var rnd_p = irandom_range(30000, 62000);
                udp_sock = network_create_socket_ext(network_socket_udp, rnd_p);
                if (udp_sock >= 0)
                {
                    local_udp_port = rnd_p;
                    scrCoopLogLevel("[Join] Sequential UDP ports busy -> bound fallback UDP port " + string(rnd_p), 1);
                    break;
                }
            }
            if (udp_sock < 0)
            {
                scrCoopLogLevel("[Join] All UDP port binds failed -> running pure 30Hz TCP fallback", 1);
            }
        }
        global.coop_mode = 2;
        global.coop_local_pid = 0;
        client_connecting = true;
        client_tcp_connected = false;
        client_udp_ready = false;
        client_host_udp_ip = scrCoopIsNumericIpv4(tip) ? tip : "";
        connect_timer = via_steam ? 660 : 330;
        udp_rx_watchdog = 0;
        local_seq = 1;
        host_last_seq = 0;
        host_last_seen = current_time;
        client_roster_init = false;
        enemy_tx_seq = 1;
        boss_tx_seq = 1;
        last_synced_room = -99;
        last_req_sync_room = -99;
        if (via_steam)
        {
            global.coop_status_msg = scrCoopText("正在连接 " + steam_lbl + "...", "Connecting to " + steam_lbl + "...");
        }
        else
        {
            global.coop_status_msg = scrCoopText("正在连接 " + tip + ":" + string(tport) + "...", "Connecting to " + tip + ":" + string(tport) + "...");
        }
        var rc = network_connect_async(tcp_client, tip, tport);
        if (rc < 0)
        {
            scrCoopDisconnect(scrCoopText("无法发起连接: " + tip + ":" + string(tport), "Connect error: " + tip + ":" + string(tport)));
            exit;
        }
    }
    if (instance_exists(objPause))
    {
        with (objPause)
        {
            if (!variable_instance_exists(id, "coop_live_pause") || !coop_live_pause)
            {
                ResumeGame = true;
            }
        }
    }
}

function scrCoopProtocolVersion()
{
    return 2;
}

function scrCoopEncodeAngleS16(arg0)
{
    var a = arg0;
    if (a > 1800 || a < -1800)
    {
        a = a - (floor((a + 180) / 360) * 360);
    }
    return clamp(round(a * 10), -32000, 32000);
}

function scrCoopSendClientHello()
{
    with (objCoopManager)
    {
        if (global.coop_mode != 2 || tcp_client < 0)
        {
            exit;
        }
        var _hello_pver = scrCoopProtocolVersion();
        var _hello_name = global.coop_nickname;
        if (scrCoopIsDebugHotkeysAllowed() && variable_global_exists("coop_at_legacy_probe_active") && global.coop_at_legacy_probe_active)
        {
            global.coop_at_legacy_probe_active = false;
            _hello_pver = 1;
            _hello_name = "OldV1";
        }
        buffer_seek(tx_buf, buffer_seek_start, 0);
        buffer_write(tx_buf, buffer_u16, 22352);
        buffer_write(tx_buf, buffer_u8, 1);
        buffer_write(tx_buf, buffer_u8, _hello_pver);
        buffer_write(tx_buf, buffer_string, _hello_name);
        buffer_write(tx_buf, buffer_u8, global.coop_color_idx);
        buffer_write(tx_buf, buffer_s16, scrCoopGetActualRoom());
        network_send_packet(tcp_client, tx_buf, buffer_tell(tx_buf));
    }
}

function scrCoopSendRoomChange(arg0)
{
    var cur_rm = arg0;
    with (objCoopManager)
    {
        if (global.coop_mode == 0 || global.coop_local_pid <= 0)
        {
            exit;
        }
        var bx = 0;
        var by = 0;
        if (instance_exists(objBobo))
        {
            bx = objBobo.x;
            by = objBobo.y;
        }
        if (global.coop_mode == 1)
        {
            scrCoopHostUpdateSlotRoom(1, cur_rm);
            scrCoopBroadcastRoster();
            scrCoopPushHostStateTcpNow(0);
        }
        else if (global.coop_mode == 2 && tcp_client >= 0 && client_tcp_connected)
        {
            if (slot_room[global.coop_local_pid] != cur_rm)
            {
                slot_room[global.coop_local_pid] = cur_rm;
                slot_room_seq[global.coop_local_pid] = 0;
                slot_in_boss[global.coop_local_pid] = false;
            }
            buffer_seek(tx_buf, buffer_seek_start, 0);
            buffer_write(tx_buf, buffer_u16, 22352);
            buffer_write(tx_buf, buffer_u8, 4);
            buffer_write(tx_buf, buffer_u8, global.coop_local_pid);
            buffer_write(tx_buf, buffer_s16, cur_rm);
            buffer_write(tx_buf, buffer_f32, bx);
            buffer_write(tx_buf, buffer_f32, by);
            network_send_packet(tcp_client, tx_buf, buffer_tell(tx_buf));
        }
    }
}

function scrCoopWriteActorStatePayload(arg0, arg1, arg2, arg3, arg4, arg5, arg6, arg7, arg8)
{
    var b = arg0;
    var inst = arg1;
    var rm_val = arg2;
    var px = arg3;
    var py = arg4;
    var base_col1 = arg5;
    var pup1_val = arg6;
    var phase_bits = arg7;
    var is_local_actor = arg8;

    with (inst)
    {
        var flags = 0;
        if (free) { flags = flags | 1; }
        if (swimming) { flags = flags | 2; }
        if (DEAD) { flags = flags | 4; }
        if (IN_TUSSEN) { flags = flags | 8; }
        if (alarm[5] > 0) { flags = flags | 16; }
        if (gotGumgumgun) { flags = flags | 32; }
        if (gotBazooka) { flags = flags | 64; }
        if (gotUltrabucket) { flags = flags | 128; }

        buffer_write(b, buffer_s16, rm_val);
        buffer_write(b, buffer_f32, px);
        buffer_write(b, buffer_f32, py);
        buffer_write(b, buffer_s16, clamp(round(wspeed * 100), -32000, 32000));
        buffer_write(b, buffer_s16, clamp(round(vsp * 100), -32000, 32000));
        buffer_write(b, buffer_s8, (dir < 0) ? -1 : 1);
        buffer_write(b, buffer_s16, scrCoopEncodeAngleS16(pd));
        buffer_write(b, buffer_s16, clamp(round(move * 100), -32000, 32000));
        buffer_write(b, buffer_u8, flags);
        buffer_write(b, buffer_u16, clamp(round(body), 0, 65000));
        buffer_write(b, buffer_u16, clamp(round(face), 0, 65000));
        buffer_write(b, buffer_u32, round(base_col1));
        buffer_write(b, buffer_s8, clamp(round(bod_fat), -120, 120));
        buffer_write(b, buffer_s8, clamp(round(bod_h), -120, 120));
        buffer_write(b, buffer_s8, clamp(round(bod_faceh), -120, 120));
        buffer_write(b, buffer_u8, clamp(floor(max(0, img[1])), 0, 255));
        buffer_write(b, buffer_u8, clamp(floor(max(0, img[2])), 0, 255));
        buffer_write(b, buffer_u8, clamp(floor(max(0, img[3])), 0, 255));
        buffer_write(b, buffer_u8, clamp(floor(max(0, img[4])), 0, 255));
        buffer_write(b, buffer_s16, scrCoopEncodeAngleS16(ang[1]));
        buffer_write(b, buffer_s16, scrCoopEncodeAngleS16(ang[2]));
        buffer_write(b, buffer_s16, scrCoopEncodeAngleS16(ang[4]));
        buffer_write(b, buffer_s16, clamp(round(UD[0] * 100), -32000, 32000));
        buffer_write(b, buffer_s16, clamp(round(UD[1] * 100), -32000, 32000));
        buffer_write(b, buffer_s16, clamp(round(UD[2] * 100), -32000, 32000));
        buffer_write(b, buffer_s16, clamp(round(UD[4] * 100), -32000, 32000));

        var _send_item_col = curItemCol;
        if (is_local_actor && (curItem == 25 || curItem == 160))
        {
            if (global.betasnavel)
            {
                _send_item_col = make_color_rgb(20, 34, 233);
            }
            else if (global.denksnavelcolor > 0)
            {
                _send_item_col = global.denksnavelcolor;
            }
            else
            {
                _send_item_col = 255;
            }
        }
        else if (curItem == 300 && variable_instance_exists(id, "FRwear"))
        {
            _send_item_col = clamp(round(FRwear), 0, 255);
        }

        buffer_write(b, buffer_s16, round(curItem));
        buffer_write(b, buffer_u32, round(_send_item_col));
        buffer_write(b, buffer_u16, clamp(round(curItemQ), 0, 65000));
        buffer_write(b, buffer_s16, clamp(round(wepscale * 100), -32000, 32000));
        buffer_write(b, buffer_s16, clamp(round(wepup * 100), -32000, 32000));
        buffer_write(b, buffer_s16, clamp(round(TspecialAnimation * 10), -32000, 32000));
        buffer_write(b, buffer_u8, clamp(round(pup1_val), 0, 15) | phase_bits);
    }
    return 1;
}

function scrCoopWriteLocalBoboBlock(arg0)
{
    var b = arg0;
    var cur_rm = scrCoopGetActualRoom();
    var _phase_bits = 0;
    if (cur_rm >= 0 && !scrCoopIsInTitleScreen())
    {
        if (scrCoopIsLocalInActiveBossFight())
        {
            _phase_bits = _phase_bits | 16;
        }
        if (scrCoopIsLocalBossPrereqMet(cur_rm, 0))
        {
            _phase_bits = _phase_bits | 32;
        }
        if (instance_exists(objBobo) && !objBobo.visible && (!variable_global_exists("coop_downed") || !global.coop_downed))
        {
            _phase_bits = _phase_bits | 64;
        }
    }
    if (global.coop_mode == 2 && instance_exists(objCoopManager) && objCoopManager.client_udp_ready)
    {
        _phase_bits = _phase_bits | 128;
    }
    if (instance_exists(objCoopManager) && global.coop_local_pid >= 1 && global.coop_local_pid <= 4)
    {
        var _now_in_boss = ((_phase_bits & 16) != 0);
        if (_now_in_boss && !objCoopManager.slot_in_boss[global.coop_local_pid])
        {
            scrCoopNoteSlotEnteredBoss(global.coop_local_pid, cur_rm);
        }
        objCoopManager.slot_in_boss[global.coop_local_pid] = _now_in_boss;
        objCoopManager.slot_boss_ready[global.coop_local_pid] = ((_phase_bits & 32) != 0);
    }
    if (!instance_exists(objBobo))
    {
        var _fb_x = instance_exists(objCoopManager) ? objCoopManager.last_local_x : 0;
        var _fb_y = instance_exists(objCoopManager) ? objCoopManager.last_local_y : 0;
        buffer_write(b, buffer_s16, cur_rm);
        buffer_write(b, buffer_f32, _fb_x);
        buffer_write(b, buffer_f32, _fb_y);
        buffer_write(b, buffer_s16, 0);
        buffer_write(b, buffer_s16, 0);
        buffer_write(b, buffer_s8, 1);
        buffer_write(b, buffer_s16, 0);
        buffer_write(b, buffer_s16, 0);
        buffer_write(b, buffer_u8, 0);
        buffer_write(b, buffer_u16, 7);
        buffer_write(b, buffer_u16, 176);
        buffer_write(b, buffer_u32, 16777215);
        buffer_write(b, buffer_s8, 0);
        buffer_write(b, buffer_s8, 0);
        buffer_write(b, buffer_s8, 0);
        buffer_write(b, buffer_u8, 0);
        buffer_write(b, buffer_u8, 0);
        buffer_write(b, buffer_u8, 0);
        buffer_write(b, buffer_u8, 0);
        buffer_write(b, buffer_s16, 0);
        buffer_write(b, buffer_s16, 0);
        buffer_write(b, buffer_s16, 0);
        buffer_write(b, buffer_s16, 0);
        buffer_write(b, buffer_s16, 0);
        buffer_write(b, buffer_s16, 0);
        buffer_write(b, buffer_s16, 0);
        buffer_write(b, buffer_s16, 0);
        buffer_write(b, buffer_u32, 16777215);
        buffer_write(b, buffer_u16, 1);
        buffer_write(b, buffer_s16, 100);
        buffer_write(b, buffer_s16, 0);
        buffer_write(b, buffer_s16, 0);
        buffer_write(b, buffer_u8, _phase_bits);
        return 0;
    }

    var bobo_inst = instance_find(objBobo, 0);
    if (instance_exists(objCoopManager))
    {
        objCoopManager.last_local_x = bobo_inst.x;
        objCoopManager.last_local_y = bobo_inst.y;
    }
    return scrCoopWriteActorStatePayload(b, bobo_inst, cur_rm, bobo_inst.x, bobo_inst.y, bobo_inst.col[1], global.powerup[1], _phase_bits, true);
}

function scrCoopReadToAvatar(arg0, arg1)
{
    var b = arg0;
    var pid = arg1;
    var r_room = buffer_read(b, buffer_s16);
    var r_x = buffer_read(b, buffer_f32);
    var r_y = buffer_read(b, buffer_f32);
    var r_wspeed = buffer_read(b, buffer_s16) / 100;
    var r_vsp = buffer_read(b, buffer_s16) / 100;
    var r_dir = buffer_read(b, buffer_s8);
    var r_pd = buffer_read(b, buffer_s16) / 10;
    var r_move = buffer_read(b, buffer_s16) / 100;
    var r_flags = buffer_read(b, buffer_u8);
    var r_body = buffer_read(b, buffer_u16);
    var r_face = buffer_read(b, buffer_u16);
    var r_col1 = buffer_read(b, buffer_u32);
    var r_bod_fat = buffer_read(b, buffer_s8);
    var r_bod_h = buffer_read(b, buffer_s8);
    var r_bod_faceh = buffer_read(b, buffer_s8);
    var r_img1 = buffer_read(b, buffer_u8);
    var r_img2 = buffer_read(b, buffer_u8);
    var r_img3 = buffer_read(b, buffer_u8);
    var r_img4 = buffer_read(b, buffer_u8);
    var r_ang1 = buffer_read(b, buffer_s16) / 10;
    var r_ang2 = buffer_read(b, buffer_s16) / 10;
    var r_ang4 = buffer_read(b, buffer_s16) / 10;
    var r_ud0 = buffer_read(b, buffer_s16) / 100;
    var r_ud1 = buffer_read(b, buffer_s16) / 100;
    var r_ud2 = buffer_read(b, buffer_s16) / 100;
    var r_ud4 = buffer_read(b, buffer_s16) / 100;
    var r_curItem = buffer_read(b, buffer_s16);
    var r_curItemCol = buffer_read(b, buffer_u32);
    var r_curItemQ = buffer_read(b, buffer_u16);
    var r_wepscale = buffer_read(b, buffer_s16) / 100;
    var r_wepup = buffer_read(b, buffer_s16) / 100;
    var r_tspec = buffer_read(b, buffer_s16) / 10;
    var r_pup1 = buffer_read(b, buffer_u8);

    if (pid <= 0 || pid > 4 || pid == global.coop_local_pid)
    {
        return 0;
    }

    with (objCoopManager)
    {
        if (global.coop_mode == 1)
        {
            scrCoopHostUpdateSlotRoom(pid, r_room);
            if (((r_pup1 & 128) != 0) && slot_udp_port[pid] > 0 && string_length(slot_udp_ip[pid]) > 0)
            {
                slot_udp_verified[pid] = true;
                slot_udp_watchdog[pid] = 0;
            }
            else if ((r_pup1 & 128) == 0)
            {
                slot_udp_verified[pid] = false;
            }
        }
        else
        {
            if (slot_room[pid] != r_room)
            {
                slot_in_boss[pid] = false;
            }
            slot_room[pid] = r_room;
        }
        slot_last_seen[pid] = current_time;
        slot_dead[pid] = (r_flags & 4) ? true : false;
        var _rem_in_boss = ((r_pup1 & 16) != 0);
        if (_rem_in_boss && !slot_in_boss[pid])
        {
            scrCoopNoteSlotEnteredBoss(pid, r_room);
        }
        slot_in_boss[pid] = _rem_in_boss;
        slot_boss_ready[pid] = ((r_pup1 & 32) != 0);
    }

    var av = scrCoopEnsureAvatar(pid);
    if (av != noone && av > 0 && instance_exists(av))
    {
        with (av)
        {
            var room_switched = (remote_room != r_room);
            remote_room = r_room;
            remote_active = true;
            net_x = r_x;
            net_y = r_y;
            if (!has_first_pos || room_switched || point_distance(x, y, r_x, r_y) > 180)
            {
                x = r_x;
                y = r_y;
                xprevious = r_x;
                yprevious = r_y;
                has_first_pos = true;
            }
            wspeed = r_wspeed;
            vsp = r_vsp;
            dir = (r_dir < 0) ? -1 : 1;
            pd = r_pd;
            move = r_move;
            free = (r_flags & 1) ? 1 : 0;
            swimming = (r_flags & 2) ? true : false;
            DEAD = (r_flags & 4) ? 1 : 0;
            IN_TUSSEN = (r_flags & 8) ? true : false;
            alarm[5] = (r_flags & 16) ? 10 : -1;
            gotGumgumgun = (r_flags & 32) ? true : false;
            gotBazooka = (r_flags & 64) ? true : false;
            gotUltrabucket = (r_flags & 128) ? true : false;
            body = r_body;
            face = r_face;
            raw_col1 = r_col1;
            bod_fat = r_bod_fat;
            bod_h = r_bod_h;
            bod_faceh = r_bod_faceh;
            img[1] = r_img1;
            img[2] = r_img2;
            img[3] = r_img3;
            img[4] = r_img4;
            ang[1] = r_ang1;
            ang[2] = r_ang2;
            ang[3] = r_pd;
            ang[4] = r_ang4;
            UD[0] = r_ud0;
            UD[1] = r_ud1;
            UD[2] = r_ud2;
            UD[4] = r_ud4;
            curItem = r_curItem;
            if (r_curItem == 300 && r_curItemCol <= 255)
            {
                FRwear = clamp(round(r_curItemCol), 0, 255);
                curItemCol = 16777215;
            }
            else
            {
                curItemCol = r_curItemCol;
            }
            curItemQ = r_curItemQ;
            wepscale = r_wepscale;
            wepup = r_wepup;
            TspecialAnimation = r_tspec;
            remote_powerup1 = (r_pup1 & 15);
            remote_hidden = ((r_pup1 & 64) != 0);
        }
    }
    return 1;
}

function scrCoopWriteAvatarOrLocalBlock(arg0, arg1)
{
    var b = arg0;
    var pid = arg1;
    if (pid == global.coop_local_pid)
    {
        scrCoopWriteLocalBoboBlock(b);
        return 1;
    }
    var av = noone;
    with (objCoopManager)
    {
        av = slot_avatar[pid];
    }
    if (av == noone || av <= 0 || !instance_exists(av))
    {
        scrCoopWriteLocalBoboBlock(b);
        return 0;
    }
    var _relay_pbits = 0;
    if (instance_exists(objCoopManager) && pid >= 1 && pid <= 4)
    {
        if (objCoopManager.slot_in_boss[pid]) { _relay_pbits = _relay_pbits | 16; }
        if (objCoopManager.slot_boss_ready[pid]) { _relay_pbits = _relay_pbits | 32; }
    }
    if (variable_instance_exists(av, "remote_hidden") && av.remote_hidden)
    {
        _relay_pbits = _relay_pbits | 64;
    }
    return scrCoopWriteActorStatePayload(b, av, av.remote_room, av.net_x, av.net_y, av.raw_col1, av.remote_powerup1, _relay_pbits, false);
}

function scrCoopBuildHostStatePacket(arg0)
{
    var min_active = arg0;
    slot_room[1] = scrCoopGetActualRoom();
    var active_cnt = 0;
    for (var p = 1; p <= 4; p += 1)
    {
        if (slot_active[p] && (p == 1 || (slot_proto_ok[p] && slot_avatar[p] != noone && slot_avatar[p] > 0 && instance_exists(slot_avatar[p]))))
        {
            active_cnt += 1;
        }
    }
    if (active_cnt < min_active)
    {
        return 0;
    }
    local_seq += 1;
    buffer_seek(tx_buf, buffer_seek_start, 0);
    buffer_write(tx_buf, buffer_u16, 22352);
    buffer_write(tx_buf, buffer_u8, 11);
    buffer_write(tx_buf, buffer_u32, local_seq);
    buffer_write(tx_buf, buffer_u8, active_cnt);
    for (var p = 1; p <= 4; p += 1)
    {
        if (slot_active[p] && (p == 1 || (slot_proto_ok[p] && slot_avatar[p] != noone && slot_avatar[p] > 0 && instance_exists(slot_avatar[p]))))
        {
            buffer_write(tx_buf, buffer_u8, p);
            scrCoopWriteAvatarOrLocalBlock(tx_buf, p);
        }
    }
    global.coop_last_pkt11_tx_bytes = buffer_tell(tx_buf);
    return global.coop_last_pkt11_tx_bytes;
}

function scrCoopPushHostStateTcpNow(arg0)
{
    var target_pid = arg0;
    with (objCoopManager)
    {
        if (global.coop_mode != 1)
        {
            return 0;
        }
        var sz = scrCoopBuildHostStatePacket(1);
        if (sz <= 0)
        {
            return 0;
        }
        for (var c = 2; c <= 4; c += 1)
        {
            if (slot_active[c] && slot_proto_ok[c] && slot_tcp_sock[c] >= 0 && (target_pid <= 0 || target_pid == c))
            {
                network_send_packet(slot_tcp_sock[c], tx_buf, sz);
            }
        }
    }
    return 1;
}

function scrCoopSendStateTick()
{
    if (scrCoopIsDebugHotkeysAllowed() && variable_global_exists("coop_autotest_suppress_all_tx") && global.coop_autotest_suppress_all_tx)
    {
        return 0;
    }
    with (objCoopManager)
    {
        if (global.coop_mode == 2 && client_tcp_connected && global.coop_local_pid >= 2)
        {
            local_seq += 1;
            buffer_seek(tx_buf, buffer_seek_start, 0);
            buffer_write(tx_buf, buffer_u16, 22352);
            buffer_write(tx_buf, buffer_u8, 10);
            buffer_write(tx_buf, buffer_u8, global.coop_local_pid);
            buffer_write(tx_buf, buffer_u32, client_token);
            buffer_write(tx_buf, buffer_u32, local_seq);
            scrCoopWriteLocalBoboBlock(tx_buf);
            var sz = buffer_tell(tx_buf);
            var _allow_udp_c = (!variable_global_exists("coop_autotest_suppress_udp") || !global.coop_autotest_suppress_udp);
            if (_allow_udp_c && udp_sock >= 0 && (client_udp_ready || local_seq <= 15 || (local_seq mod 15) == 0))
            {
                network_send_udp(udp_sock, target_ip, target_port, tx_buf, sz);
            }
            if (!client_udp_ready && tcp_client >= 0)
            {
                network_send_packet(tcp_client, tx_buf, sz);
            }
        }
        else if (global.coop_mode == 1)
        {
            var has_verified_peer = false;
            for (var vc = 2; vc <= 4; vc += 1)
            {
                if (slot_active[vc] && slot_proto_ok[vc])
                {
                    has_verified_peer = true;
                    break;
                }
            }
            if (!has_verified_peer)
            {
                exit;
            }
            var sz = scrCoopBuildHostStatePacket(1);
            if (sz <= 0)
            {
                exit;
            }
            var _allow_udp_h = (!variable_global_exists("coop_autotest_suppress_udp") || !global.coop_autotest_suppress_udp);
            for (var c = 2; c <= 4; c += 1)
            {
                if (slot_active[c] && slot_proto_ok[c])
                {
                    if (_allow_udp_h && udp_sock >= 0 && slot_udp_port[c] > 0 && string_length(slot_udp_ip[c]) > 0 && (slot_udp_verified[c] || slot_last_seq[c] <= 15 || (local_seq mod 15) == 0))
                    {
                        network_send_udp(udp_sock, slot_udp_ip[c], slot_udp_port[c], tx_buf, sz);
                    }
                    if (!slot_udp_verified[c] && slot_tcp_sock[c] >= 0)
                    {
                        network_send_packet(slot_tcp_sock[c], tx_buf, sz);
                    }
                }
            }
        }
    }
}

function scrCoopAsyncNetwork()
{
    var n_id = ds_map_find_value(async_load, "id");
    var n_type = ds_map_find_value(async_load, "type");

    if (n_type == network_type_connect)
    {
        if (global.coop_mode == 1 && n_id == tcp_server)
        {
            var sock = ds_map_find_value(async_load, "socket");
            var cip = string(ds_map_find_value(async_load, "ip"));
            var free_pid = -1;
            for (var i = 2; i <= 4; i += 1)
            {
                if (!slot_active[i])
                {
                    free_pid = i;
                    break;
                }
            }
            if (free_pid == -1)
            {
                buffer_seek(tx_buf, buffer_seek_start, 0);
                buffer_write(tx_buf, buffer_u16, 22352);
                buffer_write(tx_buf, buffer_u8, 7);
                buffer_write(tx_buf, buffer_u8, 255);
                network_send_packet(sock, tx_buf, buffer_tell(tx_buf));
                scrCoopLogLevel("[Host] Room full (4/4) -> rejected incoming connection with pkt=7 who=255", 1);
                network_destroy(sock);
                exit;
            }
            slot_active[free_pid] = true;
            slot_proto_ok[free_pid] = false;
            slot_tcp_sock[free_pid] = sock;
            slot_name[free_pid] = "P" + string(free_pid);
            slot_color_idx[free_pid] = 0;
            slot_room[free_pid] = -1;
            slot_ping[free_pid] = 0;
            slot_udp_ip[free_pid] = cip;
            slot_udp_port[free_pid] = -1;
            slot_udp_verified[free_pid] = false;
            slot_udp_watchdog[free_pid] = 0;
            slot_token[free_pid] = irandom_range(100000, 2000000000);
            slot_last_seq[free_pid] = 0;
            slot_last_seen[free_pid] = current_time;
            scrCoopEnsureAvatar(free_pid);

            buffer_seek(tx_buf, buffer_seek_start, 0);
            buffer_write(tx_buf, buffer_u16, 22352);
            buffer_write(tx_buf, buffer_u8, 2);
            buffer_write(tx_buf, buffer_u8, free_pid);
            buffer_write(tx_buf, buffer_u32, slot_token[free_pid]);
            buffer_write(tx_buf, buffer_u8, global.coop_boss_scale_mode);
            buffer_write(tx_buf, buffer_u8, scrCoopProtocolVersion());
            var _w_dvalid = (!scrCoopIsInTitleScreen()) ? 1 : 0;
            var _w_dstyle = variable_global_exists("difficulty_style") ? clamp(round(global.difficulty_style), 0, 3) : 1;
            var _w_ddiff = variable_global_exists("difficulty") ? clamp(round(global.difficulty), 1, 99) : 3;
            buffer_write(tx_buf, buffer_u8, _w_dvalid);
            buffer_write(tx_buf, buffer_u8, _w_dstyle);
            buffer_write(tx_buf, buffer_u8, _w_ddiff);
            network_send_packet(sock, tx_buf, buffer_tell(tx_buf));

            global.coop_status_msg = scrCoopText("玩家 P" + string(free_pid) + " 正在握手...", "Player P" + string(free_pid) + " handshaking...");
        }
        exit;
    }

    if (n_type == network_type_disconnect)
    {
        if (global.coop_mode == 1 && n_id == tcp_server)
        {
            var sock = ds_map_find_value(async_load, "socket");
            for (var i = 2; i <= 4; i += 1)
            {
                if (slot_active[i] && slot_tcp_sock[i] == sock)
                {
                    var left_name = slot_name[i];
                    var left_rm_dc = slot_room[i];
                    var was_ok_dc = slot_proto_ok[i];
                    slot_tcp_sock[i] = -1;
                    scrCoopClearSlot(i);
                    global.coop_status_msg = scrCoopText(left_name + " 已离开房间 (" + string(scrCoopOnlineCount()) + "/4)", left_name + " left (" + string(scrCoopOnlineCount()) + "/4)");
                    if (was_ok_dc)
                    {
                        scrCoopShowNetToast(global.coop_status_msg, 1);
                    }
                    scrCoopBroadcastRoster();
                    var _my_rm_dc = scrCoopGetActualRoom();
                    if (left_rm_dc >= 0 && left_rm_dc == _my_rm_dc && scrCoopAmIRoomAuthority(_my_rm_dc))
                    {
                        scrCoopPushFullRoomStateNow();
                    }
                    break;
                }
            }
        }
        else if (global.coop_mode == 2 && n_id == tcp_client)
        {
            scrCoopDisconnect(scrCoopText("与房主连接已断开", "Lost connection to Host"));
        }
        exit;
    }

    if (n_type == network_type_non_blocking_connect)
    {
        if (global.coop_mode == 2 && n_id == tcp_client)
        {
            var ok = ds_map_find_value(async_load, "succeeded");
            if (ok)
            {
                client_connecting = false;
                client_tcp_connected = true;
                global.coop_status_msg = scrCoopText("TCP 已连通, 正在握手...", "TCP connected, handshaking...");
                scrCoopSendClientHello();
            }
            else
            {
                scrCoopDisconnect(scrCoopText("连接超时或被拒绝 (" + target_ip + ":" + string(target_port) + ")", "Connection refused (" + target_ip + ":" + string(target_port) + ")"));
            }
        }
        exit;
    }

    if (n_type == network_type_data)
    {
        var buf = ds_map_find_value(async_load, "buffer");
        var bsize = ds_map_find_value(async_load, "size");
        if (buf < 0 || bsize < 3)
        {
            exit;
        }
        buffer_seek(buf, buffer_seek_start, 0);
        var magic = buffer_read(buf, buffer_u16);
        if (magic != 22352)
        {
            exit;
        }
        if (scrCoopIsDebugHotkeysAllowed() && variable_global_exists("coop_at_probe5_sock") && global.coop_at_probe5_sock >= 0 && n_id == global.coop_at_probe5_sock)
        {
            var _pr_pkt = buffer_read(buf, buffer_u8);
            var _pr_who = (bsize >= 4) ? buffer_read(buf, buffer_u8) : 0;
            if (_pr_pkt == 7 && _pr_who == 255)
            {
                global.coop_at_probe5_kicked255 = true;
                scrCoopLog("[AUTOTEST_PROBE5] Received room-full kick pkt=7 who=255");
            }
            network_destroy(global.coop_at_probe5_sock);
            global.coop_at_probe5_sock = -1;
            exit;
        }
        if (global.coop_mode == 2)
        {
            if (n_id == tcp_client || (n_id == udp_sock && round(real(ds_map_find_value(async_load, "port"))) == target_port))
            {
                host_last_seen = current_time;
            }
        }
        else if (global.coop_mode == 1 && n_id != udp_sock)
        {
            for (var _si = 2; _si <= 4; _si += 1)
            {
                if (slot_active[_si] && slot_tcp_sock[_si] == n_id)
                {
                    slot_last_seen[_si] = current_time;
                    break;
                }
            }
        }
        var pkt = buffer_read(buf, buffer_u8);

        if (pkt == 1 && global.coop_mode == 1)
        {
            var pver = buffer_read(buf, buffer_u8);
            var cname = buffer_read(buf, buffer_string);
            var ccol = clamp(buffer_read(buf, buffer_u8), 0, 6);
            var crm = buffer_read(buf, buffer_s16);
            for (var i = 2; i <= 4; i += 1)
            {
                if (slot_active[i] && slot_tcp_sock[i] == n_id)
                {
                    if (pver != scrCoopProtocolVersion())
                    {
                        buffer_seek(tx_buf, buffer_seek_start, 0);
                        buffer_write(tx_buf, buffer_u16, 22352);
                        buffer_write(tx_buf, buffer_u8, 7);
                        buffer_write(tx_buf, buffer_u8, 254);
                        network_send_packet(n_id, tx_buf, buffer_tell(tx_buf));
                        scrCoopLogLevel("[Host] Rejected client on P" + string(i) + " (" + cname + "): protocol v" + string(pver) + " != v" + string(scrCoopProtocolVersion()), 1);
                        scrCoopClearSlot(i);
                        global.coop_status_msg = scrCoopText("已拒绝旧版/不兼容客户端连接 (协议 v" + string(pver) + " != v" + string(scrCoopProtocolVersion()) + ")", "Rejected mismatched client (proto v" + string(pver) + " != v" + string(scrCoopProtocolVersion()) + ")");
                        scrCoopShowNetToast(global.coop_status_msg, 1);
                        scrCoopBroadcastRoster();
                        break;
                    }
                    var _was_proto_ok = slot_proto_ok[i];
                    slot_proto_ok[i] = true;
                    if (string_length(cname) > 0)
                    {
                        slot_name[i] = string_copy(cname, 1, 14);
                    }
                    slot_color_idx[i] = ccol;
                    scrCoopHostUpdateSlotRoom(i, crm);
                    if (!_was_proto_ok)
                    {
                        global.coop_status_msg = scrCoopText(slot_name[i] + " 加入联机! (" + string(scrCoopOnlineCount()) + "/4)", slot_name[i] + " joined! (" + string(scrCoopOnlineCount()) + "/4)");
                        scrCoopShowNetToast(global.coop_status_msg, 0);
                        scrCoopLogLevel("[Host] Client P" + string(i) + " (" + slot_name[i] + ") joined on rm=" + string(crm) + " proto=v" + string(pver), 1);
                    }
                    scrCoopBroadcastRoster();
                    scrCoopPushHostStateTcpNow(0);
                    if (crm >= 0 && crm == scrCoopGetActualRoom() && scrCoopAmIRoomAuthority(crm))
                    {
                        scrCoopPushFullRoomStateNow();
                    }
                    break;
                }
            }
        }
        else if (pkt == 2 && global.coop_mode == 2)
        {
            var my_pid = buffer_read(buf, buffer_u8);
            var my_tok = buffer_read(buf, buffer_u32);
            var host_bscale = buffer_read(buf, buffer_u8);
            var host_pver = (bsize >= 10) ? buffer_read(buf, buffer_u8) : 1;
            if (host_pver != scrCoopProtocolVersion())
            {
                scrCoopDisconnect(scrCoopText("联机协议版本不匹配 (房主 v" + string(host_pver) + " / 本地 v" + string(scrCoopProtocolVersion()) + ")，请双方更新至同一版 MOD!", "Protocol mismatch (Host v" + string(host_pver) + " / Local v" + string(scrCoopProtocolVersion()) + ")! Update MOD on both sides."));
                exit;
            }
            var _rx_dvalid = 0;
            var _rx_dstyle = 1;
            var _rx_ddiff = 3;
            if (bsize >= 13)
            {
                _rx_dvalid = buffer_read(buf, buffer_u8);
                _rx_dstyle = buffer_read(buf, buffer_u8);
                _rx_ddiff = buffer_read(buf, buffer_u8);
            }
            client_connecting = false;
            client_tcp_connected = true;
            client_udp_ready = false;
            udp_rx_watchdog = 0;
            host_last_seq = 0;
            host_last_seen = current_time;
            client_roster_init = false;
            last_synced_room = -99;
            last_req_sync_room = -99;
            global.coop_local_pid = my_pid;
            scrCoopSwitchRoleLog(2, my_pid);
            client_token = my_tok;
            host_boss_scale_mode = host_bscale;
            scrCoopApplyHostDifficulty(_rx_dvalid, _rx_dstyle, _rx_ddiff);
            slot_active[my_pid] = true;
            slot_name[my_pid] = global.coop_nickname;
            slot_color_idx[my_pid] = global.coop_color_idx;
            slot_room[my_pid] = scrCoopGetActualRoom();
            global.coop_status_msg = scrCoopText("已加入房间 P" + string(my_pid), "Connected as P" + string(my_pid));
            scrCoopShowNetToast(global.coop_status_msg, 0);
            scrCoopLog("[Client] Assigned PID=P" + string(my_pid) + " host_boss_scale=" + string(host_bscale) + " log=" + string(global.coop_log_file));
            scrCoopSendClientHello();
            scrCoopSendStateTick();
        }
        else if (pkt == 3 && global.coop_mode == 2)
        {
            host_boss_scale_mode = buffer_read(buf, buffer_u8);
            for (var i = 1; i <= 4; i += 1)
            {
                var was_act = slot_active[i];
                var old_nm = slot_name[i];
                var act = buffer_read(buf, buffer_u8);
                if (act)
                {
                    var nm = buffer_read(buf, buffer_string);
                    var ci = buffer_read(buf, buffer_u8);
                    var rm = buffer_read(buf, buffer_s16);
                    var pg = buffer_read(buf, buffer_u16);
                    var rseq = buffer_read(buf, buffer_u32);
                    if (slot_room[i] != rm)
                    {
                        slot_in_boss[i] = false;
                    }
                    slot_active[i] = true;
                    slot_name[i] = nm;
                    slot_color_idx[i] = ci;
                    slot_room[i] = rm;
                    slot_ping[i] = pg;
                    slot_room_seq[i] = rseq;
                    if (i != global.coop_local_pid)
                    {
                        var av = scrCoopEnsureAvatar(i);
                        if (av != noone && av > 0 && instance_exists(av))
                        {
                            av.remote_name = nm;
                            av.remote_color_idx = ci;
                            av.remote_room = rm;
                        }
                        if (client_roster_init && !was_act && i >= 2)
                        {
                            scrCoopShowNetToast(scrCoopText(nm + " 加入联机!", nm + " joined!"), 0);
                        }
                    }
                }
                else if (i != global.coop_local_pid)
                {
                    scrCoopClearSlot(i);
                    if (client_roster_init && was_act && i >= 2)
                    {
                        scrCoopShowNetToast(scrCoopText(old_nm + " 已离开房间", old_nm + " left"), 1);
                    }
                }
            }
            if ((buffer_tell(buf) + 3) <= bsize)
            {
                var _r_dvalid = buffer_read(buf, buffer_u8);
                var _r_dstyle = buffer_read(buf, buffer_u8);
                var _r_ddiff = buffer_read(buf, buffer_u8);
                scrCoopApplyHostDifficulty(_r_dvalid, _r_dstyle, _r_ddiff);
            }
            client_roster_init = true;
            var _my_cur_rm = scrCoopGetActualRoom();
            if (_my_cur_rm >= 0 && scrCoopSameRoomCount() > 0)
            {
                if (scrCoopAmIRoomAuthority(_my_cur_rm))
                {
                    scrCoopPushFullRoomStateNow();
                }
                else
                {
                    scrCoopSendReqRoomSync(_my_cur_rm);
                }
            }
        }
        else if (pkt == 4 && global.coop_mode == 1)
        {
            var pid = buffer_read(buf, buffer_u8);
            var rm = buffer_read(buf, buffer_s16);
            var rx = buffer_read(buf, buffer_f32);
            var ry = buffer_read(buf, buffer_f32);
            if (pid >= 2 && pid <= 4 && slot_active[pid] && slot_tcp_sock[pid] == n_id)
            {
                scrCoopHostUpdateSlotRoom(pid, rm);
                var av = scrCoopEnsureAvatar(pid);
                if (av != noone && av > 0 && instance_exists(av))
                {
                    av.remote_room = rm;
                    av.remote_active = true;
                    av.has_first_pos = true;
                    av.net_x = rx;
                    av.net_y = ry;
                    av.x = rx;
                    av.y = ry;
                    av.xprevious = rx;
                    av.yprevious = ry;
                }
                scrCoopBroadcastRoster();
                scrCoopPushHostStateTcpNow(0);
                if (rm >= 0 && rm == scrCoopGetActualRoom() && scrCoopAmIRoomAuthority(rm))
                {
                    scrCoopPushFullRoomStateNow();
                }
            }
        }
        else if (pkt == 5)
        {
            if (bsize < 7) { exit; }
            if (scrCoopIsDebugHotkeysAllowed() && variable_global_exists("coop_autotest_suppress_all_tx") && global.coop_autotest_suppress_all_tx)
            {
                exit;
            }
            var ts = buffer_read(buf, buffer_u32);
            buffer_seek(tx_buf, buffer_seek_start, 0);
            buffer_write(tx_buf, buffer_u16, 22352);
            buffer_write(tx_buf, buffer_u8, 6);
            buffer_write(tx_buf, buffer_u32, ts);
            buffer_write(tx_buf, buffer_u8, global.coop_local_pid);
            if (global.coop_mode == 2 && tcp_client >= 0 && n_id == tcp_client)
            {
                network_send_packet(tcp_client, tx_buf, buffer_tell(tx_buf));
            }
            else if (global.coop_mode == 1)
            {
                for (var _pi = 2; _pi <= 4; _pi += 1)
                {
                    if (slot_active[_pi] && slot_proto_ok[_pi] && slot_tcp_sock[_pi] == n_id)
                    {
                        network_send_packet(n_id, tx_buf, buffer_tell(tx_buf));
                        break;
                    }
                }
            }
        }
        else if (pkt == 6)
        {
            if (bsize < 8) { exit; }
            var ts = buffer_read(buf, buffer_u32);
            var from_pid = buffer_read(buf, buffer_u8);
            var rtt = clamp(current_time - ts, 0, 9999);
            if (global.coop_mode == 1 && scrCoopVerifyPeerPacketOrigin(n_id, from_pid))
            {
                slot_ping[from_pid] = rtt;
            }
            else if (global.coop_mode == 2 && global.coop_local_pid >= 2 && n_id == tcp_client)
            {
                slot_ping[global.coop_local_pid] = rtt;
                slot_ping[1] = rtt;
            }
        }
        else if (pkt == 7)
        {
            if (bsize < 4) { exit; }
            var who = buffer_read(buf, buffer_u8);
            if (global.coop_mode == 2 && n_id == tcp_client)
            {
                if (who == 255)
                {
                    scrCoopDisconnect(scrCoopText("房间已满 (最多 4 人)!", "Room is full (Max 4)!"));
                }
                else if (who == 254)
                {
                    if (scrCoopIsDebugHotkeysAllowed() && variable_global_exists("coop_autotest_active") && global.coop_autotest_active)
                    {
                        global.coop_at_legacy_probe_kicked = true;
                        scrCoopLog("[Client] Received version-mismatch kick pkt=7 who=254");
                    }
                    scrCoopDisconnect(scrCoopText("联机协议版本不匹配，请与房主更新至同一版 MOD!", "Protocol version mismatch! Please update MOD to match Host."));
                }
                else
                {
                    scrCoopDisconnect(scrCoopText("房主已关闭房间", "Host closed the room"));
                }
            }
            else if (global.coop_mode == 1 && who >= 2 && who <= 4 && slot_active[who] && slot_tcp_sock[who] == n_id)
            {
                var left_nm = slot_name[who];
                var left_rm = slot_room[who];
                scrCoopClearSlot(who);
                global.coop_status_msg = scrCoopText(left_nm + " 已断开连接", left_nm + " disconnected");
                scrCoopShowNetToast(global.coop_status_msg, 1);
                scrCoopBroadcastRoster();
                if (left_rm >= 0 && left_rm == scrCoopGetActualRoom() && scrCoopAmIRoomAuthority(left_rm))
                {
                    scrCoopPushFullRoomStateNow();
                }
            }
        }
        else if (pkt == 10 && global.coop_mode == 1)
        {
            if (bsize != 76)
            {
                exit;
            }
            var pid = buffer_read(buf, buffer_u8);
            var tok = buffer_read(buf, buffer_u32);
            var seq = buffer_read(buf, buffer_u32);
            if (pid >= 2 && pid <= 4 && slot_active[pid] && slot_proto_ok[pid] && slot_token[pid] == tok)
            {
                if (n_id == udp_sock)
                {
                    var uip = string(ds_map_find_value(async_load, "ip"));
                    var uport = real(ds_map_find_value(async_load, "port"));
                    if (string_length(uip) > 0 && uport > 0)
                    {
                        slot_udp_ip[pid] = uip;
                        slot_udp_port[pid] = uport;
                    }
                }
                if (seq > slot_last_seq[pid] || (slot_last_seq[pid] - seq) > 10000)
                {
                    slot_last_seq[pid] = seq;
                    var prev_rm = slot_room[pid];
                    scrCoopReadToAvatar(buf, pid);
                    var av = slot_avatar[pid];
                    if (av != noone && av > 0 && instance_exists(av))
                    {
                        av.remote_name = slot_name[pid];
                        av.remote_color_idx = slot_color_idx[pid];
                    }
                    if (prev_rm != slot_room[pid])
                    {
                        scrCoopBroadcastRoster();
                    }
                }
            }
        }
        else if (pkt == 11 && global.coop_mode == 2)
        {
            if (bsize < 8)
            {
                exit;
            }
            var seq = buffer_read(buf, buffer_u32);
            var cnt = buffer_read(buf, buffer_u8);
            if (cnt < 1 || cnt > 4 || bsize != (8 + (cnt * 65)))
            {
                exit;
            }
            if (n_id == udp_sock)
            {
                var _h_uip = string(ds_map_find_value(async_load, "ip"));
                var _h_uport = round(real(ds_map_find_value(async_load, "port")));
                if (_h_uport != target_port)
                {
                    exit;
                }
                if (string_length(client_host_udp_ip) > 0)
                {
                    if (_h_uip != client_host_udp_ip)
                    {
                        exit;
                    }
                }
                else if (string_length(_h_uip) > 0)
                {
                    client_host_udp_ip = _h_uip;
                }
                client_udp_ready = true;
                udp_rx_watchdog = 0;
            }
            else if (n_id != tcp_client)
            {
                exit;
            }
            if (seq > host_last_seq || (host_last_seq - seq) > 10000)
            {
                host_last_seq = seq;
                global.coop_last_pkt11_rx_bytes = bsize;
                for (var k = 0; k < cnt; k += 1)
                {
                    var pid = buffer_read(buf, buffer_u8);
                    scrCoopReadToAvatar(buf, pid);
                    if (pid != global.coop_local_pid && pid >= 1 && pid <= 4)
                    {
                        var av = slot_avatar[pid];
                        if (av != noone && av > 0 && instance_exists(av))
                        {
                            av.remote_name = slot_name[pid];
                            av.remote_color_idx = slot_color_idx[pid];
                        }
                    }
                }
            }
        }
        else if (pkt == 20)
        {
            if (bsize < 37) { exit; }
            var s_pid = buffer_read(buf, buffer_u8);
            if (!scrCoopVerifyPeerPacketOrigin(n_id, s_pid)) { exit; }
            var rm_id = buffer_read(buf, buffer_s16);
            var ptype = buffer_read(buf, buffer_u8);
            var px = buffer_read(buf, buffer_f32);
            var py = buffer_read(buf, buffer_f32);
            var vx = buffer_read(buf, buffer_f32);
            var vy = buffer_read(buf, buffer_f32);
            var grav = buffer_read(buf, buffer_f32);
            var blend = buffer_read(buf, buffer_u32);
            var spr = buffer_read(buf, buffer_u16);
            var scl = buffer_read(buf, buffer_f32);
            var pflags = buffer_read(buf, buffer_u8);
            if (global.coop_mode == 1)
            {
                scrCoopRelayPacketToRoomPeers(s_pid, rm_id, buf, bsize);
            }
            scrCoopSpawnRemoteProjectile(s_pid, rm_id, ptype, px, py, vx, vy, grav, blend, spr, scl, pflags);
        }
        else if (pkt == 21)
        {
            if (bsize < 39) { exit; }
            var s_pid = buffer_read(buf, buffer_u8);
            if (!scrCoopVerifyPeerPacketOrigin(n_id, s_pid)) { exit; }
            var rm_id = buffer_read(buf, buffer_s16);
            var obj_idx = buffer_read(buf, buffer_u16);
            var tx = buffer_read(buf, buffer_f32);
            var ty = buffer_read(buf, buffer_f32);
            var dmg_val = buffer_read(buf, buffer_u16);
            var post_hp1 = buffer_read(buf, buffer_f32);
            var post_hp2 = buffer_read(buf, buffer_f32);
            var boss_flag = buffer_read(buf, buffer_u8);
            var hx = buffer_read(buf, buffer_f32);
            var hy = buffer_read(buf, buffer_f32);
            var hcol = buffer_read(buf, buffer_u32);
            if (global.coop_mode == 1)
            {
                scrCoopRelayPacketToRoomPeers(s_pid, rm_id, buf, bsize);
            }
            scrCoopApplyRemoteEnemyDamage(s_pid, rm_id, obj_idx, tx, ty, dmg_val, post_hp1, post_hp2, boss_flag, hx, hy, hcol);
        }
        else if (pkt == 22)
        {
            if (bsize < 16) { exit; }
            var s_pid = buffer_read(buf, buffer_u8);
            if (!scrCoopVerifyPeerPacketOrigin(n_id, s_pid)) { exit; }
            var rm_id = buffer_read(buf, buffer_s16);
            var b_obj = buffer_read(buf, buffer_u16);
            var auth_hp1 = buffer_read(buf, buffer_f32);
            var auth_hp2 = buffer_read(buf, buffer_f32);
            if (global.coop_mode == 1)
            {
                if (auth_hp1 > 0 && slot_room[s_pid] == rm_id)
                {
                    if (!slot_in_boss[s_pid])
                    {
                        scrCoopNoteSlotEnteredBoss(s_pid, rm_id);
                    }
                    slot_in_boss[s_pid] = true;
                }
                scrCoopRelayPacketToRoomPeers(s_pid, rm_id, buf, bsize);
            }
            scrCoopApplyBossHpSync(s_pid, rm_id, b_obj, auth_hp1, auth_hp2);
        }
        else if (pkt == 23)
        {
            if (bsize < 21) { exit; }
            var s_pid = buffer_read(buf, buffer_u8);
            if (!scrCoopVerifyPeerPacketOrigin(n_id, s_pid)) { exit; }
            var rm_id = buffer_read(buf, buffer_s16);
            var px = buffer_read(buf, buffer_f32);
            var py = buffer_read(buf, buffer_f32);
            var dmg_val = buffer_read(buf, buffer_u16);
            var cur_hp1 = buffer_read(buf, buffer_s16);
            var max_hp2 = buffer_read(buf, buffer_s16);
            var hurt_style = buffer_read(buf, buffer_u8);
            if (global.coop_mode == 1)
            {
                scrCoopRelayPacketToRoomPeers(s_pid, rm_id, buf, bsize);
            }
            scrCoopApplyRemotePlayerHurt(s_pid, rm_id, px, py, dmg_val, cur_hp1, max_hp2, hurt_style);
        }
        else if (pkt == 30)
        {
            scrCoopHandleEnemySnapshotPacket(n_id, buf, bsize);
        }
        else if (pkt == 31)
        {
            scrCoopHandleEnemyProjPacket(n_id, buf, bsize);
        }
        else if (pkt == 32)
        {
            scrCoopHandleReqRoomSyncPacket(n_id, buf, bsize);
        }
        else if (pkt == 33)
        {
            scrCoopHandleBossSnapshotPacket(n_id, buf, bsize);
        }
        else if (pkt == 34)
        {
            scrCoopHandleBossProjPacket(n_id, buf, bsize);
        }
        else if (pkt == 35)
        {
            scrCoopHandleBossTriggerPacket(n_id, buf, bsize);
        }
        else if (pkt == 36)
        {
            scrCoopHandlePlayerDownedPacket(n_id, buf, bsize);
        }
        else if (pkt == 37)
        {
            scrCoopHandlePlayerRevivePacket(n_id, buf, bsize);
        }
        else if (pkt == 38)
        {
            scrCoopHandlePartyWipePacket(n_id, buf, bsize);
        }
        else if (pkt == 39)
        {
            scrCoopHandleBossDefeatedPacket(n_id, buf, bsize);
        }
        else if (pkt == 40)
        {
            scrCoopHandleDebugInstaKillPacket(n_id, buf, bsize);
        }
    }
}

function scrCoopGetDifficultyName(arg0)
{
    switch (round(arg0))
    {
        case 0: return scrCoopText("简单", "Easy");
        case 2: return scrCoopText("困难", "Hard");
        case 3: return scrCoopText("疯狂", "Insane");
        default: return scrCoopText("普通", "Normal");
    }
}

function scrCoopSyncBankkrentDifficultyVars()
{
    var _ds = variable_global_exists("difficulty_style") ? global.difficulty_style : 1;
    var _dv = variable_global_exists("difficulty") ? global.difficulty : 3;
    global.bankkrent_definitive_difficulty = clamp(_ds, 0, 2);
    if (instance_exists(objBankkrentDefinitiveController))
    {
        with (objBankkrentDefinitiveController)
        {
            coop_orig_single_hp2 = 50 + (200 * _dv);
            if (!ACTIVE && !INIT && !instance_exists(objBossHP))
            {
                Hp[2] = coop_orig_single_hp2;
                Hp[1] = Hp[2];
                coop_base_hp2 = coop_orig_single_hp2;
                coop_applied_mult = 1.0;
            }
            dmg_burn = round(6.75) * _dv;
            dmg_bbstomp = round(9 * _dv);
            dmg_bulga = round(13 * _dv);
            dmg_roam = round(7.5 * _dv);
            dmg_fredrick = round(3 * _dv);
            dmg_blafknoft = round(5.25 * _dv);
            dmg_minikrent = round(6.75 * _dv);
        }
    }
    scrHPdispCooldownIni();
}

function scrCoopApplyHostDifficulty(arg0, arg1, arg2)
{
    var is_valid = (arg0 != 0);
    var h_style = clamp(round(arg1), 0, 3);
    var h_diff = clamp(round(arg2), 1, 99);
    if (!instance_exists(objCoopManager))
    {
        return 0;
    }
    with (objCoopManager)
    {
        host_diff_valid = is_valid ? 1 : 0;
        if (is_valid)
        {
            host_difficulty_style = h_style;
            host_difficulty = h_diff;
        }
        if (global.coop_mode != 2 || !is_valid)
        {
            return 0;
        }
        if (!has_saved_local_diff)
        {
            saved_local_difficulty_style = variable_global_exists("difficulty_style") ? global.difficulty_style : 1;
            saved_local_difficulty = variable_global_exists("difficulty") ? global.difficulty : 3;
            saved_local_bankkrent_diff = variable_global_exists("bankkrent_definitive_difficulty") ? global.bankkrent_definitive_difficulty : clamp(saved_local_difficulty_style, 0, 2);
            has_saved_local_diff = true;
            scrCoopLog("[DiffSync] Backed up client local difficulty: style=" + string(saved_local_difficulty_style) + " diff=" + string(saved_local_difficulty));
        }
        var _changed = (!variable_global_exists("difficulty_style") || global.difficulty_style != h_style || !variable_global_exists("difficulty") || global.difficulty != h_diff);
        global.difficulty_style = h_style;
        global.difficulty = h_diff;
        scrCoopSyncBankkrentDifficultyVars();
        if (_changed)
        {
            scrCoopLog("[DiffSync] Applied Host difficulty in memory: style=" + string(h_style) + " (" + scrCoopGetDifficultyName(h_style) + ") diff=" + string(h_diff) + " (local save protected as style=" + string(saved_local_difficulty_style) + ")");
        }
    }
    return 1;
}

function scrCoopRestoreLocalDifficulty()
{
    if (!instance_exists(objCoopManager))
    {
        return 0;
    }
    with (objCoopManager)
    {
        if (!has_saved_local_diff)
        {
            return 0;
        }
        var _rs = saved_local_difficulty_style;
        var _rd = saved_local_difficulty;
        var _rb = saved_local_bankkrent_diff;
        has_saved_local_diff = false;
        global.difficulty_style = _rs;
        global.difficulty = _rd;
        scrCoopSyncBankkrentDifficultyVars();
        global.bankkrent_definitive_difficulty = _rb;
        scrCoopLog("[DiffSync] Restored client local difficulty: style=" + string(_rs) + " (" + scrCoopGetDifficultyName(_rs) + ") diff=" + string(_rd));
    }
    return 1;
}

function scrCoopOnLocalDifficultyLoaded()
{
    if (!instance_exists(objCoopManager))
    {
        return 0;
    }
    var _loaded_style = variable_global_exists("difficulty_style") ? global.difficulty_style : 1;
    var _loaded_diff = variable_global_exists("difficulty") ? global.difficulty : 3;
    var _loaded_bk = clamp(_loaded_style, 0, 2);
    with (objCoopManager)
    {
        saved_local_difficulty_style = _loaded_style;
        saved_local_difficulty = _loaded_diff;
        saved_local_bankkrent_diff = _loaded_bk;
        if (global.coop_mode == 2 && host_diff_valid)
        {
            has_saved_local_diff = true;
            global.difficulty_style = host_difficulty_style;
            global.difficulty = host_difficulty;
            scrCoopSyncBankkrentDifficultyVars();
            scrCoopLog("[DiffSync] Client loaded local save (native style=" + string(_loaded_style) + ", diff=" + string(_loaded_diff) + ") -> re-applied Host difficulty style=" + string(host_difficulty_style) + " diff=" + string(host_difficulty));
        }
        else if (global.coop_mode == 1)
        {
            has_saved_local_diff = false;
            host_diff_valid = 1;
            host_difficulty_style = _loaded_style;
            host_difficulty = _loaded_diff;
            last_tx_diff_valid = 1;
            last_tx_diff_style = _loaded_style;
            last_tx_diff_val = _loaded_diff;
            scrCoopSyncBankkrentDifficultyVars();
            scrCoopLog("[DiffSync] Host loaded save (style=" + string(_loaded_style) + ", diff=" + string(_loaded_diff) + ") -> broadcasting to peers");
            scrCoopBroadcastRoster();
        }
        else
        {
            has_saved_local_diff = false;
        }
    }
    return 1;
}

function scrCoopGetSaveDifficultyStyle()
{
    if (variable_global_exists("coop_mode") && global.coop_mode == 2 && instance_exists(objCoopManager) && objCoopManager.has_saved_local_diff)
    {
        return objCoopManager.saved_local_difficulty_style;
    }
    return variable_global_exists("difficulty_style") ? global.difficulty_style : 1;
}

function scrCoopGetSaveDifficulty()
{
    if (variable_global_exists("coop_mode") && global.coop_mode == 2 && instance_exists(objCoopManager) && objCoopManager.has_saved_local_diff)
    {
        return objCoopManager.saved_local_difficulty;
    }
    return variable_global_exists("difficulty") ? global.difficulty : 3;
}

scrCoopBootLogInit();

