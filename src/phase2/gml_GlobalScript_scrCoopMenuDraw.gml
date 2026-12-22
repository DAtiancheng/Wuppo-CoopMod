function scrCoopDrawBirdukus(arg0, arg1, arg2)
{
    var owner_inst = arg0;
    var X = arg1;
    var Y = arg2;
    if (!instance_exists(owner_inst))
    {
        return 0;
    }

    if (owner_inst.object_index == objBobo)
    {
        if (instance_exists(objBoboBirdukus))
        {
            with (objBoboBirdukus)
            {
                scrDrawBoboBirdukus(X, Y);
            }
        }
        return 1;
    }

    var ANG = owner_inst.ang[1] + owner_inst.ang[2] + owner_inst.ang[4];
    while (ANG < 0)
    {
        ANG += 360;
    }
    while (ANG > 360)
    {
        ANG -= 360;
    }

    var bodyX = lengthdir_x(-6, ANG - 90);
    var bodyY = lengthdir_y(-6, ANG - 90);
    var tDIR = (owner_inst.dir < 0) ? -1 : 1;
    var wsc = owner_inst.wepscale;
    var b_img = floor((current_time + (owner_inst.remote_pid * 97)) / 165) mod 4;
    var b_wingsout = (owner_inst.free != 0) ? 1 : 0;
    var b_wing_ang = clamp(90 + (b_wingsout * ((owner_inst.vsp + 1.5) * -55)), -40, 90);
    var b_tail_wobble = lengthdir_x(6, (current_time * 0.18) + (owner_inst.remote_pid * 73));

    var r_bcol = owner_inst.curItemCol;
    var use_bird_shift = (r_bcol > 0 && r_bcol != 255 && r_bcol != 16777215);
    if (use_bird_shift)
    {
        scrShiftColourExt(make_color_rgb(245, 0, 0), r_bcol);
    }
    draw_sprite_ext(sprBirdukusWehaWing, b_img + 4, X + lengthdir_x(2 * tDIR, ANG) + lengthdir_x(7, ANG + 90), Y + lengthdir_y(2 * tDIR, ANG) + lengthdir_y(7, ANG + 90), b_wingsout * (wsc * -tDIR), b_wingsout * wsc, ANG - (tDIR * b_wing_ang), c_white, 1);
    draw_sprite_ext(sprBirdukusWehaFeet, b_img, X, Y, wsc * tDIR, wsc, ANG, c_white, 1);
    draw_sprite_ext(sprBirdukusWehaTail, b_img, X + lengthdir_x(-3 * tDIR, ANG), Y + lengthdir_y(-3 * tDIR, ANG), wsc * tDIR, wsc, ANG + b_tail_wobble, c_white, 1);
    draw_sprite_ext(sprBirdukusWehaBody, b_img, X + bodyX, Y + bodyY, wsc * tDIR, wsc, ANG, c_white, 1);
    draw_sprite_ext(sprBirdukusWehaHead, b_img, X + bodyX + lengthdir_x(-4, ANG - 90), Y + bodyY + lengthdir_y(-4, ANG - 90), wsc * tDIR, wsc, ANG, c_white, 1);
    draw_sprite_ext(sprBirdukusWehaWing, b_img + 4, X + lengthdir_x(-2 * tDIR, ANG) + lengthdir_x(7, ANG + 90), Y + lengthdir_y(-2 * tDIR, ANG) + lengthdir_y(7, ANG + 90), b_wingsout * (wsc * tDIR), b_wingsout * wsc, ANG + (tDIR * b_wing_ang), c_white, 1);
    if (use_bird_shift)
    {
        shader_reset();
    }
    return 1;
}

function scrCoopDrawChoiceWindowBg(arg0, arg1, arg2, arg3, arg4)
{
    var wspr = arg0;
    var wimg = arg1;
    var wx = arg2;
    var wy = arg3;
    var wscale = arg4;
    if (wspr == 1245 && choices >= 8)
    {
        var ox = sprite_get_xoffset(1245) * wscale;
        var oy = sprite_get_yoffset(1245) * wscale;
        var dx = wx - ox;
        var dy = wy - oy;
        var extra_h = (choices - 7) * cdist;
        var spr_w = sprite_get_width(1245);
        var spr_h = sprite_get_height(1245);
        var top_h = 80;
        var mid_h = 25;
        var bot_h = spr_h - (top_h + mid_h);
        var mid_scale_y = ((mid_h + extra_h) / mid_h) * wscale;
        draw_sprite_part_ext(1245, wimg, 0, 0, spr_w, top_h, dx, dy, wscale, wscale, c_white, 1);
        draw_sprite_part_ext(1245, wimg, 0, top_h, spr_w, mid_h, dx, dy + (top_h * wscale), wscale, mid_scale_y, c_white, 1);
        draw_sprite_part_ext(1245, wimg, 0, top_h + mid_h, spr_w, bot_h, dx, dy + ((top_h + mid_h + extra_h) * wscale), wscale, wscale, c_white, 1);
    }
    else
    {
        draw_sprite_ext(wspr, wimg, wx, wy, wscale, wscale, 0, c_white, 1);
    }
}

function scrCoopInsertMainMenu()
{
    var total = array_length_1d(ActionStrng);
    scrCoopLog("[objMenuWindow] BEFORE insert: choices=" + string(choices) + " total=" + string(total));
    var insert_at = -1;
    for (var i = 0; i < total; i += 1)
    {
        if (ActionStrng[i] == "New Game" || ActionStrng[i] == "NEW GAME" || ActionStrng[i] == "New (Beta)" || ActionStrng[i] == "Start Demo")
        {
            insert_at = i + 1;
            break;
        }
    }
    if (insert_at < 0)
    {
        insert_at = 1;
    }
    for (var i = total; i > insert_at; i -= 1)
    {
        ActionStrng[i] = ActionStrng[i - 1];
        str[i] = str[i - 1];
    }
    ActionStrng[insert_at] = "Online Coop";
    str[insert_at] = scrCoopLabel();
    choices += 1;
}

function scrCoopAdjustMainMenuLayout()
{
    if (choices >= 8)
    {
        windowsprite = 1245;
        y -= 10 * (choices - 7);
    }
    var dump = "";
    var total = array_length_1d(ActionStrng);
    for (var i = 0; i < total; i += 1)
    {
        dump += string(i) + ":" + string(ActionStrng[i]) + "(" + string(str[i]) + ") ";
    }
    scrCoopLog("[objMenuWindow] AFTER layout: choices=" + string(choices) + " x=" + string(x) + " y=" + string(y) + " wspr=" + string(windowsprite) + " items=" + dump);
}

function scrCoopInsertPauseMenu()
{
    var insert_at = 2;
    if (!global.bossmode_active)
    {
        if (global.multiplayer_available && (global.GAME_PLATFORM_STATE != 5 || global.RVAR[205]))
        {
            insert_at = 3;
        }
    }
    else
    {
        if (global.bossmode_practice)
        {
            insert_at = 4;
        }
        else
        {
            insert_at = 3;
        }
    }
    if (insert_at > (choices + 1))
    {
        insert_at = choices;
    }
    for (var i = choices + 1; i > insert_at; i -= 1)
    {
        str[i] = str[i - 1];
    }
    str[insert_at] = scrCoopLabel();
    coop_action_index = insert_at;
    choices += 1;
}

function scrCoopAdjustPauseMenuLayout()
{
    if (choices >= 7)
    {
        windowsprite = 1245;
    }
    if (choices >= 8)
    {
        y -= 9 * (choices - 7);
    }
}

