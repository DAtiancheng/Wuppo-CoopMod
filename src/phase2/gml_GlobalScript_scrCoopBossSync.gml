// Boss 联机状态与网络包同步模块（pkt 32/33/34/35/39 + Boss Puppet 插值更新）

function scrCoopSendReqRoomSync(arg0)
{
    var rm_id = arg0;
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0 || rm_id < 0)
    {
        return 0;
    }
    var r_auth = scrCoopGetRoomAuthorityPid(rm_id);
    var b_auth = scrCoopGetBossAuthorityPid(rm_id);
    if ((r_auth <= 0 || r_auth == global.coop_local_pid) && (b_auth <= 0 || b_auth == global.coop_local_pid))
    {
        return 0;
    }

    with (objCoopManager)
    {
        buffer_seek(tx_buf, buffer_seek_start, 0);
        buffer_write(tx_buf, buffer_u16, 22352);
        buffer_write(tx_buf, buffer_u8, 32);
        buffer_write(tx_buf, buffer_u8, global.coop_local_pid);
        buffer_write(tx_buf, buffer_s16, rm_id);
        var sz = buffer_tell(tx_buf);

        if (global.coop_mode == 1)
        {
            if (r_auth >= 2 && r_auth <= 4 && slot_active[r_auth] && slot_tcp_sock[r_auth] >= 0)
            {
                network_send_packet(slot_tcp_sock[r_auth], tx_buf, sz);
            }
            if (b_auth >= 2 && b_auth <= 4 && b_auth != r_auth && slot_active[b_auth] && slot_tcp_sock[b_auth] >= 0)
            {
                network_send_packet(slot_tcp_sock[b_auth], tx_buf, sz);
            }
        }
        else if (global.coop_mode == 2 && client_tcp_connected && tcp_client >= 0)
        {
            network_send_packet(tcp_client, tx_buf, sz);
        }
    }
    return 1;
}
function scrCoopPushFullRoomStateNow()
{
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0 || scrCoopIsWipeFrozen())
    {
        return 0;
    }
    var my_rm = scrCoopGetActualRoom();
    if (my_rm < 0 || scrCoopIsInTitleScreen())
    {
        return 0;
    }
    var _kb_pkind = scrCoopBossKernelFindActiveV2Kind(my_rm);
    if (_kb_pkind <= 0)
    {
        var _kb_rcand = scrCoopBossResolveKindByObject(my_rm, 0);
        if (scrCoopBossIsKindV2(_kb_rcand))
        {
            _kb_pkind = _kb_rcand;
        }
    }
    if (_kb_pkind > 0)
    {
        if (scrCoopAmIBossAuthority(my_rm))
        {
            scrCoopBossKernelPushRoomState(my_rm, _kb_pkind);
        }
        if (scrCoopAmIRoomAuthority(my_rm))
        {
            scrCoopSendEnemySnapshotFullTcpNow();
        }
        return 1;
    }
    if (scrCoopAmIBossAuthority(my_rm))
    {
        scrCoopSendBossSnapshotNow(true, 1);
        var _need_peer_trig = false;
        var _can_push_trig = false;
        if (instance_exists(objCoopManager))
        {
            with (objCoopManager)
            {
                for (var _ci = 1; _ci <= 4; _ci += 1)
                {
                    if (_ci != global.coop_local_pid && slot_active[_ci] && slot_room[_ci] == my_rm && !slot_in_boss[_ci])
                    {
                        _need_peer_trig = true;
                        break;
                    }
                }
                if (_need_peer_trig)
                {
                    var _cool_ok = (!variable_instance_exists(id, "coop_last_push_trig_rm") || coop_last_push_trig_rm != my_rm || (current_time - coop_last_push_trig_ms) >= 500);
                    if (_cool_ok)
                    {
                        _can_push_trig = true;
                    }
                }
            }
        }
        var _did_push_trig = false;
        if (instance_exists(objBankkrentDefinitiveController))
        {
            var _bk2_push = instance_find(objBankkrentDefinitiveController, 0);
            if (_bk2_push.ACTIVE && !_bk2_push.final_cutscene)
            {
                if (_can_push_trig)
                {
                    with (_bk2_push) { scrCoopOnLocalBossTriggered(); }
                    _did_push_trig = true;
                }
                scrCoopSendBossHpSyncNow(_bk2_push);
            }
        }
        else if (instance_exists(objBankkrentDefinitivePhase1Controller))
        {
            var _bk1_push = instance_find(objBankkrentDefinitivePhase1Controller, 0);
            if (_bk1_push.Hp[1] > 0)
            {
                if (_can_push_trig)
                {
                    with (_bk1_push) { scrCoopOnLocalBossTriggered(); }
                    _did_push_trig = true;
                }
                scrCoopSendBossHpSyncNow(_bk1_push);
            }
        }
        else if (instance_exists(objBankkrentBossController))
        {
            var _bkc_push = instance_find(objBankkrentBossController, 0);
            if (_bkc_push.Hitable && variable_instance_exists(_bkc_push, "Hp") && _bkc_push.Hp[1] > 0)
            {
                if (_can_push_trig)
                {
                    with (_bkc_push) { scrCoopOnLocalBossTriggered(); }
                    _did_push_trig = true;
                }
                scrCoopSendBossHpSyncNow(_bkc_push);
            }
        }
        if (_did_push_trig && instance_exists(objCoopManager))
        {
            objCoopManager.coop_last_push_trig_rm = my_rm;
            objCoopManager.coop_last_push_trig_ms = current_time;
        }
    }
    if (scrCoopAmIRoomAuthority(my_rm))
    {
        scrCoopSendEnemySnapshotFullTcpNow();
    }
    return 1;
}
function scrCoopBroadcastHostEnvLighting(arg0, arg1)
{
    if (!variable_global_exists("coop_mode") || global.coop_mode != 1 || !instance_exists(objCoopManager))
    {
        return 0;
    }
    var _htime = clamp(round(arg0), 0, 720);
    var _eflags = round(arg1) & 7;
    with (objCoopManager)
    {
        buffer_seek(tx_buf, buffer_seek_start, 0);
        buffer_write(tx_buf, buffer_u16, 22352);
        buffer_write(tx_buf, buffer_u8, 32);
        buffer_write(tx_buf, buffer_u8, 250);
        buffer_write(tx_buf, buffer_s16, _htime);
        buffer_write(tx_buf, buffer_u8, _eflags);
        scrCoopSendTxBufToRoomPeers(-1, false);
    }
    return 1;
}

