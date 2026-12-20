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
            if ((code >= 48 && code <= 58) || ch == "." || ch == "-" || (code >= 65 && code <= 90) || (code >= 97 && code <= 122))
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

function scrCoopMenuStep()
{
    panel_w = 361;
    panel_h = 314;
    x = round((global.view_width - panel_w) * 0.5);
    y = round((global.view_height - panel_h) * 0.5);
    ui_time += 1;
    cursor_blink = (cursor_blink + 1) mod 40;

    if (!instance_exists(objPause) && !scrCoopIsInTitleScreen())
    {
        global.coop_suppress_pause = 3;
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
                    if (edit_field == 1 && (string_pos(".", pasted) > 0 || string_pos(":", pasted) > 0))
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
        if (edit_field == 1) { max_len = 28; }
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

    var curx = global.CursorXgui;
    var cury = global.CursorYgui;
    var m_click = window_has_focus() && mouse_check_button_pressed(mb_left);
    var gp_confirm = window_has_focus() && (edit_field == -1) && !m_click && ((global.SYSTEM == 2 && global.menu_select) || keyboard_check_pressed(vk_enter) || keyboard_check_pressed(vk_space));
    var tpressU = window_has_focus() && (edit_field == -1) && (global.menu_up || keyboard_check_pressed(vk_up));
    var tpressD = window_has_focus() && (edit_field == -1) && (global.menu_down || keyboard_check_pressed(vk_down));
    var tpressL = window_has_focus() && (edit_field == -1) && (global.menu_left || keyboard_check_pressed(vk_left));
    var tpressR = window_has_focus() && (edit_field == -1) && (global.menu_right || keyboard_check_pressed(vk_right));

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
        sel_row = (sel_row + 1) mod 6;
        scrSound(2);
    }
    if (tpressU)
    {
        sel_row = (sel_row + 5) mod 6;
        scrSound(2);
    }

    var close_hovered = (curx > ((x + panel_w) - 38) && curx < ((x + panel_w) - 12) && cury >= (y - 16) && cury <= (y + 4));
    if (m_click && close_hovered)
    {
        if (edit_field != -1) { scrCoopCommitEditField(); }
        scrSound(1);
        instance_destroy();
        exit;
    }

    var start_x = x + 18;
    var start_y = y + 118;
    var row_h = 26;
    hover_part = 0;

    if (curx >= start_x && curx <= (x + panel_w - 18))
    {
        for (var r = 0; r < 5; r += 1)
        {
            var ry = start_y + (r * row_h);
            if (cury >= ry && cury < (ry + 23))
            {
                sel_row = r;
                if (r == 0 || r == 1)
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
        var bot_y = start_y + (5 * row_h) + 4;
        if (cury >= bot_y && cury <= (bot_y + 28))
        {
            sel_row = 5;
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

    if (sel_row == 0 || sel_row == 1)
    {
        if (tpressR) { sel_sub = 1; }
        if (tpressL) { sel_sub = 0; }
    }
    else if (sel_row == 5)
    {
        if (tpressR) { sel_sub = 1; scrSound(2); }
        if (tpressL) { sel_sub = 0; scrSound(2); }
    }

    if (sel_row == 3)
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
    else if (sel_row == 4)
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
            if (sel_row == 1 && act_part == 0 && edit_field == 1) { keep_editing = true; }
            if (sel_row == 2 && edit_field == 2) { keep_editing = true; }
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
                scrSound(3);
                scrCoopStartJoin();
            }
            else
            {
                scrCoopBeginEditField(1);
            }
        }
        else if (sel_row == 2)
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
        else if (sel_row == 3)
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
        else if (sel_row == 4)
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
        else if (sel_row == 5)
        {
            if (sel_sub == 0)
            {
                if (global.coop_mode != 0)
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
    scrCoopDrawText(start_x + 12, y + 16, scrCoopText("WUPPO 在线联机 (2-4人)", "WUPPO ONLINE CO-OP (2-4P)"), fa_left, 16777215, 0.95);

    var badge_str = scrCoopText("未连接", "OFFLINE");
    var badge_col = 12632256;
    if (global.coop_mode == 1)
    {
        badge_str = scrCoopText("房主 P1 (" + string(scrCoopOnlineCount()) + "/4)", "HOST P1 (" + string(scrCoopOnlineCount()) + "/4)");
        badge_col = make_colour_rgb(120, 255, 160);
    }
    else if (global.coop_mode == 2)
    {
        if (global.coop_local_pid >= 2)
        {
            badge_str = scrCoopText("客机 P" + string(global.coop_local_pid), "CLIENT P" + string(global.coop_local_pid));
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
    scrDrawRectangle(x + 16, y + 44, x + panel_w - 16, y + 112, false);
    draw_set_alpha_optimalised(0.16);
    draw_set_kolor_optimalised(16777215);
    scrDrawRectangle(x + 20, y + 64, x + panel_w - 20, y + 65, false);
    draw_set_alpha_optimalised(1);
    draw_set_kolor_optimalised(16777215);

    scrCoopDrawText(x + 22, y + 48, global.coop_status_msg, fa_left, make_colour_rgb(255, 240, 175), 0.76);

    if (global.coop_mode != 0 && instance_exists(objCoopManager))
    {
        draw_set_alpha_optimalised(0.14);
        draw_set_kolor_optimalised(16777215);
        scrDrawRectangle(x + 180, y + 67, x + 181, y + 109, false);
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
                var cell_y = (g_row == 0) ? (y + 69) : (y + 89);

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
        var offline_hint = scrCoopText("当前无在线房间 — 可创建房间或输入 IP:Port 加入", "No active session — Host a room or enter IP:Port to Join");
        scrCoopDrawText(x + 22, y + 77, offline_hint, fa_left, 13816530, 0.70);
    }

    var caret = (cursor_blink < 20) ? "_" : " ";
    var start_y = y + 118;
    var row_h = 26;
    var tile_x = x + 18;

    for (var r = 0; r < 5; r += 1)
    {
        var ry = start_y + (r * row_h);
        var is_sel = (sel_row == r);
        var row_w = 324;
        if (r == 0 || r == 1)
        {
            row_w = 236;
        }
        scrShaderHighlight(true, is_sel ? 0.72 : 1);
        draw_sprite_stretched(sprOpDE_tile, 0, tile_x, ry, row_w, 22);
        scrShaderHighlight(false, false);

        if (r == 0)
        {
            scrCoopDrawText(tile_x + 8, ry + 5, scrCoopText("创建端口", "Host Port"), fa_left, 16777215, 0.85);
            var port_disp = (edit_field == 0) ? (edit_buf + caret) : string(global.coop_host_port);
            var pcol = (edit_field == 0) ? make_colour_rgb(255, 240, 110) : make_colour_rgb(185, 235, 255);
            scrCoopDrawText(tile_x + 106, ry + 5, "[" + port_disp + "]", fa_left, pcol, 0.85);

            var btn_hot = (is_sel && (hover_part == 1 || sel_sub == 1));
            draw_sprite_stretched(sprOpDE_button, btn_hot ? 1 : 0, x + panel_w - 101, ry - 1, 84, 24);
            var hbtn_txt = (global.coop_mode == 1) ? scrCoopText("重开房间", "Re-Host") : scrCoopText("创建房间", "Host");
            scrCoopDrawText(x + panel_w - 59, ry + 4, hbtn_txt, fa_center, 16777215, 0.85);
        }
        else if (r == 1)
        {
            scrCoopDrawText(tile_x + 8, ry + 5, scrCoopText("直连地址", "IP:Port"), fa_left, 16777215, 0.85);
            var ip_disp = (edit_field == 1) ? (edit_buf + caret) : global.coop_join_addr;
            var icol = (edit_field == 1) ? make_colour_rgb(255, 240, 110) : make_colour_rgb(185, 255, 200);
            scrCoopDrawText(tile_x + 76, ry + 5, ip_disp, fa_left, icol, 0.78);

            var btn_hot = (is_sel && (hover_part == 1 || sel_sub == 1));
            draw_sprite_stretched(sprOpDE_button, btn_hot ? 1 : 0, x + panel_w - 101, ry - 1, 84, 24);
            scrCoopDrawText(x + panel_w - 59, ry + 4, scrCoopText("加入房间", "Join"), fa_center, 16777215, 0.85);
        }
        else if (r == 2)
        {
            scrCoopDrawText(tile_x + 8, ry + 5, scrCoopText("玩家昵称 (点击修改)", "Player Nickname"), fa_left, 16777215, 0.85);
            var nm_disp = (edit_field == 2) ? (edit_buf + caret) : global.coop_nickname;
            var ncol = (edit_field == 2) ? make_colour_rgb(255, 240, 110) : 16777215;
            scrCoopDrawText(tile_x + 252, ry + 5, "[" + nm_disp + "]", fa_center, ncol, 0.85);
        }
        else if (r == 3)
        {
            scrCoopDrawText(tile_x + 8, ry + 5, scrCoopText("角色外观颜色", "Wum Tint Color"), fa_left, 16777215, 0.85);
            draw_sprite_ext(sprOpDE_arrows, 0, tile_x + 188, ry + 5, 1, 1, 0, c_white, 1);
            var cval = scrCoopGetColorValue(global.coop_color_idx);
            scrCoopDrawText(tile_x + 252, ry + 5, scrCoopGetColorName(global.coop_color_idx), fa_center, cval, 0.85);
        }
        else if (r == 4)
        {
            var bscale_editable = (global.coop_mode == 0);
            var eff_bmode = global.coop_boss_scale_mode;
            if (global.coop_mode == 2 && instance_exists(objCoopManager))
            {
                eff_bmode = objCoopManager.host_boss_scale_mode;
            }
            var lbl_col = bscale_editable ? 16777215 : 9868950;
            var val_col = bscale_editable ? 16777215 : 10526880;
            scrCoopDrawText(tile_x + 8, ry + 5, scrCoopText("Boss 血量动态倍率", "Boss HP Scaling"), fa_left, lbl_col, 0.85);
            if (bscale_editable)
            {
                draw_sprite_ext(sprOpDE_arrows, 0, tile_x + 188, ry + 5, 1, 1, 0, c_white, 1);
            }
            else
            {
                draw_sprite_ext(sprOpDE_arrows, 0, tile_x + 188, ry + 5, 1, 1, 0, c_gray, 0.30);
            }
            scrCoopDrawText(tile_x + 252, ry + 5, scrCoopGetBossScaleName(eff_bmode), fa_center, val_col, 0.78);
        }
    }

    var bot_y = start_y + (5 * row_h) + 5;
    var disc_enabled = (global.coop_mode != 0);
    var disc_hot = (sel_row == 5 && sel_sub == 0);
    var back_hot = (sel_row == 5 && sel_sub == 1);

    if (!disc_enabled)
    {
        draw_sprite_stretched_ext(sprOpDE_button, 2, tile_x + 12, bot_y, 140, 26, c_gray, 0.55);
        scrCoopDrawText(tile_x + 82, bot_y + 6, scrCoopText("断开连接", "Disconnect"), fa_center, 8421504, 0.85);
    }
    else
    {
        draw_sprite_stretched(sprOpDE_button, disc_hot ? 1 : 0, tile_x + 12, bot_y, 140, 26);
        scrCoopDrawText(tile_x + 82, bot_y + 6, scrCoopText("断开连接", "Disconnect"), fa_center, 16777215, 0.85);
    }

    draw_sprite_stretched(sprOpDE_button, back_hot ? 1 : 0, tile_x + 172, bot_y, 140, 26);
    scrCoopDrawText(tile_x + 242, bot_y + 6, scrCoopText("返回游戏", "Back"), fa_center, 16777215, 0.85);

    scrCoopDrawText(x + (panel_w * 0.5), y + panel_h - 21, scrCoopText("支持 Ctrl+V 粘贴 IP:Port  |  按 F8 可随时开关此面板", "Ctrl+V pastes IP:Port  |  Press F8 anytime to toggle"), fa_center, 11579568, 0.68);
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

function scrCoopParseRoomGridXY(arg0)
{
    var rm_id = arg0;
    var res;
    res[0] = false;
    res[1] = 0;
    res[2] = 0;
    if (rm_id < 0 || !room_exists(rm_id))
    {
        return res;
    }
    var rname = room_get_name(rm_id);
    if (string_pos("rm_", rname) != 1)
    {
        return res;
    }
    var rest = string_delete(rname, 1, 3);
    var upos = string_pos("_", rest);
    if (upos <= 1 || upos >= string_length(rest))
    {
        return res;
    }
    var sx = string_copy(rest, 1, upos - 1);
    var sy = string_copy(rest, upos + 1, string_length(rest) - upos);
    if (string_pos("_", sy) > 0)
    {
        return res;
    }
    var neg_x = false;
    var c1x = string_char_at(sx, 1);
    if (c1x == "m" || c1x == "-")
    {
        neg_x = true;
        sx = string_delete(sx, 1, 1);
    }
    var neg_y = false;
    var c1y = string_char_at(sy, 1);
    if (c1y == "m" || c1y == "-")
    {
        neg_y = true;
        sy = string_delete(sy, 1, 1);
    }
    if (string_length(sx) <= 0 || string_digits(sx) != sx || string_length(sy) <= 0 || string_digits(sy) != sy)
    {
        return res;
    }
    var rx = round(real(sx)) * (neg_x ? -1 : 1);
    var ry = round(real(sy)) * (neg_y ? -1 : 1);
    if (abs(rx) > 500 || abs(ry) > 500 || (rx == 111 && ry == 111) || rx == -1346 || (rx == 6 && ry > 12) || (rx > 6 && (ry == 205 || ry == 275)))
    {
        return res;
    }
    res[0] = true;
    res[1] = rx;
    res[2] = ry;
    return res;
}

function scrCoopMinimapGetPeerColor(arg0, arg1)
{
    var pid = arg0;
    var cidx = arg1;
    if (cidx > 0)
    {
        return scrCoopGetColorValue(cidx);
    }
    switch (pid)
    {
        case 1: return make_colour_rgb(105, 215, 255);
        case 2: return make_colour_rgb(255, 140, 190);
        case 3: return make_colour_rgb(125, 245, 175);
        case 4: return make_colour_rgb(200, 155, 255);
        default: return make_colour_rgb(105, 215, 255);
    }
}

function scrCoopDrawMinimapPeers(arg0, arg1, arg2, arg3, arg4, arg5, arg6)
{
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0 || !instance_exists(objCoopManager))
    {
        return 0;
    }
    var drax = arg0;
    var dray = arg1;
    var width = arg2;
    var height = arg3;
    var getarea = arg4;
    var area_colour = arg5;
    var icon_color = arg6;

    var peer_pid;
    var peer_rx;
    var peer_ry;
    var peer_cidx;
    var peer_dead;
    var peer_done;
    var pcnt = 0;

    for (var p = 1; p <= 4; p += 1)
    {
        if (p != global.coop_local_pid && objCoopManager.slot_active[p])
        {
            var prm = objCoopManager.slot_room[p];
            var parsed = scrCoopParseRoomGridXY(prm);
            if (parsed[0])
            {
                var trx = parsed[1];
                var try_y = parsed[2];
                if (scrMinimapGetArea(trx, try_y) == getarea)
                {
                    peer_pid[pcnt] = p;
                    peer_rx[pcnt] = trx;
                    peer_ry[pcnt] = try_y;
                    peer_cidx[pcnt] = objCoopManager.slot_color_idx[p];
                    peer_dead[pcnt] = objCoopManager.slot_dead[p];
                    peer_done[pcnt] = false;
                    pcnt += 1;
                }
            }
        }
    }
    if (pcnt <= 0)
    {
        return 0;
    }

    var aniscal_calc = (time * 0.1) - 0.35;
    var p_aniscal = clamp(aniscal_calc, 0, 1);
    if (aniscal_calc < 1.5707963267948966 && aniscal_calc > 0)
    {
        p_aniscal += (0.25 * sin(2 * aniscal_calc));
    }
    if (p_aniscal <= 0.02)
    {
        return 0;
    }

    var std_spr = scrMinimapGetRoomSprite(16, 12);
    var grid_h = ds_grid_height(minimap);
    var grid_w = ds_grid_width(minimap);
    var out_col = merge_colour(icon_color, c_black, 0.58);

    draw_set_font(global.font_small_n_white);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);

    for (var i = 0; i < pcnt; i += 1)
    {
        if (peer_done[i])
        {
            continue;
        }
        var cx_grid = peer_rx[i];
        var cy_grid = peer_ry[i];
        var grp_idx;
        var grp_cnt = 0;
        for (var j = i; j < pcnt; j += 1)
        {
            if (!peer_done[j] && peer_rx[j] == cx_grid && peer_ry[j] == cy_grid)
            {
                grp_idx[grp_cnt] = j;
                grp_cnt += 1;
                peer_done[j] = true;
            }
        }

        var is_explored = false;
        var cell_spr = scrMinimapGetRoomSprite(cx_grid, cy_grid);
        var has_facility = false;
        for (var r = 0; r < grid_h; r += 1)
        {
            if (ds_grid_get(minimap, 0, r) == -1)
            {
                break;
            }
            if (ds_grid_get(minimap, 4, r) == getarea && ds_grid_get(minimap, 2, r) == cx_grid && ds_grid_get(minimap, 3, r) == cy_grid)
            {
                is_explored = true;
                var gspr = ds_grid_get(minimap, 5, r);
                if (gspr > 0)
                {
                    cell_spr = gspr;
                }
                var hb = (ds_grid_get(minimap, 6, r) == 1);
                var hs = (ds_grid_get(minimap, 7, r) == 1);
                var hp = (grid_w > 8 && ds_grid_get(minimap, 8, r) == 1);
                has_facility = (hb || hs || hp);
                break;
            }
        }

        var has_local = (global.room_x == cx_grid && global.room_y == cy_grid);
        var has_poi = false;
        for (var pa = 0; pa < array_length_1d(points_of_interest_main); pa += 2)
        {
            if (points_of_interest_main[pa] == cx_grid && points_of_interest_main[pa + 1] == cy_grid)
            {
                has_poi = true;
                break;
            }
        }
        if (!has_poi)
        {
            for (var pb = 0; pb < array_length_1d(points_of_interest_side); pb += 2)
            {
                if (points_of_interest_side[pb] == cx_grid && points_of_interest_side[pb + 1] == cy_grid)
                {
                    has_poi = true;
                    break;
                }
            }
        }

        var base_x = drax + (cx_grid * width);
        var base_y = dray + (cy_grid * height);
        var center_x = base_x - sprite_get_xoffset(cell_spr) + (0.5 * sprite_get_width(cell_spr));
        var center_y = base_y - sprite_get_yoffset(cell_spr) + (0.5 * sprite_get_height(cell_spr));
        var first_col = scrCoopMinimapGetPeerColor(peer_pid[grp_idx[0]], peer_cidx[grp_idx[0]]);

        if (!is_explored)
        {
            draw_sprite_ext(cell_spr, 0, base_x, base_y, 0.95 * p_aniscal, 0.95 * p_aniscal, 0, merge_colour(area_colour, c_black, 0.55), 0.36);
            var upulse = 0.24 + lengthdir_x(0.09, 0.26 * current_time);
            draw_sprite_ext(cell_spr, 0, base_x, base_y, 0.88 * p_aniscal, 0.88 * p_aniscal, 0, merge_colour(area_colour, first_col, 0.45), upulse);
        }
        else if (!has_local)
        {
            draw_sprite_ext(cell_spr, 0, base_x, base_y, 0.96 * p_aniscal, 0.96 * p_aniscal, 0, first_col, 0.16 + lengthdir_x(0.09, 0.26 * current_time));
        }

        var center_busy = (has_local || has_facility);
        for (var k = 0; k < grp_cnt; k += 1)
        {
            var idx = grp_idx[k];
            var t_pid = peer_pid[idx];
            var t_col = scrCoopMinimapGetPeerColor(t_pid, peer_cidx[idx]);
            var t_dead = peer_dead[idx];
            if (t_dead)
            {
                t_col = make_colour_rgb(255, 95, 95);
            }

            var ico_scale = 0.90;
            var off_x = 0;
            var off_y = 0;
            if (!center_busy)
            {
                if (grp_cnt == 1)
                {
                    ico_scale = 0.90;
                    if (has_poi)
                    {
                        off_x = -2;
                        off_y = 1;
                    }
                }
                else if (grp_cnt == 2)
                {
                    ico_scale = 0.72;
                    off_x = (k == 0) ? (-0.21 * width) : (0.21 * width);
                    off_y = 1;
                }
                else
                {
                    ico_scale = 0.66;
                    if (k == 0) { off_x = -0.23 * width; off_y = 3; }
                    else if (k == 1) { off_x = 0.23 * width; off_y = 3; }
                    else { off_x = 0; off_y = -4; }
                }
            }
            else
            {
                ico_scale = 0.72;
                if (k == 0)
                {
                    off_x = -0.28 * width;
                    off_y = 0.15 * height;
                }
                else if (k == 1)
                {
                    off_x = 0.28 * width;
                    off_y = 0.15 * height;
                }
                else
                {
                    off_x = -0.28 * width;
                    off_y = -0.20 * height;
                }
            }

            var ix = round(center_x + off_x);
            var iy = round(center_y + off_y);
            var f_scale = ico_scale * p_aniscal;
            var p_alpha = is_explored ? 0.96 : 0.85;

            draw_sprite_ext(std_spr, 1, ix - 1, iy, f_scale, f_scale, 0, out_col, 0.88 * p_alpha);
            draw_sprite_ext(std_spr, 1, ix + 1, iy, f_scale, f_scale, 0, out_col, 0.88 * p_alpha);
            draw_sprite_ext(std_spr, 1, ix, iy - 1, f_scale, f_scale, 0, out_col, 0.88 * p_alpha);
            draw_sprite_ext(std_spr, 1, ix, iy + 1, f_scale, f_scale, 0, out_col, 0.88 * p_alpha);
            draw_sprite_ext(std_spr, 1, ix, iy, f_scale, f_scale, 0, t_col, p_alpha);

            if (p_aniscal >= 0.75)
            {
                var plbl = "P" + string(t_pid);
                var lx = (off_x > 2) ? (ix + 2) : (ix - 9);
                var ly = iy - 10;
                draw_set_alpha_optimalised(0.88 * p_alpha);
                draw_set_kolor_optimalised(0);
                draw_text_transformed(lx + 1, ly + 1, plbl, 0.65, 0.65, 0);
                draw_text_transformed(lx - 1, ly, plbl, 0.65, 0.65, 0);
                draw_set_alpha_optimalised(p_alpha);
                draw_set_kolor_optimalised(t_col);
                draw_text_transformed(lx, ly, plbl, 0.65, 0.65, 0);
            }
        }
    }

    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_kolor_optimalised(16777215);
    draw_set_alpha_optimalised(1);
    return 1;
}

function scrCoopHudDraw()
{
    var dbg_on = (variable_global_exists("coop_debug_hotkeys") && global.coop_debug_hotkeys);
    if ((dbg_on || debug_toast_timer > 0) && !instance_exists(objCoopMenu))
    {
        if (dbg_on && !scrCoopIsInTitleScreen())
        {
            var dbg_bar = scrCoopText("DBG热键 [F6上个Boss F7下个Boss | F9自杀 F10复活 F11重进 Shift+F11重置]", "DBG [F6:PrevBoss F7:NextBoss | F9:Kill F10:Heal F11:Reload S+F11:Reset]");
            scrCoopDrawText(9, global.view_height - 18, dbg_bar, fa_left, make_colour_rgb(255, 210, 110), 0.65);
        }
        if (debug_toast_timer > 0 && string_length(debug_toast_msg) > 0)
        {
            var tcx = global.view_width * 0.5;
            var tby = global.view_height - 40;
            scrCoopDrawText(tcx, tby + 1, debug_toast_msg, fa_center, make_colour_rgb(135, 255, 195), 0.70);
        }
    }
    if (global.coop_mode == 0)
    {
        exit;
    }
    var my_rm = scrCoopGetActualRoom();

    if (instance_exists(objCoopMenu))
    {
        exit;
    }

    var hud_txt = "";
    var hud_col = make_colour_rgb(140, 255, 175);
    var online_n = scrCoopOnlineCount();
    var same_n = scrCoopSameRoomCount();

    var auth_tag = "";
    if (same_n > 0 && !scrCoopIsInTitleScreen() && my_rm >= 0)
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
    if (instance_exists(objBossHP) && !scrCoopIsInTitleScreen())
    {
        var bmult = scrCoopGetBossHpMultiplier();
        if (bmult > 1.01)
        {
            boss_tag = scrCoopText(" · Boss:" + string_format(bmult, 1, 1) + "x", " | Boss:" + string_format(bmult, 1, 1) + "x");
        }
    }

    if (global.coop_mode == 1)
    {
        hud_txt = scrCoopText("联机房主 :" + string(global.coop_host_port) + " · " + string(online_n) + "/4人 · 同房:" + string(same_n) + auth_tag + boss_tag, "Host :" + string(global.coop_host_port) + " | " + string(online_n) + "/4P | Here:" + string(same_n) + auth_tag + boss_tag);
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
            hud_txt = scrCoopText("P" + string(global.coop_local_pid) + " 在线 " + string(my_pg) + "ms · " + string(online_n) + "/4人 · 同房:" + string(same_n) + auth_tag + boss_tag, "P" + string(global.coop_local_pid) + " " + string(my_pg) + "ms | " + string(online_n) + "/4P | Here:" + string(same_n) + auth_tag + boss_tag);
            hud_col = make_colour_rgb(125, 225, 255);
        }
    }

    var rx2 = global.view_width - 5;
    scrCoopDrawText(rx2 - 6, 7, hud_txt, fa_right, hud_col, 0.68);

    if (same_n > 0 && my_rm >= 0 && !scrCoopIsInTitleScreen() && !scrCoopIsLocalInActiveBossFight() && !scrCoopIsLocalBossPrereqMet(my_rm, 0))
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