function scrCoopHandlePauseAction()
{
    if (!variable_instance_exists(id, "coop_action_index"))
    {
        return false;
    }
    if (ACTION == coop_action_index)
    {
        instance_create_depth(0.5 * global.view_width, 0.5 * global.view_height, -1500, objCoopMenu);
        ACTION = -1;
        M = -1;
        return true;
    }
    if (ACTION > coop_action_index)
    {
        ACTION -= 1;
        choices -= 1;
    }
    return false;
}

function scrCoopCommitEditField()
{
    if (edit_field == 0)
    {
        var d = string_digits(edit_buf);
        if (string_length(d) > 0)
        {
            global.coop_host_port = clamp(round(real(d)), 1024, 65530);
        }
        scrCoopSaveConfig();
    }
    else if (edit_field == 1)
    {
        var cleaned = string_replace_all(edit_buf, " ", "");
        if (string_length(cleaned) > 0)
        {
            global.coop_join_addr = cleaned;
        }
        scrCoopSaveConfig();
    }
    else if (edit_field == 2)
    {
        var nm = edit_buf;
        if (string_length(nm) <= 0)
        {
            nm = "Wum";
        }
        if (string_length(nm) > 14)
        {
            nm = string_copy(nm, 1, 14);
        }
        global.coop_nickname = nm;
        global.coop_nick_customized = true;
        scrCoopSaveConfig();
        if (global.coop_mode == 1)
        {
            scrCoopBroadcastRoster();
        }
        else if (global.coop_mode == 2)
        {
            scrCoopSendClientHello();
        }
    }
    edit_field = -1;
}

function scrCoopBeginEditField(arg0)
{
    if (edit_field != -1 && edit_field != arg0)
    {
        scrCoopCommitEditField();
    }
    edit_field = arg0;
    keyboard_string = "";
    bs_hold = 0;
    if (arg0 == 0)
    {
        edit_buf = string(global.coop_host_port);
    }
    else if (arg0 == 1)
    {
        edit_buf = global.coop_join_addr;
    }
    else if (arg0 == 2)
    {
        edit_buf = global.coop_nickname;
    }
    scrSound(2);
}

function scrCoopFilterChars(arg0, arg1)
{
    var s = string(arg0);
    var mode = arg1;
    var out = "";
    var slen = string_length(s);
    for (var i = 1; i <= slen; i += 1)
    {
        var ch = string_char_at(s, i);
        var code = ord(ch);
        if (code < 32 || ch == "#" || ch == "|")
        {
            continue;
        }
        if (mode == 0)
        {
            if (code >= 48 && code <= 57)
            {
                out += ch;
            }
        }
        else if (mode == 1)
        {
            if ((code >= 48 && code <= 58) || ch == "." || ch == "-" || ch == "/" || ch == "_" || ch == "+" || (code >= 65 && code <= 90) || (code >= 97 && code <= 122))
            {
                out += ch;
            }
        }
        else
        {
            out += ch;
        }
    }
    return out;
}

function scrCoopTruncateVisual(arg0, arg1)
{
    var s = string(arg0);
    var max_u = arg1;
    var slen = string_length(s);
    var total_u = 0;
    for (var i = 1; i <= slen; i += 1)
    {
        var ch_code = ord(string_char_at(s, i));
        total_u += (ch_code >= 128) ? 2 : 1;
    }
    if (total_u <= max_u)
    {
        return s;
    }
    var keep_u = max(2, max_u - 2);
    var cur_u = 0;
    var out = "";
    for (var j = 1; j <= slen; j += 1)
    {
        var ch = string_char_at(s, j);
        var u = (ord(ch) >= 128) ? 2 : 1;
        if ((cur_u + u) > keep_u)
        {
            break;
        }
        out += ch;
        cur_u += u;
    }
    return out + "...";
}

function scrCoopParseSteamLobbiesSnapshot()
{
    var raw = wuppo_steam_get_lobbies_str();
    var slen = string_length(raw);
    lobby_cnt = 0;
    if (slen <= 0)
    {
        lobby_search_state = "failed";
        return 0;
    }

    var nl = string_pos("\n", raw);
    if (nl <= 0)
    {
        lobby_search_state = raw;
        return 0;
    }

    lobby_search_state = string_copy(raw, 1, nl - 1);
    var rest = string_copy(raw, nl + 1, slen - nl);

    while (string_length(rest) > 0 && lobby_cnt < 16)
    {
        var next_nl = string_pos("\n", rest);
        var line = "";
        if (next_nl > 0)
        {
            line = string_copy(rest, 1, next_nl - 1);
            rest = string_copy(rest, next_nl + 1, string_length(rest) - next_nl);
        }
        else
        {
            line = rest;
            rest = "";
        }

        if (string_length(line) <= 2)
        {
            continue;
        }

        var parts;
        var p_idx = 0;
        var rem = line;
        while (p_idx < 5)
        {
            var bar = string_pos("|", rem);
            if (bar <= 0)
            {
                break;
            }
            parts[p_idx] = string_copy(rem, 1, bar - 1);
            rem = string_copy(rem, bar + 1, string_length(rem) - bar);
            p_idx += 1;
        }
        parts[p_idx] = rem;

        if (p_idx == 5 && string_length(parts[0]) > 0)
        {
            lobby_id_arr[lobby_cnt] = parts[0];
            lobby_friend_arr[lobby_cnt] = (parts[1] == "1") ? 1 : 0;
            lobby_mem_arr[lobby_cnt] = clamp(round(real(string_digits(parts[2]))), 1, 4);
            lobby_max_arr[lobby_cnt] = clamp(round(real(string_digits(parts[3]))), 2, 4);
            lobby_ver_arr[lobby_cnt] = parts[4];
            lobby_name_arr[lobby_cnt] = parts[5];
            lobby_cnt += 1;
        }
    }

    if (lobby_sel >= max(1, min(5, lobby_cnt)) && lobby_sel != 5)
    {
        lobby_sel = max(0, min(5, lobby_cnt) - 1);
    }
    return lobby_cnt;
}

function scrCoopToggleSteamVisibility()
{
    if (!scrCoopSteamIsReady())
    {
        global.coop_status_msg = scrCoopText("未检测到 Steam 在线状态 · 仍可使用下方 IP:Port 直连", "Steam offline — Use IP:Port below for direct co-op");
        scrSound(1);
        return 0;
    }
    if (global.coop_mode == 2 || (variable_global_exists("coop_steam_joining") && global.coop_steam_joining))
    {
        scrSound(1);
        return 0;
    }
    global.coop_steam_public = !global.coop_steam_public;
    scrCoopSaveConfig();
    if (global.coop_mode == 1 && variable_global_exists("coop_steam_transport") && global.coop_steam_transport)
    {
        wuppo_steam_host_update_meta(scrCoopOnlineCount(), global.coop_steam_public ? 1 : 0, global.coop_nickname);
        var vis_txt = global.coop_steam_public ? scrCoopText("公开大厅 (所有人可搜)", "Public Lobby") : scrCoopText("仅好友可进", "Friends Only");
        global.coop_status_msg = scrCoopText("Steam 房间权限已切换为: " + vis_txt, "Steam Lobby visibility: " + vis_txt);
    }
    scrSound(2);
    return 1;
}