function scrCoopHandleReqRoomSyncPacket(arg0, arg1)
{
    var buf = arg0;
    var bsize = arg1;
    var req_pid = buffer_read(buf, buffer_u8);
    var rm_id = buffer_read(buf, buffer_s16);

    if (req_pid == 250)
    {
        if (global.coop_mode == 2 && bsize >= 7)
        {
            var host_time = clamp(rm_id, 0, 720);
            var env_flags = buffer_read(buf, buffer_u8);
            var _h_rain = ((env_flags & 1) != 0);
            var _h_rk = ((env_flags & 2) != 0);
            var _h_ls = ((env_flags & 4) != 0);
            var _first_env = (!instance_exists(objCoopManager) || !variable_instance_exists(objCoopManager, "last_env_sync_rm") || objCoopManager.last_env_sync_rm != room);
            if (instance_exists(objCoopManager))
            {
                objCoopManager.last_env_sync_rm = room;
            }
            var _lock_local_boss_sky = (instance_exists(objBossHP) && (room == rm_19_12 || room == rm_39_402) && instance_exists(objCoopManager) && objCoopManager.slot_room[1] != room);
            if (!_lock_local_boss_sky && (_first_env || !variable_global_exists("Time") || abs(angle_difference(global.Time * 0.5, host_time * 0.5)) > 4))
            {
                global.Time = host_time;
                scrLightDayNightChanges();
                if (instance_exists(objBackgroundMudstream))
                {
                    with (objBackgroundMudstream)
                    {
                        alarmSet(0, 1);
                    }
                }
            }
            global.it_is_raining = _h_rain;
            global.lightsavings = _h_ls;
            var _rk_flipped = (!variable_global_exists("RKlight") || (global.RKlight != _h_rk));
            global.RKlight = _h_rk;
            if (_rk_flipped)
            {
                if (instance_exists(objRKgasthuisLight))
                {
                    with (objRKgasthuisLight)
                    {
                        alpha = global.RKlight;
                    }
                }
                if ((global.CurrentWorld == 9 || global.CurrentWorld == 10) && instance_exists(objLightNshader))
                {
                    with (objLightNshader)
                    {
                        if (global.room_y >= 403)
                        {
                            darknessCOLOR = (global.RKlight == false) ? 0 : 5324572;
                            var_shader_contrast = (global.RKlight == false) ? 1 : 0.25;
                        }
                    }
                }
                if (global.CurrentWorld == 10 && instance_exists(objLightMask))
                {
                    with (objLightMask)
                    {
                        image_alpha = global.RKlight ? 1 : 0;
                        if (variable_instance_exists(id, "lightmask2") && lightmask2 != -1 && instance_exists(lightmask2))
                        {
                            lightmask2.image_alpha = global.RKlight ? 0 : 1;
                        }
                    }
                }
            }
        }
        return 1;
    }

    if (req_pid <= 0 || req_pid > 4 || req_pid == global.coop_local_pid || rm_id < 0)
    {
        return 0;
    }
    if (instance_exists(objCoopManager) && objCoopManager.slot_active[req_pid])
    {
        objCoopManager.slot_room[req_pid] = rm_id;
    }
    if (global.coop_mode == 1)
    {
        var _ht_now = variable_global_exists("Time") ? clamp(round(global.Time), 0, 720) : 0;
        var _ef_now = ((variable_global_exists("it_is_raining") && global.it_is_raining) ? 1 : 0)
            | ((variable_global_exists("RKlight") && global.RKlight) ? 2 : 0)
            | ((variable_global_exists("lightsavings") && global.lightsavings) ? 4 : 0);
        scrCoopBroadcastHostEnvLighting(_ht_now, _ef_now);
    }

    var r_auth = scrCoopGetRoomAuthorityPid(rm_id);
    var b_auth = scrCoopGetBossAuthorityPid(rm_id);
    if ((r_auth == global.coop_local_pid || b_auth == global.coop_local_pid) && scrCoopGetActualRoom() == rm_id)
    {
        scrCoopPushFullRoomStateNow();
    }

    if (global.coop_mode == 1)
    {
        with (objCoopManager)
        {
            if (r_auth >= 2 && r_auth <= 4 && r_auth != req_pid && slot_active[r_auth] && slot_tcp_sock[r_auth] >= 0)
            {
                network_send_packet(slot_tcp_sock[r_auth], buf, bsize);
            }
            if (b_auth >= 2 && b_auth <= 4 && b_auth != req_pid && b_auth != r_auth && slot_active[b_auth] && slot_tcp_sock[b_auth] >= 0)
            {
                network_send_packet(slot_tcp_sock[b_auth], buf, bsize);
            }
        }
    }
    return 1;
}
function scrCoopCachePendingBossState(arg0, arg1, arg2, arg3, arg4, arg5, arg6)
{
    if (!instance_exists(objCoopManager))
    {
        return 0;
    }
    var _has_pos = arg6;
    with (objCoopManager)
    {
        if (pending_boss_rm != arg0 || pending_boss_obj != arg1)
        {
            pending_boss_has_pos = false;
        }
        pending_boss_rm = arg0;
        pending_boss_obj = arg1;
        pending_boss_hp1 = arg2;
        pending_boss_hp2 = arg3;
        if (_has_pos)
        {
            pending_boss_x = arg4;
            pending_boss_y = arg5;
            pending_boss_has_pos = true;
        }
        pending_boss_ms = current_time;
    }
    return 1;
}
function scrCoopSendBossSnapshotNow()
{
    var force_tcp = (argument_count > 0) ? argument[0] : false;
    var allow_spawn = (argument_count > 1) ? argument[1] : 0;
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0 || scrCoopIsWipeFrozen())
    {
        return 0;
    }
    if (scrCoopIsInTitleScreen() || scrCoopIsGameFrozenByPause())
    {
        return 0;
    }
    var my_rm = scrCoopGetActualRoom();
    var _kb_skind = scrCoopBossKernelFindActiveV2Kind(my_rm);
    if (_kb_skind > 0)
    {
        return scrCoopBossKernelSendSnapshot(force_tcp, allow_spawn, _kb_skind);
    }
    if (my_rm < 0 || scrCoopSameRoomCount() <= 0 || !scrCoopAmIBossAuthority(my_rm))
    {
        return 0;
    }

    var boss_inst = scrCoopFindActiveSyncBoss();
    if (boss_inst == noone || !instance_exists(boss_inst))
    {
        return 0;
    }
    var bkind = scrCoopBossGetSyncKind(boss_inst);
    if (bkind <= 0)
    {
        return 0;
    }

    var b_obj = boss_inst.object_index;
    var form_flags = 0;
    var bx = boss_inst.x;
    var by = boss_inst.y;
    var bvx = 0;
    var bvy = 0;
    var b_spr = clamp(round(boss_inst.sprite_index), 0, 65000);
    var b_img_idx = boss_inst.image_index;
    var b_sub_img = 0;
    var b_xs = boss_inst.image_xscale;
    var b_ys = boss_inst.image_yscale;
    var b_ang = boss_inst.image_angle;
    var b_blend = round(boss_inst.image_blend);
    var b_alpha = boss_inst.image_alpha;
    var b_hp1 = variable_instance_exists(boss_inst, "Hp") ? boss_inst.Hp[1] : 0;
    var b_hp2 = variable_instance_exists(boss_inst, "Hp") ? boss_inst.Hp[2] : 0;
    var b_dir = 1;
    var bp1 = 0;
    var bp2 = 0;
    var bp3 = 0;
    var bp4 = 0;
    var bp5 = 0;
    var bp6 = 0;

    with (boss_inst)
    {
        if (bkind == 12 || bkind == 13)
        {
            b_spr = 0;
            if (instance_exists(objBankkrent))
            {
                bx = objBankkrent.x;
                by = objBankkrent.y;
                bvx = objBankkrent.hsp;
                bvy = objBankkrent.vsp;
                b_img_idx = objBankkrent.SCALE;
                b_sub_img = objBankkrent.slokopsize;
                b_xs = objBankkrent.AniBlink;
                b_ys = objBankkrent.mouth_img;
                b_ang = objBankkrent.brow_img;
                b_blend = clamp(round(objBankkrent.mouthBack_img), 0, 31);
                b_alpha = objBankkrent.image_alpha;
                b_dir = (objBankkrent.head_dir < 0) ? -1 : 1;
                var _bk_var = (objBankkrent.head == 623) ? 1 : ((objBankkrent.head == 621) ? 2 : 0);
                form_flags = form_flags | ((_bk_var & 3) << 5);
            }
            if (bkind == 12)
            {
                if (ACTIVE) { form_flags = form_flags | 1; }
                if (Water_is_up) { form_flags = form_flags | 2; }
                if (Warp_busy || Warp != 0) { form_flags = form_flags | 4; }
                if (MUSIC_CHANGED) { form_flags = form_flags | 8; }
                if (final_cutscene) { form_flags = form_flags | 16; }
                if (attacked_times > 0) { form_flags = form_flags | 256; }
                if (attacked_times >= 2) { form_flags = form_flags | 512; }
                bp1 = LightHP;
                bp2 = LightHP_max;
                bp3 = state;
                bp4 = progstate;
                bp5 = phase;
                bp6 = prog;
            }
            else
            {
                if (object_index == objBankkrentDefinitivePhase1Controller)
                {
                    if (INITIALYZED) { form_flags = form_flags | 1; }
                    bp1 = state;
                    bp2 = prog;
                    bp3 = 0;
                }
                else
                {
                    if (Hitable) { form_flags = form_flags | 1; }
                    if (Crying) { form_flags = form_flags | 2; }
                    if (Warp != 0) { form_flags = form_flags | 4; }
                    bp1 = STAGE;
                    bp2 = VAR1;
                    bp3 = Suck ? 1 : (Shoot ? 2 : (Walls ? 3 : (PrePuke ? 4 : 0)));
                }
            }
        }
        if (instance_exists(objBossHP))
        {
            form_flags = form_flags | 16384;
        }
        if (bkind != 1 && allow_spawn)
        {
            form_flags = form_flags | 128;
        }
    }

    with (objCoopManager)
    {
        buffer_seek(tx_buf, buffer_seek_start, 0);
        buffer_write(tx_buf, buffer_u16, 22352);
        buffer_write(tx_buf, buffer_u8, 33);
        buffer_write(tx_buf, buffer_u8, global.coop_local_pid);
        buffer_write(tx_buf, buffer_s16, my_rm);
        buffer_write(tx_buf, buffer_u32, boss_tx_seq);
        buffer_write(tx_buf, buffer_u16, b_obj);
        buffer_write(tx_buf, buffer_u16, form_flags);
        buffer_write(tx_buf, buffer_f32, bx);
        buffer_write(tx_buf, buffer_f32, by);
        buffer_write(tx_buf, buffer_f32, bvx);
        buffer_write(tx_buf, buffer_f32, bvy);
        buffer_write(tx_buf, buffer_u16, b_spr);
        buffer_write(tx_buf, buffer_f32, b_img_idx);
        buffer_write(tx_buf, buffer_f32, b_sub_img);
        buffer_write(tx_buf, buffer_f32, b_xs);
        buffer_write(tx_buf, buffer_f32, b_ys);
        buffer_write(tx_buf, buffer_f32, b_ang);
        buffer_write(tx_buf, buffer_u32, b_blend);
        buffer_write(tx_buf, buffer_f32, b_alpha);
        buffer_write(tx_buf, buffer_f32, b_hp1);
        buffer_write(tx_buf, buffer_f32, b_hp2);
        buffer_write(tx_buf, buffer_s8, b_dir);
        buffer_write(tx_buf, buffer_f32, bp1);
        buffer_write(tx_buf, buffer_f32, bp2);
        buffer_write(tx_buf, buffer_f32, bp3);
        buffer_write(tx_buf, buffer_f32, bp4);
        buffer_write(tx_buf, buffer_f32, bp5);
        buffer_write(tx_buf, buffer_f32, bp6);
        var sz = buffer_tell(tx_buf);
        boss_tx_seq += 1;

        if (force_tcp)
        {
            scrCoopSendTxBufToRoomPeers(my_rm, !allow_spawn);
        }
        else if (global.coop_mode == 1)
        {
            for (var c = 2; c <= 4; c += 1)
            {
                if (slot_active[c] && slot_room[c] == my_rm && (slot_in_boss[c] || slot_boss_ready[c]))
                {
                    scrCoopSendUdpOrTcpToPeer(c, tx_buf, sz);
                }
            }
        }
        else if (global.coop_mode == 2)
        {
            scrCoopSendUdpOrTcpToPeer(1, tx_buf, sz);
        }
    }
    return 1;
}
function scrCoopBossSyncTick()
{
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0)
    {
        return 0;
    }
    var cur_rm = scrCoopGetActualRoom();
    if (global.game_speed < 1 && !instance_exists(objDSblafknoftImplode))
    {
        if ((variable_global_exists("coop_kboss_phase") && global.coop_kboss_phase >= 4) || (cur_rm == rm_9_13 && !instance_exists(objBlafknoft)))
        {
            global.game_speed = 1;
        }
    }
    if (cur_rm >= 0 && instance_exists(objCoopManager) && !instance_exists(objBossHP) && !scrCoopIsLocalInDialogueOrCutscene() && !scrCoopAmIBossAuthority(cur_rm))
    {
        if (objCoopManager.pending_boss_rm == cur_rm && (current_time - objCoopManager.pending_boss_ms) < 180000)
        {
            if (!variable_instance_exists(objCoopManager, "coop_pending_req_ms") || (current_time - objCoopManager.coop_pending_req_ms) > 750)
            {
                objCoopManager.coop_pending_req_ms = current_time;
                scrCoopSendReqRoomSync(cur_rm);
            }
        }
    }
    var use_tcp = false;
    with (objCoopManager)
    {
        boss_reliable_tick += 1;
        if (boss_reliable_tick >= 15)
        {
            boss_reliable_tick = 0;
            use_tcp = true;
        }
    }
    return scrCoopSendBossSnapshotNow(use_tcp, use_tcp ? 1 : 0);
}
function scrCoopHandleBossSnapshotPacket(arg0, arg1)
{
    var buf = arg0;
    var bsize = arg1;

    if (bsize >= 12)
    {
        var _pk33_rm = buffer_peek(buf, 4, buffer_s16);
        var _pk33_obj = buffer_peek(buf, 10, buffer_u16);
        var _pk33_kind = scrCoopBossResolveKindByObject(_pk33_rm, _pk33_obj);
        if (scrCoopBossIsKindV2(_pk33_kind))
        {
            return scrCoopBossKernelHandleSnapshotPacket(buf, bsize, _pk33_kind);
        }
    }

    var s_pid = buffer_read(buf, buffer_u8);
    var rm_id = buffer_read(buf, buffer_s16);
    var seq = buffer_read(buf, buffer_u32);
    var b_obj = buffer_read(buf, buffer_u16);
    var form_flags = buffer_read(buf, buffer_u16);
    var rx = buffer_read(buf, buffer_f32);
    var ry = buffer_read(buf, buffer_f32);
    var rvx = buffer_read(buf, buffer_f32);
    var rvy = buffer_read(buf, buffer_f32);
    var r_spr = buffer_read(buf, buffer_u16);
    var r_img_idx = buffer_read(buf, buffer_f32);
    var r_sub_img = buffer_read(buf, buffer_f32);
    var r_xs = buffer_read(buf, buffer_f32);
    var r_ys = buffer_read(buf, buffer_f32);
    var r_ang = buffer_read(buf, buffer_f32);
    var r_blend = buffer_read(buf, buffer_u32);
    var r_alpha = buffer_read(buf, buffer_f32);
    var r_hp1 = buffer_read(buf, buffer_f32);
    var r_hp2 = buffer_read(buf, buffer_f32);
    var r_dir = buffer_read(buf, buffer_s8);
    var r_bp1 = buffer_read(buf, buffer_f32);
    var r_bp2 = buffer_read(buf, buffer_f32);
    var r_bp3 = buffer_read(buf, buffer_f32);
    var r_bp4 = buffer_read(buf, buffer_f32);
    var r_bp5 = buffer_read(buf, buffer_f32);
    var r_bp6 = buffer_read(buf, buffer_f32);

    if (s_pid <= 0 || s_pid > 4 || s_pid == global.coop_local_pid)
    {
        return 0;
    }

    if (global.coop_mode == 1)
    {
        for (var c = 2; c <= 4; c += 1)
        {
            if (c != s_pid && slot_active[c] && slot_room[c] == rm_id && (objCoopManager.slot_in_boss[c] || objCoopManager.slot_boss_ready[c]))
            {
                scrCoopSendUdpOrTcpToPeer(c, buf, bsize);
            }
        }
    }

    if (scrCoopIsInTitleScreen() || scrCoopGetActualRoom() != rm_id || scrCoopIsWipeFrozen())
    {
        return 0;
    }
    if (b_obj <= 0 || !object_exists(b_obj))
    {
        return 0;
    }
    if (!scrCoopIsLocalBossPrereqMet(rm_id, b_obj))
    {
        scrCoopLogThrottled("snap_prereq_" + string(rm_id), "[BOSS_SYNC_DROP] pkt=33(BossSnapshot) blocked: PREREQ_NOT_MET b_obj=" + scrCoopDescribeObject(b_obj));
        return 0;
    }
    if (instance_exists(objCoopManager) && s_pid >= 1 && s_pid <= 4 && (r_hp1 > 0 || (b_obj == objBlafknoft && (form_flags & 4) == 0)))
    {
        if (!objCoopManager.slot_in_boss[s_pid])
        {
            scrCoopNoteSlotEnteredBoss(s_pid, rm_id);
        }
        objCoopManager.slot_in_boss[s_pid] = true;
    }
    var _is_bankkrent_ctrl = (b_obj == objBankkrentDefinitiveController || b_obj == objBankkrentDefinitivePhase1Controller || b_obj == objBankkrentBossController);
    if (!instance_exists(objBossHP) && scrCoopIsLocalInDialogueOrCutscene() && !_is_bankkrent_ctrl && b_obj != objFishyboss)
    {
        scrCoopCachePendingBossState(rm_id, b_obj, r_hp1, r_hp2, rx, ry, true);
        scrCoopLogThrottled("snap_cut_" + string(rm_id), "[BOSS_SYNC_DROP] pkt=33(BossSnapshot) blocked: IN_DIALOGUE_OR_CUTSCENE b_obj=" + scrCoopDescribeObject(b_obj));
        return 0;
    }
    if (scrCoopGetBossAuthorityPid(rm_id) != s_pid)
    {
        scrCoopLogThrottled("snap_auth_" + string(rm_id), "[BOSS_SYNC_DROP] pkt=33(BossSnapshot) blocked: AUTHORITY_MISMATCH sender=" + string(s_pid) + " auth=" + string(scrCoopGetBossAuthorityPid(rm_id)));
        return 0;
    }

    if (seq <= objCoopManager.boss_rx_seq[s_pid] && (objCoopManager.boss_rx_seq[s_pid] - seq) <= 10000)
    {
        return 0;
    }
    objCoopManager.boss_rx_seq[s_pid] = seq;

    var can_spawn = ((form_flags & 128) != 0);
    if (can_spawn)
    {
        if (!instance_exists(b_obj) && r_hp1 > 0)
        {
            if (b_obj == objBankkrentDefinitivePhase1Controller)
            {
                scrCancelAllDialoguesAndChoices();
                if (instance_exists(objBankkrent)) { with (objBankkrent) { alarm[1] = -1; } }
                if (instance_exists(objBobo) && (!variable_global_exists("coop_downed") || !global.coop_downed)) { objBobo.PARALYZED = 0; }
                global.coop_force_spawning_boss = true;
                instance_create(rx, ry, objBankkrentDefinitivePhase1Controller);
                global.coop_force_spawning_boss = false;
            }
        }
    }
    if (b_obj == objBankkrentDefinitiveController && instance_exists(objBankkrentDefinitiveController))
    {
        var _bk2_pre = instance_find(objBankkrentDefinitiveController, 0);
        if ((form_flags & 1) != 0 && !_bk2_pre.ACTIVE && !_bk2_pre.INIT && !_bk2_pre.final_cutscene)
        {
            scrCoopWakeUpBankkrentPhase2(r_hp1, r_hp2);
        }
    }
    else if (b_obj == objBankkrentBossController && instance_exists(objBankkrentBossController) && r_hp1 > 0)
    {
        var _bk1_pre = instance_find(objBankkrentBossController, 0);
        if (!variable_instance_exists(_bk1_pre, "Hp") || _bk1_pre.STAGE < 1)
        {
            scrCoopWakeUpBankkrentPhase1(r_hp1, r_hp2);
        }
    }

    if (!instance_exists(b_obj))
    {
        return 0;
    }

    var boss_inst = instance_find(b_obj, 0);
    if (boss_inst == noone || !instance_exists(boss_inst))
    {
        return 0;
    }

    with (boss_inst)
    {
        var first_pkt = (!variable_instance_exists(id, "coop_boss_has_net") || !coop_boss_has_net);
        coop_boss_has_net = true;
        coop_boss_net_x = rx;
        coop_boss_net_y = ry;
        coop_boss_net_vx = rvx;
        coop_boss_net_vy = rvy;

        var _did_snap = (first_pkt || point_distance(x, y, rx, ry) > 96);
        if (!_is_bankkrent_ctrl)
        {
            if (_did_snap)
            {
                x = rx;
                y = ry;
                xprevious = rx;
                yprevious = ry;
            }

            sprite_index = r_spr;
            image_index = r_img_idx;
            image_xscale = r_xs;
            image_yscale = r_ys;
            image_angle = r_ang;
            image_blend = r_blend;
            image_alpha = r_alpha;
        }

        if (variable_instance_exists(id, "Hp"))
        {
            if (r_hp2 > 0)
            {
                Hp[2] = r_hp2;
            }
            var prev_hp1 = Hp[1];
            if ((variable_instance_exists(id, "coop_boss_loot_done") && coop_boss_loot_done) || prev_hp1 <= -900)
            {
                Hp[1] = -1000;
            }
            else if (prev_hp1 <= 0 && r_hp1 > prev_hp1 && object_index != objBankkrentDefinitiveController)
            {
                // 已进入死亡结算阶段，禁止乱序旧包把血量回抬（二阶段眩晕条除外）
            }
            else
            {
                Hp[1] = r_hp1;
            }
        }
        else
        {
            var prev_hp1 = r_hp1;
        }
        var _bk2_waiting_init = (object_index == objBankkrentDefinitiveController && INIT && !ACTIVE);
        if (!_bk2_waiting_init && (form_flags & 16384) != 0 && r_hp1 > 0 && !instance_exists(objBossHP) && object_index != objMiniBlendbjick)
        {
            scrCoopEnsureBossHPForInstance(id, r_hp1, r_hp2, "pkt33_auth_bosshp");
        }
        else if (instance_exists(objBossHP) && object_index != objMiniBlendbjick)
        {
            scrBossHPupdate();
        }

        if (_is_bankkrent_ctrl)
        {
            if (instance_exists(objBankkrent))
            {
                var _bk_warping = ((form_flags & 4) != 0);
                var _want_bk_var = (form_flags >> 5) & 3;
                with (objBankkrent)
                {
                    var _cur_bk_var = (head == 623) ? 1 : ((head == 621) ? 2 : 0);
                    if (_want_bk_var != _cur_bk_var && _want_bk_var <= 2)
                    {
                        var _base_skin = make_color_rgb(176, 117, 71);
                        if (_want_bk_var == 1)
                        {
                            head = 623;
                            nose = 630;
                            mouth = 624;
                            skin_colour = merge_colour(_base_skin, c_yellow, 0.2);
                        }
                        else if (_want_bk_var == 2)
                        {
                            head = 621;
                            nose = 629;
                            mouth = 625;
                            skin_colour = merge_colour(_base_skin, c_red, 0.15);
                        }
                        else
                        {
                            head = 620;
                            nose = 629;
                            mouth = 624;
                            skin_colour = _base_skin;
                        }
                        colorOut = skin_colour;
                        scrBankkrentAppearence();
                        LEFT_EYE_X = myX - (SCALE * eyeLWide);
                        RIGHT_EYE_X = myX + (SCALE * eyeRWide);
                        LEFT_EYE_Y = myY + eyeLDown;
                        RIGHT_EYE_Y = myY + eyeRDown;
                    }
                    var _bk_first = (!variable_instance_exists(id, "coop_bk_has_net") || !coop_bk_has_net);
                    coop_bk_has_net = true;
                    coop_bk_net_x = rx;
                    coop_bk_net_y = ry;
                    coop_bk_net_vx = rvx;
                    coop_bk_net_vy = rvy;
                    coop_bk_net_scale = (r_img_idx > 0) ? r_img_idx : 1;
                    coop_bk_net_slokop = r_sub_img;
                    coop_bk_net_blink = round(r_xs);
                    coop_bk_net_mouth = round(r_ys);
                    coop_bk_net_brow = round(r_ang);
                    coop_bk_net_mback = clamp(round(r_blend), 0, 31);
                    coop_bk_net_alpha = r_alpha;
                    coop_bk_net_dir = (r_dir < 0) ? -1 : 1;
                    coop_bk_net_warping = _bk_warping;
                    if (_bk_first || _bk_warping || point_distance(x, y, rx, ry) > 140)
                    {
                        var _sdx = rx - x;
                        var _sdy = ry - y;
                        x = rx;
                        y = ry;
                        xprevious = rx;
                        yprevious = ry;
                        myX = rx;
                        myY = ry;
                        LEFT_EYE_X += _sdx;
                        RIGHT_EYE_X += _sdx;
                        LEFT_EYE_Y += _sdy;
                        RIGHT_EYE_Y += _sdy;
                    }
                }
                scrCoopSyncRemoteBankkrentBody();
            }

            if (b_obj == objBankkrentDefinitiveController)
            {
                if (r_bp2 > 0)
                {
                    LightHP_max = r_bp2;
                }
                coop_auth_light_hp = r_bp1;
                LightHP = r_bp1;
                LightHP_percentage = LightHP / max(1, LightHP_max);
                var _new_phase = max(0, round(r_bp5));
                if (_new_phase != phase)
                {
                    phase = _new_phase;
                    attacked_times = 0;
                }
                if ((form_flags & 512) != 0)
                {
                    attacked_times = max(attacked_times, 2);
                }
                else if ((form_flags & 256) != 0)
                {
                    attacked_times = max(attacked_times, 1);
                }
                else
                {
                    attacked_times = 0;
                }

                var _want_water = ((form_flags & 2) != 0);
                var _r_state = round(r_bp3);
                var _r_pstate = round(r_bp4);

                if (_want_water != Water_is_up)
                {
                    Water_is_up = _want_water;
                    if (Water_is_up)
                    {
                        with (objWaterBlock)
                        {
                            x = 640;
                            image_xscale = 80;
                            image_yscale = 40;
                            draw_loop = floor(sprite_width * 0.015625);
                            if (_r_state != 10 && y > 900)
                            {
                                y = 900;
                                image_alpha = min(image_alpha, 0.75);
                                col2 = image_blend;
                                ALPHA2 = image_alpha;
                            }
                        }
                    }
                    else if (_r_state != 11)
                    {
                        with (objWaterBlock)
                        {
                            y = ystart;
                            x = xstart;
                            image_xscale = 24;
                            image_yscale = 4;
                            draw_loop = floor(sprite_width * 0.015625);
                        }
                    }
                }

                if (_r_state != state)
                {
                    if (_r_state == 12)
                    {
                        state = 12;
                        progstate = 13;
                        prog = 0;
                        progloop = 0;
                        Warp = 0;
                        Warp_busy = false;
                        with (objMinikrentBash) { instance_destroy(); }
                        with (parEnemyProjectile) { instance_destroy(); }
                    }
                    else if (_r_state <= 0)
                    {
                        state = 0;
                        progstate = 0;
                        prog = 0;
                        Warp = 0;
                        Warp_busy = false;
                    }
                    else
                    {
                        state = _r_state;
                        last_attack = _r_state;
                        Warp = 0;
                        Warp_busy = false;
                        progloop = 0;
                        missile_wave_at = 0;
                        bbstomp_at = 0;
                        triple_at = 0;
                        if (_r_pstate > 0 && _r_pstate != 20)
                        {
                            progstate = _r_pstate;
                            prog = r_bp6;
                        }
                        else
                        {
                            progstate = 20;
                            prog = 0;
                        }
                    }
                }
                else
                {
                    if (state == 12)
                    {
                        if (progstate == 15 && _r_pstate == 15)
                        {
                            prog = r_bp6;
                        }
                    }
                    else if ((state == 1 || state == 2 || state == 3 || state == 4 || state == 5 || state == 6 || state == 8 || state == 10 || state == 11) && _r_pstate > 0 && progstate != _r_pstate)
                    {
                        progstate = _r_pstate;
                        prog = r_bp6;
                        progloop = 0;
                        Warp = 0;
                        Warp_busy = false;
                    }
                }

                if (state == 5)
                {
                    if (progstate >= 15 && progstate <= 17 && (bomb_id == -1 || !instance_exists(bomb_id)))
                    {
                        bomb_id = instance_create(x, y, objBankkrentSpiritBomb);
                        if (instance_exists(bomb_id))
                        {
                            bomb_id.SCALE = 0;
                            bomb_id.dmg = dmg_bulga;
                            bomb_id.quick = false;
                            bomb_id.time = 0;
                        }
                        bomb_side = 0;
                    }
                    if (progstate == 17 && bomb_id != -1 && instance_exists(bomb_id) && bomb_id.launch < 1)
                    {
                        bomb_id.launch = 1;
                    }
                    else if (progstate == 18 && bomb_id != -1 && instance_exists(bomb_id) && bomb_id.launch < 2)
                    {
                        bomb_id.Hp[1] = 100;
                        bomb_id.launch = 2;
                        bomb_id.aniprog = 0;
                    }
                }
                else if (state == 3 && progstate == 15 && !instance_exists(objMinikrentBash) && missile_wave_at == 0)
                {
                    var _tdif_s3 = global.bankkrent_definitive_difficulty;
                    var _tprog_s3 = 1 - (clamp(LightHP, 1, max(1, LightHP_max)) / max(1, LightHP_max));
                    var _waves_s3 = min(10, 3 + _tdif_s3 + (_tprog_s3 * 4));
                    var _rep_s3 = 2 * _waves_s3;
                    var _ang_s3 = 0;
                    var _angp_s3 = 360 / max(1, _rep_s3);
                    var _oid_s3 = 0;
                    repeat (_rep_s3)
                    {
                        with (instance_create_layer(x + lengthdir_x(120, _ang_s3), y + lengthdir_y(120, _ang_s3), layer, objMinikrentBash))
                        {
                            order_id = _oid_s3;
                            scrEnemyDMG();
                            dmg = other.dmg_minikrent;
                        }
                        _oid_s3 += 1;
                        _ang_s3 += _angp_s3;
                    }
                }
            }
            else if (b_obj == objBankkrentDefinitivePhase1Controller)
            {
                var _p1_state = round(r_bp1);
                var _p1_prog = r_bp2;
                if ((form_flags & 1) != 0 && !INITIALYZED)
                {
                    INITIALYZED = true;
                }
                if (_p1_state >= 4 && state < 4)
                {
                    state = _p1_state;
                    prog = _p1_prog;
                }
                else if (_p1_state == 3 && state == 3 && _p1_prog > (prog + 15))
                {
                    prog = _p1_prog;
                }
                if ((state >= 4 || (state == 3 && prog >= 70) || (_p1_state == 3 && _p1_prog >= 70)) && (!variable_instance_exists(id, "coop_p1_sky_cleared") || !coop_p1_sky_cleared))
                {
                    coop_p1_sky_cleared = true;
                    global.Time = 0;
                    global.skytimeNight = 0;
                    scrLightDayNightChanges();
                    if (layer_exists("BG_10"))
                    {
                        layer_set_visible(layer_get_id("BG_10"), false);
                    }
                    with (objBlockJT)
                    {
                        if (object_index == objBlockJT && y < (ystart + 500))
                        {
                            y = ystart + 1000;
                        }
                    }
                    with (objBackgroundMudstream)
                    {
                        alarmSet(0, 1);
                        __background_set_colour(merge_colour(colday, colnight, global.skytimeNight));
                        layer_background_xscale(mud_bg1, 0.85);
                        layer_background_yscale(mud_bg1, 0.85);
                        layer_background_xscale(mud_bg2, 0.85);
                        layer_background_yscale(mud_bg2, 0.85);
                        var _p1_m1 = layer_get_id("mudbg1");
                        var _p1_m2 = layer_get_id("mudbg2");
                        if (_p1_m1 != -1) { layer_vspeed(_p1_m1, 3); }
                        if (_p1_m2 != -1) { layer_vspeed(_p1_m2, 2); }
                    }
                    with (objBezierRopeWFlags)
                    {
                        visible = false;
                    }
                }
            }
            else if (b_obj == objBankkrentBossController && BOSS_FASE == 1 && !Crying)
            {
                var _want_mov = round(r_bp3);
                var _cur_mov = Suck ? 1 : (Shoot ? 2 : (Walls ? 3 : (PrePuke ? 4 : 0)));
                if (_want_mov > 0 && _want_mov != _cur_mov)
                {
                    scrBankkrentMove(_want_mov);
                }
            }
        }
    }
    return 1;
}
function scrCoopPuppetStepBoss()
{
    var _kb_pkind = scrCoopBossResolveKindByObject(scrCoopGetActualRoom(), object_index);
    if (scrCoopBossIsKindV2(_kb_pkind))
    {
        return scrCoopBossKernelPuppetStep(_kb_pkind);
    }
    coop_was_puppet = true;
    if (!variable_instance_exists(id, "coop_boss_has_net") || !coop_boss_has_net)
    {
        hspeed = 0;
        vspeed = 0;
        speed = 0;
        if (!variable_instance_exists(id, "coop_net_wait_ticks"))
        {
            coop_net_wait_ticks = 0;
        }
        coop_net_wait_ticks += 1;
        if (coop_net_wait_ticks >= 45)
        {
            coop_net_wait_ticks = 0;
            var wait_rm = scrCoopGetActualRoom();
            if (wait_rm >= 0 && scrCoopSameRoomCount() > 0)
            {
                scrCoopSendReqRoomSync(wait_rm);
            }
        }
        return 0;
    }

    var pred_x = coop_boss_net_x + (coop_boss_net_vx * 0.35);
    var pred_y = coop_boss_net_y + (coop_boss_net_vy * 0.35);
    var dist = point_distance(x, y, pred_x, pred_y);
    if (dist > 96)
    {
        x = coop_boss_net_x;
        y = coop_boss_net_y;
    }
    else if (dist > 0.3)
    {
        var bt = clamp(0.45 * global.DELTA, 0.2, 0.85);
        x = lerp(x, pred_x, bt);
        y = lerp(y, pred_y, bt);
    }
    else
    {
        x = pred_x;
        y = pred_y;
    }
    return 1;
}
function scrCoopSendBossProj(arg0, arg1, arg2, arg3, arg4, arg5)
{
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0)
    {
        return 0;
    }
    var my_rm = scrCoopGetActualRoom();
    if (my_rm < 0 || scrCoopSameRoomCount() <= 0 || !scrCoopAmIBossAuthority(my_rm))
    {
        return 0;
    }
    var obj_idx = arg0;
    var px = arg1;
    var py = arg2;
    var vx = arg3;
    var vy = arg4;
    var grav = arg5;

    with (objCoopManager)
    {
        buffer_seek(tx_buf, buffer_seek_start, 0);
        buffer_write(tx_buf, buffer_u16, 22352);
        buffer_write(tx_buf, buffer_u8, 34);
        buffer_write(tx_buf, buffer_u8, global.coop_local_pid);
        buffer_write(tx_buf, buffer_s16, my_rm);
        buffer_write(tx_buf, buffer_u16, obj_idx);
        buffer_write(tx_buf, buffer_f32, px);
        buffer_write(tx_buf, buffer_f32, py);
        buffer_write(tx_buf, buffer_f32, vx);
        buffer_write(tx_buf, buffer_f32, vy);
        buffer_write(tx_buf, buffer_f32, grav);
        scrCoopSendTxBufToRoomPeers(my_rm, false);
    }
    return 1;
}
function scrCoopHandleBossProjPacket(arg0, arg1)
{
    var buf = arg0;
    var bsize = arg1;

    var s_pid = buffer_read(buf, buffer_u8);
    var rm_id = buffer_read(buf, buffer_s16);
    var obj_idx = buffer_read(buf, buffer_u16);
    var px = buffer_read(buf, buffer_f32);
    var py = buffer_read(buf, buffer_f32);
    var vx = buffer_read(buf, buffer_f32);
    var vy = buffer_read(buf, buffer_f32);
    var grav = buffer_read(buf, buffer_f32);

    if (s_pid <= 0 || s_pid > 4 || s_pid == global.coop_local_pid)
    {
        return 0;
    }
    if (global.coop_mode == 1)
    {
        scrCoopRelayPacketToRoomPeers(s_pid, rm_id, buf, bsize);
    }
    if (scrCoopIsInTitleScreen() || scrCoopGetActualRoom() != rm_id || scrCoopIsWipeFrozen())
    {
        return 0;
    }
    if (rm_id != rm_15_12 && rm_id != rm_22_12 && rm_id != rm_dream && !instance_exists(objBossHP) && scrCoopIsLocalInDialogueOrCutscene())
    {
        return 0;
    }
    if (rm_id == rm_18_9 && (!instance_exists(objBossHP) || scrCoopIsSpierBlionePostFightPeace()))
    {
        return 0;
    }
    if (!scrCoopIsLocalBossPrereqMet(rm_id, 0))
    {
        return 0;
    }
    if (scrCoopGetBossAuthorityPid(rm_id) != s_pid)
    {
        return 0;
    }

    if (obj_idx == objEnemyGumball)
    {
        var _eg = instance_create(px, py, objEnemyGumball);
        if (instance_exists(_eg))
        {
            _eg.hspeed = vx;
            _eg.vspeed = vy;
            if (grav > 0.5)
            {
                var _bcol = round(grav - 1);
                _eg.dmg *= 3;
                _eg.sprite_index = sprBazGumball;
                _eg.image_xscale *= 2;
                _eg.image_yscale *= 2;
                _eg.Hp[2] += 8;
                _eg.Hp[1] = _eg.Hp[2];
                _eg.cluster = 10;
                _eg.alarm[0] = 40;
                if (_bcol > 0) { _eg.image_blend = _bcol; }
                scrSoundSpecPitch(120, false, 1, 0.75);
            }
            else
            {
                scrSoundSpecPitch(207, false, 1, 0.75);
            }
            if (instance_exists(objBramFight))
            {
                var _bf_fire = instance_create(px, py, objGumballFire);
                _bf_fire.BOBO = instance_find(objBramFight, 0);
            }
            with (_eg) { deltamove_convert(); }
        }
        return 1;
    }
    if (obj_idx == objDustbossatk1)
    {
        if (instance_exists(objDustboss))
        {
            with (objDustboss)
            {
                if (DustWall == -1 && !global.bossmode_active)
                {
                    DustWall = instance_create(576, 240, parSolid);
                    DustWall.sprite_index = sprDustDoor;
                    DustWall.visible = true;
                    DustWall.vspeed = clamp(global.DELTA * 5, 5, 15);
                    DustWall.depth = -2;
                }
                scrSound(1);
            }
        }
        var _maxd = vx;
        for (var _di = 0; _di < 20; _di += 1)
        {
            var _tdist = 0.2 + (abs(px - (72 + (24 * _di))) * 0.05);
            if (point_distance(72 + (24 * _di), 0, px, 0) < _maxd)
            {
                var _dw = instance_create(72 + (24 * _di), py, objDustbossatk1);
                with (_dw)
                {
                    alarmSet(0, _tdist);
                }
                _dw.VSP = ((-12 + _tdist) * 0.1) + 1 + lengthdir_x(0.5, _tdist * 20);
            }
        }
        scrShakeScreen();
        return 1;
    }
    if (obj_idx == objKC_tongue)
    {
        var _kct = instance_create(px, py, objKC_tongue);
        if (instance_exists(_kct))
        {
            _kct.image_angle = vx;
            _kct.B = vy;
            if (grav > 0.5)
            {
                _kct.grabBobo = false;
                if (instance_exists(objKingCone)) { with (objKingCone) { scrSound(5); } }
            }
            else
            {
                if (instance_exists(objKingCone)) { with (objKingCone) { scrSound(4); } }
            }
        }
        return 1;
    }
    if (obj_idx == objBlendbjickShockwave)
    {
        var _bsw = instance_create(px, py, objBlendbjickShockwave);
        if (instance_exists(_bsw))
        {
            _bsw.dir = (vx < 0) ? -1 : 1;
            _bsw.spd = vy;
        }
        if (instance_exists(objBlendbjick)) { with (objBlendbjick) { scrSound(6); } }
        instance_create(px, py, objDSshakescreen);
        return 1;
    }
    if (obj_idx == objBlendbjickBliksem)
    {
        instance_create(px, py, objBlendbjickBliksem);
        return 1;
    }
    if (obj_idx == objTLWFfist)
    {
        var _fist = instance_create(px, py, objTLWFfist);
        if (instance_exists(_fist))
        {
            var _t_pid = round(grav);
            var _bound_tgt = noone;
            if (_t_pid == global.coop_local_pid && instance_exists(objBobo))
            {
                _bound_tgt = objBobo.id;
            }
            else if (_t_pid >= 1 && _t_pid <= 4 && instance_exists(objCoopManager) && objCoopManager.slot_avatar[_t_pid] != noone && objCoopManager.slot_avatar[_t_pid] > 0 && instance_exists(objCoopManager.slot_avatar[_t_pid]))
            {
                _bound_tgt = objCoopManager.slot_avatar[_t_pid];
            }
            if (_bound_tgt != noone && instance_exists(_bound_tgt))
            {
                _fist.coop_target_inst = _bound_tgt;
                _fist.targx = _bound_tgt.x;
                _fist.targy = _bound_tgt.y;
                _fist.coop_fixed_targ = false;
            }
            else
            {
                _fist.coop_target_inst = noone;
                _fist.targx = vx;
                _fist.targy = vy;
                _fist.coop_fixed_targ = true;
            }
        }
        return 1;
    }
    if (obj_idx == objBlioneSlash)
    {
        var _bsl = instance_create(px, py, objBlioneSlash);
        if (instance_exists(_bsl))
        {
            _bsl.coop_is_remote = true;
            _bsl.coop_from_spier_boss = true;
            _bsl.image_xscale = (vx < 0) ? -1 : 1;
            _bsl.image_angle = vy;
            with (_bsl) { scrEnemyDMG(objSpierBlione); }
        }
        scrSound(149);
        return 1;
    }
    if (obj_idx == objSpierBlioneThrowStick)
    {
        var _stk = instance_create(px, py, objSpierBlioneThrowStick);
        if (instance_exists(_stk))
        {
            _stk.depth = -15;
            _stk.targx = vx;
            _stk.targy = vy;
            _stk.xbase = mean(px, vx);
            _stk.ybase = mean(py, vy);
            _stk.circle_direction = (grav < 0) ? -1 : 1;
            _stk.circle_angle = point_direction(vx, vy, px, py) * _stk.circle_direction;
            _stk.circle_r = point_distance(_stk.xbase, _stk.ybase, vx, vy);
            _stk.dist_base = _stk.circle_r;
            _stk.prog_spd = clamp(4 - (0.01 * _stk.circle_r), 1, 5);
            with (_stk)
            {
                var _tpt = scrTrailChild();
                _tpt.depth = depth;
                var _ss = scrSoundSpec(149);
                scrSoundPitch(_ss, random_range(0.7, 0.8));
            }
        }
        return 1;
    }
    if (obj_idx == objKnevisWaste)
    {
        var _kw = instance_create(px, py, objKnevisWaste);
        if (instance_exists(_kw))
        {
            _kw.SCALE = (grav > 0) ? grav : 0.2;
            _kw.limb_buik_add = _kw.SCALE * 3;
            _kw.image_xscale = _kw.SCALE;
            _kw.image_yscale = _kw.SCALE;
            _kw.d_speed = vx;
            _kw.d_direction = vy;
            _kw.d_hspeed = lengthdir_x(vx, vy);
            _kw.d_vspeed = lengthdir_y(vx, vy);
        }
        return 1;
    }

    var bp = instance_create(px, py, obj_idx);
    if (instance_exists(bp))
    {
        var _use_grav = grav;
        if (obj_idx == objKCSpitIce && _use_grav < -5)
        {
            _use_grav += 10;
            bp.sprite_index = sprKC_ATK2;
            bp.image_xscale *= 0.7;
            bp.image_yscale *= 0.7;
            with (bp) { scrDifficultyStuff(); }
            var _kss = scrSoundSpec(404, false, 0.9);
            scrSoundPitch(_kss, random_range(0.9, 1.1));
        }
        bp.hspeed = vx;
        bp.vspeed = vy;
        bp.gravity = _use_grav;
        with (bp)
        {
            deltamove_convert();
        }
        if (obj_idx == objFishyBossBlop)
        {
            scrSoundSpec(118);
        }
        else if (obj_idx == objDustbossatk2 && instance_exists(objDustboss))
        {
            with (objDustboss)
            {
                sprite_index = sprDustbossBody2;
                image_index = 0;
                image_speed = 0.25 * global.DELTA;
                scrSound(0);
            }
        }
        else if (obj_idx == objDustbossatk3 && instance_exists(objDustboss))
        {
            with (objDustboss)
            {
                scrSoundStop(2);
            }
        }
    }
    return 1;
}
function scrCoopWakeUpBankkrentPhase1(arg0, arg1)
{
    var want_hp1 = arg0;
    var want_hp2 = arg1;
    if (!instance_exists(objBankkrentBossController))
    {
        return 0;
    }
    scrCancelAllDialoguesAndChoices();
    if (!instance_exists(objInventory) && instance_exists(parMenu))
    {
        with (parMenu) { instance_destroy(); }
    }
    if (instance_exists(objBobo) && (!variable_global_exists("coop_downed") || !global.coop_downed))
    {
        objBobo.PARALYZED = 0;
    }
    if (instance_exists(objBankkrent))
    {
        with (objBankkrent)
        {
            alarm[1] = -1;
            LookTarget = instance_exists(objBobo) ? objBobo.id : -1;
        }
    }
    var _bkc = instance_find(objBankkrentBossController, 0);
    var _had_bhp = instance_exists(objBossHP);
    with (_bkc)
    {
        if (!variable_instance_exists(id, "Hp"))
        {
            scrEnemyHP();
        }
        if (STAGE < 1)
        {
            Hitable = true;
            STAGE = 1;
            Walls = true;
            WallStrategy = 0;
            WallAmmo = 20;
            ShootAmmo = 10;
            alarm[11] = -1;
            if (CheckAlarm(3) <= 0)
            {
                alarmSet(3, 350);
            }
            if (!instance_exists(objDSBliekenJumpin))
            {
                instance_create(x, y, objDSBliekenJumpin);
            }
            if (instance_exists(objBliek1))
            {
                with (objBliek1) { face_img = choose(4, 5); }
            }
        }
    }
    if (!_had_bhp)
    {
        scrMusicEvent(849);
    }
    var _final_hp2 = (want_hp2 > 0) ? want_hp2 : _bkc.Hp[2];
    var _final_hp1 = clamp(want_hp1, 1, max(1, _final_hp2));
    scrCoopEnsureBossHPForInstance(_bkc, _final_hp1, _final_hp2, "wake_bankkrent_p1");
    return 1;
}

