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

if (room != rm_9_13 && room != rm_8_205)
{
    scrCoopClearDarkRoomDebugGlow();
}

if (room != rm_startgame && !scrCoopIsInTitleScreen())
{
    if (room == rm_9_13 && (global.CurrentWorld == 98 || global.CurrentWorld == 99))
    {
        global.CurrentWorld = 3;
    }
    scrCoopInferRoomWorldFallback(room, global.room_x, global.room_y);
    scrCoopRefreshRoomLightingBaseline();
}

if (!instance_exists(objDSreturntocheckpoint) && instance_exists(objBobo))
{
    var was_down_or_dead = (variable_global_exists("coop_downed") && global.coop_downed);
    if (was_down_or_dead || objBobo.DEAD == 0)
    {
        wipe_freeze_timer = 0;
        global.coop_downed = false;
        downed_timer = 0;
        downed_in_boss = false;
        ko_victory_watchdog = 0;
        stuck_bosshp_watchdog = 0;
        bobo_hitable_heal_ticks = 0;
        revive_hold_timer = 0;
        revive_target_pid = 0;
        if (room != rm_startgame && !scrCoopIsInTitleScreen())
        {
            if (was_down_or_dead)
            {
                objBobo.DEAD = 0;
                objBobo.PARALYZED = 0;
                if (room != rm_dream)
                {
                    objBobo.visible = true;
                }
                if (objBobo.Hp[1] <= 0)
                {
                    objBobo.Hp[1] = max(1, round(objBobo.Hp[2] * 0.5));
                }
            }
            if (objBobo.DEAD == 0 && (!variable_global_exists("coop_downed") || !global.coop_downed) && (was_down_or_dead || (objBobo.hitable == 0 && objBobo.alarm[5] <= 0)))
            {
                objBobo.hitable = 1;
                objBobo.image_alpha = 1;
                objBobo.mask_index = sprBoboMask;
                if (objBobo.move == 4) { objBobo.move = 0; }
            }
        }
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
}
if (room == rm_dream)
{
    camera_set_view_pos(view_camera[0], 0, 0);
    global.view0_left = 0;
    global.view0_top = 0;
    if (variable_global_exists("view_width") && global.view_width > 0)
    {
        global.view0_width = global.view_width;
    }
    if (variable_global_exists("view_height") && global.view_height > 0)
    {
        global.view0_height = global.view_height;
    }
    if (instance_exists(objCamera))
    {
        objCamera.x = 0;
        objCamera.y = 0;
    }
    global.CurrentWorld = 0;
    if (instance_exists(objBobo))
    {
        objBobo.visible = false;
        objBobo.x = 32;
        objBobo.y = 32;
        objBobo.xprevious = 32;
        objBobo.yprevious = 32;
    }
    if (!instance_exists(objDreamBossController) && !instance_exists(objDSstartDream))
    {
        instance_create(0, 0, objDreamBossController);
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