function scrCoopMenuStep()
{
    panel_w = 361;
    panel_h = 328;
    x = round((global.view_width - panel_w) * 0.5);
    y = round((global.view_height - panel_h) * 0.5);
    ui_time += 1;
    cursor_blink = (cursor_blink + 1) mod 40;

    if (!instance_exists(objPause) && !scrCoopIsInTitleScreen())
    {
        global.coop_suppress_pause = 3;
    }

    var curx = global.CursorXgui;
    var cury = global.CursorYgui;
    var m_click = window_has_focus() && mouse_check_button_pressed(mb_left);
    var gp_confirm = window_has_focus() && (edit_field == -1) && !m_click && ((global.SYSTEM == 2 && global.menu_select) || keyboard_check_pressed(vk_enter) || keyboard_check_pressed(vk_space));
    var tpressU = window_has_focus() && (edit_field == -1) && (global.menu_up || keyboard_check_pressed(vk_up));
    var tpressD = window_has_focus() && (edit_field == -1) && (global.menu_down || keyboard_check_pressed(vk_down));
    var tpressL = window_has_focus() && (edit_field == -1) && (global.menu_left || keyboard_check_pressed(vk_left));
    var tpressR = window_has_focus() && (edit_field == -1) && (global.menu_right || keyboard_check_pressed(vk_right));

    var close_hovered = (curx > ((x + panel_w) - 38) && curx < ((x + panel_w) - 12) && cury >= (y - 16) && cury <= (y + 4));
    if (m_click && close_hovered)
    {
        if (edit_field != -1) { scrCoopCommitEditField(); }
        scrSound(1);
        instance_destroy();
        exit;
    }

    if (sub_page == 1)
    {
        if ((ui_time mod 12) == 0)
        {
            scrCoopParseSteamLobbiesSnapshot();
        }
        if (ui_time > 3 && (keyboard_check_pressed(vk_escape) || global.pressCancelMenu))
        {
            sub_page = 0;
            scrSound(1);
            exit;
        }

        var vis_cnt = min(5, lobby_cnt);
        if (tpressD)
        {
            if (vis_cnt <= 0) { lobby_sel = 5; }
            else if (lobby_sel < (vis_cnt - 1)) { lobby_sel += 1; }
            else if (lobby_sel == (vis_cnt - 1)) { lobby_sel = 5; }
            else { lobby_sel = 0; }
            scrSound(2);
        }
        if (tpressU)
        {
            if (vis_cnt <= 0) { lobby_sel = 5; }
            else if (lobby_sel == 5) { lobby_sel = vis_cnt - 1; }
            else if (lobby_sel > 0) { lobby_sel -= 1; }
            else { lobby_sel = 5; }
            scrSound(2);
        }
        if (lobby_sel == 5)
        {
            if (tpressR) { sel_sub = 1; scrSound(2); }
            if (tpressL) { sel_sub = 0; scrSound(2); }
        }

        var lb_start_y = y + 84;
        var lb_row_h = 32;
        var lb_bot_y = y + 261;
        if (curx >= (x + 18) && curx <= (x + panel_w - 18))
        {
            for (var lr = 0; lr < vis_cnt; lr += 1)
            {
                var lry = lb_start_y + (lr * lb_row_h);
                if (cury >= lry && cury < (lry + 28))
                {
                    lobby_sel = lr;
                }
            }
            if (cury >= lb_bot_y && cury <= (lb_bot_y + 28))
            {
                lobby_sel = 5;
                sel_sub = (curx < (x + (panel_w * 0.5))) ? 0 : 1;
            }
        }

        if ((m_click || gp_confirm) && ui_time > 2)
        {
            if (lobby_sel >= 0 && lobby_sel < vis_cnt)
            {
                var pick_ver = lobby_ver_arr[lobby_sel];
                var my_ver = string(scrCoopProtocolVersion());
                if (string_length(pick_ver) > 0 && pick_ver != my_ver)
                {
                    var vmsg = scrCoopText("该房间协议版本不兼容 (对方 v" + pick_ver + " / 本地 v" + my_ver + ")", "Protocol mismatch (Room v" + pick_ver + " / Local v" + my_ver + ")");
                    global.coop_status_msg = vmsg;
                    scrCoopShowNetToast(vmsg, 1);
                    scrSound(1);
                }
                else
                {
                    var pick_id = lobby_id_arr[lobby_sel];
                    var pick_nm = lobby_name_arr[lobby_sel];
                    sub_page = 0;
                    scrSound(3);
                    scrCoopJoinSteamLobby(pick_id, pick_nm);
                }
            }
            else if (lobby_sel == 5)
            {
                if (sel_sub == 0)
                {
                    wuppo_steam_search_lobbies(string(scrCoopProtocolVersion()));
                    scrCoopParseSteamLobbiesSnapshot();
                    scrSound(2);
                }
                else
                {
                    sub_page = 0;
                    scrSound(1);
                }
            }
        }
        exit;
    }

    if (edit_field != -1)
    {
        if (keyboard_check(vk_control) && keyboard_check_pressed(ord("V")))
        {
            keyboard_string = "";
            if (clipboard_has_text())
            {
                var pasted = scrCoopFilterChars(clipboard_get_text(), edit_field);
                if (string_length(pasted) > 0)
                {
                    if (edit_field == 1 && (string_pos(".", pasted) > 0 || string_pos(":", pasted) > 0 || string_pos("/", pasted) > 0 || string_length(pasted) >= 15))
                    {
                        edit_buf = pasted;
                    }
                    else if (edit_field == 0)
                    {
                        edit_buf = pasted;
                    }
                    else
                    {
                        edit_buf += pasted;
                    }
                }
            }
        }
        else if (keyboard_check(vk_control) && keyboard_check_pressed(ord("A")))
        {
            keyboard_string = "";
            edit_buf = "";
        }

        if (string_length(keyboard_string) > 0)
        {
            var typed = scrCoopFilterChars(keyboard_string, edit_field);
            edit_buf += typed;
            keyboard_string = "";
        }

        var max_len = 14;
        if (edit_field == 0) { max_len = 5; }
        if (edit_field == 1) { max_len = 64; }
        if (string_length(edit_buf) > max_len)
        {
            edit_buf = string_copy(edit_buf, 1, max_len);
        }

        if (keyboard_check_pressed(vk_backspace))
        {
            if (string_length(edit_buf) > 0)
            {
                edit_buf = string_copy(edit_buf, 1, string_length(edit_buf) - 1);
            }
            bs_hold = 18;
        }
        else if (keyboard_check(vk_backspace))
        {
            if (bs_hold > 0)
            {
                bs_hold -= 1;
            }
            else
            {
                if (string_length(edit_buf) > 0)
                {
                    edit_buf = string_copy(edit_buf, 1, string_length(edit_buf) - 1);
                }
                bs_hold = 3;
            }
        }
        else if (keyboard_check_pressed(vk_delete))
        {
            edit_buf = "";
        }

        if (keyboard_check_pressed(vk_enter))
        {
            scrCoopCommitEditField();
            scrSound(3);
            exit;
        }
        if (keyboard_check_pressed(vk_escape))
        {
            edit_field = -1;
            keyboard_string = "";
            scrSound(1);
            exit;
        }
    }

    if (edit_field == -1 && ui_time > 3)
    {
        if (keyboard_check_pressed(vk_escape) || global.pressCancelMenu || (global.pressPause && instance_exists(objPause)))
        {
            scrSound(1);
            instance_destroy();
            exit;
        }
    }

    if (tpressD)
    {
        sel_row = (sel_row + 1) mod 7;
        scrSound(2);
    }
    if (tpressU)
    {
        sel_row = (sel_row + 6) mod 7;
        scrSound(2);
    }

    var start_x = x + 18;
    var start_y = y + 113;
    var row_h = 24;
    hover_part = 0;

    if (curx >= start_x && curx <= (x + panel_w - 18))
    {
        for (var r = 0; r < 6; r += 1)
        {
            var ry = start_y + (r * row_h);
            if (cury >= ry && cury < (ry + 22))
            {
                sel_row = r;
                if (r == 0 || r == 1 || r == 2)
                {
                    if (curx >= (x + panel_w - 102))
                    {
                        hover_part = 1;
                    }
                    else
                    {
                        hover_part = 0;
                    }
                }
            }
        }
        var bot_y = start_y + (6 * row_h) + 4;
        if (cury >= bot_y && cury <= (bot_y + 28))
        {
            sel_row = 6;
            if (curx < (x + (panel_w * 0.5)))
            {
                sel_sub = 0;
            }
            else
            {
                sel_sub = 1;
            }
        }
    }

    if (sel_row == 0 || sel_row == 2)
    {
        if (tpressR) { sel_sub = 1; }
        if (tpressL) { sel_sub = 0; }
    }
    else if (sel_row == 1)
    {
        if (tpressR)
        {
            if (sel_sub == 0) { sel_sub = 1; scrSound(2); }
            else { scrCoopToggleSteamVisibility(); }
        }
        else if (tpressL)
        {
            if (sel_sub == 1) { sel_sub = 0; scrSound(2); }
            else { scrCoopToggleSteamVisibility(); }
        }
    }
    else if (sel_row == 6)
    {
        if (tpressR) { sel_sub = 1; scrSound(2); }
        if (tpressL) { sel_sub = 0; scrSound(2); }
    }

    if (sel_row == 4)
    {
        if (tpressR)
        {
            global.coop_color_idx = (global.coop_color_idx + 1) mod 7;
            scrCoopSaveConfig();
            if (global.coop_mode == 1) { scrCoopBroadcastRoster(); }
            if (global.coop_mode == 2) { scrCoopSendClientHello(); }
            scrSound(2);
        }
        else if (tpressL)
        {
            global.coop_color_idx = (global.coop_color_idx + 6) mod 7;
            scrCoopSaveConfig();
            if (global.coop_mode == 1) { scrCoopBroadcastRoster(); }
            if (global.coop_mode == 2) { scrCoopSendClientHello(); }
            scrSound(2);
        }
    }
    else if (sel_row == 5)
    {
        if (tpressR || tpressL)
        {
            if (global.coop_mode == 0)
            {
                var bstep = tpressR ? 1 : 2;
                global.coop_boss_scale_mode = (global.coop_boss_scale_mode + bstep) mod 3;
                scrCoopSaveConfig();
                scrSound(2);
            }
            else
            {
                global.coop_status_msg = scrCoopText("Boss 血量倍率已锁定 · 仅限创建房间前修改", "Boss HP Scaling locked while in a room");
                scrSound(1);
            }
        }
    }

    if ((m_click || gp_confirm) && ui_time > 2)
    {
        var act_part = hover_part;
        if (gp_confirm)
        {
            act_part = sel_sub;
        }
        if (m_click && edit_field != -1)
        {
            var keep_editing = false;
            if (sel_row == 0 && act_part == 0 && edit_field == 0) { keep_editing = true; }
            if (sel_row == 2 && act_part == 0 && edit_field == 1) { keep_editing = true; }
            if (sel_row == 3 && edit_field == 2) { keep_editing = true; }
            if (!keep_editing)
            {
                scrCoopCommitEditField();
            }
        }

        if (sel_row == 0)
        {
            if (act_part == 1)
            {
                if (edit_field != -1) { scrCoopCommitEditField(); }
                scrSound(3);
                scrCoopStartHost();
            }
            else
            {
                scrCoopBeginEditField(0);
            }
        }
        else if (sel_row == 1)
        {
            if (act_part == 1)
            {
                if (edit_field != -1) { scrCoopCommitEditField(); }
                if (!scrCoopSteamIsReady())
                {
                    global.coop_status_msg = scrCoopText("未检测到 Steam 在线登录 · 请确认 Steam 已启动", "Steam not online — Start Steam client first");
                    scrSound(1);
                }
                else if (global.coop_mode == 0 && (!variable_global_exists("coop_steam_joining") || !global.coop_steam_joining))
                {
                    sub_page = 1;
                    lobby_sel = 0;
                    sel_sub = 1;
                    wuppo_steam_search_lobbies(string(scrCoopProtocolVersion()));
                    scrCoopParseSteamLobbiesSnapshot();
                    scrSound(3);
                }
                else
                {
                    scrCoopTriggerSteamInvite();
                }
            }
            else
            {
                scrCoopToggleSteamVisibility();
            }
        }
        else if (sel_row == 2)
        {
            if (act_part == 1)
            {
                if (edit_field != -1) { scrCoopCommitEditField(); }
                scrSound(3);
                scrCoopStartJoin();
            }
            else
            {
                scrCoopBeginEditField(1);
            }
        }
        else if (sel_row == 3)
        {
            if (edit_field == 2 && gp_confirm)
            {
                scrCoopCommitEditField();
                scrSound(3);
            }
            else
            {
                scrCoopBeginEditField(2);
            }
        }
        else if (sel_row == 4)
        {
            var dir_step = 1;
            if (m_click && curx >= (x + 190) && curx < (x + 245))
            {
                dir_step = 6;
            }
            global.coop_color_idx = (global.coop_color_idx + dir_step) mod 7;
            scrCoopSaveConfig();
            if (global.coop_mode == 1) { scrCoopBroadcastRoster(); }
            if (global.coop_mode == 2) { scrCoopSendClientHello(); }
            scrSound(2);
        }
        else if (sel_row == 5)
        {
            if (global.coop_mode == 0)
            {
                var dir_step = 1;
                if (m_click && curx >= (x + 190) && curx < (x + 245))
                {
                    dir_step = 2;
                }
                global.coop_boss_scale_mode = (global.coop_boss_scale_mode + dir_step) mod 3;
                scrCoopSaveConfig();
                scrSound(2);
            }
            else
            {
                global.coop_status_msg = scrCoopText("Boss 血量倍率已锁定 · 仅限创建房间前修改", "Boss HP Scaling locked while in a room");
                scrSound(1);
            }
        }
        else if (sel_row == 6)
        {
            if (sel_sub == 0)
            {
                if (global.coop_mode != 0 || (variable_global_exists("coop_steam_joining") && global.coop_steam_joining))
                {
                    scrSound(3);
                    scrCoopDisconnect(scrCoopText("已手动断开连接", "Disconnected"));
                }
                else
                {
                    scrSound(1);
                }
            }
            else
            {
                if (edit_field != -1) { scrCoopCommitEditField(); }
                if (instance_exists(objPause))
                {
                    with (objPause)
                    {
                        ResumeGame = true;
                    }
                }
                scrSound(1);
                instance_destroy();
                exit;
            }
        }
    }
}