function scrCoopIsBankkrent2Puppet()
{
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0 || scrCoopIsInTitleScreen())
    {
        return false;
    }
    var my_rm = scrCoopGetActualRoom();
    if (my_rm < 0 || scrCoopSameRoomCount() <= 0)
    {
        return false;
    }
    return !scrCoopAmIBossAuthority(my_rm);
}

function scrCoopShouldSuppressBankkrentP1Ai()
{
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0 || scrCoopIsInTitleScreen())
    {
        return false;
    }
    var my_rm = scrCoopGetActualRoom();
    if (my_rm != rm_39_402 || scrCoopSameRoomCount() <= 0 || scrCoopAmIBossAuthority(my_rm))
    {
        return false;
    }
    if (instance_exists(objBankkrentBossController) && (objBankkrentBossController.Crying || objBankkrentBossController.Dissapear || objBankkrentBossController.FadeOut))
    {
        return false;
    }
    return true;
}

function scrCoopShouldSuppressBankkrentBlink()
{
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0 || scrCoopIsInTitleScreen())
    {
        return false;
    }
    var my_rm = scrCoopGetActualRoom();
    if (my_rm < 0 || scrCoopSameRoomCount() <= 0 || scrCoopAmIBossAuthority(my_rm))
    {
        return false;
    }
    if (my_rm == rm_1002_8 && instance_exists(objBankkrentDefinitiveController))
    {
        var _bk2 = instance_find(objBankkrentDefinitiveController, 0);
        return (_bk2.ACTIVE && !_bk2.final_cutscene);
    }
    if (my_rm == rm_39_402)
    {
        if (instance_exists(objBankkrentDefinitivePhase1Controller) && objBankkrentDefinitivePhase1Controller.Hp[1] > 0)
        {
            return true;
        }
        if (instance_exists(objBankkrentBossController))
        {
            var _bk1 = instance_find(objBankkrentBossController, 0);
            return (_bk1.BOSS_FASE == 1 && _bk1.Hitable && !_bk1.Crying && !_bk1.Dissapear);
        }
    }
    return false;
}

