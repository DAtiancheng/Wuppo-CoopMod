if (global.coop_suppress_pause > 0)
{
    global.coop_suppress_pause -= 1;
}
if (debug_toast_timer > 0)
{
    debug_toast_timer -= 1;
}
if (debug_pending_warp_rm >= 0 && room == debug_pending_warp_rm)
{
    scrCoopApplyPostBossWarpSetup();
}
scrCoopUpdateDebugHotkeys();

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
            scrCoopDisconnect(scrCoopText("直连超时, 请检查房主 IP:Port 与防火墙", "Connect timeout! Check IP:Port & firewall"));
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

    if (phase_merge_cd > 0)
    {
        phase_merge_cd -= 1;
    }
    var _cur_rm_chk = scrCoopGetActualRoom();
    if (_cur_rm_chk >= 0 && !scrCoopIsInTitleScreen())
    {
        var _cur_bready = scrCoopIsLocalBossPrereqMet(_cur_rm_chk, 0);
        if (_cur_bready && !scrCoopIsLocalInActiveBossFight())
        {
            var _mate_in_boss = false;
            for (var _pi = 1; _pi <= 4; _pi += 1)
            {
                if (_pi != global.coop_local_pid && slot_active[_pi] && slot_room[_pi] == _cur_rm_chk && slot_in_boss[_pi])
                {
                    _mate_in_boss = true;
                    break;
                }
            }
            if (_mate_in_boss && ((!prev_local_boss_ready && _cur_bready) || phase_merge_cd <= 0))
            {
                phase_merge_cd = 90;
                scrCoopSendReqRoomSync(_cur_rm_chk);
            }
        }
        if (instance_exists(objBossHP))
        {
            diag_missing_bosshp_ticks = 0;
        }
        else
        {
            var _peer_in_boss_now = false;
            for (var _pbi = 1; _pbi <= 4; _pbi += 1)
            {
                if (_pbi != global.coop_local_pid && slot_active[_pbi] && slot_room[_pbi] == _cur_rm_chk && slot_in_boss[_pbi])
                {
                    _peer_in_boss_now = true;
                    break;
                }
            }
            if (_peer_in_boss_now)
            {
                diag_missing_bosshp_ticks += 1;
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
        }
        prev_local_boss_ready = _cur_bready;
    }
    else
    {
        prev_local_boss_ready = false;
        diag_missing_bosshp_ticks = 0;
    }

    boss_sync_tick += 1;
    if (boss_sync_tick >= 20)
    {
        boss_sync_tick = 0;
        scrCoopUpdateDynamicBossScaling();
    }

    ping_tick += 1;
    if (ping_tick >= 120)
    {
        ping_tick = 0;
        if (global.coop_mode == 2 && client_tcp_connected && tcp_client >= 0)
        {
            buffer_seek(tx_buf, buffer_seek_start, 0);
            buffer_write(tx_buf, buffer_u16, 22352);
            buffer_write(tx_buf, buffer_u8, 5);
            buffer_write(tx_buf, buffer_u32, current_time);
            network_send_packet(tcp_client, tx_buf, buffer_tell(tx_buf));
        }
        else if (global.coop_mode == 1)
        {
            buffer_seek(tx_buf, buffer_seek_start, 0);
            buffer_write(tx_buf, buffer_u16, 22352);
            buffer_write(tx_buf, buffer_u8, 5);
            buffer_write(tx_buf, buffer_u32, current_time);
            var sz = buffer_tell(tx_buf);
            for (var i = 2; i <= 4; i += 1)
            {
                if (slot_active[i] && slot_tcp_sock[i] >= 0)
                {
                    network_send_packet(slot_tcp_sock[i], tx_buf, sz);
                }
            }
            scrCoopBroadcastRoster();
        }
    }
}
