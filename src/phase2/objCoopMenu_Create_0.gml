if (instance_number(objCoopMenu) > 1)
{
    instance_destroy();
    exit;
}

panel_w = 361;
panel_h = 294;
x = round((global.view_width - panel_w) * 0.5);
y = round((global.view_height - panel_h) * 0.5);

sel_row = 0;
sel_sub = 1;
hover_part = 0;
edit_field = -1;
edit_buf = "";
bs_hold = 0;
ui_time = 0;
cursor_blink = 0;

did_lock_diable = false;
if (!instance_exists(objPause) && !scrCoopIsInTitleScreen() && global.Diable)
{
    did_lock_diable = true;
    global.Diable = false;
}

scrZnd(3);