function scrCoopSyncRemoteBankkrentBody()
{
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0 || scrCoopIsInTitleScreen())
    {
        return 0;
    }
    var my_rm = scrCoopGetActualRoom();
    if (my_rm < 0 || scrCoopSameRoomCount() <= 0 || scrCoopAmIBossAuthority(my_rm))
    {
        return 0;
    }
    if (!instance_exists(objBankkrent) || instance_exists(objDSendgameController))
    {
        return 0;
    }
    var _sync_active = false;
    if (my_rm == rm_1002_8 && instance_exists(objBankkrentDefinitiveController))
    {
        var _bk2_s = instance_find(objBankkrentDefinitiveController, 0);
        _sync_active = (_bk2_s.ACTIVE && !_bk2_s.final_cutscene);
    }
    else if (my_rm == rm_39_402)
    {
        if (instance_exists(objBankkrentDefinitivePhase1Controller) && objBankkrentDefinitivePhase1Controller.Hp[1] > 0)
        {
            _sync_active = true;
        }
        else if (instance_exists(objBankkrentBossController))
        {
            var _bk1_s = instance_find(objBankkrentBossController, 0);
            _sync_active = (_bk1_s.BOSS_FASE == 1 && _bk1_s.Hitable && !_bk1_s.Crying && !_bk1_s.Dissapear && !_bk1_s.FadeOut);
        }
    }
    if (!_sync_active)
    {
        return 0;
    }
    with (objBankkrent)
    {
        if (!variable_instance_exists(id, "coop_bk_has_net") || !coop_bk_has_net)
        {
            return 0;
        }
        var _old_x = x;
        var _old_y = y;
        var _pred_x = coop_bk_net_x + (coop_bk_net_vx * 0.35);
        var _pred_y = coop_bk_net_y + (coop_bk_net_vy * 0.35);
        var _dist = point_distance(x, y, _pred_x, _pred_y);
        if (coop_bk_net_warping || _dist > 140)
        {
            x = coop_bk_net_x;
            y = coop_bk_net_y;
        }
        else if (_dist > 0.25)
        {
            var _bt = clamp(0.45 * global.DELTA, 0.22, 0.88);
            x = lerp(x, _pred_x, _bt);
            y = lerp(y, _pred_y, _bt);
        }
        else
        {
            x = _pred_x;
            y = _pred_y;
        }
        var _dx = x - _old_x;
        var _dy = y - _old_y;
        hsp = coop_bk_net_vx;
        vsp = coop_bk_net_vy;
        myX = x;
        myY = y;
        SCALE = coop_bk_net_scale;
        slokopsize = coop_bk_net_slokop;
        AniBlink = coop_bk_net_blink;
        mouth_img = coop_bk_net_mouth;
        brow_img = coop_bk_net_brow;
        mouthBack_img = coop_bk_net_mback;
        image_alpha = coop_bk_net_alpha;
        head_dir = coop_bk_net_dir;
        LEFT_EYE_X += _dx;
        RIGHT_EYE_X += _dx;
        LEFT_EYE_Y += _dy;
        RIGHT_EYE_Y += _dy;
    }
    return 1;
}

