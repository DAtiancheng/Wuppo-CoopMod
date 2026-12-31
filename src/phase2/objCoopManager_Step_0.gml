if ((!variable_global_exists("coop_applying_remote_dmg") || !global.coop_applying_remote_dmg) && instance_exists(obj_coop_atk_dummy))
{
    scrCoopParkAtkDummy();
}
if (scrCoopIsMenuHidingDialogue())
{
    dialogue_block_cd = 3;
}
else if (dialogue_block_cd > 0)
{
    dialogue_block_cd -= 1;
}
if (is_message() || instance_exists(objDialogueChoice) || (instance_exists(objDialogueAll) && (objDialogueAll.visible || objDialogueAll.alarm[0] > 0 || objDialogueAll.alarm[1] > 0 || objDialogueAll.alarm[2] > 0 || objDialogueAll.alarm[3] > 0)))
{
    dialogue_grace_ticks = 18;
}
else if (dialogue_grace_ticks > 0)
{
    dialogue_grace_ticks -= 1;
}
scrCoopSteamTick();
var _cur_lang = variable_global_exists("language") ? string(global.language) : "ENG";
if (_cur_lang != last_ui_lang)
{
    last_ui_lang = _cur_lang;
    if (global.coop_mode == 0 && variable_global_exists("coop_status_is_idle") && global.coop_status_is_idle)
    {
        global.coop_status_msg = scrCoopTr("status_ready");
    }
}
if (global.coop_suppress_pause > 0)
{
    global.coop_suppress_pause -= 1;
}
if (debug_toast_timer > 0)
{
    debug_toast_timer -= 1;
}
if (net_toast_timer > 0)
{
    net_toast_timer -= 1;
}
if (debug_pending_warp_rm >= 0 && room == debug_pending_warp_rm)
{
    scrCoopApplyPostBossWarpSetup();
}
scrCoopUpdateDebugHotkeys();
scrCoopTickAudioRadarHeartbeat();
win_caption_tick += 1;
if (win_caption_tick >= 30)
{
    win_caption_tick = 0;
    scrCoopSyncDebugWindowCaption();
}
scrCoopAutoTestTick();

if (instance_exists(objTitleScreen) && instance_exists(objIntroLogo2))
{
    if (objTitleScreen.SCENESTOSHOW > 1)
    {
        var any_title_ui = instance_number(parChoiceWindow) + instance_number(objOptionsDE) + instance_number(objOptionsDE_binding) + instance_number(objCoopMenu) + instance_number(objBossModeTitleScreenIntro) + instance_number(objDSloadgame) + instance_number(objCredits1);
        if (any_title_ui == 0)
        {
            debug_hb += 1;
            if (debug_hb > 15)
            {
                debug_hb = 0;
                instance_create(0, 0, objMenuWindow);
                objIntroLogo2.Open = true;
                scrCoopLog("[Watchdog] Restored missing objMenuWindow on TitleScreen.");
            }
        }
        else
        {
            debug_hb = 0;
        }
    }
}

if ((window_has_focus() || global.coop_mode == 0) && keyboard_check_pressed(vk_f8) && room != rm_startgame)
{
    if (instance_exists(objCoopMenu))
    {
        with (objCoopMenu)
        {
            if (edit_field != -1)
            {
                scrCoopCommitEditField();
            }
            scrSound(1);
            instance_destroy();
        }
        if (instance_exists(objPause))
        {
            with (objPause)
            {
                if (variable_instance_exists(id, "coop_live_pause") && coop_live_pause)
                {
                    ResumeGame = true;
                }
            }
        }
    }
    else
    {
        if (instance_exists(objMenuWindow))
        {
            with (objMenuWindow)
            {
                instance_destroy();
            }
            if (instance_exists(objIntroLogo2))
            {
                objIntroLogo2.Close = true;
            }
        }
        if (instance_exists(objPauseGameWindow))
        {
            with (objPauseGameWindow)
            {
                M = -1;
            }
        }
        instance_create_depth(0.5 * global.view_width, 0.5 * global.view_height, -1500, objCoopMenu);
    }
}