function scrCoopMenuDraw()
{
    if (!visible)
    {
        exit;
    }
    var curx = global.CursorXgui;
    var cury = global.CursorYgui;
    var close_hovered = (curx > ((x + panel_w) - 38) && curx < ((x + panel_w) - 12) && cury >= (y - 16) && cury <= (y + 4));

    draw_sprite_ext(sprWindowIcons, 0, x + panel_w, y - 1, 1, 1, 0, c_maroon, 1);
    scrShaderHighlight(close_hovered, 3);
    draw_sprite_ext(sprWindowIcons, 5, (x + panel_w) - 4, y, 1, 1, 0, c_white, 1);
    scrShaderHighlight(false, false);

    draw_set_alpha_optimalised(1);
    draw_set_kolor_optimalised(16777215);
    draw_sprite_stretched(sprOpDE_window, 0, x, y, panel_w, panel_h);
    draw_sprite_ext(sprOptionsBlock, 0, x + 4, y + 4, 1, 1, 0, c_white, 1);

    var start_x = x + 14;
    draw_sprite_ext(sprOpDE_header, 0, start_x, y + 8, 1, 1, 0, c_white, 1);

    if (sub_page == 1)
    {
        scrCoopDrawText(start_x + 12, y + 16, scrCoopText("STEAM 在线房间列表", "STEAM CO-OP LOBBIES"), fa_left, 16777215, 0.95);
        var st_badge = scrCoopText("搜索中...", "SEARCHING...");
        var st_col = make_colour_rgb(255, 225, 115);
        if (lobby_search_state == "done")
        {
            st_badge = scrCoopText("找到 " + string(lobby_cnt) + " 个房间", string(lobby_cnt) + " FOUND");
            st_col = make_colour_rgb(130, 255, 175);
        }
        else if (lobby_search_state == "failed")
        {
            st_badge = scrCoopText("搜索失败", "FAILED");
            st_col = make_colour_rgb(255, 150, 140);
        }
        scrCoopDrawText(x + panel_w - 22, y + 16, st_badge, fa_right, st_col, 0.82);

        draw_set_alpha_optimalised(0.35);
        draw_set_kolor_optimalised(0);
        scrDrawRectangle(x + 16, y + 43, x + panel_w - 16, y + 76, false);
        draw_set_alpha_optimalised(1);
        draw_set_kolor_optimalised(16777215);
        scrCoopDrawText(x + 22, y + 48, scrCoopText("提示: 优先展示正在游玩的 Steam 好友房间 (含仅好友房) 与公开大厅", "Shows active Steam Friends' rooms (incl. Friends-Only) & Public lobbies"), fa_left, make_colour_rgb(220, 235, 250), 0.66);
        scrCoopDrawText(x + 22, y + 61, scrCoopText("也可直接在 Steam 好友列表右键【加入游戏】或接受 Shift+Tab 邀请", "You can also right-click a Friend -> Join Game or accept Shift+Tab invites"), fa_left, 12632256, 0.64);

        var vis_cnt = min(5, lobby_cnt);
        var lb_start_y = y + 84;
        var lb_row_h = 32;
        var lb_tile_x = x + 18;

        if (vis_cnt <= 0)
        {
            draw_set_alpha_optimalised(0.26);
            draw_set_kolor_optimalised(0);
            scrDrawRectangle(x + 18, lb_start_y, x + panel_w - 18, lb_start_y + 162, false);
            draw_set_alpha_optimalised(1);
            var empty_txt = (lobby_search_state == "searching")
                ? scrCoopText("正在检索 Steam 好友与全球公开联机房间...", "Searching Steam Friends & global public lobbies...")
                : scrCoopText("暂未发现可加入的 Steam 房间 — 可点下方【刷新列表】或让房主直接邀请你", "No open Steam lobbies found — Click Refresh or ask Host to Invite you");
            scrCoopDrawText(x + (panel_w * 0.5), lb_start_y + 72, empty_txt, fa_center, 14474460, 0.72);
        }
        else
        {
            for (var lr = 0; lr < vis_cnt; lr += 1)
            {
                var lry = lb_start_y + (lr * lb_row_h);
                var l_sel = (lobby_sel == lr);
                scrShaderHighlight(true, l_sel ? 0.72 : 1);
                draw_sprite_stretched(sprOpDE_tile, 0, lb_tile_x, lry, 246, 26);
                scrShaderHighlight(false, false);

                var is_fr = (lobby_friend_arr[lr] == 1);
                var tag_txt = is_fr ? scrCoopText("[好友] ", "[Friend] ") : scrCoopText("[公开] ", "[Public] ");
                var tag_col = is_fr ? make_colour_rgb(130, 255, 175) : make_colour_rgb(155, 225, 255);
                var h_nm = scrCoopTruncateVisual(lobby_name_arr[lr], 14);
                var cnt_txt = "(" + string(lobby_mem_arr[lr]) + "/" + string(lobby_max_arr[lr]) + ")";
                scrCoopDrawText(lb_tile_x + 8, lry + 6, tag_txt + h_nm, fa_left, tag_col, 0.80);
                scrCoopDrawText(lb_tile_x + 238, lry + 6, cnt_txt, fa_right, make_colour_rgb(255, 240, 175), 0.78);

                draw_sprite_stretched(sprOpDE_button, l_sel ? 1 : 0, x + panel_w - 91, lry + 1, 74, 25);
                scrCoopDrawText(x + panel_w - 54, lry + 6, scrCoopText("加入", "Join"), fa_center, 16777215, 0.82);
            }
        }

        var lb_bot_y = y + 261;
        var ref_hot = (lobby_sel == 5 && sel_sub == 0);
        var ret_hot = (lobby_sel == 5 && sel_sub == 1);
        draw_sprite_stretched(sprOpDE_button, ref_hot ? 1 : 0, lb_tile_x + 12, lb_bot_y, 140, 25);
        scrCoopDrawText(lb_tile_x + 82, lb_bot_y + 5, scrCoopText("刷新列表", "Refresh"), fa_center, 16777215, 0.85);

        draw_sprite_stretched(sprOpDE_button, ret_hot ? 1 : 0, lb_tile_x + 172, lb_bot_y, 140, 25);
        scrCoopDrawText(lb_tile_x + 242, lb_bot_y + 5, scrCoopText("返回上页", "Back"), fa_center, 16777215, 0.85);

        scrCoopDrawText(x + (panel_w * 0.5), y + panel_h - 20, scrCoopText("点击任意房间一键免组网穿透进房  |  按 ESC 返回上一页", "Click any room for NAT-free Steam P2P join  |  ESC to go back"), fa_center, 11579568, 0.68);
        exit;
    }

    scrCoopDrawText(start_x + 12, y + 16, scrCoopText("WUPPO 在线联机 (2-4人)", "WUPPO ONLINE CO-OP (2-4P)"), fa_left, 16777215, 0.95);

    var badge_str = scrCoopText("未连接", "OFFLINE");
    var badge_col = 12632256;
    if (variable_global_exists("coop_steam_joining") && global.coop_steam_joining)
    {
        badge_str = scrCoopText("Steam 进房中...", "STEAM JOINING");
        badge_col = make_colour_rgb(255, 225, 110);
    }
    else if (global.coop_mode == 1)
    {
        var h_prefix = (variable_global_exists("coop_steam_transport") && global.coop_steam_transport) ? "Steam房主 P1 (" : "房主 P1 (";
        badge_str = scrCoopText(h_prefix + string(scrCoopOnlineCount()) + "/4)", "HOST P1 (" + string(scrCoopOnlineCount()) + "/4)");
        badge_col = make_colour_rgb(120, 255, 160);
    }
    else if (global.coop_mode == 2)
    {
        if (global.coop_local_pid >= 2)
        {
            var c_prefix = (variable_global_exists("coop_steam_transport") && global.coop_steam_transport) ? "Steam P" : "客机 P";
            badge_str = scrCoopText(c_prefix + string(global.coop_local_pid), "CLIENT P" + string(global.coop_local_pid));
            badge_col = make_colour_rgb(110, 220, 255);
        }
        else
        {
            badge_str = scrCoopText("连接中...", "CONNECTING");
            badge_col = make_colour_rgb(255, 225, 110);
        }
    }
    scrCoopDrawText(x + panel_w - 22, y + 16, badge_str, fa_right, badge_col, 0.85);

    draw_set_alpha_optimalised(0.38);
    draw_set_kolor_optimalised(0);
    scrDrawRectangle(x + 16, y + 42, x + panel_w - 16, y + 108, false);
    draw_set_alpha_optimalised(0.16);
    draw_set_kolor_optimalised(16777215);
    scrDrawRectangle(x + 20, y + 61, x + panel_w - 20, y + 62, false);
    draw_set_alpha_optimalised(1);
    draw_set_kolor_optimalised(16777215);

    scrCoopDrawText(x + 22, y + 45, scrCoopTruncateVisual(global.coop_status_msg, 46), fa_left, make_colour_rgb(255, 240, 175), 0.74);

    if (global.coop_mode != 0 && instance_exists(objCoopManager))
    {
        draw_set_alpha_optimalised(0.14);
        draw_set_kolor_optimalised(16777215);
        scrDrawRectangle(x + 180, y + 64, x + 181, y + 105, false);
        draw_set_alpha_optimalised(1);

        var my_rm = scrCoopGetActualRoom();
        var cell_idx = 0;
        for (var i = 1; i <= 4; i += 1)
        {
            if (objCoopManager.slot_active[i])
            {
                var g_col = cell_idx mod 2;
                var g_row = cell_idx div 2;
                var cell_x = (g_col == 0) ? (x + 22) : (x + 186);
                var cell_y = (g_row == 0) ? (y + 66) : (y + 86);

                var has_ping = (i != 1 && objCoopManager.slot_ping[i] > 0);
                var nick_budget = has_ping ? 8 : 10;
                var raw_nick = string(objCoopManager.slot_name[i]);
                if (string_length(raw_nick) <= 0)
                {
                    raw_nick = "P" + string(i);
                }
                var short_nick = scrCoopTruncateVisual(raw_nick, nick_budget);

                var s_rm = objCoopManager.slot_room[i];
                var loc_str = "";
                if (s_rm < 0)
                {
                    loc_str = scrCoopText("主菜单", "Title");
                }
                else if (i == global.coop_local_pid)
                {
                    loc_str = scrCoopText("我", "Me");
                }
                else if (my_rm >= 0 && s_rm == my_rm)
                {
                    loc_str = scrCoopText("同房", "Here");
                }
                else
                {
                    loc_str = scrCoopTruncateVisual(scrCoopRoomLabel(s_rm), 8);
                }

                var ping_str = "";
                if (has_ping)
                {
                    ping_str = " " + string(objCoopManager.slot_ping[i]) + "ms";
                }

                var cell_txt = "P" + string(i) + ": " + short_nick + " · " + loc_str + ping_str;
                var cell_col = 15132390;
                if (i == global.coop_local_pid)
                {
                    cell_col = make_colour_rgb(225, 250, 230);
                }
                else if (objCoopManager.slot_color_idx[i] > 0)
                {
                    cell_col = merge_colour(15132390, scrCoopGetColorValue(objCoopManager.slot_color_idx[i]), 0.35);
                }
                scrCoopDrawText(cell_x, cell_y, cell_txt, fa_left, cell_col, 0.65);
                cell_idx += 1;
            }
        }
    }
    else
    {
        var offline_hint = scrCoopSteamIsReady()
            ? scrCoopText("支持 Steam 免组网直连 (建房后邀请好友 / 搜 Steam 房) 或 IP:Port 直连", "Steam P2P Ready (Host & Invite / Search Steam Rooms) or IP:Port")
            : scrCoopText("当前无在线房间 — 可创建房间或输入 IP:Port 加入", "No active session — Host a room or enter IP:Port to Join");
        scrCoopDrawText(x + 22, y + 75, offline_hint, fa_left, 13816530, 0.68);
    }

    var caret = (cursor_blink < 20) ? "_" : " ";
    var start_y = y + 113;
    var row_h = 24;
    var tile_x = x + 18;
    var st_ready = scrCoopSteamIsReady();

    for (var r = 0; r < 6; r += 1)
    {
        var ry = start_y + (r * row_h);
        var is_sel = (sel_row == r);
        var row_w = 324;
        if (r == 0 || r == 1 || r == 2)
        {
            row_w = 236;
        }
        scrShaderHighlight(true, is_sel ? 0.72 : 1);
        draw_sprite_stretched(sprOpDE_tile, 0, tile_x, ry, row_w, 21);
        scrShaderHighlight(false, false);

        if (r == 0)
        {
            scrCoopDrawText(tile_x + 8, ry + 4, scrCoopText("创建端口", "Host Port"), fa_left, 16777215, 0.84);
            var port_disp = (edit_field == 0) ? (edit_buf + caret) : string(global.coop_host_port);
            var pcol = (edit_field == 0) ? make_colour_rgb(255, 240, 110) : make_colour_rgb(185, 235, 255);
            scrCoopDrawText(tile_x + 106, ry + 4, "[" + port_disp + "]", fa_left, pcol, 0.84);

            var btn_hot = (is_sel && (hover_part == 1 || sel_sub == 1));
            draw_sprite_stretched(sprOpDE_button, btn_hot ? 1 : 0, x + panel_w - 101, ry - 1, 84, 22);
            var hbtn_txt = (global.coop_mode == 1) ? scrCoopText("重开房间", "Re-Host") : scrCoopText("创建房间", "Host");
            scrCoopDrawText(x + panel_w - 59, ry + 3, hbtn_txt, fa_center, 16777215, 0.84);
        }
        else if (r == 1)
        {
            var sbtn_hot = (is_sel && (hover_part == 1 || sel_sub == 1));
            if (!st_ready)
            {
                scrCoopDrawText(tile_x + 8, ry + 4, scrCoopText("Steam 联机: 未登录/离线", "Steam P2P: Offline"), fa_left, 9868950, 0.80);
                draw_sprite_stretched_ext(sprOpDE_button, 2, x + panel_w - 101, ry - 1, 84, 22, c_gray, 0.55);
                scrCoopDrawText(x + panel_w - 59, ry + 3, scrCoopText("搜 Steam 房", "Steam List"), fa_center, 8421504, 0.78);
            }
            else if (global.coop_mode == 2 || (variable_global_exists("coop_steam_joining") && global.coop_steam_joining))
            {
                var via_st = (variable_global_exists("coop_steam_transport") && global.coop_steam_transport);
                var tr_txt = via_st ? scrCoopText("通道: Steam P2P 免组网穿透", "Mode: Steam P2P Relay") : scrCoopText("通道: IP:Port 直连模式", "Mode: Direct IP:Port");
                scrCoopDrawText(tile_x + 8, ry + 4, tr_txt, fa_left, make_colour_rgb(160, 235, 255), 0.80);
                var can_inv_cli = (string_length(wuppo_steam_get_lobby_id_str()) > 0);
                if (can_inv_cli)
                {
                    draw_sprite_stretched(sprOpDE_button, sbtn_hot ? 1 : 0, x + panel_w - 101, ry - 1, 84, 22);
                    scrCoopDrawText(x + panel_w - 59, ry + 3, scrCoopText("邀请好友", "Invite"), fa_center, 16777215, 0.84);
                }
                else
                {
                    draw_sprite_stretched_ext(sprOpDE_button, 2, x + panel_w - 101, ry - 1, 84, 22, c_gray, 0.55);
                    scrCoopDrawText(x + panel_w - 59, ry + 3, scrCoopText("邀请好友", "Invite"), fa_center, 8421504, 0.84);
                }
            }
            else
            {
                scrCoopDrawText(tile_x + 8, ry + 4, scrCoopText("Steam 权限", "Steam Room"), fa_left, 16777215, 0.84);
                var vis_val = global.coop_steam_public ? scrCoopText("< 公开大厅 >", "< Public >") : scrCoopText("< 仅好友 >", "< Friends >");
                var vis_col = global.coop_steam_public ? make_colour_rgb(145, 255, 190) : make_colour_rgb(160, 225, 255);
                scrCoopDrawText(tile_x + 162, ry + 4, vis_val, fa_center, vis_col, 0.82);

                draw_sprite_stretched(sprOpDE_button, sbtn_hot ? 1 : 0, x + panel_w - 101, ry - 1, 84, 22);
                var sbtn_lbl = (global.coop_mode == 1) ? scrCoopText("邀请好友", "Invite") : scrCoopText("搜 Steam 房", "Steam List");
                scrCoopDrawText(x + panel_w - 59, ry + 3, sbtn_lbl, fa_center, 16777215, 0.80);
            }
        }
        else if (r == 2)
        {
            scrCoopDrawText(tile_x + 8, ry + 4, scrCoopText("直连地址", "IP:Port"), fa_left, 16777215, 0.84);
            var raw_ip_str = (edit_field == 1) ? (edit_buf + caret) : global.coop_join_addr;
            var ip_disp = scrCoopTruncateVisual(raw_ip_str, 21);
            var icol = (edit_field == 1) ? make_colour_rgb(255, 240, 110) : make_colour_rgb(185, 255, 200);
            scrCoopDrawText(tile_x + 76, ry + 4, ip_disp, fa_left, icol, 0.76);

            var btn_hot = (is_sel && (hover_part == 1 || sel_sub == 1));
            draw_sprite_stretched(sprOpDE_button, btn_hot ? 1 : 0, x + panel_w - 101, ry - 1, 84, 22);
            scrCoopDrawText(x + panel_w - 59, ry + 3, scrCoopText("加入房间", "Join"), fa_center, 16777215, 0.84);
        }
        else if (r == 3)
        {
            scrCoopDrawText(tile_x + 8, ry + 4, scrCoopText("玩家昵称 (点击修改)", "Player Nickname"), fa_left, 16777215, 0.84);
            var nm_disp = (edit_field == 2) ? (edit_buf + caret) : global.coop_nickname;
            var ncol = (edit_field == 2) ? make_colour_rgb(255, 240, 110) : 16777215;
            scrCoopDrawText(tile_x + 252, ry + 4, "[" + nm_disp + "]", fa_center, ncol, 0.84);
        }
        else if (r == 4)
        {
            scrCoopDrawText(tile_x + 8, ry + 4, scrCoopText("角色外观颜色", "Wum Tint Color"), fa_left, 16777215, 0.84);
            draw_sprite_ext(sprOpDE_arrows, 0, tile_x + 188, ry + 4, 1, 1, 0, c_white, 1);
            var cval = scrCoopGetColorValue(global.coop_color_idx);
            scrCoopDrawText(tile_x + 252, ry + 4, scrCoopGetColorName(global.coop_color_idx), fa_center, cval, 0.84);
        }
        else if (r == 5)
        {
            var bscale_editable = (global.coop_mode == 0);
            var eff_bmode = global.coop_boss_scale_mode;
            if (global.coop_mode == 2 && instance_exists(objCoopManager))
            {
                eff_bmode = objCoopManager.host_boss_scale_mode;
            }
            var lbl_col = bscale_editable ? 16777215 : 9868950;
            var val_col = bscale_editable ? 16777215 : 10526880;
            scrCoopDrawText(tile_x + 8, ry + 4, scrCoopText("Boss 血量动态倍率", "Boss HP Scaling"), fa_left, lbl_col, 0.84);
            if (bscale_editable)
            {
                draw_sprite_ext(sprOpDE_arrows, 0, tile_x + 188, ry + 4, 1, 1, 0, c_white, 1);
            }
            else
            {
                draw_sprite_ext(sprOpDE_arrows, 0, tile_x + 188, ry + 4, 1, 1, 0, c_gray, 0.30);
            }
            scrCoopDrawText(tile_x + 252, ry + 4, scrCoopGetBossScaleName(eff_bmode), fa_center, val_col, 0.78);
        }
    }

    var bot_y = start_y + (6 * row_h) + 4;
    var disc_enabled = (global.coop_mode != 0 || (variable_global_exists("coop_steam_joining") && global.coop_steam_joining));
    var disc_hot = (sel_row == 6 && sel_sub == 0);
    var back_hot = (sel_row == 6 && sel_sub == 1);

    if (!disc_enabled)
    {
        draw_sprite_stretched_ext(sprOpDE_button, 2, tile_x + 12, bot_y, 140, 25, c_gray, 0.55);
        scrCoopDrawText(tile_x + 82, bot_y + 5, scrCoopText("断开连接", "Disconnect"), fa_center, 8421504, 0.85);
    }
    else
    {
        draw_sprite_stretched(sprOpDE_button, disc_hot ? 1 : 0, tile_x + 12, bot_y, 140, 25);
        scrCoopDrawText(tile_x + 82, bot_y + 5, scrCoopText("断开连接", "Disconnect"), fa_center, 16777215, 0.85);
    }

    draw_sprite_stretched(sprOpDE_button, back_hot ? 1 : 0, tile_x + 172, bot_y, 140, 25);
    scrCoopDrawText(tile_x + 242, bot_y + 5, scrCoopText("返回游戏", "Back"), fa_center, 16777215, 0.85);

    scrCoopDrawText(x + (panel_w * 0.5), y + panel_h - 20, scrCoopText("支持 Steam 好友直连 / Ctrl+V 粘贴地址  |  按 F8 随时开关面板", "Steam Friends P2P / Ctrl+V paste  |  Press F8 anytime to toggle"), fa_center, 11579568, 0.66);
}