function scrCoopClearBankkrentPrePhase2Cutscene(arg0)
{
    var grant_phase0_items = arg0;
    scrCancelAllDialoguesAndChoices();
    if (instance_exists(objBankkrentCutscenePrePhase2))
    {
        with (objBankkrentCutscenePrePhase2)
        {
            if (phase == 2 || phase == 3)
            {
                var _prev_it = PREV_ITEM;
                var _prev_col = PREV_COL;
                if (instance_exists(objBobo) && _prev_it > 0)
                {
                    with (objBobo) { scrWEAPTO(_prev_it, _prev_col); }
                }
            }
            else if (grant_phase0_items && phase == 0 && instance_exists(objBobo))
            {
                with (objBobo)
                {
                    if (!scrCheckWehaQ(75)) { scrAddItemToInventory(75); }
                    if (!scrCheckWehaQ(76)) { scrAddItemToInventory(76); }
                }
            }
            phase = 4;
            instance_destroy();
        }
    }
    if (instance_exists(objDSparalyzeBoboAlarm))
    {
        with (objDSparalyzeBoboAlarm) { instance_destroy(); }
    }
    if (!instance_exists(objInventory) && instance_exists(parMenu))
    {
        with (parMenu) { instance_destroy(); }
    }
    if (instance_exists(objBankkrent2introController))
    {
        with (objBankkrent2introController) { M = 2; }
    }
}

