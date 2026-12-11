if (!instance_exists(objCoopManager) || global.coop_mode == 0)
{
    instance_destroy();
    exit;
}
if (remote_pid < 1 || remote_pid > 4 || remote_pid == global.coop_local_pid)
{
    instance_destroy();
    exit;
}
if (!objCoopManager.slot_active[remote_pid] || objCoopManager.slot_avatar[remote_pid] != id)
{
    instance_destroy();
    exit;
}
if (scrCoopIsGameFrozenByPause())
{
    exit;
}
if (!remote_active)
{
    exit;
}
var my_rm = scrCoopGetActualRoom();
if (my_rm < 0 || remote_room != my_rm)
{
    exit;
}

if (instance_exists(objBobo))
{
    depth = objBobo.depth + 1;
}

var pred_x = net_x + (wspeed * 0.4);
var pred_y = net_y + (vsp * 0.4);
if (point_distance(x, y, pred_x, pred_y) > 180)
{
    x = net_x;
    y = net_y;
}
else
{
    x = lerp(x, pred_x, 0.48);
    y = lerp(y, pred_y, 0.48);
}

LDyFaceStuff = (ang[1] + ang[2] + ang[4]) - 90;
BODY_HEIGHTx = lengthdir_x(-bod_h, LDyFaceStuff);
BODY_HEIGHTy = lengthdir_y(-bod_h, LDyFaceStuff);
FACE_HEIGHTx = lengthdir_x(-bod_faceh, LDyFaceStuff);
FACE_HEIGHTy = lengthdir_y(-bod_faceh, LDyFaceStuff);
ang[3] = pd;
