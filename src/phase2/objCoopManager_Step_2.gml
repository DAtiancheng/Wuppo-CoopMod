if (global.coop_mode != 0)
{
    var cur_rm = scrCoopGetActualRoom();
    if (cur_rm != last_synced_room)
    {
        last_synced_room = cur_rm;
        last_req_sync_room = -99;
        scrCoopSendRoomChange(cur_rm);
    }
    if (cur_rm >= 0 && !scrCoopIsInTitleScreen() && scrCoopSameRoomCount() > 0 && (!scrCoopAmIRoomAuthority(cur_rm) || !scrCoopAmIBossAuthority(cur_rm)))
    {
        if (last_req_sync_room != cur_rm)
        {
            last_req_sync_room = cur_rm;
            scrCoopSendReqRoomSync(cur_rm);
        }
    }
    sync_tick += 1;
    if (sync_tick >= 2)
    {
        sync_tick = 0;
        scrCoopSendStateTick();
    }
    boss_puppet_tick += 1;
    if (boss_puppet_tick >= 2)
    {
        boss_puppet_tick = 0;
        scrCoopBossSyncTick();
    }
    enemy_sync_tick += 1;
    if (enemy_sync_tick >= 3)
    {
        enemy_sync_tick = 0;
        scrCoopSendEnemySnapshotTick();
    }
    if (variable_global_exists("coop_steam_transport") && global.coop_steam_transport)
    {
        wuppo_steam_poll();
    }
}
if (room == rm_43_394)
{
    scrCoopAuditRm43ActiveAudioTick();
}