function scrCoopWakeUpBankkrentPhase2(arg0, arg1)
{
    var want_hp1 = arg0;
    var want_hp2 = arg1;
    if (!instance_exists(objBankkrentDefinitiveController))
    {
        return 0;
    }
    scrCoopClearBankkrentPrePhase2Cutscene(true);
    if (instance_exists(objBKSolidWall))
    {
        with (objBKSolidWall) { AppearM = 1; }
    }
    if (instance_exists(objBobo))
    {
        with (objBobo)
        {
            if (x < 1016)
            {
                x = 1024;
                if (y < 760 || y > 960 || place_meeting(x, y, parSolid))
                {
                    y = 910;
                }
                xprevious = x;
                yprevious = y;
            }
            if (!variable_global_exists("coop_downed") || !global.coop_downed)
            {
                PARALYZED = 0;
            }
        }
    }
    var _bk2 = instance_find(objBankkrentDefinitiveController, 0);
    with (_bk2)
    {
        if (!ACTIVE && !final_cutscene)
        {
            if (want_hp2 > 0)
            {
                var _eff_m2 = max(1.0, scrCoopGetBossHpMultiplier());
                coop_base_hp2 = max(1, round(want_hp2 / _eff_m2));
                coop_applied_mult = _eff_m2;
                Hp[2] = want_hp2;
                Hp[1] = clamp((want_hp1 > 0) ? want_hp1 : want_hp2, 1, want_hp2);
            }
            coop_remote_init_wake = true;
            INIT = true;
        }
    }
    return 1;
}

