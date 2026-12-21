if (!remote_active || scrCoopIsInTitleScreen() || scrCoopIsGameFrozenByPause())
{
    exit;
}
var my_rm = scrCoopGetActualRoom();
if (my_rm < 0 || remote_room != my_rm)
{
    exit;
}
if (DEAD || (variable_instance_exists(id, "remote_hidden") && remote_hidden) || (remote_pid >= 1 && remote_pid <= 4 && instance_exists(objCoopManager) && objCoopManager.slot_dead[remote_pid]))
{
    exit;
}
else if (alarm[5] > 0)
{
    image_alpha = 0.85;
}
else
{
    image_alpha = 1;
}

if (remote_color_idx > 0)
{
    col[1] = merge_colour(raw_col1, scrCoopGetColorValue(remote_color_idx), 0.65);
}
else
{
    col[1] = raw_col1;
}

if (!variable_instance_exists(id, "FRwear"))
{
    FRwear = 0;
}
var saved_pup1 = global.powerup[1];
global.powerup[1] = remote_powerup1;
scrBoboDraw();
global.powerup[1] = saved_pup1;
