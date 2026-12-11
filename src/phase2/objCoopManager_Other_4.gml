eid_assigned_room = -99;
room_next_eid = 1;
enemy_rr_cursor = 0;
last_req_sync_room = -99;
if (instance_exists(objBobo) && objBobo.DEAD == 0 && variable_global_exists("coop_downed") && global.coop_downed)
{
    global.coop_downed = false;
    downed_timer = 0;
    downed_in_boss = false;
    if (global.coop_local_pid >= 1 && global.coop_local_pid <= 4)
    {
        slot_dead[global.coop_local_pid] = false;
    }
    if (global.coop_mode != 0)
    {
        scrCoopSendPlayerDownedState(false);
    }
}
scrCoopEnsureRoomEnemyIds();

if (global.coop_mode != 0)
{
    var cur_rm = scrCoopGetActualRoom();
    if (cur_rm != last_synced_room)
    {
        last_synced_room = cur_rm;
        scrCoopSendRoomChange(cur_rm);
    }
    if (cur_rm >= 0 && scrCoopSameRoomCount() > 0 && !scrCoopAmIRoomAuthority(cur_rm))
    {
        last_req_sync_room = cur_rm;
        scrCoopSendReqRoomSync(cur_rm);
    }
}