function scrCoopFinalizeBankkrentPhase1()
{
    var force_definitive = (argument_count > 0) ? argument[0] : false;
    scrCancelAllDialoguesAndChoices();
    if (!instance_exists(objInventory) && instance_exists(parMenu))
    {
        with (parMenu) { instance_destroy(); }
    }
    if (instance_exists(objBankkrent))
    {
        with (objBankkrent)
        {
            alarm[1] = -1;
        }
    }
    if (instance_exists(objBobo) && (!variable_global_exists("coop_downed") || !global.coop_downed))
    {
        objBobo.PARALYZED = 0;
    }

    if (!instance_exists(objBankkrentDefinitivePhase1Controller) && force_definitive)
    {
        var _sp_x = instance_exists(objBankkrent) ? objBankkrent.x : 352;
        var _sp_y = instance_exists(objBankkrent) ? objBankkrent.y : 240;
        global.coop_force_spawning_boss = true;
        var _np1 = instance_create(_sp_x, _sp_y, objBankkrentDefinitivePhase1Controller);
        if (instance_exists(_np1))
        {
            _np1.INITIALYZED = true;
            _np1.state = 4;
        }
        global.coop_force_spawning_boss = false;
    }

    if (instance_exists(objBankkrentDefinitivePhase1Controller))
    {
        with (objBankkrentDefinitivePhase1Controller)
        {
            if (variable_instance_exists(id, "coop_p1_finalized") && coop_p1_finalized)
            {
                return 0;
            }
            coop_p1_finalized = true;
            INITIALYZED = true;
            state = 4;
            Hp[1] = 0;
            if (instance_exists(objBossHP))
            {
                scrBossHPupdate();
            }
            scrScreenFlash(16777215, 1, 0.01);
            var _bg10 = layer_get_id("BG_10");
            if (_bg10 != -1)
            {
                layer_set_visible(_bg10, true);
            }
            with (objBlockJT)
            {
                if (object_index == objBlockJT)
                {
                    y = ystart;
                }
            }
            with (objBackgroundMudstream)
            {
                layer_background_xscale(mud_bg1, 1);
                layer_background_yscale(mud_bg1, 1);
                layer_background_xscale(mud_bg2, 1);
                layer_background_yscale(mud_bg2, 1);
                var _m1 = layer_get_id("mudbg1");
                var _m2 = layer_get_id("mudbg2");
                if (_m1 != -1) { layer_vspeed(_m1, original_background_vspeed[2]); }
                if (_m2 != -1) { layer_vspeed(_m2, original_background_vspeed[3]); }
            }
            with (objBezierRopeWFlags)
            {
                visible = true;
            }
            scrBosskill();
            scrParalyzeBoboAlarm(120);
            scrDropFullHP();
            scrSoundSpec(378);
            scrWaterUps(20, 8388736);
            scrShakeScreen(15);
            with (objBankkrentBossController)
            {
                scrBankkrentMove(7);
                Dissapear = false;
                alarmSet(0, 60);
                Crying = true;
                alarmSet(1, -1);
                alarmSet(2, -1);
                alarmSet(3, -1);
                alarmSet(4, -1);
                Puke = false;
                Shoot = false;
                Warp = false;
                Suck = false;
                Hitable = false;
                with (objBankkrent)
                {
                    var XxXx = choose(bbox_left, bbox_right, random(sprite_width));
                    var YyYy;
                    if (XxXx == bbox_left || XxXx == bbox_right)
                    {
                        YyYy = random(sprite_height);
                    }
                    else
                    {
                        YyYy = choose(bbox_top, bbox_bottom);
                    }
                    repeat (22)
                    {
                        scrDirtSplash(XxXx, YyYy, 5 - random(10), -random(10), 0.5 + random(0.25), 1722229, 1, 1);
                    }
                    mouth_img = 4;
                    AniBlink = 5;
                    brow_img = 4;
                    alarmSet(11, -1);
                    LookTarget = id;
                    alarmSet(10, 60);
                    FlashWhite = 2;
                    FlashRed = 1;
                }
                STAGE = 1;
                alarmSet(9, 120);
                if (instance_number(objBankkrentBlock))
                {
                    with (objBankkrentBlock)
                    {
                        if (x > 50 && x < (room_width - 50))
                        {
                            alarmSet(0, 1);
                        }
                        else
                        {
                            alarmSet(0, 1000 + irandom(400));
                        }
                    }
                }
            }
        }
        return 1;
    }

    if (instance_exists(objBankkrentBossController))
    {
        if (!variable_instance_exists(objBankkrentBossController, "Hp") || objBankkrentBossController.STAGE < 1)
        {
            scrCoopWakeUpBankkrentPhase1(1, 450);
        }
        if (instance_exists(objBankkrent))
        {
            with (objBankkrent)
            {
                alarm[1] = -1;
                AniBlink = 0;
            }
        }
        with (objBankkrentBossController)
        {
            Hp[1] = 0;
            if (instance_exists(objBossHP))
            {
                scrBossHPupdate();
            }
            if (!variable_global_exists("coop_handling_remote_bosskill") || !global.coop_handling_remote_bosskill)
            {
                scrEnemyDie();
            }
            if (!Crying && BOSS_FASE == 1)
            {
                Hitable = true;
                STAGE = 1;
                scrDayOne2_objBankkrentBossController_Step_3();
            }
        }
        return 1;
    }
    return 0;
}

function scrCoopFinalizeBankkrentPhase2()
{
    scrCoopClearBankkrentPrePhase2Cutscene(false);
    if (instance_exists(objBankkrentDefinitiveController))
    {
        with (objBankkrentDefinitiveController)
        {
            INIT = false;
            ACTIVE = true;
            LightHP = 0;
            LightHP_percentage = 0;
            final_cutscene_buildup = 0;
            if (!instance_number(objDSendgameController))
            {
                instance_create(1264, 812, objDSendgameController);
            }
            final_cutscene = true;
        }
        return 1;
    }
    return 0;
}