function scrCoopHasModalUiOpen()
{
    if (scrCoopIsInTitleScreen() || scrCoopIsGameFrozenByPause())
    {
        return true;
    }
    if (is_message())
    {
        return true;
    }
    if (instance_exists(objShopping) || instance_exists(objINVitems) || instance_exists(objINVfilmstrips) || instance_exists(objInventory) || instance_exists(objOtherWindow) || instance_exists(parChoiceWindow) || instance_exists(objQuickslotWindow) || instance_exists(objINVoptions) || instance_exists(objProgressWindow) || instance_exists(objOptionsDE) || instance_exists(objOptionsDE_binding) || instance_exists(objDialogueClose) || instance_exists(objDialogueChoice) || instance_exists(objPause) || instance_exists(objCoopMenu))
    {
        return true;
    }
    return false;
}

function scrCoopWorldNametagsDraw()
{
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0)
    {
        exit;
    }
    if (scrCoopHasModalUiOpen())
    {
        exit;
    }
    var my_rm = scrCoopGetActualRoom();
    if (my_rm < 0)
    {
        exit;
    }
    var gusc = global.guiScale;
    with (obj_remote_wum)
    {
        var r_dead_hide = (DEAD == 1 || (remote_pid >= 1 && remote_pid <= 4 && objCoopManager.slot_dead[remote_pid]));
        if (remote_active && remote_room == my_rm && !r_dead_hide)
        {
            var gx = gusc * (x - global.view0_left);
            var gy = gusc * ((y - 32) - global.view0_top);
            if (gx > -40 && gx < (global.view_width + 40) && gy > -20 && gy < (global.view_height + 20))
            {
                var tag = string(remote_name);
                if (string_length(tag) <= 0)
                {
                    tag = "Wum";
                }
                var pcol = scrCoopGetColorValue(remote_color_idx);
                scrCoopDrawText(gx, gy, tag, fa_center, pcol, 0.68);
            }
        }
    }
}

