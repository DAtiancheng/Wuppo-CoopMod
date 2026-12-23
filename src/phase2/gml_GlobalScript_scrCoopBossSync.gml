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
        if (instance_exists(objAllFnakkersAreAMiniBossController))
        {
            var _afc_push = instance_find(objAllFnakkersAreAMiniBossController, 0);
            if (_can_push_trig)
            {
                with (_afc_push) { scrCoopOnLocalBossTriggered(); }
                _did_push_trig = true;
            }
            scrCoopSendBossHpSyncNow(_afc_push);
        }
        if (instance_exists(objVerminCreator))
        {
            var _vc_push = instance_find(objVerminCreator, 0);
            if (_can_push_trig)
            {
                with (_vc_push) { scrCoopOnLocalBossTriggered(); }
                _did_push_trig = true;
            }
            scrCoopSendBossHpSyncNow(_vc_push);
        }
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
function scrCoopHandleReqRoomSyncPacket(arg0, arg1)
{
    var buf = arg0;
    var bsize = arg1;
    var req_pid = buffer_read(buf, buffer_u8);
    var rm_id = buffer_read(buf, buffer_s16);

    if (req_pid <= 0 || req_pid > 4 || req_pid == global.coop_local_pid || rm_id < 0)
    {
        return 0;
    }
    if (instance_exists(objCoopManager) && objCoopManager.slot_active[req_pid])
    {
        objCoopManager.slot_room[req_pid] = rm_id;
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
        if (bkind == 1)
        {
            if (variable_instance_exists(id, "twlkd") && twlkd) { form_flags = form_flags | 1; }
            if (mask_index == sprNothing || Hp[1] <= -900) { form_flags = form_flags | 2; }
            if (allow_spawn) { form_flags = form_flags | 128; }
            bvx = variable_instance_exists(id, "d_hspeed") ? d_hspeed : 0;
            bvy = variable_instance_exists(id, "vsp") ? vsp : 0;
            b_sub_img = variable_instance_exists(id, "ind") ? ind : 0;
            b_dir = (image_yscale < 0) ? -1 : 1;
            bp1 = variable_instance_exists(id, "move") ? move : 0;
            bp2 = variable_instance_exists(id, "BOUNCE_SCALE") ? BOUNCE_SCALE : 1;
            bp3 = variable_instance_exists(id, "ANGLE") ? ANGLE : 0;
            bp4 = ystart;
        }
        else if (bkind == 2)
        {
            if (!variable_instance_exists(id, "VISIBLE") || VISIBLE) { form_flags = form_flags | 1; }
            if (variable_instance_exists(id, "BLIKSEM") && BLIKSEM) { form_flags = form_flags | 2; }
            if (variable_instance_exists(id, "DYING") && DYING) { form_flags = form_flags | 4; }
            bvx = variable_instance_exists(id, "HSP") ? HSP : 0;
            bvy = variable_instance_exists(id, "VSP") ? VSP : 0;
            b_sub_img = variable_instance_exists(id, "img") ? img : 0;
            b_dir = (variable_instance_exists(id, "dir") && dir < 0) ? -1 : 1;
            bp1 = variable_instance_exists(id, "XSCALE") ? XSCALE : 1;
            bp2 = variable_instance_exists(id, "YSCALE") ? YSCALE : 1;
            bp3 = variable_instance_exists(id, "FLOAT") ? FLOAT : 1;
            bp4 = variable_instance_exists(id, "M") ? M : 0;
            bp5 = variable_instance_exists(id, "SHAKE") ? SHAKE : 0;
            bp6 = variable_instance_exists(id, "ani") ? ani : 0;
        }
        else if (bkind == 3)
        {
            bvx = hspeed;
            bvy = vspeed;
            b_sub_img = variable_instance_exists(id, "img") ? img : 0;
            b_dir = (variable_instance_exists(id, "DIR") && DIR < 0) ? -1 : 1;
            bp1 = variable_instance_exists(id, "SCALE") ? SCALE : 1;
            bp2 = variable_instance_exists(id, "XSCALE") ? XSCALE : 1;
            bp3 = variable_instance_exists(id, "YSCALE") ? YSCALE : 1;
            bp4 = variable_instance_exists(id, "EYE_Yscale") ? EYE_Yscale : 0;
            bp5 = variable_instance_exists(id, "MOVE") ? MOVE : 1;
            bp6 = variable_instance_exists(id, "PD") ? PD : 0;
        }
        else if (bkind == 4)
        {
            if (variable_instance_exists(id, "got_ultra") && got_ultra) { form_flags = form_flags | 1; }
            b_sub_img = variable_instance_exists(id, "ind") ? ind : 0;
            b_dir = (variable_instance_exists(id, "dir") && dir < 0) ? -1 : 1;
            bp1 = variable_instance_exists(id, "size") ? size : 1;
            bp2 = variable_instance_exists(id, "bodyA") ? bodyA : 0;
            bp3 = variable_instance_exists(id, "bodyA2") ? bodyA2 : 0;
            var _kface = variable_instance_exists(id, "face") ? face : 529;
            var _kfind = variable_instance_exists(id, "face_ind") ? face_ind : 0;
            var _kdoor = variable_instance_exists(id, "door_ind") ? door_ind : 0;
            var _kheat = variable_instance_exists(id, "HEAT") ? HEAT : 0.5;
            bp4 = _kface + (clamp(_kfind, 0, 9) * 0.1);
            bp5 = clamp(round(_kdoor), 0, 99) + (clamp(round(_kheat * 10), 0, 999) * 100);
            bp6 = variable_instance_exists(id, "armlA") ? armlA : 0;
        }
        else if (bkind == 5)
        {
            if (variable_instance_exists(id, "ANGRY") && ANGRY) { form_flags = form_flags | 1; }
            if (variable_instance_exists(id, "sleeping") && sleeping) { form_flags = form_flags | 2; }
            var _tlight = variable_instance_exists(id, "light") ? light : 0;
            form_flags = form_flags | ((clamp(round(_tlight), 0, 7)) << 2);
            b_sub_img = variable_instance_exists(id, "img") ? img : 0;
            b_dir = (variable_instance_exists(id, "dir") && dir < 0) ? -1 : 1;
            bp1 = variable_instance_exists(id, "move") ? move : 0;
            bp2 = variable_instance_exists(id, "yplus") ? yplus : 0;
            bp3 = variable_instance_exists(id, "angL") ? angL : 0;
            bp4 = variable_instance_exists(id, "angR") ? angR : 0;
            bp5 = variable_instance_exists(id, "himgL") ? himgL : 0;
            bp6 = variable_instance_exists(id, "himgR") ? himgR : 0;
        }
        else if (bkind == 6)
        {
            if (variable_instance_exists(id, "violent") && violent) { form_flags = form_flags | 1; }
            if (variable_instance_exists(id, "free") && free) { form_flags = form_flags | 2; }
            bvx = variable_instance_exists(id, "wspeed") ? wspeed : 0;
            bvy = variable_instance_exists(id, "vsp") ? vsp : 0;
            b_sub_img = variable_instance_exists(id, "img") ? img[1] : 0;
            b_dir = (variable_instance_exists(id, "dir") && dir < 0) ? -1 : 1;
            bp1 = variable_instance_exists(id, "move") ? move : 0;
            bp2 = variable_instance_exists(id, "scale") ? scale : 1;
            bp3 = variable_instance_exists(id, "duck") ? duck : 0;
        }
        else if (bkind == 7)
        {
            if (variable_instance_exists(id, "angry") && angry) { form_flags = form_flags | 1; }
            if (variable_instance_exists(id, "free") && free) { form_flags = form_flags | 2; }
            if (variable_instance_exists(id, "RUN") && RUN) { form_flags = form_flags | 4; }
            if (variable_instance_exists(id, "got_stick") && got_stick) { form_flags = form_flags | 8; }
            var _sb_ani_ovr = false;
            if (instance_exists(objDefinitiveSpierBlioneBossBattle))
            {
                with (objDefinitiveSpierBlioneBossBattle)
                {
                    if (ani_override) { _sb_ani_ovr = true; }
                }
            }
            if (_sb_ani_ovr) { form_flags = form_flags | 16; }
            bvx = variable_instance_exists(id, "wspeed") ? wspeed : 0;
            bvy = variable_instance_exists(id, "vsp") ? vsp : 0;
            b_sub_img = variable_instance_exists(id, "img") ? img : 0;
            b_dir = (variable_instance_exists(id, "dir") && dir < 0) ? -1 : 1;
            bp1 = variable_instance_exists(id, "move") ? move : 0;
            bp2 = variable_instance_exists(id, "head") ? head : 0;
            bp3 = variable_instance_exists(id, "weapon") ? weapon : 0;
            bp4 = variable_instance_exists(id, "FULL_ANGLE") ? FULL_ANGLE : 0;
            bp5 = variable_instance_exists(id, "DJUMP_ANGLE") ? DJUMP_ANGLE : 0;
            bp6 = variable_instance_exists(id, "ang_arm1") ? ang_arm1 : 0;
        }
        else if (bkind == 8)
        {
            bvx = hspeed;
            bvy = vspeed;
            b_sub_img = variable_instance_exists(id, "img") ? img : 0;
            b_dir = 1;
            b_hp1 = variable_instance_exists(id, "hp") ? hp : 0;
            b_hp2 = (variable_instance_exists(id, "coop_base_harft_hp") && variable_instance_exists(id, "coop_applied_mult")) ? max(1, round(coop_base_harft_hp * coop_applied_mult)) : 150;
            bp1 = variable_instance_exists(id, "ATTACK") ? ATTACK : 0;
            bp2 = variable_instance_exists(id, "M") ? M : 0;
        }
        else if (bkind == 9)
        {
            var _bk_dead = (variable_instance_exists(id, "DEAD") && DEAD);
            if (variable_instance_exists(id, "INTRODUCTION") && INTRODUCTION) { form_flags = form_flags | 1; }
            if (variable_instance_exists(id, "STARTED") && STARTED) { form_flags = form_flags | 2; }
            if (_bk_dead) { form_flags = form_flags | 4; }
            if (variable_instance_exists(id, "readyforEND") && readyforEND) { form_flags = form_flags | 8; }
            if (variable_instance_exists(id, "ANGRY") && ANGRY) { form_flags = form_flags | 16; }
            if (instance_exists(objBKrockdoor)) { form_flags = form_flags | 32; }
            if (variable_instance_exists(id, "prepBlaf") && prepBlaf > 0) { form_flags = form_flags | 64; }
            var _bk_ft = variable_instance_exists(id, "FootTurn") ? FootTurn : 1;
            form_flags = form_flags | ((clamp(round(_bk_ft), 1, 4) & 7) << 8);
            if (instance_exists(objBKrock))
            {
                b_hp1 = objBKrock.Hp[1];
                b_hp2 = objBKrock.Hp[2];
                b_img_idx = objBKrock.image_index;
            }
            else if (_bk_dead)
            {
                b_hp1 = 0;
                b_hp2 = 150;
                b_img_idx = 4;
            }
            var _dhx = variable_instance_exists(id, "d_hspeed") ? d_hspeed : 0;
            var _dvy = variable_instance_exists(id, "d_vspeed") ? d_vspeed : 0;
            bvx = (_dhx != 0) ? _dhx : (x - xprevious);
            bvy = (_dvy != 0) ? _dvy : (y - yprevious);
            b_sub_img = variable_instance_exists(id, "img") ? (clamp(round(img[1]), 0, 9) + (clamp(round(img[2]), 0, 9) * 10)) : 0;
            b_ang = variable_instance_exists(id, "ANGLE") ? ANGLE : 0;
            b_dir = (variable_instance_exists(id, "dir") && dir < 0) ? -1 : 1;
            bp1 = variable_instance_exists(id, "M") ? M : 7.2;
            bp2 = variable_instance_exists(id, "UPPP") ? UPPP : 0;
            bp3 = variable_instance_exists(id, "mouthAng1") ? mouthAng1 : 0;
            bp4 = variable_instance_exists(id, "mouthAng2") ? mouthAng2 : 0;
            bp5 = variable_instance_exists(id, "UPPPspd") ? UPPPspd : 0;
            bp6 = variable_instance_exists(id, "feetGoUnder") ? feetGoUnder : 0;
        }
        else if (bkind == 10)
        {
            var _mk_dead = (variable_instance_exists(id, "DEAD") && DEAD);
            if (variable_instance_exists(id, "LIVE") && LIVE) { form_flags = form_flags | 1; }
            if (_mk_dead) { form_flags = form_flags | 2; }
            if (variable_instance_exists(id, "warmup") && warmup) { form_flags = form_flags | 4; }
            if (instance_exists(objMurkMask))
            {
                b_hp1 = objMurkMask.Hp[1];
                b_hp2 = objMurkMask.Hp[2];
            }
            else if (_mk_dead)
            {
                b_hp1 = 0;
                b_hp2 = 60;
            }
            var _mk_img = variable_instance_exists(id, "img") ? img : 0;
            var _mk_eyes = variable_instance_exists(id, "eyes") ? eyes : 0;
            b_sub_img = clamp(round(_mk_img), 0, 9) + (clamp(round(_mk_eyes), 0, 9) * 10);
            bp1 = variable_instance_exists(id, "M") ? M : -1;
            bp2 = variable_instance_exists(id, "down") ? down : 53;
            bp3 = variable_instance_exists(id, "stretchmouth") ? stretchmouth : 0;
            bp4 = variable_instance_exists(id, "pot_y") ? pot_y : 0;
            bp5 = variable_instance_exists(id, "heath") ? heath : 0;
            bp6 = variable_instance_exists(id, "wiggle_a") ? wiggle_a : 0;
        }
        else if (bkind == 11)
        {
            if (variable_instance_exists(id, "OpenMouth") && OpenMouth) { form_flags = form_flags | 1; }
            if (instance_exists(objBossCameraV2) && objBossCameraV2.ZOOM_OUT) { form_flags = form_flags | 2; }
            if (instance_exists(objKnevisUltraSuck)) { form_flags = form_flags | 4; }
            if (variable_instance_exists(id, "LAST_KOTS") && LAST_KOTS) { form_flags = form_flags | 8; }
            bvx = variable_instance_exists(id, "d_hspeed") ? d_hspeed : 0;
            bvy = variable_instance_exists(id, "d_vspeed") ? d_vspeed : 0;
            b_ang = variable_instance_exists(id, "headDir") ? headDir : image_angle;
            b_img_idx = variable_instance_exists(id, "length") ? length : 12;
            var _kn_hi = variable_instance_exists(id, "headImg") ? headImg : 0;
            var _kn_fi = variable_instance_exists(id, "faceImg") ? faceImg : 0;
            b_sub_img = clamp(round(_kn_hi), 0, 9) + (clamp(round(_kn_fi), 0, 9) * 10);
            b_dir = (variable_instance_exists(id, "yscale_head") && yscale_head < 0) ? -1 : 1;
            bp1 = variable_instance_exists(id, "STAGE") ? STAGE : 1.1;
            bp2 = variable_instance_exists(id, "headAng") ? headAng : 0;
            bp3 = variable_instance_exists(id, "barf_pwr") ? barf_pwr : 0;
            bp4 = variable_instance_exists(id, "barf_ani") ? barf_ani : 0;
            bp5 = variable_instance_exists(id, "targx") ? targx : x;
            bp6 = variable_instance_exists(id, "targy") ? targy : y;
        }
        else if (bkind == 12 || bkind == 13)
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
        else if (bkind == 14)
        {
            if (variable_instance_exists(id, "free") && free) { form_flags = form_flags | 1; }
            if (!variable_instance_exists(id, "FIGHT_WON") || FIGHT_WON) { form_flags = form_flags | 2; }
            bvx = variable_instance_exists(id, "wspeed") ? wspeed : 0;
            bvy = variable_instance_exists(id, "vsp") ? vsp : 0;
            b_sub_img = variable_instance_exists(id, "curItem") ? curItem : 62;
            b_dir = (variable_instance_exists(id, "dir") && dir < 0) ? -1 : 1;
            bp1 = variable_instance_exists(id, "move") ? move : 0;
            bp2 = variable_instance_exists(id, "pd") ? pd : 0;
            bp3 = variable_instance_exists(id, "FIGHT_chargebullet") ? FIGHT_chargebullet : 0;
            bp4 = variable_instance_exists(id, "FIGHT_nextcolor") ? FIGHT_nextcolor : 16711680;
            bp5 = variable_instance_exists(id, "FIGHT_healers") ? FIGHT_healers : 0;
            bp6 = variable_instance_exists(id, "MOVE") ? MOVE : 0;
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
    if (cur_rm == rm_2_12 && instance_exists(objTLWF) && !objTLWF.ANGRY && instance_exists(objCoopManager))
    {
        var mate_angry = false;
        for (var _tp = 1; _tp <= 4; _tp += 1)
        {
            if (_tp != global.coop_local_pid && objCoopManager.slot_active[_tp] && objCoopManager.slot_room[_tp] == cur_rm && objCoopManager.slot_in_boss[_tp])
            {
                mate_angry = true;
                break;
            }
        }
        if (mate_angry)
        {
            scrCoopWakeUpStoplightBoss(0, 0);
        }
    }
    if (cur_rm == rm_8_205 && instance_exists(objMurk) && !objMurk.DEAD && (!objMurk.LIVE || !variable_instance_exists(objMurk, "coop_murk_intro_done") || !objMurk.coop_murk_intro_done) && instance_exists(objCoopManager))
    {
        var mate_murk = false;
        for (var _mp = 1; _mp <= 4; _mp += 1)
        {
            if (_mp != global.coop_local_pid && objCoopManager.slot_active[_mp] && objCoopManager.slot_room[_mp] == cur_rm && objCoopManager.slot_in_boss[_mp])
            {
                mate_murk = true;
                break;
            }
        }
        if (mate_murk)
        {
            scrCoopWakeUpMurkBoss(0, 0);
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
        if (b_obj == objFishyboss)
        {
            if (instance_exists(objFishyCreator))
            {
                with (objFishyCreator)
                {
                    instance_destroy();
                }
            }
            var _fishy_already_cleared = (rm_id == rm_15_12 && global.boss[1] == 1 && (!variable_global_exists("bossmode_active") || !global.bossmode_active));
            if (!instance_exists(objFishyboss) && !_fishy_already_cleared && (r_hp1 > 0 || (r_bp1 == 2 && r_hp1 > -900)))
            {
                var _spawn_fy = (r_bp4 > 0) ? r_bp4 : ((rm_id == rm_22_12) ? 452 : 400);
                global.coop_force_spawning_boss = true;
                var nfish = instance_create(rx, _spawn_fy, objFishyboss);
                if (instance_exists(nfish))
                {
                    nfish.ystart = _spawn_fy;
                    nfish.y = ry;
                    nfish.depth = -5;
                    nfish.twlkd = ((form_flags & 1) != 0);
                }
                global.coop_force_spawning_boss = false;
            }
        }
        else if (!instance_exists(b_obj) && (r_hp1 > 0 || (b_obj == objBlafknoft && (form_flags & 4) == 0)))
        {
            if (b_obj == objBlendbjick || b_obj == objDustboss || b_obj == objKingCone)
            {
                if (b_obj == objDustboss && instance_exists(objDUSTBALL))
                {
                    with (objDUSTBALL)
                    {
                        instance_destroy();
                    }
                }
                global.coop_force_spawning_boss = true;
                instance_create(rx, ry, b_obj);
                global.coop_force_spawning_boss = false;
            }
            else if (b_obj == objBlafknoft)
            {
                global.coop_force_spawning_boss = true;
                instance_create(759, 912, objBlafknoft);
                global.coop_force_spawning_boss = false;
            }
            else if (b_obj == objMurk)
            {
                global.coop_force_spawning_boss = true;
                instance_create(rx, ry, objMurk);
                global.coop_force_spawning_boss = false;
            }
            else if (b_obj == objKnevis && r_hp1 > 0)
            {
                scrCoopWakeUpKnevisArena();
                global.coop_force_spawning_boss = true;
                instance_create(rx, ry, objKnevis);
                global.coop_force_spawning_boss = false;
            }
            else if (b_obj == objBankkrentDefinitivePhase1Controller && r_hp1 > 0)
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

        var _snap_thr = (b_obj == objKnevis) ? 240 : ((b_obj == objBlafknoft) ? 160 : 96);
        var _did_snap = (first_pkt || point_distance(x, y, rx, ry) > _snap_thr);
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
            image_index = (b_obj == objKnevis) ? 0 : r_img_idx;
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
        if (!_bk2_waiting_init && (form_flags & 16384) != 0 && r_hp1 > 0 && !instance_exists(objBossHP) && object_index != objBlafknoft && object_index != objMurk && object_index != objFishyboss && object_index != objHarft && object_index != objMiniBlendbjick)
        {
            scrCoopEnsureBossHPForInstance(id, r_hp1, r_hp2, "pkt33_auth_bosshp");
        }
        else if (instance_exists(objBossHP) && object_index != objMiniBlendbjick && object_index != objBlafknoft && object_index != objMurk)
        {
            scrBossHPupdate();
        }

        if (b_obj == objFishyboss)
        {
            depth = -5;
            twlkd = ((form_flags & 1) != 0);
            ind = round(r_sub_img);
            move = r_bp1;
            BOUNCE_SCALE = r_bp2;
            ANGLE = r_bp3;
            if (r_bp4 > 0)
            {
                ystart = r_bp4;
            }
            d_hspeed = 0;
            vsp = 0;

            if ((form_flags & 2) || r_hp1 <= -900)
            {
                if (!variable_instance_exists(id, "coop_boss_loot_done") || !coop_boss_loot_done)
                {
                    var _prev_rbk_fb = variable_global_exists("coop_handling_remote_bosskill") ? global.coop_handling_remote_bosskill : false;
                    global.coop_handling_remote_bosskill = true;
                    Hp[1] = 0;
                    event_perform(ev_alarm, 2);
                    global.coop_handling_remote_bosskill = _prev_rbk_fb;
                    coop_boss_loot_done = true;
                    Hp[1] = -1000;
                }
                if (move != 2 && sprite_index != sprSuperFishySpew2 && move == 1 && ry >= (ystart + 68))
                {
                    instance_destroy();
                }
            }
        }
        else if (b_obj == objBlendbjick)
        {
            VISIBLE = (form_flags & 1) ? true : false;
            visible = VISIBLE;
            BLIKSEM = (form_flags & 2) ? true : false;
            DYING = (form_flags & 4) ? true : false;
            img = round(r_sub_img);
            dir = (r_dir < 0) ? -1 : 1;
            XSCALE = r_bp1;
            YSCALE = r_bp2;
            FLOAT = r_bp3;
            M = r_bp4;
            SHAKE = r_bp5;
            ani = r_bp6;
            HSP = 0;
            VSP = 0;
            if (VISIBLE && instance_exists(objMiniBlendbjick))
            {
                with (objMiniBlendbjick)
                {
                    instance_destroy();
                }
            }
        }
        else if (b_obj == objDustboss)
        {
            img = round(r_sub_img);
            DIR = (r_dir < 0) ? -1 : 1;
            SCALE = r_bp1;
            XSCALE = r_bp2;
            YSCALE = r_bp3;
            EYE_Yscale = r_bp4;
            MOVE = r_bp5;
            PD = r_bp6;
            image_speed = (sprite_index == sprDustbossBody2) ? (0.25 * global.DELTA) : ((MOVE == 5) ? 0 : (0.1 * global.DELTA));
            hspeed = 0;
            vspeed = 0;
            if (r_hp1 <= 0 && prev_hp1 > 0)
            {
                var _prev_rbk_db = (variable_global_exists("coop_handling_remote_bosskill") && global.coop_handling_remote_bosskill);
                global.coop_handling_remote_bosskill = true;
                Hp[1] = 0;
                scrEnemyDie();
                global.coop_handling_remote_bosskill = _prev_rbk_db;
            }
        }
        else if (b_obj == objKingCone)
        {
            if (r_hp1 > 0)
            {
                scrCoopCleanupKingConeIntroAndDoor();
            }
            got_ultra = (form_flags & 1) ? true : false;
            ind = round(r_sub_img);
            dir = (r_dir < 0) ? -1 : 1;
            size = r_bp1;
            bodyA = r_bp2;
            bodyA2 = r_bp3;
            face = floor(r_bp4);
            face_ind = round((r_bp4 - face) * 10);
            var packed_kc = round(r_bp5);
            door_ind = packed_kc mod 100;
            HEAT = (packed_kc div 100) * 0.1;
            armlA = r_bp6;
            armrA = -r_bp6;
            if (!variable_instance_exists(id, "fla")) { fla = sit * dir * 90; }
            if (!variable_instance_exists(id, "fra")) { fra = sit * dir * 90; }
            frx = x + lengthdir_x(-dir * 40, bodyA);
            fry = y + lengthdir_y(-dir * 40, bodyA);
            flx = x + lengthdir_x(-dir * -40, bodyA);
            fly = y + lengthdir_y(-dir * -40, bodyA);
            walk = false;
            spd = 0;
            if (r_hp1 <= 0 && prev_hp1 > 0)
            {
                var _kc_rem_x = x;
                var _prev_rbk_kc = (variable_global_exists("coop_handling_remote_bosskill") && global.coop_handling_remote_bosskill);
                global.coop_handling_remote_bosskill = true;
                TALK_AFTER = true;
                Hp[1] = 0;
                scrEnemyDie();
                scrCoopFinalizeKingConeVictory(_kc_rem_x);
                global.coop_handling_remote_bosskill = _prev_rbk_kc;
            }
        }
        else if (b_obj == objTLWF)
        {
            var want_angry = (form_flags & 1) ? true : false;
            if (want_angry && !ANGRY)
            {
                scrCoopWakeUpStoplightBoss(r_hp1, r_hp2);
            }
            sleeping = (form_flags & 2) ? true : false;
            light = (form_flags >> 2) & 7;
            img = round(r_sub_img);
            dir = (r_dir < 0) ? -1 : 1;
            move = r_bp1;
            yplus = r_bp2;
            angL = r_bp3;
            angR = r_bp4;
            himgL = round(r_bp5);
            himgR = round(r_bp6);
            if (r_hp1 <= 0 && prev_hp1 > 0)
            {
                var _prev_rbk_tl = (variable_global_exists("coop_handling_remote_bosskill") && global.coop_handling_remote_bosskill);
                global.coop_handling_remote_bosskill = true;
                Hp[1] = 0;
                scrEnemyDie();
                global.coop_handling_remote_bosskill = _prev_rbk_tl;
            }
        }
        else if (b_obj == objChefnaquer)
        {
            violent = (form_flags & 1) ? true : false;
            free = (form_flags & 2) ? 1 : 0;
            img[1] = round(r_sub_img);
            dir = (r_dir < 0) ? -1 : 1;
            wspeed = rvx;
            vsp = rvy;
            var cmv = r_bp1;
            if (cmv == 3 || cmv == 3.5)
            {
                cmv = 3.1;
            }
            move = cmv;
            scale = r_bp2;
            duck = r_bp3;
            if (r_hp1 <= 0 && prev_hp1 > 0)
            {
                var _prev_rbk_cf = (variable_global_exists("coop_handling_remote_bosskill") && global.coop_handling_remote_bosskill);
                global.coop_handling_remote_bosskill = true;
                Hp[1] = 0;
                scrEnemyDie();
                global.coop_handling_remote_bosskill = _prev_rbk_cf;
            }
        }
        else if (b_obj == objSpierBlione)
        {
            if (r_hp1 <= 0)
            {
                scrCoopTriggerRemoteSpierBlioneMercy();
            }
            else if ((!variable_instance_exists(id, "coop_spier_postfight") || !coop_spier_postfight) && (!variable_instance_exists(id, "INTRO") || INTRO < 2))
            {
                var sb_want_angry = (form_flags & 1) ? 1 : 0;
                if (sb_want_angry && r_hp1 > 0 && !instance_exists(objBossHP) && !scrAmITalking())
                {
                    scrBossInitialize((r_hp2 > 0) ? r_hp2 : Hp[2]);
                    Hp[1] = r_hp1;
                    scrCoopScaleSpierBlioneGuards(scrCoopGetBossHpMultiplier());
                    if (variable_instance_exists(id, "HPdisplay") && instance_exists(HPdisplay))
                    {
                        scrBossHPupdate();
                    }
                    if (scrCoopAmIRoomAuthority(rm_id))
                    {
                        scrCoopSendEnemySnapshotFullTcpNow();
                    }
                }
                angry = sb_want_angry;
                free = (form_flags & 2) ? 1 : 0;
                RUN = (form_flags & 4) ? true : false;
                got_stick = (form_flags & 8) ? true : false;
                coop_sb_ani_ovr = ((form_flags & 16) != 0);
                img = round(r_sub_img);
                dir = (r_dir < 0) ? -1 : 1;
                wspeed = rvx;
                vsp = rvy;
                move = r_bp1;
                head = round(r_bp2);
                weapon = round(r_bp3);
                FULL_ANGLE = r_bp4;
                DJUMP_ANGLE = r_bp5;
                if (coop_sb_ani_ovr)
                {
                    ang_arm1 = r_bp6;
                    ang_arm2 = (r_bp6 < -20) ? r_bp6 : (180 + (8 * vsp));
                }
            }
        }
        else if (b_obj == objHarft)
        {
            if (round(r_bp1) == 99)
            {
                if (!variable_instance_exists(id, "coop_harft_dying") || !coop_harft_dying)
                {
                    coop_harft_dying = true;
                    sprite_index = sprHarft_laugh;
                    attack_order_at = 9999;
                    TALKING = false;
                    ani = 0;
                    hp = 100;
                    prog = 0;
                    ATTACK = 99;
                    x = centerx;
                    y = centery;
                    M = 0;
                    speed = 0;
                }
            }
            else
            {
                img = r_sub_img;
                ATTACK = r_bp1;
                M = r_bp2;
                speed = 0;
                if (r_hp1 > 0)
                {
                    hp = r_hp1;
                    Hp[1] = r_hp1;
                    Hp[2] = max(r_hp1, r_hp2);
                    if (variable_instance_exists(id, "coop_base_harft_hp") && coop_base_harft_hp > 0 && r_hp2 > 0)
                    {
                        coop_applied_mult = max(1.0, r_hp2 / coop_base_harft_hp);
                    }
                }
            }
        }
        else if (b_obj == objBramFight)
        {
            free = (form_flags & 1) ? 1 : 0;
            FIGHT_WON = ((form_flags & 2) != 0);
            var _bf_item = round(r_sub_img);
            FIGHT_healers = round(r_bp5);
            if (_bf_item > 0 && curItem != _bf_item && wepswap == 0)
            {
                scrWEAPTO(_bf_item, 16777215, max(1, FIGHT_healers));
            }
            dir = (r_dir < 0) ? -1 : 1;
            wspeed = rvx;
            vsp = rvy;
            move = r_bp1;
            pd = r_bp2;
            FIGHT_chargebullet = round(r_bp3);
            FIGHT_nextcolor = round(r_bp4);
            MOVE = 0;
            if (!instance_exists(objBossHP) && r_hp1 > 0)
            {
                scrCoopEnsureBossHPForInstance(id, r_hp1, r_hp2, "pkt33_bramfight");
            }
        }
        else if (b_obj == objBlafknoft)
        {
            var bk_intro = ((form_flags & 1) != 0);
            var bk_started = ((form_flags & 2) != 0);
            var bk_dead = ((form_flags & 4) != 0);
            var bk_ready_end = ((form_flags & 8) != 0);
            var bk_angry = ((form_flags & 16) != 0);
            var bk_door = ((form_flags & 32) != 0);
            var bk_prep = ((form_flags & 64) != 0);
            var bk_fturn = (form_flags >> 8) & 7;

            var prev_m = M;
            var was_dead = DEAD;
            coop_bk_net_ang = r_ang;
            if (first_pkt || abs(angle_difference(r_ang, ANGLE)) > 75)
            {
                ANGLE = r_ang;
                image_angle = r_ang;
            }
            dir = (r_dir < 0) ? -1 : 1;
            var packed_bk_img = round(r_sub_img);
            img[1] = clamp(packed_bk_img mod 10, 0, 3);
            img[2] = clamp(packed_bk_img div 10, 0, 4);
            var _rx_bkm = scrCoopSnapBlafknoftMode(r_bp1);
            M = (_rx_bkm == -999) ? 1 : _rx_bkm;
            UPPP = r_bp2;
            mouthAng1 = r_bp3;
            mouthAng2 = r_bp4;
            UPPPspd = r_bp5;
            feetGoUnder = r_bp6;
            STARTED = bk_started;
            readyforEND = bk_ready_end;
            ANGRY = bk_angry ? 1 : 0;
            prepBlaf = bk_prep ? max(prepBlaf, 2) : 0;
            if (bk_fturn >= 1 && bk_fturn <= 4)
            {
                FootTurn = bk_fturn;
            }
            d_hspeed = 0;
            d_vspeed = 0;
            d_gravity = 0;

            if (!bk_dead && !instance_exists(objBKrock))
            {
                instance_create(x, y, objBKrock);
            }
            if (instance_exists(objBKrock))
            {
                with (objBKrock)
                {
                    if (r_hp2 > 0)
                    {
                        Hp[2] = r_hp2;
                    }
                    if (bk_dead)
                    {
                        Hp[1] = 0;
                        image_index = 4;
                    }
                    else if (Hp[1] > 0 || r_hp1 <= 0)
                    {
                        Hp[1] = max(0, r_hp1);
                        image_index = clamp(round(r_img_idx), 0, 4);
                    }
                }
            }
            HPdown01 = (r_hp2 > 0) ? clamp(1 - (max(0, r_hp1) / r_hp2), 0, 1) : 0;

            if (bk_intro && !bk_dead)
            {
                if (!INTRODUCTION)
                {
                    INTRODUCTION = true;
                    scrMusic(764, false);
                }
                scrCoopEnsureBlafknoftBossHP(r_hp1, r_hp2);
                if (!instance_exists(objBossCameraV2) && instance_exists(objCamera))
                {
                    scrBossCameraCreate();
                }
                if (first_pkt && instance_exists(objBKpath))
                {
                    var _init_pp = path_get_nearest_pos(objBKpath.mypath, x, y);
                    objBKpath.x = path_get_x(objBKpath.mypath, _init_pp);
                    objBKpath.y = path_get_y(objBKpath.mypath, _init_pp);
                    for (var _fpi = 1; _fpi <= 4; _fpi += 1)
                    {
                        if (instance_exists(foot[_fpi]) && variable_instance_exists(foot[_fpi], "TARGET") && instance_exists(foot[_fpi].TARGET))
                        {
                            foot[_fpi].TARGET.path_position = _init_pp;
                        }
                    }
                }
            }
            else if (instance_exists(objBossHP) && instance_exists(objBKrock))
            {
                with (objBKrock)
                {
                    if (r_hp2 > 0) { Hp[2] = r_hp2; }
                    Hp[1] = bk_dead ? 0 : max(0, r_hp1);
                    scrBossHPupdate();
                }
            }

            if (bk_door && !bk_dead && !instance_exists(objBKrockdoor))
            {
                instance_create(1360, 544, objBKrockdoor);
            }

            if (prev_m >= 5 && prev_m < 6 && M >= 9 && !bk_dead)
            {
                var _slam_it = instance_create(x, y + 60, objBKhurtfoot);
                _slam_it.image_xscale = 50;
                _slam_it.image_yscale = 20;
                scrSound(1);
                scrShakeScreen(4);
            }

            if (bk_dead && !was_dead)
            {
                DEAD = true;
                INTRODUCTION = true;
                scrCoopTriggerBlafknoftImplodeLoot();
            }
            else
            {
                DEAD = bk_dead;
            }
        }
        else if (b_obj == objMurk)
        {
            var mk_live = ((form_flags & 1) != 0);
            var mk_dead = ((form_flags & 2) != 0);
            var mk_warm = ((form_flags & 4) != 0);
            var packed_mk = round(r_sub_img);
            img = clamp(packed_mk mod 10, 0, 3);
            eyes = clamp(packed_mk div 10, 0, 3);
            LIVE = mk_live;
            DEAD = mk_dead;
            warmup = mk_warm;
            M = r_bp1;
            down = r_bp2;
            stretchmouth = r_bp3;
            pot_y = r_bp4;
            heath = r_bp5;
            wiggle_a = r_bp6;
            wiggle_w = (M == 1) ? (stretchmouth * 0.1) : 0;
            wiggle = lengthdir_x(wiggle_w, wiggle_a);
            headang = lengthdir_x(stretchmouth * -0.15, wiggle_a);

            if (mk_live && !mk_dead)
            {
                scrCoopWakeUpMurkBoss(r_hp1, r_hp2);
            }
            else if (mk_dead && instance_exists(objMurkMask))
            {
                with (objMurkMask)
                {
                    Hp[1] = 0;
                    instance_destroy();
                }
            }
        }
        else if (b_obj == objKnevis)
        {
            scrCoopWakeUpKnevisArena();
            var kn_open = ((form_flags & 1) != 0);
            var kn_zoom = ((form_flags & 2) != 0);
            var kn_ultra = ((form_flags & 4) != 0);
            var kn_last = ((form_flags & 8) != 0);
            var packed_kn = round(r_sub_img);
            headImg = clamp(packed_kn mod 10, 0, 3);
            faceImg = clamp(packed_kn div 10, 0, 7);
            OpenMouth = kn_open;
            LAST_KOTS = kn_last;
            headDir = r_ang;
            direction = r_ang;
            d_direction = r_ang;
            image_angle = r_ang;
            yscale_head = (r_dir < 0) ? -1 : 1;
            STAGE = r_bp1;
            headAng = r_bp2;
            barf_pwr = r_bp3;
            barf_ani = r_bp4;
            targx = r_bp5;
            targy = r_bp6;
            angle_head = (yscale_head * headAng) + headDir;
            d_hspeed = 0;
            d_vspeed = 0;
            d_speed = 0;
            hspeed = 0;
            vspeed = 0;
            speed = 0;
            scrCoopSyncKnevisLimbs(r_img_idx, _did_snap);
            scrBossCameraZoomOut(kn_zoom ? 1 : 0);
            if (kn_ultra && !instance_exists(objKnevisUltraSuck))
            {
                instance_create(x, y, objKnevisUltraSuck);
            }
        }
        else if (_is_bankkrent_ctrl)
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
    if (object_index == objKingCone)
    {
        if (!variable_instance_exists(id, "fla")) { fla = sit * dir * 90; }
        if (!variable_instance_exists(id, "fra")) { fra = sit * dir * 90; }
        if (!variable_instance_exists(id, "flx")) { flx = x + lengthdir_x(-dir * -40, bodyA); }
        if (!variable_instance_exists(id, "fly")) { fly = y + lengthdir_y(-dir * -40, bodyA); }
        if (!variable_instance_exists(id, "frx")) { frx = x + lengthdir_x(-dir * 40, bodyA); }
        if (!variable_instance_exists(id, "fry")) { fry = y + lengthdir_y(-dir * 40, bodyA); }
    }
    else if (object_index == objDustboss)
    {
        if (!variable_instance_exists(id, "img")) { img = 0; }
        if (!variable_instance_exists(id, "DustWall")) { DustWall = -1; }
    }
    if (!variable_instance_exists(id, "coop_boss_has_net") || !coop_boss_has_net)
    {
        hspeed = 0;
        vspeed = 0;
        speed = 0;
        if (object_index == objFishyboss)
        {
            d_hspeed = 0;
            vsp = 0;
        }
        else if (object_index == objBlendbjick)
        {
            HSP = 0;
            VSP = 0;
        }
        else if (object_index == objBlafknoft)
        {
            d_hspeed = 0;
            d_vspeed = 0;
            d_gravity = 0;
        }
        else if (object_index == objKnevis)
        {
            d_hspeed = 0;
            d_vspeed = 0;
            d_speed = 0;
        }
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
    var snap_dist = (object_index == objKnevis) ? 240 : ((object_index == objBlafknoft) ? 160 : 96);
    if (dist > snap_dist)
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

    if (object_index == objFishyboss)
    {
        depth = -5;
        d_hspeed = 0;
        vsp = 0;
        var _fishy_dying_done = ((variable_instance_exists(id, "coop_boss_loot_done") && coop_boss_loot_done) || Hp[1] <= -900);
        if (_fishy_dying_done && move != 2 && sprite_index != sprSuperFishySpew2 && move == 1)
        {
            if (coop_boss_net_vy >= 0)
            {
                coop_boss_net_y += (2.5 * global.DELTA);
                y = coop_boss_net_y;
            }
            if (y >= (ystart + 68))
            {
                instance_destroy();
                return 1;
            }
        }
        else if (!_fishy_dying_done && move == 3 && place_meeting(x, y, objBobo))
        {
            with (objBobo)
            {
                if (move < 4)
                {
                    scrBoboHurt(0, 1.5, invincible_base);
                }
            }
        }
    }
    else if (object_index == objBlendbjick)
    {
        HSP = 0;
        VSP = 0;
        if (DYING && point_distance(x, y, 350, 200) < 14)
        {
            scrCoopTriggerBlendbjickDeath(350, 200);
            return 1;
        }
    }
    else if (object_index == objChefnaquer)
    {
        TABLETARGET = -1;
        if (!variable_instance_exists(id, "TARGET") || TARGET <= 0 || !instance_exists(TARGET))
        {
            TARGET = instance_exists(objBobo) ? objBobo.id : id;
        }
        scrFnakkerAnimations();
        scrNPCbasicStepWepSwap();
    }
    else if (object_index == objSpierBlione)
    {
        if (!variable_instance_exists(id, "coop_sb_ani_ovr") || !coop_sb_ani_ovr)
        {
            scrBlioneAnimations();
        }
    }
    else if (object_index == objBramFight)
    {
        MOVE = 0;
        fhsp = 0;
        fvsp = 0;
        alarmSet(2, 30);
        if (variable_instance_exists(id, "DustWall") && DustWall != -1 && instance_exists(DustWall) && DustWall.y >= 328)
        {
            DustWall.y = 328;
            DustWall.vspeed = 0;
        }
    }
    else if (object_index == objDustboss)
    {
        if (variable_instance_exists(id, "DustWall") && DustWall != -1 && instance_exists(DustWall))
        {
            if (DustWall.y >= 328)
            {
                DustWall.y = 328;
                DustWall.vspeed = 0;
            }
        }
    }
    else if (object_index == objKingCone)
    {
        var _kspd = clamp(abs(coop_boss_net_vx) * 0.4, 0, 1);
        if (_kspd > 0.08)
        {
            ani += (global.DELTA * 4 * _kspd);
            fra = lengthdir_x(30 * _kspd, ani + 90);
            fla = lengthdir_x(30 * _kspd, ani + 270);
        }
        else
        {
            ani += (global.DELTA * 2);
            fra = lengthdir_x(3, ani + 270);
            fla = lengthdir_x(3, ani + 90);
        }
        var _ksit = clamp((y - ystart) / 40, 0, 1);
        sit = _ksit;
        fra += (_ksit * dir * 90);
        fla += (_ksit * dir * 90);
        frx = x + lengthdir_x(-dir * 40, bodyA);
        fry = y + lengthdir_y(-dir * 40, bodyA);
        flx = x + lengthdir_x(-dir * -40, bodyA);
        fly = y + lengthdir_y(-dir * -40, bodyA);
        var _kxplus = -10 + irandom(20);
        scrMiniFlameStepWider(x + (dir * 4), y - 16, _kxplus, -(0.4 * _kxplus));
        scrCoopTickKingConeSwallow();
    }
    else if (object_index == objBlafknoft)
    {
        d_hspeed = 0;
        d_vspeed = 0;
        d_gravity = 0;
        if (variable_instance_exists(id, "coop_bk_net_ang"))
        {
            var _adiff = angle_difference(coop_bk_net_ang, ANGLE);
            if (abs(_adiff) > 75)
            {
                ANGLE = coop_bk_net_ang;
            }
            else
            {
                ANGLE += _adiff * clamp(0.45 * global.DELTA, 0.2, 0.85);
            }
        }
        if (M != 5 && M != 5.1)
        {
            ANGLE = ((ANGLE mod 360) + 360) mod 360;
        }
        image_angle = ANGLE;

        var _foff;
        _foff[1] = 108;
        _foff[2] = 44;
        _foff[3] = -64;
        _foff[4] = -128;
        var _has_path = instance_exists(objBKpath);
        var _base_fx = x - lengthdir_x(UPPP, ANGLE + 90);
        var _base_fy = y - lengthdir_y(UPPP, ANGLE + 90);
        var _is_special_m = (M == 5 || M == 5.1 || M == 7.1 || M == 7.2 || M == 7.3);

        if (_is_special_m)
        {
            for (var _fi = 1; _fi <= 4; _fi += 1)
            {
                if (instance_exists(foot[_fi]))
                {
                    var _ft_inst = foot[_fi];
                    if (dir == 1)
                    {
                        _ft_inst.depth = (_fi <= 2) ? (depth + 1) : (depth - 1);
                    }
                    else
                    {
                        _ft_inst.depth = (_fi <= 2) ? (depth - 1) : (depth + 1);
                    }
                    var _tx = x + _foff[_fi];
                    var _ty = y + 24;
                    var _tang = ANGLE;
                    if (M == 7.1 || M == 7.2 || M == 7.3)
                    {
                        _tx = x + _foff[_fi];
                        _ty = 936 + clamp(feetGoUnder, 0, 60);
                        _tang = 0;
                    }
                    else
                    {
                        _tx = x + lengthdir_x(_foff[_fi], ANGLE) + lengthdir_x(-54, ANGLE + 90);
                        _ty = y + lengthdir_y(_foff[_fi], ANGLE) + lengthdir_y(-54, ANGLE + 90);
                        _tang = ANGLE;
                    }
                    _ft_inst.coop_plant_valid = false;
                    _ft_inst.coop_stepping = false;
                    _ft_inst.coop_step_prog = 0;
                    if (point_distance(_ft_inst.x, _ft_inst.y, _tx, _ty) > 150)
                    {
                        _ft_inst.x = _tx;
                        _ft_inst.y = _ty;
                    }
                    else
                    {
                        _ft_inst.x = lerp(_ft_inst.x, _tx, clamp(0.48 * global.DELTA, 0.25, 0.9));
                        _ft_inst.y = lerp(_ft_inst.y, _ty, clamp(0.48 * global.DELTA, 0.25, 0.9));
                    }
                    _ft_inst.image_angle = 0;
                    _ft_inst.ANGLE = _tang;
                    _ft_inst.M = 2;
                    _ft_inst.PROG = 0;
                    if (_has_path && variable_instance_exists(_ft_inst, "TARGET") && instance_exists(_ft_inst.TARGET))
                    {
                        var _t_pp = path_get_nearest_pos(objBKpath.mypath, _ft_inst.x, _ft_inst.y);
                        _ft_inst.TARGET.path_position = _t_pp;
                        _ft_inst.TARGET.pOsition = _t_pp;
                        _ft_inst.TARGET.x = path_get_x(objBKpath.mypath, _t_pp);
                        _ft_inst.TARGET.y = path_get_y(objBKpath.mypath, _t_pp);
                        _ft_inst.TARGET.image_angle = _ft_inst.ANGLE;
                        _ft_inst.TARGET.SetStep = 0;
                    }
                }
            }
        }
        else
        {
            var _tx_arr, _ty_arr, _tang_arr;
            var _airborne_cnt = 0;
            for (var _fi = 1; _fi <= 4; _fi += 1)
            {
                _tx_arr[_fi] = _base_fx + lengthdir_x(_foff[_fi], ANGLE);
                _ty_arr[_fi] = _base_fy + lengthdir_y(_foff[_fi], ANGLE);
                _tang_arr[_fi] = ANGLE;
                if (_has_path)
                {
                    var _pp = path_get_nearest_pos(objBKpath.mypath, _tx_arr[_fi], _ty_arr[_fi]);
                    var _pp_or = path_get_nearest_pos(objBKpath.pathOrient, _tx_arr[_fi], _ty_arr[_fi]);
                    var _px1 = path_get_x(objBKpath.mypath, _pp);
                    var _py1 = path_get_y(objBKpath.mypath, _pp);
                    var _px2 = path_get_x(objBKpath.pathOrient, _pp_or);
                    var _py2 = path_get_y(objBKpath.pathOrient, _pp_or);
                    _tx_arr[_fi] = _px1;
                    _ty_arr[_fi] = _py1;
                    _tang_arr[_fi] = 90 + point_direction(_px1, _py1, _px2, _py2);
                }

                if (instance_exists(foot[_fi]))
                {
                    var _ft_inst = foot[_fi];
                    if (dir == 1)
                    {
                        _ft_inst.depth = (_fi <= 2) ? (depth + 1) : (depth - 1);
                    }
                    else
                    {
                        _ft_inst.depth = (_fi <= 2) ? (depth - 1) : (depth + 1);
                    }

                    if (M != 1)
                    {
                        _ft_inst.coop_stepping = false;
                        _ft_inst.coop_step_prog = 0;
                        if (!variable_instance_exists(_ft_inst, "coop_plant_valid") || !_ft_inst.coop_plant_valid || M == 7 || M == 8 || point_distance(_ft_inst.coop_plant_x, _ft_inst.coop_plant_y, _tx_arr[_fi], _ty_arr[_fi]) > 170 || abs(angle_difference(_ft_inst.coop_plant_ang, _tang_arr[_fi])) > 25)
                        {
                            _ft_inst.coop_plant_valid = true;
                            _ft_inst.coop_plant_x = _tx_arr[_fi];
                            _ft_inst.coop_plant_y = _ty_arr[_fi];
                            _ft_inst.coop_plant_ang = _tang_arr[_fi];
                        }
                        _ft_inst.x = _ft_inst.coop_plant_x;
                        _ft_inst.y = _ft_inst.coop_plant_y;
                        _ft_inst.ANGLE = _ft_inst.coop_plant_ang;
                        _ft_inst.image_angle = 0;
                        _ft_inst.M = 2;
                        _ft_inst.PROG = 0;
                    }
                    else if (!variable_instance_exists(_ft_inst, "coop_plant_valid") || !_ft_inst.coop_plant_valid || point_distance(_ft_inst.x, _ft_inst.y, _tx_arr[_fi], _ty_arr[_fi]) > 260)
                    {
                        _ft_inst.coop_plant_valid = true;
                        _ft_inst.coop_plant_x = _tx_arr[_fi];
                        _ft_inst.coop_plant_y = _ty_arr[_fi];
                        _ft_inst.coop_plant_ang = _tang_arr[_fi];
                        _ft_inst.coop_stepping = false;
                        _ft_inst.coop_step_prog = 0;
                        _ft_inst.x = _tx_arr[_fi];
                        _ft_inst.y = _ty_arr[_fi];
                        _ft_inst.ANGLE = _tang_arr[_fi];
                        _ft_inst.image_angle = 0;
                        _ft_inst.M = 2;
                        _ft_inst.PROG = 0;
                    }
                    else if (variable_instance_exists(_ft_inst, "coop_stepping") && _ft_inst.coop_stepping)
                    {
                        _ft_inst.coop_step_prog += global.DELTA * 0.04;
                        var _refresh_lx = _tx_arr[_fi] + lengthdir_x(dir * 95, _tang_arr[_fi]);
                        var _refresh_ly = _ty_arr[_fi] + lengthdir_y(dir * 95, _tang_arr[_fi]);
                        if (_has_path)
                        {
                            var _rpp = path_get_nearest_pos(objBKpath.mypath, _refresh_lx, _refresh_ly);
                            _refresh_lx = path_get_x(objBKpath.mypath, _rpp);
                            _refresh_ly = path_get_y(objBKpath.mypath, _rpp);
                        }
                        if (point_distance(_ft_inst.coop_to_x, _ft_inst.coop_to_y, _refresh_lx, _refresh_ly) > 110)
                        {
                            _ft_inst.coop_to_x = _refresh_lx;
                            _ft_inst.coop_to_y = _refresh_ly;
                            if (_has_path)
                            {
                                var _rpo = path_get_nearest_pos(objBKpath.pathOrient, _refresh_lx, _refresh_ly);
                                _ft_inst.coop_to_ang = 90 + point_direction(_refresh_lx, _refresh_ly, path_get_x(objBKpath.pathOrient, _rpo), path_get_y(objBKpath.pathOrient, _rpo));
                            }
                            else
                            {
                                _ft_inst.coop_to_ang = _tang_arr[_fi];
                            }
                        }

                        if (_ft_inst.coop_step_prog >= 1)
                        {
                            _ft_inst.coop_stepping = false;
                            _ft_inst.coop_step_prog = 0;
                            _ft_inst.coop_plant_x = _ft_inst.coop_to_x;
                            _ft_inst.coop_plant_y = _ft_inst.coop_to_y;
                            _ft_inst.coop_plant_ang = _ft_inst.coop_to_ang;
                            _ft_inst.x = _ft_inst.coop_plant_x;
                            _ft_inst.y = _ft_inst.coop_plant_y;
                            _ft_inst.ANGLE = _ft_inst.coop_plant_ang;
                            _ft_inst.image_angle = 0;
                            _ft_inst.M = 2;
                            _ft_inst.PROG = 0;

                            var _nxt_ft = _fi + ((dir >= 0) ? 1 : -1);
                            if (_nxt_ft < 1) { _nxt_ft = 4; }
                            else if (_nxt_ft > 4) { _nxt_ft = 1; }
                            coop_pup_fturn = _nxt_ft;

                            if (!DEAD)
                            {
                                var _bk_rock_alive = (!instance_exists(objBKrock) || objBKrock.Hp[1] > 0);
                                var _bk_hp_ratio = instance_exists(objBKrock) ? clamp(objBKrock.Hp[1] / max(1, objBKrock.Hp[2]), 0, 1) : 0.5;
                                if (_bk_rock_alive)
                                {
                                    with (_ft_inst)
                                    {
                                        scrSound(2);
                                        if (y >= (ystart - 64))
                                        {
                                            scrParticle(x, y + 64, 26, 1);
                                        }
                                        repeat (4)
                                        {
                                            scrParticle(x + lengthdir_x(-8 + random(16), ANGLE) + lengthdir_x(12 + random(32), ANGLE - 90), y + lengthdir_y(-8 + random(16), ANGLE) + lengthdir_y(12 + random(32), ANGLE - 90), 27, 1);
                                        }
                                        instance_create(x + lengthdir_x(-8 + random(16), ANGLE) + lengthdir_x(12 + random(32), ANGLE - 90), y + lengthdir_y(-8 + random(16), ANGLE) + lengthdir_y(12 + random(32), ANGLE - 90), objBKhurtfoot);
                                        if (y < 740)
                                        {
                                            var _rf_cnt = clamp(round(1 + (1 - _bk_hp_ratio)), 1, 2);
                                            repeat (_rf_cnt)
                                            {
                                                instance_create(x, y, objBKrockfallBlafknoft);
                                            }
                                        }
                                    }
                                }
                            }
                        }
                        else
                        {
                            _airborne_cnt += 1;
                            var _p = clamp(_ft_inst.coop_step_prog, 0, 1);
                            var _step_dist = point_distance(_ft_inst.coop_from_x, _ft_inst.coop_from_y, _ft_inst.coop_to_x, _ft_inst.coop_to_y);
                            var _lift_h = clamp(_step_dist * 0.72, 72, 136);
                            var _cur_ang = _ft_inst.coop_from_ang - (angle_difference(_ft_inst.coop_from_ang, _ft_inst.coop_to_ang) * _p);
                            var _lift = _lift_h * sin(_p * pi);
                            _ft_inst.x = lerp(_ft_inst.coop_from_x, _ft_inst.coop_to_x, _p) + lengthdir_x(_lift, _cur_ang + 90);
                            _ft_inst.y = lerp(_ft_inst.coop_from_y, _ft_inst.coop_to_y, _p) + lengthdir_y(_lift, _cur_ang + 90);
                            _ft_inst.ANGLE = _cur_ang;
                            _ft_inst.image_angle = 0;
                            _ft_inst.M = 1;
                            _ft_inst.PROG = _p;
                        }
                    }
                    if (_has_path && variable_instance_exists(_ft_inst, "TARGET") && instance_exists(_ft_inst.TARGET))
                    {
                        var _t_pp = path_get_nearest_pos(objBKpath.mypath, _ft_inst.x, _ft_inst.y);
                        _ft_inst.TARGET.path_position = _t_pp;
                        _ft_inst.TARGET.pOsition = _t_pp;
                        _ft_inst.TARGET.x = path_get_x(objBKpath.mypath, _t_pp);
                        _ft_inst.TARGET.y = path_get_y(objBKpath.mypath, _t_pp);
                        _ft_inst.TARGET.image_angle = _ft_inst.ANGLE;
                        _ft_inst.TARGET.SetStep = 0;
                    }
                }
            }

            if (M == 1)
            {
                if (!variable_instance_exists(id, "coop_pup_fturn") || coop_pup_fturn < 1 || coop_pup_fturn > 4)
                {
                    coop_pup_fturn = clamp(round(FootTurn), 1, 4);
                }
                var _prio_ft = (_airborne_cnt == 0 && FootTurn >= 1 && FootTurn <= 4) ? clamp(round(FootTurn), 1, 4) : coop_pup_fturn;
                var _step_dir = (dir >= 0) ? 1 : -1;
                var _boss_moving = (abs(coop_boss_net_vx) > 0.08 || abs(coop_boss_net_vy) > 0.08);

                for (var _ord = 0; _ord < 4; _ord += 1)
                {
                    var _fi = 1 + ((((_prio_ft - 1) + (_ord * _step_dir)) mod 4 + 4) mod 4);
                    if (instance_exists(foot[_fi]))
                    {
                        var _ft_inst = foot[_fi];
                        if (!_ft_inst.coop_stepping)
                        {
                            var _lx = _tx_arr[_fi] + lengthdir_x(dir * 95, _tang_arr[_fi]);
                            var _ly = _ty_arr[_fi] + lengthdir_y(dir * 95, _tang_arr[_fi]);
                            var _lang = _tang_arr[_fi];
                            if (_has_path)
                            {
                                var _lpp = path_get_nearest_pos(objBKpath.mypath, _lx, _ly);
                                var _lpo = path_get_nearest_pos(objBKpath.pathOrient, _lx, _ly);
                                _lx = path_get_x(objBKpath.mypath, _lpp);
                                _ly = path_get_y(objBKpath.mypath, _lpp);
                                _lang = 90 + point_direction(_lx, _ly, path_get_x(objBKpath.pathOrient, _lpo), path_get_y(objBKpath.pathOrient, _lpo));
                            }
                            var _drift_neutral = point_distance(_ft_inst.coop_plant_x, _ft_inst.coop_plant_y, _tx_arr[_fi], _ty_arr[_fi]);
                            var _stride_span = point_distance(_ft_inst.coop_plant_x, _ft_inst.coop_plant_y, _lx, _ly);
                            var _adiff = abs(angle_difference(_ft_inst.coop_plant_ang, _lang));

                            if (_airborne_cnt < 1 && (_boss_moving || _drift_neutral >= 40) && (_stride_span >= 125 || _drift_neutral >= 52 || _adiff > 42))
                            {
                                _ft_inst.coop_stepping = true;
                                _ft_inst.coop_step_prog = 0.04;
                                _ft_inst.coop_from_x = _ft_inst.coop_plant_x;
                                _ft_inst.coop_from_y = _ft_inst.coop_plant_y;
                                _ft_inst.coop_from_ang = _ft_inst.coop_plant_ang;
                                _ft_inst.coop_to_x = _lx;
                                _ft_inst.coop_to_y = _ly;
                                _ft_inst.coop_to_ang = _lang;
                                _airborne_cnt += 1;

                                var _p0 = 0.04;
                                var _sdist0 = point_distance(_ft_inst.coop_from_x, _ft_inst.coop_from_y, _ft_inst.coop_to_x, _ft_inst.coop_to_y);
                                var _lifth0 = clamp(_sdist0 * 0.72, 72, 136);
                                var _cang0 = _ft_inst.coop_from_ang - (angle_difference(_ft_inst.coop_from_ang, _ft_inst.coop_to_ang) * _p0);
                                var _lift0 = _lifth0 * sin(_p0 * pi);
                                _ft_inst.x = lerp(_ft_inst.coop_from_x, _ft_inst.coop_to_x, _p0) + lengthdir_x(_lift0, _cang0 + 90);
                                _ft_inst.y = lerp(_ft_inst.coop_from_y, _ft_inst.coop_to_y, _p0) + lengthdir_y(_lift0, _cang0 + 90);
                                _ft_inst.ANGLE = _cang0;
                                _ft_inst.image_angle = 0;
                                _ft_inst.M = 1;
                                _ft_inst.PROG = _p0;
                            }
                            else
                            {
                                _ft_inst.x = _ft_inst.coop_plant_x;
                                _ft_inst.y = _ft_inst.coop_plant_y;
                                _ft_inst.ANGLE = _ft_inst.coop_plant_ang;
                                _ft_inst.image_angle = 0;
                                _ft_inst.M = 2;
                                _ft_inst.PROG = 0;
                            }
                        }
                    }
                }
            }

            for (var _sfi = 1; _sfi <= 4; _sfi += 1)
            {
                if (instance_exists(foot[_sfi]))
                {
                    var _sft = foot[_sfi];
                    if (_sft.y > 860)
                    {
                        _sft.YBACKUP = _sft.y;
                    }
                    if (_has_path && variable_instance_exists(_sft, "TARGET") && instance_exists(_sft.TARGET))
                    {
                        var _sync_pp = path_get_nearest_pos(objBKpath.mypath, _sft.x, _sft.y);
                        _sft.TARGET.path_position = _sync_pp;
                        _sft.TARGET.x = path_get_x(objBKpath.mypath, _sync_pp);
                        _sft.TARGET.y = path_get_y(objBKpath.mypath, _sync_pp);
                    }
                }
            }
        }

        if (M == 7.3 && !DEAD)
        {
            if (!variable_instance_exists(id, "coop_dive_shark_done") || !coop_dive_shark_done)
            {
                coop_dive_shark_done = true;
                if (!instance_exists(objBlafknoftSharkATK) && instance_exists(objBobo) && objBobo.DEAD == 0 && (!variable_global_exists("coop_downed") || !global.coop_downed))
                {
                    instance_create(0, 0, objBlafknoftSharkATK);
                }
            }
        }
        else
        {
            coop_dive_shark_done = false;
        }

        if (SPITOUTBOBO && (M >= 9 || M < 7 || DEAD))
        {
            SPITOUTBOBO = false;
            if (instance_exists(objBobo) && (!variable_global_exists("coop_downed") || !global.coop_downed))
            {
                objBobo.visible = true;
                objBobo.y = y - 100;
                objBobo.x = (dir == 1) ? (x + 120) : (x - 120);
                with (objBobo)
                {
                    scrBoboHurt(other.dir, 12, invincible_base);
                }
            }
        }
    }
    else if (object_index == objMurk)
    {
        if (LIVE && !DEAD)
        {
            Xflame = x;
            Yflame = y + 31;
            scrMiniFlameStep(x, y + 32);
            if (warmup && instance_number(objHeathCloud) < 20 && scrUpdate60())
            {
                if (!random(max(1, 11 - (10 * heath))))
                {
                    var _mhc = instance_create((x - 50) + random(100), y, objHeathCloud);
                    with (_mhc) { deltamove_unconvert(); }
                    _mhc.hspeed = -random(3);
                    _mhc.vspeed = random(-2);
                    with (_mhc) { deltamove_convert(); }
                }
            }
            if (instance_exists(objBobo) && objBobo.DEAD == 0 && (!variable_global_exists("coop_downed") || !global.coop_downed))
            {
                var _mbdist = point_distance(x, y, objBobo.x, objBobo.y);
                var _mbscl = max(0, 0.01 * (100 - _mbdist));
                flame_base_scale = 0.5 + (0.8 * _mbscl);
                if (warmup && _mbdist < 100)
                {
                    objBobo.heath = min(1, objBobo.heath + (global.DELTA * heath * 0.01 * (100 - _mbdist)));
                }
                if (objBobo.x < 32)
                {
                    objBobo.wspeed = 2.5;
                    if (objBobo.fhsp < 0)
                    {
                        objBobo.fhsp = 0;
                    }
                    if (instance_exists(objDorstStore))
                    {
                        with (objDorstStore)
                        {
                            if (!scrAmITalkingSmall())
                            {
                                if (!free) { scrNPCemotion(1); }
                                scrCreateDialogueBGsmall("Dorst", "murk_escape", id);
                            }
                        }
                    }
                }
                if (objBobo.x > (x - 24))
                {
                    objBobo.heath = min(1, objBobo.heath + (global.DELTA * 0.05));
                    if (objBobo.heath > 0.5 && !irandom(10) && scrUpdate60())
                    {
                        scrCreateExplosionMini(objBobo.x, objBobo.y, 0.4 + random(0.2), choose(255, 65535, 4235519), 0);
                        scrParticle(objBobo.x, objBobo.y, 48, 5);
                        with (objBobo)
                        {
                            scrBoboHurt();
                            heath = 1;
                        }
                    }
                }
            }
        }
        else if (LIVE && DEAD)
        {
            M = 0;
            eyes = 2;
            warmup = false;
            alarmSet(5, -1);
            scrDirtSplash((x + 42) - random(84), (y - 5) + random(10), random(10) - 2, random(-12) + 2, 0.25 + random(0.75), 4748938, 1, 100 + random(50));
            if (down < maxdown)
            {
                down += 2;
                down *= 1.1;
            }
            if (stretchmouth > 0)
            {
                stretchmouth *= 0.95;
            }
            if (pot_y < 0)
            {
                pot_y += 2;
            }
            else if (down >= maxdown && stretchmouth < 1)
            {
                stretchmouth = 0;
                down = maxdown;
                pot_y = 0;
                LIVE = false;
                heath = 0;
                scrShakeScreen(0.5);
            }
        }
    }
    else if (object_index == objKnevis)
    {
        d_hspeed = 0;
        d_vspeed = 0;
        d_speed = 0;
        hspeed = 0;
        vspeed = 0;
        speed = 0;
        yscale_head = (headDir > 90 && headDir < 270) ? -1 : 1;
        angle_head = (yscale_head * headAng) + headDir;
        var _kn_bx = lengthdir_x(lengthdir_x(barf_pwr, barf_ani), headDir + 90);
        var _kn_by = lengthdir_y(lengthdir_y(barf_pwr, barf_ani), headDir + 90);
        X = x + _kn_bx;
        Y = y + _kn_by;
        if (instance_exists(objKnevisMask))
        {
            with (objKnevisMask)
            {
                image_yscale = other.yscale_head;
                x = other.x;
                y = other.y;
                if (image_single == 0)
                {
                    image_angle = other.angle_head;
                }
                else
                {
                    image_angle = other.angle_head - (other.yscale_head * (other.headAng * 2));
                }
            }
        }
        if (STAGE == 2.1)
        {
            if (!scrSoundIsPlaying(3))
            {
                scrSound(3);
            }
            if (instance_exists(objKnevisLimb))
            {
                with (objKnevisLimb)
                {
                    if (number == (other.length - 1))
                    {
                        len = max(0, len - (0.1 * other.barf_pwr));
                        image_xscale = max(0, image_xscale - (global.DELTA * (0.0025 * other.barf_pwr)));
                        image_yscale = image_xscale;
                    }
                }
            }
            if (LAST_KOTS && barf_ani > 350)
            {
                global.game_speed = lerp(global.game_speed, 0.5, 0.05 * global.DELTA);
            }
        }
        else if (global.game_speed < 1)
        {
            global.game_speed = 1;
        }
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
    if (scrCoopIsInTitleScreen() || scrCoopGetActualRoom() != rm_id)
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
            _fist.targx = vx;
            _fist.targy = vy;
            _fist.coop_fixed_targ = true;
        }
        return 1;
    }
    if (obj_idx == objBlioneSlash)
    {
        var _bsl = instance_create(px, py, objBlioneSlash);
        if (instance_exists(_bsl))
        {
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
    if (object_index == objBKrock && instance_exists(objBlafknoft))
    {
        var _bk_ret = 0;
        with (objBlafknoft)
        {
            _bk_ret = scrCoopOnLocalBossTriggered();
        }
        return _bk_ret;
    }
    if (object_index == objMurkMask && instance_exists(objMurk))
    {
        var _mk_ret = 0;
        with (objMurk)
        {
            _mk_ret = scrCoopOnLocalBossTriggered();
        }
        return _mk_ret;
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
            if (object_index == objSpierBlione && objCoopManager.pending_boss_hp1 <= 0)
            {
                scrCoopTriggerRemoteSpierBlioneMercy();
                return 1;
            }
            if (objCoopManager.pending_boss_hp1 > 0 && variable_instance_exists(id, "Hp") && (objCoopManager.pending_boss_obj == object_index || objCoopManager.pending_boss_obj == 0))
            {
                if (objCoopManager.pending_boss_hp2 > 0)
                {
                    Hp[2] = objCoopManager.pending_boss_hp2;
                }
                Hp[1] = clamp(objCoopManager.pending_boss_hp1, 1, Hp[2]);
                if (object_index == objSpierBlione)
                {
                    HPdisp = clamp(10 - round(10 * (Hp[1] / max(1, Hp[2]))), 0, 10);
                }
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
    if (b_obj == objFishyboss)
    {
        if (twlkd) { fflags = fflags | 1; }
        if (variable_instance_exists(id, "ystart") && ystart > 0)
        {
            by = ystart;
        }
    }
    else if (b_obj == objBlafknoft)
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
    if ((object_index == objAllFnakkersAreAMiniBossController || object_index == objSpierBlione) && scrCoopAmIRoomAuthority(my_rm))
    {
        scrCoopSendEnemySnapshotFullTcpNow();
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

    if (b_obj == objBramFight)
    {
        if (rhp1 > 0)
        {
            scrCancelAllDialoguesAndChoices();
            if (instance_exists(objBobo) && (!variable_global_exists("coop_downed") || !global.coop_downed))
            {
                objBobo.PARALYZED = 0;
            }
            if (!instance_exists(objBramFight))
            {
                global.coop_force_spawning_boss = true;
                if (instance_exists(objBram))
                {
                    with (instance_find(objBram, 0))
                    {
                        scrEnemyHP(674);
                        scrChangeToWum1(674);
                    }
                }
                else
                {
                    instance_create(rx, ry, objBramFight);
                }
                global.coop_force_spawning_boss = false;
                scrMusicEvent(708);
            }
            if (instance_exists(objBramFight))
            {
                scrCoopEnsureBossHPForInstance(instance_find(objBramFight, 0), rhp1, rhp2, "pkt35_bramfight");
            }
            if (scrCoopAmIBossAuthority(rm_id))
            {
                scrCoopSendBossSnapshotNow(true, 1);
            }
        }
        return 1;
    }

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

    if (b_obj == objAllFnakkersAreAMiniBossController)
    {
        if (!instance_exists(parFnak) || rhp1 <= 0)
        {
            return 0;
        }
        if (rm_id == rm_44_395)
        {
            if (instance_exists(objFnakkerVriendenCreator) && objFnakkerVriendenCreator.STAGE >= 6)
            {
                return 0;
            }
            if (instance_exists(objFnakPelvin1))
            {
                with (objFnakPelvin1) { alarm[1] = -1; }
            }
            if (instance_exists(objFnakkerVriendenCreator))
            {
                with (objFnakkerVriendenCreator)
                {
                    if (STAGE < 4)
                    {
                        scrCancelAllDialoguesAndChoices();
                        if (PARALYZE != -1 && instance_exists(PARALYZE))
                        {
                            with (PARALYZE) { instance_destroy(); }
                            PARALYZE = -1;
                        }
                        if (!instance_exists(objInventory) && instance_exists(parMenu))
                        {
                            with (parMenu) { instance_destroy(); }
                        }
                        if (instance_exists(objFnakdoorUp))
                        {
                            with (objFnakdoorUp)
                            {
                                M = 1;
                                scalespd = 0;
                            }
                        }
                        STAGE = 4;
                        alarmSet(1, 1);
                    }
                }
            }
        }
        else if (rm_id == rm_45_398)
        {
            if (is_message())
            {
                scrCancelAllDialoguesAndChoices();
            }
            if (!instance_exists(objInventory) && instance_exists(parMenu))
            {
                with (parMenu) { instance_destroy(); }
            }
            if (instance_exists(objFnakkerDrumcirkelController))
            {
                with (objFnakkerDrumcirkelController)
                {
                    if (variable_instance_exists(id, "SFDC_SAMPLE") && SFDC_SAMPLE != -1 && scrSoundIsPlaying(SFDC_SAMPLE))
                    {
                        scrSoundStop(SFDC_SAMPLE);
                    }
                    instance_destroy();
                }
            }
        }
        if (instance_exists(objBobo) && (!variable_global_exists("coop_downed") || !global.coop_downed))
        {
            objBobo.PARALYZED = 0;
        }
        with (parFnak)
        {
            if (object_index != objFnakSlab1 && object_index != objFnakSlab2)
            {
                violent = true;
            }
        }
        if (!instance_exists(objAllFnakkersAreAMiniBossController))
        {
            scrMusicEvent(667);
            global.coop_force_spawning_boss = true;
            instance_create(rx, ry, objAllFnakkersAreAMiniBossController);
            global.coop_force_spawning_boss = false;
        }
        if (instance_exists(objAllFnakkersAreAMiniBossController))
        {
            var _afc_inst = instance_find(objAllFnakkersAreAMiniBossController, 0);
            var _want_hp2 = (rhp2 > 0) ? rhp2 : _afc_inst.Hp[2];
            var _want_hp1 = clamp(rhp1, 1, max(1, _want_hp2));
            scrCoopEnsureBossHPForInstance(_afc_inst, _want_hp1, _want_hp2, "pkt35_fnak_gang");
            if (scrCoopAmIBossAuthority(rm_id))
            {
                scrCoopSendBossHpSyncNow(_afc_inst);
            }
        }
        if (scrCoopAmIRoomAuthority(rm_id))
        {
            scrCoopSendEnemySnapshotFullTcpNow();
        }
        return 1;
    }

    if (b_obj == objTLWF)
    {
        if (!instance_exists(objTLWF) && rhp1 > 0)
        {
            global.coop_force_spawning_boss = true;
            instance_create(rx, ry, objTLWF);
            global.coop_force_spawning_boss = false;
        }
        scrCoopWakeUpStoplightBoss(rhp1, rhp2);
        if (scrCoopAmIBossAuthority(rm_id))
        {
            scrCoopSendBossSnapshotNow(true, 1);
        }
        return 1;
    }

    if (b_obj == objKingCone && instance_exists(objKingCone))
    {
        if (is_message())
        {
            scrCancelAllDialoguesAndChoices();
        }
        scrCoopCleanupKingConeIntroAndDoor();
        scrMusicEvent(710);
        if (instance_exists(objBobo) && (!variable_global_exists("coop_downed") || !global.coop_downed))
        {
            objBobo.PARALYZED = 0;
        }
        var _kc_inst = instance_find(objKingCone, 0);
        scrCoopEnsureBossHPForInstance(_kc_inst, rhp1, rhp2, "pkt35_kingcone");
        with (_kc_inst)
        {
            if (ATK < 0 && CheckAlarm(5) <= 0)
            {
                alarmSet(5, 30);
            }
        }
        if (scrCoopAmIBossAuthority(rm_id))
        {
            scrCoopSendBossSnapshotNow(true, 1);
        }
        return 1;
    }

    if (b_obj == objSpierBlione && room == rm_18_9 && instance_exists(objSpierBlione))
    {
        var _sb_inst = instance_find(objSpierBlione, 0);
        with (_sb_inst)
        {
            if (object_index == objSpierBlione)
            {
                angry = 1;
            }
        }
        if (instance_exists(objBlione1))
        {
            with (objBlione1) { angry = true; }
        }
        scrCoopScaleSpierBlioneGuards(scrCoopGetBossHpMultiplier());
        scrCoopEnsureBossHPForInstance(_sb_inst, rhp1, rhp2, "pkt35_spierblione");
        if (scrCoopAmIBossAuthority(rm_id))
        {
            scrCoopSendBossSnapshotNow(true, 1);
        }
        if (scrCoopAmIRoomAuthority(rm_id))
        {
            scrCoopSendEnemySnapshotFullTcpNow();
        }
        return 1;
    }

    if (b_obj == objChefnaquer && instance_exists(objChefnaquer))
    {
        var _ch_inst = instance_find(objChefnaquer, 0);
        with (_ch_inst)
        {
            violent = true;
            NoMotion = false;
            atkable = true;
        }
        scrCoopEnsureBossHPForInstance(_ch_inst, rhp1, rhp2, "pkt35_chefnaquer");
        if (scrCoopAmIBossAuthority(rm_id))
        {
            scrCoopSendBossSnapshotNow(true, 1);
        }
        return 1;
    }

    if (b_obj == objMurk || b_obj == objMurkMask)
    {
        if (!instance_exists(objMurk) && rhp1 > 0)
        {
            global.coop_force_spawning_boss = true;
            instance_create(rx, ry, objMurk);
            global.coop_force_spawning_boss = false;
        }
        scrCoopWakeUpMurkBoss(rhp1, rhp2);
        if (scrCoopAmIBossAuthority(rm_id))
        {
            scrCoopSendBossSnapshotNow(true, 1);
        }
        return 1;
    }

    if (b_obj == objKnevis)
    {
        scrCoopWakeUpKnevisArena();
        if (!instance_exists(objKnevis) && rhp1 > 0)
        {
            global.coop_force_spawning_boss = true;
            instance_create(rx, ry, objKnevis);
            global.coop_force_spawning_boss = false;
        }
        if (instance_exists(objKnevis))
        {
            scrCoopEnsureBossHPForInstance(instance_find(objKnevis, 0), rhp1, rhp2, "pkt35_knevis");
        }
        if (scrCoopAmIBossAuthority(rm_id))
        {
            scrCoopSendBossSnapshotNow(true, 1);
        }
        return 1;
    }

    if (b_obj == objFishyboss)
    {
        if (instance_exists(objFishyCreator))
        {
            with (objFishyCreator)
            {
                instance_destroy();
            }
        }
    }
    else if (b_obj == objDustboss && instance_exists(objDUSTBALL))
    {
        with (objDUSTBALL)
        {
            instance_destroy();
        }
    }

    if (b_obj == objBlafknoft)
    {
        if (!instance_exists(objBlafknoft) && rhp1 > 0)
        {
            global.coop_force_spawning_boss = true;
            instance_create(759, 912, objBlafknoft);
            global.coop_force_spawning_boss = false;
        }
        if (instance_exists(objBlafknoft))
        {
            with (objBlafknoft)
            {
                if (!INTRODUCTION)
                {
                    INTRODUCTION = true;
                    scrMusic(764, false);
                }
                if (M == 7.2)
                {
                    M = 8;
                    UPPPspd = 20;
                }
                if (!instance_exists(objBKrock))
                {
                    instance_create(x, y, objBKrock);
                }
            }
            scrCoopEnsureBlafknoftBossHP(rhp1, rhp2);
            if (!instance_exists(objBossCameraV2))
            {
                scrBossCameraCreate();
            }
        }
        if (scrCoopAmIBossAuthority(rm_id))
        {
            scrCoopSendBossSnapshotNow(true, 1);
        }
        return 1;
    }

    if (!instance_exists(b_obj) && rhp1 > 0)
    {
        global.coop_force_spawning_boss = true;
        var nb = instance_create(rx, ry, b_obj);
        if (instance_exists(nb))
        {
            if (b_obj == objFishyboss)
            {
                nb.depth = -5;
                if (scrCoopGetBossAuthorityPid(rm_id) == s_pid)
                {
                    nb.twlkd = ((fflags & 1) != 0);
                }
            }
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
    else if (b_obj == objFishyboss && instance_exists(objFishyboss))
    {
        objFishyboss.depth = -5;
        if (scrCoopGetBossAuthorityPid(rm_id) == s_pid)
        {
            objFishyboss.twlkd = ((fflags & 1) != 0);
        }
    }

    if (scrCoopAmIBossAuthority(rm_id))
    {
        scrCoopSendBossSnapshotNow(true, 1);
    }
    return 1;
}

function scrCoopForceClearNonSlabParFnaks()
{
    if (instance_exists(objFnakPelvin1))
    {
        with (objFnakPelvin1)
        {
            alarm[1] = -1;
        }
    }
    if (instance_exists(parFnak))
    {
        with (parFnak)
        {
            if (object_index != objFnakSlab1 && object_index != objFnakSlab2)
            {
                if (variable_instance_exists(id, "Hp")) { Hp[1] = 0; }
                scrEnemyDie();
                if (instance_exists(id)) { instance_destroy(); }
            }
        }
    }
    if (instance_exists(objAllFnakkersAreAMiniBossController))
    {
        with (objAllFnakkersAreAMiniBossController)
        {
            if (variable_instance_exists(id, "Hp")) { Hp[1] = 0; }
            instance_destroy();
        }
    }
}

function scrCoopOnAllFnakkersMiniBossCleared()
{
    if (variable_global_exists("coop_silent_boss_cleanup") && global.coop_silent_boss_cleanup)
    {
        return 0;
    }
    if (scrCoopIsWipeFrozen() || scrCoopIsInTitleScreen())
    {
        return 0;
    }
    if (instance_exists(objBossHP))
    {
        with (objBossHP)
        {
            instance_destroy();
        }
    }
    if (room == rm_44_395)
    {
        if (instance_exists(objFnakPelvin1))
        {
            with (objFnakPelvin1) { alarm[1] = -1; }
        }
        if (instance_exists(objFnakkerVriendenCreator))
        {
            with (objFnakkerVriendenCreator)
            {
                if (STAGE < 5 && STAGE != -1)
                {
                    alarm[1] = -1;
                    STAGE = 5;
                }
            }
        }
    }
    if (variable_global_exists("coop_downed") && global.coop_downed)
    {
        scrCoopReviveLocalPlayer(0.45, true);
    }
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0)
    {
        return 0;
    }
    if (variable_global_exists("coop_handling_remote_bosskill") && global.coop_handling_remote_bosskill)
    {
        return 0;
    }
    var my_rm = scrCoopGetActualRoom();
    if (my_rm >= 0 && (scrCoopAmIBossAuthority(my_rm) || scrCoopAmIRoomAuthority(my_rm)))
    {
        scrCoopOnLocalBossKilled(objAllFnakkersAreAMiniBossController, -1);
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
    if ((b_obj == objSpierBlione && variable_instance_exists(id, "coop_destroy_after_talk") && coop_destroy_after_talk) || (b_obj == objFnakkerVriendenCreator && variable_instance_exists(id, "coop_remote_vrienden_done") && coop_remote_vrienden_done) || (b_obj == objHarft && variable_instance_exists(id, "coop_harft_dying") && coop_harft_dying))
    {
        return 0;
    }

    var my_rm = scrCoopGetActualRoom();
    if (my_rm < 0)
    {
        return 0;
    }
    if (b_obj == objBramFight && variable_instance_exists(id, "FIGHT_WON") && !FIGHT_WON)
    {
        bossid = -2;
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
function scrCoopTriggerBlendbjickDeath(arg0, arg1)
{
    var _bx = (arg0 > 0) ? clamp(arg0, 260, 440) : 350;
    var _by = (arg1 > 0) ? clamp(arg1, 160, 260) : 200;
    if (instance_exists(objBlendbjick))
    {
        if (point_distance(objBlendbjick.x, objBlendbjick.y, 350, 200) < 60)
        {
            _bx = objBlendbjick.x;
            _by = objBlendbjick.y;
        }
        else
        {
            _bx = 350;
            _by = 200;
        }
    }
    if (instance_exists(objMiniBlendbjick))
    {
        with (objMiniBlendbjick)
        {
            instance_destroy();
        }
    }
    if (instance_exists(objBlendbjickBliksem))
    {
        with (objBlendbjickBliksem)
        {
            instance_destroy();
        }
    }
    var _created_now = false;
    if (!instance_exists(objBlendbjickDeath))
    {
        instance_create(_bx, _by, objBlendbjickDeath);
        _created_now = true;
    }
    if (instance_exists(objBlendbjick))
    {
        with (objBlendbjick)
        {
            visible = false;
            VISIBLE = false;
            instance_destroy();
        }
    }
    if (_created_now && instance_exists(objBlendbjickDeath))
    {
        with (objBlendbjickDeath)
        {
            if (!visible)
            {
                alarmSet(1, 1);
            }
        }
    }
    else if (!instance_exists(objBlendbjickDeath) && room == rm_19_12)
    {
        if (instance_exists(objWarpMask))
        {
            with (objWarpMask)
            {
                visible = true;
                M = 9.1;
            }
        }
        global.Time = 0;
        scrLightDayNightChanges();
    }
    if (instance_exists(objBossHP))
    {
        with (objBossHP)
        {
            vspeed = -10;
        }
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
    if (b_obj != objSpierBlione && b_obj != objHarft && !scrCoopIsLocalBossPrereqMet(rm_id, b_obj))
    {
        return 0;
    }

    scrCoopLog("[BOSS_DEFEATED] Received pkt=39 from P" + string(s_pid) + " b_obj=" + scrCoopDescribeObject(b_obj) + " bossid=" + string(bossid));
    global.coop_handling_remote_bosskill = true;
    if (bossid >= 0)
    {
        global.boss[bossid] = 1;
    }

    if (b_obj == objFishyboss && instance_exists(objFishyboss))
    {
        with (objFishyboss)
        {
            if (!variable_instance_exists(id, "coop_boss_loot_done") || !coop_boss_loot_done)
            {
                Hp[1] = 0;
                event_perform(ev_alarm, 2);
            }
            instance_destroy();
        }
    }
    else if (b_obj == objBlendbjick)
    {
        scrCoopTriggerBlendbjickDeath(350, 200);
    }
    else if (b_obj == objBKrock || b_obj == objBlafknoft)
    {
        if (instance_exists(objBlafknoft))
        {
            scrCoopTriggerBlafknoftImplodeLoot();
        }
        scrCoopFinalizeBlafknoftVictory(false);
    }
    else if (b_obj == objKingCone)
    {
        var _kc_rx2 = instance_exists(objKingCone) ? objKingCone.x : 368;
        if (instance_exists(objKingCone))
        {
            with (objKingCone)
            {
                TALK_AFTER = true;
                Hp[1] = 0;
                scrEnemyDie();
            }
        }
        scrCoopFinalizeKingConeVictory(_kc_rx2);
    }
    else if (b_obj == objMurkMask || b_obj == objMurk)
    {
        if (instance_exists(objMurk))
        {
            with (objMurk) { DEAD = true; }
        }
        if (instance_exists(objMurkMask))
        {
            with (objMurkMask) { instance_destroy(); }
        }
        if (instance_exists(objDorstStore))
        {
            with (objDorstStore)
            {
                scrNPCemotion(0);
                RandomMovement = false;
            }
        }
        if (instance_exists(objHeathCloud))
        {
            with (objHeathCloud)
            {
                quick_die = true;
            }
        }
    }
    else if (b_obj == objSpierBlione)
    {
        if (instance_exists(objBlione1))
        {
            with (objBlione1)
            {
                angry = false;
                MOVE = 0;
                move = 0;
            }
        }
        if (instance_exists(objLeafplatform))
        {
            with (objLeafplatform)
            {
                if (!visible)
                {
                    alarmSet(0, 1);
                    alarmSet(1, 35);
                }
            }
        }
        if (instance_exists(objSpierBlione))
        {
            if (!is_message())
            {
                if (instance_exists(objSpierBlioneHuis1))
                {
                    with (objSpierBlioneHuis1)
                    {
                        fleeback = 0;
                        M = 0;
                        UD = 0;
                        alarm[0] = -1;
                        alarm[1] = -1;
                    }
                }
                with (objSpierBlione)
                {
                    instance_destroy();
                }
                if (instance_exists(objBobo) && (!variable_global_exists("coop_downed") || !global.coop_downed))
                {
                    objBobo.PARALYZED = false;
                }
            }
            else
            {
                with (objSpierBlione)
                {
                    coop_spier_postfight = true;
                    coop_destroy_after_talk = true;
                    angry = false;
                    MOVE = 0;
                    move = 0;
                    wspeed = 0;
                }
                if (instance_exists(objBobo) && (!variable_global_exists("coop_downed") || !global.coop_downed))
                {
                    objBobo.PARALYZED = false;
                }
            }
        }
    }
    else if (b_obj == objHarft)
    {
        if (instance_exists(objHarft))
        {
            with (objHarft)
            {
                coop_harft_dying = true;
                if (!variable_instance_exists(id, "ATTACK") || ATTACK != 99)
                {
                    hp = 0;
                    instance_destroy();
                }
            }
        }
    }
    else if (b_obj == objBankkrentBossController)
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
    else if (b_obj == objAllFnakkersAreAMiniBossController)
    {
        if (instance_exists(objFnakPelvin1))
        {
            with (objFnakPelvin1) { alarm[1] = -1; }
        }
        if (room == rm_44_395 && instance_exists(objFnakkerVriendenCreator))
        {
            with (objFnakkerVriendenCreator)
            {
                if (STAGE < 5 && STAGE != -1)
                {
                    scrCancelAllDialoguesAndChoices();
                    if (PARALYZE != -1 && instance_exists(PARALYZE))
                    {
                        with (PARALYZE) { instance_destroy(); }
                        PARALYZE = -1;
                    }
                    if (!instance_exists(objInventory) && instance_exists(parMenu))
                    {
                        with (parMenu) { instance_destroy(); }
                    }
                    if (instance_exists(objFnakdoorUp))
                    {
                        with (objFnakdoorUp) { M = 1; }
                    }
                    alarm[1] = -1;
                    STAGE = 5;
                }
            }
        }
        if (room == rm_45_398 && instance_exists(objFnakkerDrumcirkelController))
        {
            with (objFnakkerDrumcirkelController)
            {
                if (variable_instance_exists(id, "SFDC_SAMPLE") && SFDC_SAMPLE != -1 && scrSoundIsPlaying(SFDC_SAMPLE))
                {
                    scrSoundStop(SFDC_SAMPLE);
                }
                instance_destroy();
            }
        }
        if (instance_exists(objBobo) && (!variable_global_exists("coop_downed") || !global.coop_downed))
        {
            objBobo.PARALYZED = 0;
        }
        scrCoopForceClearNonSlabParFnaks();
    }
    else if (b_obj == objFnakkerVriendenCreator)
    {
        scrCoopForceClearNonSlabParFnaks();
        if (instance_exists(objBobo))
        {
            scrForceBoboFnakHat();
        }
        var _fv_keep_cut = is_message();
        if (instance_exists(objFnakkerVriendenCreator))
        {
            with (objFnakkerVriendenCreator)
            {
                coop_remote_vrienden_done = true;
                if (STAGE >= 5 && STAGE <= 8)
                {
                    if (STAGE < 8 || is_message())
                    {
                        _fv_keep_cut = true;
                    }
                }
            }
        }
        if (!_fv_keep_cut)
        {
            if (instance_exists(objFnakdoorUp))
            {
                with (objFnakdoorUp)
                {
                    if (image_xscale >= 0.9) { M = -1; }
                }
            }
            if (instance_exists(objFnakkerVriendenCreator))
            {
                with (objFnakkerVriendenCreator)
                {
                    if (PARALYZE != -1 && instance_exists(PARALYZE))
                    {
                        with (PARALYZE) { instance_destroy(); }
                        PARALYZE = -1;
                    }
                    if (!instance_exists(objInventory) && instance_exists(parMenu))
                    {
                        with (parMenu) { instance_destroy(); }
                    }
                    alarm[1] = -1;
                    STAGE = 9;
                }
            }
            if (instance_exists(objFnakSlab1))
            {
                with (objFnakSlab1) { M = 1; }
            }
            if (instance_exists(objFnakSlab2))
            {
                with (objFnakSlab2) { M = 1; }
            }
            if (instance_exists(objBobo) && (!variable_global_exists("coop_downed") || !global.coop_downed))
            {
                objBobo.PARALYZED = 0;
            }
        }
    }
    else if (b_obj == objDSFnakkerDrumcirkelChecker)
    {
        if (instance_exists(objFnakkerDrumcirkelController))
        {
            with (objFnakkerDrumcirkelController)
            {
                if (variable_instance_exists(id, "SFDC_SAMPLE") && SFDC_SAMPLE != -1 && scrSoundIsPlaying(SFDC_SAMPLE))
                {
                    scrSoundStop(SFDC_SAMPLE);
                }
                instance_destroy();
            }
        }
        scrCoopForceClearNonSlabParFnaks();
        if (instance_exists(objDSFnakkerDrumcirkelChecker))
        {
            with (objDSFnakkerDrumcirkelChecker)
            {
                event_perform(ev_step, ev_step_normal);
            }
        }
    }
    else if (b_obj == objSlabFnakkerBoss)
    {
        if (instance_exists(objFnakSlab1)) { with (objFnakSlab1) { Hp[1] = 0; scrEnemyDie(); } }
        if (instance_exists(objFnakSlab2)) { with (objFnakSlab2) { Hp[1] = 0; scrEnemyDie(); } }
        if (instance_exists(objSlabFnakkerBoss)) { with (objSlabFnakkerBoss) { instance_destroy(); } }
    }
    else if (b_obj == objVerminCreator)
    {
        if (instance_exists(objVerminCage)) { with (objVerminCage) { instance_destroy(); } }
        if (instance_exists(objBulgaSelfdestruct))
        {
            with (objBulgaSelfdestruct)
            {
                explosion_size = (size >= 6 || (size >= 5 && fill >= 65)) ? explosion_size_max : max(0.1, explosion_size);
                instance_destroy();
            }
        }
        if (instance_exists(parSewerVermin)) { with (parSewerVermin) { instance_destroy(); } }
        if (instance_exists(objBulga)) { with (objBulga) { instance_destroy(); } }
        if (instance_exists(objKnepper)) { with (objKnepper) { instance_destroy(); } }
        if (instance_exists(objVerminCreator))
        {
            with (objVerminCreator)
            {
                if (variable_instance_exists(id, "Hp")) { Hp[1] = 0; }
                instance_destroy();
            }
        }
        if (instance_exists(objTubias))
        {
            with (objTubias) { boss9 = 1; }
        }
        if (instance_exists(objVerminDoor))
        {
            with (objVerminDoor) { M = -1; }
        }
    }
    else if (b_obj > 0 && scrCoopIsRemoteDestroyableBossObj(b_obj) && instance_exists(b_obj))
    {
        if (b_obj == objKnevis)
        {
            global.game_speed = 1;
            if (instance_exists(objKnevisUltraSuck)) { with (objKnevisUltraSuck) { instance_destroy(); } }
            if (instance_exists(objKnevisWaste)) { with (objKnevisWaste) { instance_destroy(); } }
        }
        with (b_obj)
        {
            if (b_obj == objBramFight)
            {
                FIGHT_WON = (bossid != -2);
            }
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