if (global.coop_mode == 2)
{
    if (client_connecting)
    {
        connect_timer -= 1;
        if (connect_timer <= 0)
        {
            if (variable_global_exists("coop_steam_transport") && global.coop_steam_transport)
            {
                scrCoopDisconnect(scrCoopTr("msg_p2p_timeout"));
            }
            else
            {
                scrCoopDisconnect(scrCoopTr("msg_direct_timeout"));
            }
        }
    }
    else if (client_tcp_connected)
    {
        udp_rx_watchdog += 1;
        if (udp_rx_watchdog > 120)
        {
            client_udp_ready = false;
        }
    }
}
else if (global.coop_mode == 1)
{
    for (var _ui = 2; _ui <= 4; _ui += 1)
    {
        if (slot_active[_ui] && slot_udp_verified[_ui])
        {
            slot_udp_watchdog[_ui] += 1;
            if (slot_udp_watchdog[_ui] > 150)
            {
                slot_udp_verified[_ui] = false;
            }
        }
    }
}

if (global.coop_mode != 0)
{
    scrCoopUpdateDownedAndRevive();
    if (instance_exists(objBobo) && !scrCoopIsInTitleScreen() && objBobo.DEAD == 0 && objBobo.visible && (!variable_global_exists("coop_downed") || !global.coop_downed) && !instance_exists(objDSboboInvincibleEffect) && !instance_exists(objDSblarbEffect) && !instance_exists(objDemoPortal))
    {
        if (objBobo.hitable == 0 && objBobo.alarm[5] <= 0)
        {
            bobo_hitable_heal_ticks += 1;
            if (bobo_hitable_heal_ticks >= 4)
            {
                bobo_hitable_heal_ticks = 0;
                objBobo.hitable = 1;
                objBobo.image_alpha = 1;
                if (objBobo.mask_index == sprNothing)
                {
                    objBobo.mask_index = sprBoboMask;
                }
                if (objBobo.move == 4)
                {
                    objBobo.move = 0;
                }
            }
        }
        else
        {
            bobo_hitable_heal_ticks = 0;
        }
    }
    else
    {
        bobo_hitable_heal_ticks = 0;
    }

    if (phase_merge_cd > 0)
    {
        phase_merge_cd -= 1;
    }
    var _cur_rm_chk = scrCoopGetActualRoom();
    if (_cur_rm_chk >= 0 && !scrCoopIsInTitleScreen())
    {
        boss_diag_tick += 1;
        if (boss_diag_tick >= 10)
        {
            boss_diag_tick = 0;
            var _peer_in_boss_now = false;
            for (var _pi = 1; _pi <= 4; _pi += 1)
            {
                if (_pi != global.coop_local_pid && slot_active[_pi] && slot_room[_pi] == _cur_rm_chk && slot_in_boss[_pi])
                {
                    _peer_in_boss_now = true;
                    break;
                }
            }
            var _cur_bready = scrCoopIsLocalBossPrereqMet(_cur_rm_chk, 0);
            if (_peer_in_boss_now && _cur_bready && !scrCoopIsLocalInActiveBossFight())
            {
                if ((!prev_local_boss_ready && _cur_bready) || phase_merge_cd <= 0)
                {
                    phase_merge_cd = 90;
                    scrCoopSendReqRoomSync(_cur_rm_chk);
                }
            }
            var _endgame_peace = (instance_exists(objDSendgameController) || (instance_exists(objBankkrentDefinitiveController) && (objBankkrentDefinitiveController.final_cutscene || (objBankkrentDefinitiveController.ACTIVE && objBankkrentDefinitiveController.LightHP <= 0))));
            if (_peer_in_boss_now && !instance_exists(objBossHP) && !_endgame_peace)
            {
                diag_missing_bosshp_ticks += 10;
                if (diag_missing_bosshp_ticks >= 120 && diag_missing_bosshp_logged_rm != _cur_rm_chk)
                {
                    diag_missing_bosshp_logged_rm = _cur_rm_chk;
                    scrCoopLogMissingBossHpDiag(_cur_rm_chk);
                }
            }
            else
            {
                diag_missing_bosshp_ticks = 0;
            }
            prev_local_boss_ready = _cur_bready;
        }
    }
    else
    {
        boss_diag_tick = 0;
        prev_local_boss_ready = false;
        diag_missing_bosshp_ticks = 0;
    }

    boss_sync_tick += 1;
    if (boss_sync_tick >= 20)
    {
        boss_sync_tick = 0;
        scrCoopUpdateDynamicBossScaling();
    }

    if (global.coop_mode == 1)
    {
        var _cur_dvalid = (!scrCoopIsInTitleScreen()) ? 1 : 0;
        var _cur_dstyle = variable_global_exists("difficulty_style") ? clamp(round(global.difficulty_style), 0, 3) : 1;
        var _cur_ddiff = variable_global_exists("difficulty") ? clamp(round(global.difficulty), 1, 99) : 3;
        if (_cur_dvalid != last_tx_diff_valid || (_cur_dvalid == 1 && (_cur_dstyle != last_tx_diff_style || _cur_ddiff != last_tx_diff_val)))
        {
            scrCoopBroadcastRoster();
        }
    }
    else if (global.coop_mode == 2 && client_tcp_connected && host_diff_valid && !scrCoopIsInTitleScreen())
    {
        if (!has_saved_local_diff || !variable_global_exists("difficulty_style") || global.difficulty_style != host_difficulty_style || !variable_global_exists("difficulty") || global.difficulty != host_difficulty)
        {
            scrCoopApplyHostDifficulty(1, host_difficulty_style, host_difficulty);
        }
    }

    if (global.coop_mode == 1 && !scrCoopIsInTitleScreen())
    {
        env_sync_tick += 1;
        var _cur_etime = variable_global_exists("Time") ? clamp(round(global.Time), 0, 720) : 0;
        var _cur_eflags = ((variable_global_exists("it_is_raining") && global.it_is_raining) ? 1 : 0)
            | ((variable_global_exists("RKlight") && global.RKlight) ? 2 : 0)
            | ((variable_global_exists("lightsavings") && global.lightsavings) ? 4 : 0);
        if (env_sync_tick >= 60 || _cur_eflags != last_tx_env_flags || last_tx_env_time < 0 || abs(angle_difference(_cur_etime * 0.5, last_tx_env_time * 0.5)) > 8)
        {
            env_sync_tick = 0;
            last_tx_env_time = _cur_etime;
            last_tx_env_flags = _cur_eflags;
            scrCoopBroadcastHostEnvLighting(_cur_etime, _cur_eflags);
        }
    }
    else if (global.coop_mode == 2 && client_tcp_connected && !scrCoopIsInTitleScreen())
    {
        if (host_env_raining_valid)
        {
            global.it_is_raining = host_env_raining;
        }
    }
    else
    {
        host_env_raining_valid = false;
    }

    ping_tick += 1;
    if (ping_tick >= 90)
    {
        ping_tick = 0;
        if (global.coop_mode == 2 && client_tcp_connected && tcp_client >= 0)
        {
            if ((current_time - host_last_seen) > 18000)
            {
                scrCoopLogLevel("[Client] Host heartbeat timeout (>18s without packets), disconnecting.", 1);
                scrCoopDisconnect(scrCoopTr("msg_hb_timeout_18s"));
            }
            else
            {
                buffer_seek(tx_buf, buffer_seek_start, 0);
                buffer_write(tx_buf, buffer_u16, 22352);
                buffer_write(tx_buf, buffer_u8, 5);
                buffer_write(tx_buf, buffer_u32, current_time);
                scrCoopSendTxBufToRoomPeers(-1, false);
            }
        }
        else if (global.coop_mode == 1)
        {
            var _evicted_same_rm = false;
            var _my_cur_rm_hb = scrCoopGetActualRoom();
            for (var _ti = 2; _ti <= 4; _ti += 1)
            {
                if (slot_active[_ti])
                {
                    var _slot_tmo = slot_proto_ok[_ti] ? 18000 : 8000;
                    if ((current_time - slot_last_seen[_ti]) > _slot_tmo)
                    {
                        var _tmo_name = slot_name[_ti];
                        var _tmo_rm = slot_room[_ti];
                        var _tmo_ok = slot_proto_ok[_ti];
                        scrCoopLogLevel("[Host] Evicting timed-out slot P" + string(_ti) + " (" + _tmo_name + ") idle=" + string(current_time - slot_last_seen[_ti]) + "ms", 1);
                        scrCoopClearSlot(_ti);
                        if (_tmo_ok)
                        {
                            global.coop_status_is_idle = false;
                            global.coop_status_msg = scrCoopTr2("p_peer_timeout_cnt", _tmo_name, scrCoopOnlineCount());
                            scrCoopShowNetToast(global.coop_status_msg, 1);
                        }
                        if (_tmo_rm >= 0 && _tmo_rm == _my_cur_rm_hb)
                        {
                            _evicted_same_rm = true;
                        }
                    }
                }
            }
            buffer_seek(tx_buf, buffer_seek_start, 0);
            buffer_write(tx_buf, buffer_u16, 22352);
            buffer_write(tx_buf, buffer_u8, 5);
            buffer_write(tx_buf, buffer_u32, current_time);
            scrCoopSendTxBufToRoomPeers(-1, false);
            scrCoopBroadcastRoster();
            if (_evicted_same_rm && _my_cur_rm_hb >= 0 && scrCoopAmIRoomAuthority(_my_cur_rm_hb))
            {
                scrCoopPushFullRoomStateNow();
            }
        }
    }
}