function scrCoopIsEscMapMenuOpen()
{
    return !scrCoopIsInTitleScreen() && instance_exists(objPause) && instance_exists(objPauseGameWindow) && !instance_exists(objCoopMenu);
}

function scrCoopHudDraw()
{
    scrCoopDebugHudDraw();
    if (net_toast_timer > 0 && string_length(net_toast_msg) > 0 && !instance_exists(objCoopMenu) && !scrCoopIsEscMapMenuOpen())
    {
        var nt_col = (net_toast_kind == 1) ? make_colour_rgb(255, 195, 120) : make_colour_rgb(140, 255, 185);
        scrCoopDrawText(global.view_width - 11, 7, net_toast_msg, fa_right, nt_col, 0.68);
    }
    if (global.coop_mode == 0 || instance_exists(objCoopMenu))
    {
        exit;
    }
    var my_rm = scrCoopGetActualRoom();
    var same_n = scrCoopSameRoomCount();

    if (scrCoopIsEscMapMenuOpen())
    {
        var hud_txt = "";
        var hud_col = make_colour_rgb(140, 255, 175);
        var online_n = scrCoopOnlineCount();

        var auth_tag = "";
        if (same_n > 0 && my_rm >= 0)
        {
            var am_hud_auth = scrCoopIsLocalInActiveBossFight() ? scrCoopAmIBossAuthority(my_rm) : scrCoopAmIRoomAuthority(my_rm);
            if (am_hud_auth)
            {
                auth_tag = scrCoopText("·控怪", "/Auth");
            }
            else
            {
                auth_tag = scrCoopText("·同步", "/Sync");
            }
        }

        var boss_tag = "";
        if (instance_exists(objBossHP))
        {
            var bmult = scrCoopGetBossHpMultiplier();
            if (bmult > 1.01)
            {
                boss_tag = scrCoopText(" · Boss:" + string_format(bmult, 1, 1) + "x", " | Boss:" + string_format(bmult, 1, 1) + "x");
            }
        }

        if (global.coop_mode == 1)
        {
            var h_tr = (variable_global_exists("coop_steam_transport") && global.coop_steam_transport && string_length(wuppo_steam_get_lobby_id_str()) > 0) ? "Steam+:" : ":";
            hud_txt = scrCoopText("联机房主 " + h_tr + string(global.coop_host_port) + " · " + string(online_n) + "/4人 · 同房:" + string(same_n) + auth_tag + boss_tag, "Host " + h_tr + string(global.coop_host_port) + " | " + string(online_n) + "/4P | Here:" + string(same_n) + auth_tag + boss_tag);
        }
        else if (global.coop_mode == 2)
        {
            if (client_connecting)
            {
                hud_txt = scrCoopText("正在连接房主...", "Connecting...");
                hud_col = make_colour_rgb(255, 230, 120);
            }
            else
            {
                var my_pg = 0;
                if (global.coop_local_pid >= 2 && global.coop_local_pid <= 4)
                {
                    my_pg = slot_ping[global.coop_local_pid];
                }
                var c_tr = (variable_global_exists("coop_steam_transport") && global.coop_steam_transport) ? " Steam " : " 在线 ";
                hud_txt = scrCoopText("P" + string(global.coop_local_pid) + c_tr + string(my_pg) + "ms · " + string(online_n) + "/4人 · 同房:" + string(same_n) + auth_tag + boss_tag, "P" + string(global.coop_local_pid) + " " + string(my_pg) + "ms | " + string(online_n) + "/4P | Here:" + string(same_n) + auth_tag + boss_tag);
                hud_col = make_colour_rgb(125, 225, 255);
            }
        }

        var rx2 = global.view_width - 5;
        scrCoopDrawText(rx2 - 6, 7, hud_txt, fa_right, hud_col, 0.68);
    }

    if (!scrCoopIsMenuHidingDialogue() && same_n > 0 && my_rm >= 0 && !scrCoopIsInTitleScreen() && !scrCoopIsLocalInActiveBossFight() && !scrCoopIsLocalBossPrereqMet(my_rm, 0))
    {
        var mate_fighting_boss = false;
        for (var bi = 1; bi <= 4; bi += 1)
        {
            if (bi != global.coop_local_pid && slot_active[bi] && slot_room[bi] == my_rm && slot_in_boss[bi])
            {
                mate_fighting_boss = true;
                break;
            }
        }
        if (mate_fighting_boss)
        {
            var phase_msg = scrCoopText("队友正在进行 Boss 战（你尚未触发前置剧情）", "Teammate is in a Boss fight (Story prerequisite not met)");
            var pcx = global.view_width * 0.5;
            var pby = 26;
            scrCoopDrawText(pcx, pby + 1, phase_msg, fa_center, make_colour_rgb(255, 220, 115), 0.72);
        }
    }
}

