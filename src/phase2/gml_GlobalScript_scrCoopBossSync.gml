// Boss 联机状态与网络包同步模块（pkt 32/33/34/35/39 + Boss Puppet 插值更新）

function scrCoopSendReqRoomSync(arg0)
{
    if (scrCoopIsDebugHotkeysAllowed() && variable_global_exists("coop_autotest_suppress_all_tx") && global.coop_autotest_suppress_all_tx)
    {
        return 0;
    }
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
            if (r_auth >= 2 && r_auth <= 4 && slot_active[r_auth] && slot_proto_ok[r_auth] && slot_tcp_sock[r_auth] >= 0)
            {
                network_send_packet(slot_tcp_sock[r_auth], tx_buf, sz);
            }
            if (b_auth >= 2 && b_auth <= 4 && b_auth != r_auth && slot_active[b_auth] && slot_proto_ok[b_auth] && slot_tcp_sock[b_auth] >= 0)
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

function scrCoopHandleReqRoomSyncPacket(arg0, arg1, arg2)
{
    var n_id = arg0;
    var buf = arg1;
    var bsize = arg2;
    if (bsize < 6)
    {
        return 0;
    }
    var req_pid = buffer_read(buf, buffer_u8);
    var rm_id = buffer_read(buf, buffer_s16);

    if (req_pid == 250)
    {
        if (global.coop_mode == 2 && bsize >= 7 && scrCoopVerifyPeerPacketOrigin(n_id, 1))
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
                objCoopManager.host_env_raining = _h_rain;
                objCoopManager.host_env_raining_valid = true;
            }
            if (instance_exists(objThunderStorm))
            {
                with (objThunderStorm)
                {
                    var _wx1 = (cloud_x[0] + X) - (global.room_x * 700);
                    var _wx2 = (cloud_x[2] + 1210 + X) - (global.room_x * 700);
                    var _local_cloud_here = (RAIN && _wx1 < 450 && _wx2 > 450);
                    if (_h_rain && !_local_cloud_here)
                    {
                        RAIN = true;
                        X = (global.room_x * 700) - 900;
                    }
                    else if (!_h_rain && _local_cloud_here)
                    {
                        X = (global.room_x * 700) + 2500;
                    }
                }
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

    if (!scrCoopVerifyPeerPacketOrigin(n_id, req_pid) || rm_id < 0 || !room_exists(rm_id))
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
            if (r_auth >= 2 && r_auth <= 4 && r_auth != req_pid && slot_active[r_auth] && slot_proto_ok[r_auth] && slot_tcp_sock[r_auth] >= 0)
            {
                network_send_packet(slot_tcp_sock[r_auth], buf, bsize);
            }
            if (b_auth >= 2 && b_auth <= 4 && b_auth != req_pid && b_auth != r_auth && slot_active[b_auth] && slot_proto_ok[b_auth] && slot_tcp_sock[b_auth] >= 0)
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
    return 0;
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
function scrCoopHandleBossSnapshotPacket(arg0, arg1, arg2)
{
    var n_id = arg0;
    var buf = arg1;
    var bsize = arg2;

    if (bsize != 93)
    {
        return 0;
    }
    var _pk33_pid = buffer_peek(buf, 3, buffer_u8);
    if (!scrCoopVerifyPeerPacketOrigin(n_id, _pk33_pid))
    {
        return 0;
    }
    var _pk33_rm = buffer_peek(buf, 4, buffer_s16);
    if (_pk33_rm < 0 || !room_exists(_pk33_rm))
    {
        return 0;
    }
    if (global.coop_mode == 1 && instance_exists(objCoopManager) && objCoopManager.slot_room[_pk33_pid] != _pk33_rm)
    {
        return 0;
    }
    var _pk33_obj = buffer_peek(buf, 10, buffer_u16);
    var _pk33_kind = scrCoopBossResolveKindByObject(_pk33_rm, _pk33_obj);
    if (scrCoopBossIsKindV2(_pk33_kind))
    {
        return scrCoopBossKernelHandleSnapshotPacket(n_id, buf, bsize, _pk33_kind);
    }
    return 0;
}
function scrCoopPuppetStepBoss()
{
    var _kb_pkind = scrCoopBossResolveKindByObject(scrCoopGetActualRoom(), object_index);
    if (scrCoopBossIsKindV2(_kb_pkind))
    {
        return scrCoopBossKernelPuppetStep(_kb_pkind);
    }
    return 0;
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
function scrCoopPlayBossProjSfx(arg0, arg1)
{
    var snd_id = round(arg0);
    var min_gap_ms = max(0, arg1);
    var now_ms = current_time;
    if (snd_id == 387)
    {
        if (variable_global_exists("coop_bpsfx_ms_387") && (now_ms - global.coop_bpsfx_ms_387) >= 0 && (now_ms - global.coop_bpsfx_ms_387) < min_gap_ms)
        {
            return 0;
        }
        global.coop_bpsfx_ms_387 = now_ms;
    }
    else if (snd_id == 368)
    {
        if (variable_global_exists("coop_bpsfx_ms_368") && (now_ms - global.coop_bpsfx_ms_368) >= 0 && (now_ms - global.coop_bpsfx_ms_368) < min_gap_ms)
        {
            return 0;
        }
        global.coop_bpsfx_ms_368 = now_ms;
    }
    else
    {
        if (variable_global_exists("coop_bpsfx_last_id") && global.coop_bpsfx_last_id == snd_id && variable_global_exists("coop_bpsfx_last_ms") && (now_ms - global.coop_bpsfx_last_ms) >= 0 && (now_ms - global.coop_bpsfx_last_ms) < min_gap_ms)
        {
            return 0;
        }
        global.coop_bpsfx_last_id = snd_id;
        global.coop_bpsfx_last_ms = now_ms;
    }
    scrSoundSpec(snd_id);
    return 1;
}

function scrCoopHandleBossProjPacket(arg0, arg1, arg2)
{
    var n_id = arg0;
    var buf = arg1;
    var bsize = arg2;
    if (bsize < 28)
    {
        return 0;
    }

    var s_pid = buffer_read(buf, buffer_u8);
    if (!scrCoopVerifyPeerPacketOrigin(n_id, s_pid))
    {
        return 0;
    }
    var rm_id = buffer_read(buf, buffer_s16);
    var obj_idx = buffer_read(buf, buffer_u16);
    var px = buffer_read(buf, buffer_f32);
    var py = buffer_read(buf, buffer_f32);
    var vx = buffer_read(buf, buffer_f32);
    var vy = buffer_read(buf, buffer_f32);
    var grav = buffer_read(buf, buffer_f32);

    if (rm_id < 0 || !room_exists(rm_id))
    {
        return 0;
    }
    if (global.coop_mode == 1 && instance_exists(objCoopManager) && objCoopManager.slot_room[s_pid] != rm_id)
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
        scrSoundSpec(149);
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
    if (obj_idx == objBankkrentFredrick)
    {
        var _fr = instance_create(px, py, objBankkrentFredrick);
        if (instance_exists(_fr))
        {
            if (grav > 0.5)
            {
                _fr.sprite_index = sprBankMiniRockBulletNight;
            }
            if (instance_exists(objBankkrentDefinitiveController))
            {
                _fr.dmg = objBankkrentDefinitiveController.dmg_fredrick;
            }
            if (_fr.gravity != 0)
            {
                _fr.hspeed = vx;
                _fr.vspeed = vy;
                with (_fr) { deltamove_convert(); }
            }
            else
            {
                var _fr_dg = variable_instance_exists(_fr, "d_gravity") ? _fr.d_gravity : 0;
                var _fr_df = variable_instance_exists(_fr, "d_friction") ? _fr.d_friction : 0;
                with (_fr) { deltamove_ini(vx, vy, _fr_dg, _fr_df); }
            }
        }
        scrCoopPlayBossProjSfx(387, 45);
        return 1;
    }
    if (obj_idx == objBankkrentBullet)
    {
        var _mb = instance_create(px, py, objBankkrentBullet);
        if (instance_exists(_mb))
        {
            _mb.coop_is_remote = true;
            _mb.gotATarget = true;
            var _real_grav = grav;
            if (grav > 5)
            {
                _real_grav = grav - 10;
                _mb.sprite_index = sprBankMudBulletNight;
                _mb.SoundStyle = 1;
            }
            if (instance_exists(objBankkrentDefinitiveController))
            {
                _mb.dmg = objBankkrentDefinitiveController.dmg_roam;
            }
            with (_mb)
            {
                alarmSet(0, -1);
                hspeed = 0;
                vspeed = 0;
                gravity = 0;
                friction = 0;
                deltamove_ini(vx, vy, _real_grav, 0);
            }
        }
        scrCoopPlayBossProjSfx(368, 45);
        return 1;
    }
    if (obj_idx == objRedavBringsLight)
    {
        var _rbl = instance_create(px, py, objRedavBringsLight);
        if (instance_exists(_rbl))
        {
            _rbl.coop_is_remote = true;
            _rbl.coop_target_pid = round(vx);
            _rbl.TYPE = round(vy);
            if (_rbl.TYPE == 1)
            {
                scrDrawLightExt(950, 0, px, py, 2, 2, random(360), 16776960, random(1));
                scrSoundSpecPitch(38, false, 0.2 + random(0.5), 1.5 + random(1));
            }
        }
        return 1;
    }
    if (obj_idx == objHeathCloud)
    {
        var _hc = instance_create(px, py, objHeathCloud);
        if (instance_exists(_hc))
        {
            _hc.image_xscale = 1;
            _hc.image_yscale = 1;
            _hc.quick_die = (grav > 0) ? grav : 0.3;
            _hc.d_speed = vx;
            _hc.d_direction = vy;
        }
        return 1;
    }
    if (obj_idx == objFnakFood2)
    {
        var _fd = instance_create(px, py, objFnakFood2);
        if (instance_exists(_fd))
        {
            _fd.coop_is_remote = true;
            _fd.NegativeAccuracy = 0;
            _fd.BoboHeal = 20;
            _fd.sprite_index = sprOnionPiece;
            _fd.ANG_DIR = 1;
            _fd.image_speed = 0;
            _fd.image_index = clamp(round(grav), 0, 1);
            with (_fd)
            {
                alarm[0] = -1;
                hspeed = 0;
                vspeed = 0;
                gravity = 0;
                deltamove_ini(vx, vy, 0.25, 0);
            }
        }
        if (instance_exists(objChefnaquer))
        {
            with (objChefnaquer)
            {
                if (!violent)
                {
                    move = 10;
                    A = 20;
                }
            }
        }
        return 1;
    }

    var bp = instance_create(px, py, obj_idx);
    if (instance_exists(bp))
    {
        var _use_grav = grav;
        var _bk_from_wave = false;
        if (obj_idx == objBKbigRock && _use_grav > 5)
        {
            _bk_from_wave = true;
            if (_use_grav > 15)
            {
                _use_grav -= 20;
            }
            else
            {
                _use_grav -= 10;
                bp.image_xscale *= 0.33;
                bp.image_yscale *= 0.33;
                bp.dmg = ceil(bp.dmg * 0.2);
                bp.maxHspd *= 0.81;
                bp.maxVspd *= 0.68;
                bp.Hp[1] *= 0.33;
            }
        }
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
        else if (obj_idx == objBKbigRock)
        {
            if (!_bk_from_wave)
            {
                var _bk_now_ms = current_time;
                if (!variable_global_exists("coop_bpsfx_ms_bk_blaf") || (_bk_now_ms - global.coop_bpsfx_ms_bk_blaf) < 0 || (_bk_now_ms - global.coop_bpsfx_ms_bk_blaf) >= 80)
                {
                    global.coop_bpsfx_ms_bk_blaf = _bk_now_ms;
                    if (instance_exists(objBlafknoft))
                    {
                        with (objBlafknoft)
                        {
                            scrSound(0);
                        }
                    }
                }
            }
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
function scrCoopOnLocalBossTriggered()
{
    var _kb_tkind = scrCoopBossResolveKindByObject(scrCoopGetActualRoom(), object_index);
    if (scrCoopBossIsKindV2(_kb_tkind))
    {
        return scrCoopBossKernelOnLocalTriggered(_kb_tkind, id);
    }
    return 0;
}
function scrCoopHandleBossTriggerPacket(arg0, arg1, arg2)
{
    var n_id = arg0;
    var buf = arg1;
    var bsize = arg2;

    if (bsize >= 26)
    {
        var _pk35_pid = buffer_peek(buf, 3, buffer_u8);
        if (!scrCoopVerifyPeerPacketOrigin(n_id, _pk35_pid))
        {
            return 0;
        }
        var _pk35_rm = buffer_peek(buf, 4, buffer_s16);
        if (_pk35_rm < 0 || !room_exists(_pk35_rm))
        {
            return 0;
        }
        if (global.coop_mode == 1 && instance_exists(objCoopManager) && objCoopManager.slot_room[_pk35_pid] != _pk35_rm)
        {
            return 0;
        }
        var _pk35_obj = buffer_peek(buf, 6, buffer_u16);
        var _pk35_kind = scrCoopBossResolveKindByObject(_pk35_rm, _pk35_obj);
        if (scrCoopBossIsKindV2(_pk35_kind))
        {
            return scrCoopBossKernelHandleTriggerPacket(buf, bsize, _pk35_kind);
        }
    }
    return 0;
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
    return 0;
}

function scrCoopHandleBossDefeatedPacket(arg0, arg1, arg2)
{
    var n_id = arg0;
    var buf = arg1;
    var bsize = arg2;
    if (bsize >= 10)
    {
        var _pk39_pid = buffer_peek(buf, 3, buffer_u8);
        if (!scrCoopVerifyPeerPacketOrigin(n_id, _pk39_pid))
        {
            return 0;
        }
        var _pk39_rm = buffer_peek(buf, 4, buffer_s16);
        if (_pk39_rm < 0 || !room_exists(_pk39_rm))
        {
            return 0;
        }
        var _pk39_obj = buffer_peek(buf, 6, buffer_u16);
        var _pk39_kind = scrCoopBossResolveKindByObject(_pk39_rm, _pk39_obj);
        if (scrCoopBossIsKindV2(_pk39_kind))
        {
            return scrCoopBossKernelHandleDefeatedPacket(buf, bsize, _pk39_kind);
        }
    }
    return 0;
}
