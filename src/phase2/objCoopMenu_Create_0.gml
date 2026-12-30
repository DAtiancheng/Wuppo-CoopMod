if (instance_number(objCoopMenu) > 1)
{
    instance_destroy();
    exit;
}

panel_w = 361;
panel_h = 298;
x = round((global.view_width - panel_w) * 0.5);
y = max(24, round((global.view_height - panel_h) * 0.5) + 4);

sub_page = 0;
sel_row = 0;
sel_sub = 1;
hover_part = 0;
edit_field = -1;
edit_buf = "";
bs_hold = 0;
ui_time = 0;
cursor_blink = 0;

lobby_search_state = "idle";
lobby_cnt = 0;
lobby_sel = 0;
lobby_scroll = 0;
prev_curx = global.CursorXgui;
prev_cury = global.CursorYgui;
for (var _li = 0; _li < 32; _li += 1)
{
    lobby_id_arr[_li] = "";
    lobby_friend_arr[_li] = 0;
    lobby_mem_arr[_li] = 1;
    lobby_max_arr[_li] = 4;
    lobby_ver_arr[_li] = "2";
    lobby_name_arr[_li] = "";
    lobby_port_arr[_li] = global.coop_host_port;
}

did_lock_diable = false;
if (!instance_exists(objPause) && !scrCoopIsInTitleScreen() && global.Diable)
{
    did_lock_diable = true;
    global.Diable = false;
}

scrZnd(3);