function scrCoopDrawRemoteCarriedItem(arg0, arg1, arg2, arg3)
{
    var item_id = arg0;
    var dx = arg1;
    var dy = arg2;
    var base_ang = arg3;

    if (item_id == 75 || item_id == 76)
    {
        var b_ang = base_ang + lengthdir_x(-5, pd) + (wspeed * 3);
        var h1 = 13 - (variable_instance_exists(id, "duck") ? duck : 0);
        var boby = UD[0] + UD[1] + (UD[2] * 1.5) + lengthdir_y(0.5, pd) + wepup;
        var bx = dx + lengthdir_x(h1, b_ang + 90);
        var by = dy + boby + lengthdir_y(h1, b_ang + 90) + lengthdir_y(1, pd);
        var bimg = floor(current_time / 166) mod 4;
        draw_sprite_ext(1322, bimg, bx, by, dir, 1, b_ang, c_white, image_alpha);
        draw_sprite_ext(sprBliekFace, 0, bx, by, dir, 1, b_ang, c_white, image_alpha);
        var ldx1 = lengthdir_x(8, b_ang + 90);
        var ldy1 = lengthdir_y(8, b_ang + 90);
        var pd1 = lengthdir_x(-20, pd) + 90 + b_ang;
        var ldx2 = ldx1 + lengthdir_x(8, pd1);
        var ldy2 = ldy1 + lengthdir_y(8, pd1);
        draw_sprite_ext(sprBliekArm1, 0, bx + ldx1, by + ldy1, 1, 1, pd1, c_white, image_alpha);
        draw_sprite_ext(sprBliekArm2, 0, bx + ldx2, by + ldy2, 1, 1, pd, c_white, image_alpha);
        return 1;
    }
    if (item_id == 65)
    {
        var mf_ang = base_ang + lengthdir_x(-5, pd) + (wspeed * 3);
        var mf_dir = (pd >= 90 && pd < 270) ? -1 : 1;
        var mf_img = floor(current_time / 166) mod 4;
        var mflax = dx + lengthdir_x(8, mf_ang) + lengthdir_x(3, mf_ang + 90);
        var mflay = dy + lengthdir_y(8, mf_ang) + lengthdir_y(3, mf_ang + 90);
        var mfrax = dx + lengthdir_x(-7, mf_ang) + lengthdir_x(3, mf_ang + 90);
        var mfray = dy + lengthdir_y(-7, mf_ang) + lengthdir_y(3, mf_ang + 90);
        var mfhx = dx + lengthdir_x(7, mf_ang + 90) + lengthdir_x(0.5, pd);
        var mfhy = dy + lengthdir_y(7, mf_ang + 90) + lengthdir_y(0.5, pd);
        var mfmx = dx + lengthdir_x(3, mf_ang + 90) + lengthdir_x(1, pd);
        var mfmy = dy + lengthdir_y(3, mf_ang + 90) + lengthdir_y(1, pd);
        var mf_col = variable_global_exists("minifnakcolor") ? global.minifnakcolor : c_white;
        draw_sprite_ext(sprMiniFnakArm, 0, mflax, mflay, 1, 1, mf_ang, c_white, image_alpha);
        draw_sprite_ext(sprMiniFnakArm, 0, mfrax, mfray, -1, 1, mf_ang, c_white, image_alpha);
        draw_sprite_ext(41, mf_img, dx, dy, mf_dir, 1, mf_ang, mf_col, image_alpha);
        draw_sprite_ext(sprFnakFace, 0, mfmx, mfmy, mf_dir, 1, mf_ang, c_white, image_alpha);
        draw_sprite_ext(39, mf_img, mfhx, mfhy, mf_dir, 1, mf_ang, c_white, image_alpha);
        return 1;
    }
    if (item_id == 118)
    {
        draw_sprite_ext(sprBoboKnevisHat, 0, dx, dy, dir, 1, base_ang, c_white, image_alpha);
        return 1;
    }
    return 0;
}