function scrCoopOnLocalBossTriggered()
{
    var _kb_tkind = scrCoopBossResolveKindByObject(scrCoopGetActualRoom(), object_index);
    if (scrCoopBossIsKindV2(_kb_tkind))
    {
        return scrCoopBossKernelOnLocalTriggered(_kb_tkind, id);
    }
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0 || scrCoopIsWipeFrozen())
    {
        return 0;
    }
    if (variable_global_exists("coop_force_spawning_boss") && global.coop_force_spawning_boss)
    {
        return 0;
    }
    var my_rm = scrCoopGetActualRoom();
    if (my_rm < 0 || scrCoopIsInTitleScreen() || scrCoopSameRoomCount() <= 0)
    {
        return 0;
    }
    if (object_index == objBankkrentDefinitiveController && variable_instance_exists(id, "coop_remote_init_wake") && coop_remote_init_wake)
    {
        coop_remote_init_wake = false;
        return 0;
    }
    var bkind = scrCoopBossGetSyncKind(id);
    if (bkind <= 0 && object_index != objAllFnakkersAreAMiniBossController && object_index != objVerminCreator && object_index != objBankkrentBossController && object_index != objBankkrentDefinitivePhase1Controller && object_index != objBankkrentDefinitiveController)
    {
        scrCoopLog("[BOSS_TRIGGER] Local non-puppet Boss initialized objBossHP: " + scrCoopDescribeObject(object_index) + " (hp synced via pkt 22/21/39)");
        return 0;
    }

    var _peer_already_in_boss = false;
    if (instance_exists(objCoopManager) && global.coop_local_pid >= 1 && global.coop_local_pid <= 4)
    {
        for (var _pbi = 1; _pbi <= 4; _pbi += 1)
        {
            if (_pbi != global.coop_local_pid && objCoopManager.slot_active[_pbi] && objCoopManager.slot_room[_pbi] == my_rm && objCoopManager.slot_in_boss[_pbi])
            {
                _peer_already_in_boss = true;
                break;
            }
        }
        if (!objCoopManager.slot_in_boss[global.coop_local_pid])
        {
            scrCoopNoteSlotEnteredBoss(global.coop_local_pid, my_rm);
        }
        objCoopManager.slot_in_boss[global.coop_local_pid] = true;
    }

    if (_peer_already_in_boss && instance_exists(objCoopManager))
    {
        if (objCoopManager.pending_boss_rm == my_rm && (current_time - objCoopManager.pending_boss_ms) < 30000)
        {
            if (objCoopManager.pending_boss_hp1 > 0 && variable_instance_exists(id, "Hp") && (objCoopManager.pending_boss_obj == object_index || objCoopManager.pending_boss_obj == 0))
            {
                if (objCoopManager.pending_boss_hp2 > 0)
                {
                    Hp[2] = objCoopManager.pending_boss_hp2;
                }
                Hp[1] = clamp(objCoopManager.pending_boss_hp1, 1, Hp[2]);
                if (objCoopManager.pending_boss_has_pos && bkind > 0 && object_index != objBlafknoft && object_index != objMurk)
                {
                    x = objCoopManager.pending_boss_x;
                    y = objCoopManager.pending_boss_y;
                    coop_boss_net_x = x;
                    coop_boss_net_y = y;
                    coop_boss_has_net = true;
                }
                if (instance_exists(objBossHP))
                {
                    scrBossHPupdate();
                }
            }
        }
        if (!scrCoopAmIBossAuthority(my_rm))
        {
            scrCoopSendReqRoomSync(my_rm);
            return 1;
        }
    }

    var b_obj = object_index;
    var bx = x;
    var by = y;
    var fflags = 0;
    if (b_obj == objBlafknoft)
    {
        fflags = fflags | 1;
    }
    var bhp1 = variable_instance_exists(id, "Hp") ? Hp[1] : 0;
    var bhp2 = variable_instance_exists(id, "Hp") ? Hp[2] : 0;
    if (b_obj == objBlafknoft && instance_exists(objBKrock))
    {
        bhp1 = objBKrock.Hp[1];
        bhp2 = objBKrock.Hp[2];
    }
    else if (b_obj == objMurk && instance_exists(objMurkMask))
    {
        bhp1 = objMurkMask.Hp[1];
        bhp2 = objMurkMask.Hp[2];
    }
    scrCoopLog("[BOSS_TRIGGER] Sending pkt=35 BossTrigger for " + scrCoopDescribeObject(b_obj) + " hp=" + string(bhp1) + "/" + string(bhp2));

    with (objCoopManager)
    {
        buffer_seek(tx_buf, buffer_seek_start, 0);
        buffer_write(tx_buf, buffer_u16, 22352);
        buffer_write(tx_buf, buffer_u8, 35);
        buffer_write(tx_buf, buffer_u8, global.coop_local_pid);
        buffer_write(tx_buf, buffer_s16, my_rm);
        buffer_write(tx_buf, buffer_u16, b_obj);
        buffer_write(tx_buf, buffer_u16, fflags);
        buffer_write(tx_buf, buffer_f32, bx);
        buffer_write(tx_buf, buffer_f32, by);
        buffer_write(tx_buf, buffer_f32, bhp1);
        buffer_write(tx_buf, buffer_f32, bhp2);
        scrCoopSendTxBufToRoomPeers(my_rm, false);
    }

    if (bkind > 0 && scrCoopAmIBossAuthority(my_rm))
    {
        scrCoopSendBossSnapshotNow(true, 1);
    }
    return 1;
}
function scrCoopHandleBossTriggerPacket(arg0, arg1)
{
    var buf = arg0;
    var bsize = arg1;

    if (bsize >= 8)
    {
        var _pk35_rm = buffer_peek(buf, 4, buffer_s16);
        var _pk35_obj = buffer_peek(buf, 6, buffer_u16);
        var _pk35_kind = scrCoopBossResolveKindByObject(_pk35_rm, _pk35_obj);
        if (scrCoopBossIsKindV2(_pk35_kind))
        {
            return scrCoopBossKernelHandleTriggerPacket(buf, bsize, _pk35_kind);
        }
    }

    var s_pid = buffer_read(buf, buffer_u8);
    var rm_id = buffer_read(buf, buffer_s16);
    var b_obj = buffer_read(buf, buffer_u16);
    var fflags = buffer_read(buf, buffer_u16);
    var rx = buffer_read(buf, buffer_f32);
    var ry = buffer_read(buf, buffer_f32);
    var rhp1 = buffer_read(buf, buffer_f32);
    var rhp2 = buffer_read(buf, buffer_f32);

    if (s_pid <= 0 || s_pid > 4 || s_pid == global.coop_local_pid)
    {
        return 0;
    }
    if (global.coop_mode == 1)
    {
        scrCoopRelayPacketToRoomPeers(s_pid, rm_id, buf, bsize);
    }
    if (scrCoopIsInTitleScreen() || scrCoopGetActualRoom() != rm_id || scrCoopIsWipeFrozen())
    {
        return 0;
    }
    if (!scrCoopIsLocalBossPrereqMet(rm_id, b_obj))
    {
        scrCoopLog("[BOSS_SYNC_DROP] pkt=35(BossTrigger) blocked: PREREQ_NOT_MET b_obj=" + scrCoopDescribeObject(b_obj));
        return 0;
    }
    if (instance_exists(objCoopManager) && rhp1 > 0)
    {
        if (!objCoopManager.slot_in_boss[s_pid])
        {
            scrCoopNoteSlotEnteredBoss(s_pid, rm_id);
        }
        objCoopManager.slot_in_boss[s_pid] = true;
    }
    if (!instance_exists(objBossHP) && scrCoopIsLocalInDialogueOrCutscene() && b_obj != objFishyboss && b_obj != objTLWF && b_obj != objKingCone && b_obj != objMurk && b_obj != objMurkMask && b_obj != objAllFnakkersAreAMiniBossController && b_obj != objBankkrentBossController && b_obj != objBankkrentDefinitivePhase1Controller && b_obj != objBankkrentDefinitiveController && b_obj != objBramFight)
    {
        scrCoopCachePendingBossState(rm_id, b_obj, rhp1, rhp2, rx, ry, true);
        scrCoopLog("[BOSS_SYNC_DROP] pkt=35(BossTrigger) blocked: IN_DIALOGUE_OR_CUTSCENE b_obj=" + scrCoopDescribeObject(b_obj));
        return 0;
    }
    scrCoopLog("[BOSS_TRIGGER] Received pkt=35 BossTrigger from P" + string(s_pid) + " b_obj=" + scrCoopDescribeObject(b_obj) + " hp=" + string(rhp1) + "/" + string(rhp2));

    if (b_obj == objBankkrentDefinitiveController)
    {
        scrCoopWakeUpBankkrentPhase2(rhp1, rhp2);
        if (scrCoopAmIBossAuthority(rm_id))
        {
            scrCoopSendBossSnapshotNow(true, 1);
        }
        return 1;
    }

    if (b_obj == objBankkrentBossController)
    {
        if (rhp1 > 0 && instance_exists(objBankkrentBossController))
        {
            scrCoopWakeUpBankkrentPhase1(rhp1, rhp2);
        }
        return 1;
    }
    if (b_obj == objBankkrentDefinitivePhase1Controller)
    {
        if (rhp1 > 0)
        {
            scrCancelAllDialoguesAndChoices();
            if (instance_exists(objBankkrent))
            {
                with (objBankkrent) { alarm[1] = -1; }
            }
            if (instance_exists(objBobo) && (!variable_global_exists("coop_downed") || !global.coop_downed))
            {
                objBobo.PARALYZED = 0;
            }
            if (!instance_exists(objBankkrentDefinitivePhase1Controller))
            {
                global.coop_force_spawning_boss = true;
                instance_create(rx, ry, objBankkrentDefinitivePhase1Controller);
                global.coop_force_spawning_boss = false;
            }
            if (instance_exists(objBankkrentDefinitivePhase1Controller))
            {
                var _bkp1_inst = instance_find(objBankkrentDefinitivePhase1Controller, 0);
                var _bkp1_hp2 = (rhp2 > 0) ? rhp2 : _bkp1_inst.Hp[2];
                scrCoopEnsureBossHPForInstance(_bkp1_inst, clamp(rhp1, 1, max(1, _bkp1_hp2)), _bkp1_hp2, "pkt35_bankkrent_def_p1");
            }
        }
        return 1;
    }

    if (!instance_exists(b_obj) && rhp1 > 0)
    {
        global.coop_force_spawning_boss = true;
        var nb = instance_create(rx, ry, b_obj);
        if (instance_exists(nb))
        {
            if (rhp2 > 0)
            {
                nb.Hp[2] = rhp2;
                nb.Hp[1] = rhp1;
                with (nb)
                {
                    if (instance_exists(objBossHP))
                    {
                        scrBossHPupdate();
                    }
                }
            }
        }
        global.coop_force_spawning_boss = false;
    }

    if (scrCoopAmIBossAuthority(rm_id))
    {
        scrCoopSendBossSnapshotNow(true, 1);
    }
    return 1;
}

function scrCoopOnLocalBossKilled(arg0, arg1)
{
    var b_obj = arg0;
    var bossid = arg1;
    var _kb_kkind = scrCoopBossResolveKindByObject(scrCoopGetActualRoom(), b_obj);
    if (scrCoopBossIsKindV2(_kb_kkind))
    {
        return scrCoopBossKernelOnLocalKilled(_kb_kkind, b_obj, bossid);
    }
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0)
    {
        return 0;
    }
    if (variable_global_exists("coop_silent_boss_cleanup") && global.coop_silent_boss_cleanup)
    {
        return 0;
    }
    if (scrCoopIsWipeFrozen() || scrCoopIsInTitleScreen())
    {
        return 0;
    }

    if (variable_global_exists("coop_downed") && global.coop_downed)
    {
        scrCoopCleanupDefeatedBossRemnants();
        scrCoopReviveLocalPlayer(0.45, true);
    }

    if (variable_global_exists("coop_handling_remote_bosskill") && global.coop_handling_remote_bosskill)
    {
        return 0;
    }

    var my_rm = scrCoopGetActualRoom();
    if (my_rm < 0)
    {
        return 0;
    }
    scrCoopLog("[BOSS_DEFEATED] Local Boss defeated, broadcasting pkt=39 b_obj=" + scrCoopDescribeObject(b_obj) + " bossid=" + string(bossid));

    with (objCoopManager)
    {
        buffer_seek(tx_buf, buffer_seek_start, 0);
        buffer_write(tx_buf, buffer_u16, 22352);
        buffer_write(tx_buf, buffer_u8, 39);
        buffer_write(tx_buf, buffer_u8, global.coop_local_pid);
        buffer_write(tx_buf, buffer_s16, my_rm);
        buffer_write(tx_buf, buffer_u16, clamp(round(b_obj), 0, 65000));
        buffer_write(tx_buf, buffer_s16, clamp(round(bossid), -2, 500));
        scrCoopSendTxBufToRoomPeers(my_rm, false);
    }
    return 1;
}

function scrCoopHandleBossDefeatedPacket(arg0, arg1)
{
    var buf = arg0;
    var bsize = arg1;
    if (bsize >= 8)
    {
        var _pk39_rm = buffer_peek(buf, 4, buffer_s16);
        var _pk39_obj = buffer_peek(buf, 6, buffer_u16);
        var _pk39_kind = scrCoopBossResolveKindByObject(_pk39_rm, _pk39_obj);
        if (scrCoopBossIsKindV2(_pk39_kind))
        {
            return scrCoopBossKernelHandleDefeatedPacket(buf, bsize, _pk39_kind);
        }
    }
    var s_pid = buffer_read(buf, buffer_u8);
    var rm_id = buffer_read(buf, buffer_s16);
    var b_obj = buffer_read(buf, buffer_u16);
    var bossid = buffer_read(buf, buffer_s16);

    if (s_pid <= 0 || s_pid > 4 || s_pid == global.coop_local_pid)
    {
        return 0;
    }
    if (global.coop_mode == 1)
    {
        scrCoopRelayPacketToRoomPeers(s_pid, rm_id, buf, bsize);
    }
    if (scrCoopIsInTitleScreen() || scrCoopGetActualRoom() != rm_id || scrCoopIsWipeFrozen())
    {
        return 0;
    }
    if (!scrCoopIsLocalBossPrereqMet(rm_id, b_obj))
    {
        return 0;
    }

    scrCoopLog("[BOSS_DEFEATED] Received pkt=39 from P" + string(s_pid) + " b_obj=" + scrCoopDescribeObject(b_obj) + " bossid=" + string(bossid));
    global.coop_handling_remote_bosskill = true;
    if (bossid >= 0)
    {
        global.boss[bossid] = 1;
    }

    if (b_obj == objBankkrentBossController)
    {
        scrCoopFinalizeBankkrentPhase1(false);
    }
    else if (b_obj == objBankkrentDefinitivePhase1Controller)
    {
        scrCoopFinalizeBankkrentPhase1(true);
    }
    else if (b_obj == objBankkrentDefinitiveController || b_obj == objDSendgameController)
    {
        scrCoopFinalizeBankkrentPhase2();
    }
    else if (b_obj > 0 && scrCoopIsRemoteDestroyableBossObj(b_obj) && instance_exists(b_obj))
    {
        with (b_obj)
        {
            if (variable_instance_exists(id, "Hp"))
            {
                Hp[1] = 0;
            }
            instance_destroy();
        }
    }

    scrCoopCleanupDefeatedBossRemnants();
    scrMusicEvent(-1);
    scrMinimapUpdate();
    global.coop_handling_remote_bosskill = false;

    if (variable_global_exists("coop_downed") && global.coop_downed)
    {
        scrCoopReviveLocalPlayer(0.45, true);
    }
    return 1;
}
