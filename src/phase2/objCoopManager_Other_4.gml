eid_assigned_room = -99;
eid_init_count = 0;
room_next_eid = 1;
enemy_rr_cursor = 0;
last_req_sync_room = -99;
diag_missing_bosshp_ticks = 0;
diag_missing_bosshp_logged_rm = -99;
global.coop_applying_remote_dmg = false;
global.coop_force_spawning_boss = false;
global.coop_wiping = false;
global.coop_silent_boss_cleanup = false;
global.coop_handling_remote_bosskill = false;
scrCoopBossKernelOnRoomStart();

if (instance_exists(objLightNshader))
{
    with (objLightNshader)
    {
        RGB_r = 0;
        RGB_g = 0;
        RGB_b = 0;
        if (room == rm_9_13)
        {
            RGB_r2 = -0.2;
            RGB_g2 = -0.1;
            RGB_b2 = 0.1;
        }
        else
        {
            RGB_r2 = 0;
            RGB_g2 = 0;
            RGB_b2 = 0;
        }
    }
}

if (room != rm_9_13 && room != rm_8_205)
{
    scrCoopClearDarkRoomDebugGlow();
}

if (room == rm_9_13 || room == rm_8_205)
{
    if (global.CurrentWorld == 98 || global.CurrentWorld == 99)
    {
        global.CurrentWorld = 3;
        if (room == rm_9_13)
        {
            global.raylight_alpha = 0;
        }
        if (instance_exists(objLightNshader))
        {
            with (objLightNshader)
            {
                var_shader_contrast = (room == rm_9_13) ? 0.4 : 0;
                var_shader_curve = 0;
                var_shader_brightness = 1 + ((global.OPTIONS_BRIGHTNESS - 4) * 0.2);
            }
        }
    }
}

if (!instance_exists(objDSreturntocheckpoint) && instance_exists(objBobo) && objBobo.DEAD == 0)
{
    var was_down_or_dead = (variable_global_exists("coop_downed") && global.coop_downed);
    wipe_freeze_timer = 0;
    global.coop_downed = false;
    downed_timer = 0;
    downed_in_boss = false;
    ko_victory_watchdog = 0;
    stuck_bosshp_watchdog = 0;
    revive_hold_timer = 0;
    revive_target_pid = 0;
    if (global.coop_local_pid >= 1 && global.coop_local_pid <= 4)
    {
        if (slot_dead[global.coop_local_pid])
        {
            was_down_or_dead = true;
        }
        slot_dead[global.coop_local_pid] = false;
    }
    if (was_down_or_dead && global.coop_mode != 0)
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
        if (pending_boss_rm != cur_rm)
        {
            pending_boss_rm = -1;
            pending_boss_has_pos = false;
        }
        last_synced_room = cur_rm;
        scrCoopSendRoomChange(cur_rm);
    }
    if (cur_rm >= 0 && !scrCoopIsInTitleScreen() && scrCoopSameRoomCount() > 0)
    {
        if (scrCoopAmIRoomAuthority(cur_rm) || scrCoopAmIBossAuthority(cur_rm))
        {
            scrCoopPushFullRoomStateNow();
        }
        if (!scrCoopAmIRoomAuthority(cur_rm) || !scrCoopAmIBossAuthority(cur_rm))
        {
            last_req_sync_room = cur_rm;
            scrCoopSendReqRoomSync(cur_rm);
        }
    }
    if (cur_rm >= 0 && !scrCoopIsInTitleScreen())
    {
        scrCoopLogRoomEnterDiag();
    }
}
