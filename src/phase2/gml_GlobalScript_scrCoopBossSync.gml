function scrCoopBossGetSyncKind(arg0)
{
    var inst = arg0;
    if (inst == noone || inst <= 0 || !instance_exists(inst))
    {
        return 0;
    }
    var bkind = 0;
    with (inst)
    {
        switch (object_index)
        {
            case objFishyboss:
                bkind = 1;
                break;

            case objBlendbjick:
                bkind = 2;
                break;

            case objDustboss:
                bkind = 3;
                break;

            case objKingCone:
                bkind = 4;
                break;

            case objTLWF:
                bkind = 5;
                break;

            case objChefnaquer:
                if (instance_exists(objBossHP) && !scrAmITalking())
                {
                    bkind = 6;
                }
                break;

            case objSpierBlione:
                if (room == rm_18_9 && ((variable_instance_exists(id, "angry") && angry == 1) || instance_exists(objBossHP)) && !scrAmITalking())
                {
                    bkind = 7;
                }
                break;

            case objHarft:
                if (!variable_instance_exists(id, "TALKING") || !TALKING)
                {
                    bkind = 8;
                }
                break;

            case objBlafknoft:
                bkind = 9;
                break;

            case objMurk:
                bkind = 10;
                break;

            default:
                bkind = 0;
                break;
        }
    }
    return bkind;
}
function scrCoopIsLocalInDialogueOrCutscene()
{
    if (scrCoopIsInTitleScreen())
    {
        return false;
    }
    if (is_message())
    {
        return true;
    }
    if (instance_exists(objDSrotateFallingBoboIntro))
    {
        return true;
    }
    if (instance_exists(objChefnaquerIntroController) && !instance_exists(objBossHP))
    {
        var ch_intro = instance_find(objChefnaquerIntroController, 0);
        if (instance_exists(ch_intro) && variable_instance_exists(ch_intro, "STAGE") && ch_intro.STAGE < 2)
        {
            return true;
        }
    }
    if (room != rm_9_13 && instance_exists(objSpierBlione))
    {
        var sb_chk = instance_find(objSpierBlione, 0);
        if (instance_exists(sb_chk) && sb_chk.object_index == objSpierBlione)
        {
            var sb_busy = false;
            with (sb_chk)
            {
                if (scrAmITalking())
                {
                    sb_busy = true;
                }
                else if ((variable_instance_exists(id, "fix_stuckendsceneboss_check") && fix_stuckendsceneboss_check) || (variable_instance_exists(id, "fix_stuckendcutsceneboss") && fix_stuckendcutsceneboss))
                {
                    sb_busy = true;
                }
                else if (room == rm_18_9 && !instance_exists(objBossHP) && variable_instance_exists(id, "angry") && angry == 0 && variable_instance_exists(id, "INTRO") && INTRO <= 1)
                {
                    sb_busy = true;
                }
            }
            if (sb_busy)
            {
                return true;
            }
        }
    }
    if (instance_exists(objHarft))
    {
        var hf_chk = instance_find(objHarft, 0);
        if (instance_exists(hf_chk) && variable_instance_exists(hf_chk, "TALKING") && hf_chk.TALKING)
        {
            return true;
        }
    }
    return false;
}
function scrCoopIsBossPuppet()
{
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0)
    {
        return false;
    }
    if (scrCoopIsInTitleScreen())
    {
        return false;
    }
    if (!instance_exists(objBossHP) && scrCoopIsLocalInDialogueOrCutscene())
    {
        return false;
    }
    var my_rm = scrCoopGetActualRoom();
    if (my_rm < 0 || !scrCoopIsLocalBossPrereqMet(my_rm, object_index) || scrCoopAmIBossAuthority(my_rm))
    {
        return false;
    }
    return (scrCoopBossGetSyncKind(id) > 0);
}
function scrCoopFindActiveSyncBoss()
{
    if (instance_exists(objFishyboss)) { return instance_find(objFishyboss, 0); }
    if (instance_exists(objBlendbjick)) { return instance_find(objBlendbjick, 0); }
    if (instance_exists(objBlafknoft)) { return instance_find(objBlafknoft, 0); }
    if (instance_exists(objMurk)) { return instance_find(objMurk, 0); }
    if (instance_exists(objDustboss)) { return instance_find(objDustboss, 0); }
    if (instance_exists(objKingCone)) { return instance_find(objKingCone, 0); }
    if (instance_exists(objTLWF)) { return instance_find(objTLWF, 0); }
    if (instance_exists(objChefnaquer))
    {
        var ch = instance_find(objChefnaquer, 0);
        if (scrCoopBossGetSyncKind(ch) > 0) { return ch; }
    }
    if (instance_exists(objSpierBlione))
    {
        var sb = instance_find(objSpierBlione, 0);
        if (scrCoopBossGetSyncKind(sb) > 0) { return sb; }
    }
    if (instance_exists(objHarft))
    {
        var hf = instance_find(objHarft, 0);
        if (scrCoopBossGetSyncKind(hf) > 0) { return hf; }
    }
    return noone;
}
function scrCoopIsLocalInActiveBossFight()
{
    if (scrCoopIsInTitleScreen())
    {
        return false;
    }
    if (instance_exists(objBossHP) || scrCoopIsBossArenaLocked())
    {
        return true;
    }
    var lb = scrCoopFindAnyLiveBoss();
    if (lb != noone && instance_exists(lb))
    {
        return true;
    }
    return false;
}
function scrCoopIsLocalBossPrereqMet(arg0, arg1)
{
    var rm_id = arg0;
    var b_obj = arg1;
    if (scrCoopIsInTitleScreen())
    {
        return false;
    }
    if (variable_global_exists("bossmode_active") && global.bossmode_active)
    {
        return true;
    }
    if (rm_id == rm_15_12 && (b_obj == 0 || b_obj == objFishyboss))
    {
        if (global.Quest[4] == 0 && global.boss[1] == 0 && !instance_exists(objFishyboss) && !instance_exists(objFishyCreator))
        {
            return false;
        }
    }
    if (rm_id == rm_18_9 || (b_obj == objSpierBlione && rm_id != rm_9_13))
    {
        if (instance_exists(objBossHP))
        {
            return true;
        }
        if (instance_exists(objSpierBlione))
        {
            var sb_p = instance_find(objSpierBlione, 0);
            if (instance_exists(sb_p))
            {
                if ((variable_instance_exists(sb_p, "fix_stuckendsceneboss_check") && sb_p.fix_stuckendsceneboss_check) || (variable_instance_exists(sb_p, "fix_stuckendcutsceneboss") && sb_p.fix_stuckendcutsceneboss))
                {
                    return false;
                }
                if (variable_instance_exists(sb_p, "angry") && sb_p.angry == 1)
                {
                    return true;
                }
            }
        }
        if (global.RVAR[1] <= 0 || global.RVAR[3] != 0 || global.RVAR[4] != 0)
        {
            return false;
        }
        if (!instance_exists(objSpierBlione))
        {
            return false;
        }
    }
    if (rm_id == rm_19_12 || b_obj == objBlendbjick)
    {
        if (global.Quest[5] == 0 && global.boss[3] == 0 && !instance_exists(objBlendbjick))
        {
            return false;
        }
    }
    if (rm_id == rm_43_394 || b_obj == objChefnaquer)
    {
        if (instance_exists(objChefnaquerIntroController) && variable_instance_exists(objChefnaquerIntroController, "STAGE") && objChefnaquerIntroController.STAGE < 2 && !instance_exists(objBossHP) && global.RVAR[45] == 0 && global.boss[13] == 0)
        {
            return false;
        }
    }
    if (b_obj == objVerminCreator)
    {
        if (!instance_exists(objVerminCreator) && !instance_exists(objTubias) && global.boss[9] == 0 && !instance_exists(objBossHP))
        {
            return false;
        }
    }
    return true;
}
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
    if (scrCoopAmIBossAuthority(my_rm))
    {
        scrCoopSendBossSnapshotNow(true, 1);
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
            if (twlkd) { form_flags = form_flags | 1; }
            if (mask_index == sprNothing || Hp[1] <= -900) { form_flags = form_flags | 2; }
            if (allow_spawn) { form_flags = form_flags | 128; }
            bvx = d_hspeed;
            bvy = vsp;
            b_sub_img = ind;
            b_dir = (image_yscale < 0) ? -1 : 1;
            bp1 = move;
            bp2 = BOUNCE_SCALE;
            bp3 = ANGLE;
            bp4 = ystart;
        }
        else if (bkind == 2)
        {
            if (VISIBLE) { form_flags = form_flags | 1; }
            if (BLIKSEM) { form_flags = form_flags | 2; }
            if (DYING) { form_flags = form_flags | 4; }
            bvx = HSP;
            bvy = VSP;
            b_sub_img = img;
            b_dir = (dir < 0) ? -1 : 1;
            bp1 = XSCALE;
            bp2 = YSCALE;
            bp3 = FLOAT;
            bp4 = M;
            bp5 = SHAKE;
            bp6 = ani;
        }
        else if (bkind == 3)
        {
            bvx = hspeed;
            bvy = vspeed;
            b_sub_img = img;
            b_dir = (DIR < 0) ? -1 : 1;
            bp1 = SCALE;
            bp2 = XSCALE;
            bp3 = YSCALE;
            bp4 = EYE_Yscale;
            bp5 = MOVE;
            bp6 = PD;
        }
        else if (bkind == 4)
        {
            if (got_ultra) { form_flags = form_flags | 1; }
            b_sub_img = ind;
            b_dir = (dir < 0) ? -1 : 1;
            bp1 = size;
            bp2 = bodyA;
            bp3 = bodyA2;
            bp4 = face + (clamp(face_ind, 0, 9) * 0.1);
            bp5 = clamp(round(door_ind), 0, 99) + (clamp(round(HEAT * 10), 0, 999) * 100);
            bp6 = armlA;
        }
        else if (bkind == 5)
        {
            if (ANGRY) { form_flags = form_flags | 1; }
            if (sleeping) { form_flags = form_flags | 2; }
            form_flags = form_flags | ((clamp(round(light), 0, 7)) << 2);
            b_sub_img = img;
            b_dir = (dir < 0) ? -1 : 1;
            bp1 = move;
            bp2 = yplus;
            bp3 = angL;
            bp4 = angR;
            bp5 = himgL;
            bp6 = himgR;
        }
        else if (bkind == 6)
        {
            if (violent) { form_flags = form_flags | 1; }
            if (free) { form_flags = form_flags | 2; }
            bvx = wspeed;
            bvy = vsp;
            b_sub_img = img[1];
            b_dir = (dir < 0) ? -1 : 1;
            bp1 = move;
            bp2 = scale;
            bp3 = duck;
        }
        else if (bkind == 7)
        {
            if (angry) { form_flags = form_flags | 1; }
            if (free) { form_flags = form_flags | 2; }
            if (RUN) { form_flags = form_flags | 4; }
            bvx = wspeed;
            bvy = vsp;
            b_sub_img = img;
            b_dir = (dir < 0) ? -1 : 1;
            bp1 = move;
            bp2 = head;
            bp3 = weapon;
        }
        else if (bkind == 8)
        {
            bvx = hspeed;
            bvy = vspeed;
            b_sub_img = img;
            b_dir = 1;
            bp1 = ATTACK;
            bp2 = M;
        }
        else if (bkind == 9)
        {
            if (INTRODUCTION) { form_flags = form_flags | 1; }
            if (STARTED) { form_flags = form_flags | 2; }
            if (DEAD) { form_flags = form_flags | 4; }
            if (readyforEND) { form_flags = form_flags | 8; }
            if (ANGRY) { form_flags = form_flags | 16; }
            if (instance_exists(objBKrockdoor)) { form_flags = form_flags | 32; }
            if (prepBlaf > 0) { form_flags = form_flags | 64; }
            form_flags = form_flags | ((clamp(round(FootTurn), 1, 4) & 7) << 8);
            if (instance_exists(objBKrock))
            {
                b_hp1 = objBKrock.Hp[1];
                b_hp2 = objBKrock.Hp[2];
                b_img_idx = objBKrock.image_index;
            }
            else if (DEAD)
            {
                b_hp1 = 0;
                b_hp2 = 150;
                b_img_idx = 4;
            }
            bvx = (d_hspeed != 0) ? d_hspeed : (x - xprevious);
            bvy = (d_vspeed != 0) ? d_vspeed : (y - yprevious);
            b_sub_img = clamp(round(img[1]), 0, 9) + (clamp(round(img[2]), 0, 9) * 10);
            b_ang = ANGLE;
            b_dir = (dir < 0) ? -1 : 1;
            bp1 = M;
            bp2 = UPPP;
            bp3 = mouthAng1;
            bp4 = mouthAng2;
            bp5 = UPPPspd;
            bp6 = feetGoUnder;
        }
        else if (bkind == 10)
        {
            if (LIVE) { form_flags = form_flags | 1; }
            if (DEAD) { form_flags = form_flags | 2; }
            if (warmup) { form_flags = form_flags | 4; }
            if (instance_exists(objMurkMask))
            {
                b_hp1 = objMurkMask.Hp[1];
                b_hp2 = objMurkMask.Hp[2];
            }
            else if (DEAD)
            {
                b_hp1 = 0;
                b_hp2 = 60;
            }
            b_sub_img = clamp(round(img), 0, 9) + (clamp(round(eyes), 0, 9) * 10);
            bp1 = M;
            bp2 = down;
            bp3 = stretchmouth;
            bp4 = pot_y;
            bp5 = heath;
            bp6 = wiggle_a;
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

        if (global.coop_mode == 1)
        {
            for (var c = 2; c <= 4; c += 1)
            {
                if (slot_active[c] && slot_room[c] == my_rm && (slot_in_boss[c] || slot_boss_ready[c]))
                {
                    if (force_tcp && slot_tcp_sock[c] >= 0)
                    {
                        network_send_packet(slot_tcp_sock[c], tx_buf, sz);
                    }
                    else
                    {
                        scrCoopSendUdpOrTcpToPeer(c, tx_buf, sz);
                    }
                }
            }
        }
        else if (global.coop_mode == 2)
        {
            if (force_tcp && client_tcp_connected && tcp_client >= 0)
            {
                network_send_packet(tcp_client, tx_buf, sz);
            }
            else
            {
                scrCoopSendUdpOrTcpToPeer(1, tx_buf, sz);
            }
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
    return scrCoopSendBossSnapshotNow(use_tcp);
}
function scrCoopHandleBossSnapshotPacket(arg0, arg1)
{
    var buf = arg0;
    var bsize = arg1;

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
    if (!instance_exists(objBossHP) && scrCoopIsLocalInDialogueOrCutscene())
    {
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
            if (!instance_exists(objFishyboss) && r_hp1 > 0)
            {
                global.coop_force_spawning_boss = true;
                var nfish = instance_create(rx, ry, objFishyboss);
                if (instance_exists(nfish))
                {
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

        if (first_pkt || point_distance(x, y, rx, ry) > 96)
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
            else if (prev_hp1 <= 0 && r_hp1 > prev_hp1)
            {
                // 已进入死亡结算阶段，禁止乱序旧包把血量回抬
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
        if ((form_flags & 16384) != 0 && r_hp1 > 0 && !instance_exists(objBossHP) && object_index != objBlafknoft && object_index != objMurk && object_index != objFishyboss && object_index != objHarft && object_index != objMiniBlendbjick)
        {
            scrCoopEnsureBossHPForInstance(id, r_hp1, r_hp2, "pkt33_auth_bosshp");
        }
        else if (instance_exists(objBossHP) && object_index != objMiniBlendbjick && object_index != objBlafknoft && object_index != objMurk)
        {
            scrBossHPupdate();
        }

        if (b_obj == objFishyboss)
        {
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
                    Hp[1] = 0;
                    event_perform(ev_alarm, 2);
                    coop_boss_loot_done = true;
                    Hp[1] = -1000;
                }
                if (ry >= (ystart + 65))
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
                scrEnemyDie();
            }
        }
        else if (b_obj == objKingCone)
        {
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
                scrEnemyDie();
            }
        }
        else if (b_obj == objTLWF)
        {
            var want_angry = (form_flags & 1) ? true : false;
            if (want_angry && !ANGRY)
            {
                ANGRY = true;
                AI_MOVE = 0;
                if (instance_exists(objBobo))
                {
                    objBobo.PARALYZED = false;
                }
                if (!instance_exists(objBossHP))
                {
                    scrBossInitialize(Hp[2]);
                    Hp[1] = r_hp1;
                    scrBossHPupdate();
                }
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
                scrEnemyDie();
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
                scrEnemyDie();
            }
        }
        else if (b_obj == objSpierBlione)
        {
            var sb_want_angry = (form_flags & 1) ? 1 : 0;
            if (sb_want_angry && r_hp1 > 0 && !instance_exists(objBossHP) && !scrAmITalking())
            {
                scrBossInitialize((r_hp2 > 0) ? r_hp2 : Hp[2]);
                Hp[1] = r_hp1;
                if (variable_instance_exists(id, "HPdisplay") && instance_exists(HPdisplay))
                {
                    scrBossHPupdate();
                }
            }
            angry = sb_want_angry;
            free = (form_flags & 2) ? 1 : 0;
            RUN = (form_flags & 4) ? true : false;
            img = round(r_sub_img);
            dir = (r_dir < 0) ? -1 : 1;
            wspeed = rvx;
            vsp = rvy;
            move = r_bp1;
            head = round(r_bp2);
            weapon = round(r_bp3);
        }
        else if (b_obj == objHarft)
        {
            img = r_sub_img;
            ATTACK = r_bp1;
            M = r_bp2;
            speed = 0;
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
            M = r_bp1;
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
                alarmSet(11, -1);
                if (!instance_exists(objMurkMask) && r_hp1 > 0)
                {
                    var _saved_fsp_mk = (variable_global_exists("coop_force_spawning_boss") && global.coop_force_spawning_boss);
                    global.coop_force_spawning_boss = true;
                    mask = instance_create(x, y, objMurkMask);
                    global.coop_force_spawning_boss = _saved_fsp_mk;
                }
                if (instance_exists(objMurkMask))
                {
                    scrCoopEnsureBossHPForInstance(instance_find(objMurkMask, 0), r_hp1, r_hp2, "murk_snap");
                }
            }
            else if (mk_dead && instance_exists(objMurkMask))
            {
                with (objMurkMask)
                {
                    Hp[1] = 0;
                    if (instance_exists(objBossHP)) { scrBossHPupdate(); }
                }
            }
        }
    }
    return 1;
}
function scrCoopPuppetStepBoss()
{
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
    var snap_dist = (object_index == objBlafknoft) ? 160 : 96;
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
        d_hspeed = 0;
        vsp = 0;
        if ((variable_instance_exists(id, "coop_boss_loot_done") && coop_boss_loot_done) || Hp[1] <= -900)
        {
            coop_boss_net_y += (2.5 * global.DELTA);
            y = coop_boss_net_y;
            if (y >= (ystart + 68))
            {
                instance_destroy();
                return 1;
            }
        }
        else if (move == 3 && place_meeting(x, y, objBobo))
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
        scrBlioneAnimations();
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
        image_angle = ANGLE;

        var _foff;
        _foff[1] = 108;
        _foff[2] = 44;
        _foff[3] = -64;
        _foff[4] = -128;
        var _has_path = instance_exists(objBKpath);
        var _base_fx = x - lengthdir_x(UPPP, ANGLE + 90);
        var _base_fy = y - lengthdir_y(UPPP, ANGLE + 90);

        for (var _fi = 1; _fi <= 4; _fi += 1)
        {
            if (instance_exists(foot[_fi]))
            {
                if (dir == 1)
                {
                    foot[_fi].depth = (_fi <= 2) ? (depth + 1) : (depth - 1);
                }
                else
                {
                    foot[_fi].depth = (_fi <= 2) ? (depth - 1) : (depth + 1);
                }

                var _tx = x + _foff[_fi];
                var _ty = y + 24;
                var _tang = ANGLE;
                var _fm = 2;
                var _fprog = 0;

                if (M == 7.1 || M == 7.2 || M == 7.3)
                {
                    _tx = x + _foff[_fi];
                    _ty = 936 + clamp(feetGoUnder, 0, 60);
                    _tang = 0;
                }
                else if (M == 5 || M == 5.1)
                {
                    _tx = x + lengthdir_x(_foff[_fi], ANGLE) + lengthdir_x(-54, ANGLE + 90);
                    _ty = y + lengthdir_y(_foff[_fi], ANGLE) + lengthdir_y(-54, ANGLE + 90);
                    _tang = ANGLE;
                }
                else
                {
                    _tx = _base_fx + lengthdir_x(_foff[_fi], ANGLE);
                    _ty = _base_fy + lengthdir_y(_foff[_fi], ANGLE);
                    if (_has_path)
                    {
                        var _pp = path_get_nearest_pos(objBKpath.mypath, _tx, _ty);
                        _tx = path_get_x(objBKpath.mypath, _pp);
                        _ty = path_get_y(objBKpath.mypath, _pp);
                    }
                    if (M == 1 && _fi == FootTurn)
                    {
                        _fm = 1;
                        _fprog = 0.5 + (0.5 * sin(current_time * 0.024));
                        var _lift = 14 * sin(_fprog * pi);
                        _tx += lengthdir_x(_lift, ANGLE + 90);
                        _ty += lengthdir_y(_lift, ANGLE + 90);
                    }
                }

                var _ft_inst = foot[_fi];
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
                _ft_inst.M = _fm;
                _ft_inst.PROG = _fprog;
                if (_has_path && variable_instance_exists(_ft_inst, "TARGET") && instance_exists(_ft_inst.TARGET))
                {
                    var _sync_pp = path_get_nearest_pos(objBKpath.mypath, _ft_inst.x, _ft_inst.y);
                    _ft_inst.TARGET.path_position = _sync_pp;
                    _ft_inst.TARGET.x = path_get_x(objBKpath.mypath, _sync_pp);
                    _ft_inst.TARGET.y = path_get_y(objBKpath.mypath, _sync_pp);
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
            if (instance_exists(objBobo) && objBobo.DEAD == 0 && (!variable_global_exists("coop_downed") || !global.coop_downed))
            {
                var _mbdist = point_distance(x, y, objBobo.x, objBobo.y);
                var _mbscl = max(0, 0.01 * (100 - _mbdist));
                flame_base_scale = 0.5 + (0.8 * _mbscl);
                if (warmup && _mbdist < 100)
                {
                    objBobo.heath = min(1, objBobo.heath + (global.DELTA * heath * 0.01 * (100 - _mbdist)));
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
        var sz = buffer_tell(tx_buf);

        if (global.coop_mode == 1)
        {
            for (var c = 2; c <= 4; c += 1)
            {
                if (slot_active[c] && slot_tcp_sock[c] >= 0 && slot_room[c] == my_rm)
                {
                    network_send_packet(slot_tcp_sock[c], tx_buf, sz);
                }
            }
        }
        else if (global.coop_mode == 2 && client_tcp_connected && tcp_client >= 0)
        {
            network_send_packet(tcp_client, tx_buf, sz);
        }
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
function scrCoopOnLocalBossTriggered()
{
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
    var bkind = scrCoopBossGetSyncKind(id);
    if (bkind <= 0)
    {
        scrCoopLog("[BOSS_TRIGGER] Local non-puppet Boss initialized objBossHP: " + scrCoopDescribeObject(object_index) + " (hp synced via pkt 22/21/39)");
        return 0;
    }

    var b_obj = object_index;
    var bx = x;
    var by = y;
    var fflags = 0;
    if (b_obj == objFishyboss)
    {
        if (twlkd) { fflags = fflags | 1; }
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
        var sz = buffer_tell(tx_buf);

        if (global.coop_mode == 1)
        {
            for (var c = 2; c <= 4; c += 1)
            {
                if (slot_active[c] && slot_tcp_sock[c] >= 0 && slot_room[c] == my_rm)
                {
                    network_send_packet(slot_tcp_sock[c], tx_buf, sz);
                }
            }
        }
        else if (global.coop_mode == 2 && client_tcp_connected && tcp_client >= 0)
        {
            network_send_packet(tcp_client, tx_buf, sz);
        }
    }

    if (scrCoopAmIBossAuthority(my_rm))
    {
        scrCoopSendBossSnapshotNow(true, 1);
    }
    return 1;
}
function scrCoopHandleBossTriggerPacket(arg0, arg1)
{
    var buf = arg0;
    var bsize = arg1;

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
    if (!instance_exists(objBossHP) && scrCoopIsLocalInDialogueOrCutscene())
    {
        scrCoopLog("[BOSS_SYNC_DROP] pkt=35(BossTrigger) blocked: IN_DIALOGUE_OR_CUTSCENE b_obj=" + scrCoopDescribeObject(b_obj));
        return 0;
    }
    scrCoopLog("[BOSS_TRIGGER] Received pkt=35 BossTrigger from P" + string(s_pid) + " b_obj=" + scrCoopDescribeObject(b_obj) + " hp=" + string(rhp1) + "/" + string(rhp2));

    if (b_obj == objMurk)
    {
        if (!instance_exists(objMurk) && rhp1 > 0)
        {
            global.coop_force_spawning_boss = true;
            instance_create(rx, ry, objMurk);
            global.coop_force_spawning_boss = false;
        }
        if (instance_exists(objMurk))
        {
            with (objMurk)
            {
                LIVE = true;
                DEAD = false;
                alarmSet(11, -1);
                if (M == -1) { M = -0.1; }
                if (!instance_exists(objMurkMask) && rhp1 > 0)
                {
                    global.coop_force_spawning_boss = true;
                    mask = instance_create(x, y, objMurkMask);
                    global.coop_force_spawning_boss = false;
                }
            }
            if (instance_exists(objMurkMask))
            {
                scrCoopEnsureBossHPForInstance(instance_find(objMurkMask, 0), rhp1, rhp2, "pkt35_murk");
            }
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
            if (b_obj == objFishyboss && scrCoopGetBossAuthorityPid(rm_id) == s_pid)
            {
                nb.twlkd = ((fflags & 1) != 0);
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
    else if (b_obj == objFishyboss && instance_exists(objFishyboss) && scrCoopGetBossAuthorityPid(rm_id) == s_pid)
    {
        objFishyboss.twlkd = ((fflags & 1) != 0);
    }

    if (scrCoopAmIBossAuthority(rm_id))
    {
        scrCoopSendBossSnapshotNow(true, 1);
    }
    return 1;
}
function scrCoopIsBossArenaLocked()
{
    if (scrCoopIsInTitleScreen() || scrCoopIsGameFrozenByPause())
    {
        return false;
    }
    if (instance_exists(objFishyboss))
    {
        var fb = instance_find(objFishyboss, 0);
        if (instance_exists(fb) && fb.Hp[1] > 0 && (!variable_instance_exists(fb, "coop_boss_loot_done") || !fb.coop_boss_loot_done))
        {
            return true;
        }
    }
    if (instance_exists(objBlafknoft))
    {
        var bk = instance_find(objBlafknoft, 0);
        if (instance_exists(bk) && variable_instance_exists(bk, "DEAD") && !bk.DEAD && (bk.INTRODUCTION || bk.M != 7.2 || bk.alarm[1] > 0 || instance_exists(objBossHP) || instance_exists(objBKrockdoor)))
        {
            return true;
        }
    }
    if (instance_exists(objMurk))
    {
        var mk_l = instance_find(objMurk, 0);
        if (instance_exists(mk_l) && mk_l.LIVE && !mk_l.DEAD && instance_exists(objMurkMask) && objMurkMask.Hp[1] > 0)
        {
            return true;
        }
    }
    if (instance_exists(objHarft))
    {
        var hf_l = instance_find(objHarft, 0);
        if (instance_exists(hf_l) && scrCoopBossGetSyncKind(hf_l) > 0 && (!variable_instance_exists(hf_l, "Hp") || hf_l.Hp[1] > 0))
        {
            return true;
        }
    }
    if (variable_global_exists("coop_mode") && global.coop_mode != 0 && instance_exists(objBossHP))
    {
        var lb = scrCoopFindAnyLiveBoss();
        if (lb != noone && instance_exists(lb))
        {
            return true;
        }
    }
    return false;
}
function scrCoopIsRoomBossDeadOrGone()
{
    if (instance_exists(objBlafknoft))
    {
        var bk_chk = instance_find(objBlafknoft, 0);
        if (instance_exists(bk_chk))
        {
            if (bk_chk.DEAD)
            {
                if (!variable_instance_exists(bk_chk, "coop_dead_ticks"))
                {
                    bk_chk.coop_dead_ticks = 0;
                }
                bk_chk.coop_dead_ticks += 1;
                if ((bk_chk.readyforEND && !instance_exists(objBKrock)) || bk_chk.coop_dead_ticks >= 3600)
                {
                    return true;
                }
                return false;
            }
        }
    }
    var lb = scrCoopFindAnyLiveBoss();
    if (lb != noone && instance_exists(lb))
    {
        return false;
    }
    return true;
}
function scrCoopFinalizeBlafknoftVictory(arg0)
{
    var trigger_local_bosskill = arg0;
    global.boss[4] = 1;
    global.RVAR[4] = true;
    global.RVAR[69] = global.playtimeS;
    if (global.Quest[1] < 10)
    {
        global.Quest[1] = 10;
    }
    if (instance_exists(objBlafknoftSharkATK))
    {
        with (objBlafknoftSharkATK) { instance_destroy(); }
    }
    scrBossCameraEnd();
    camera_set_view_size(view_camera[0], global.view_width, global.view_height);
    global.view0_width = global.view_width;
    global.view0_height = global.view_height;
    if (instance_exists(objBKrock))
    {
        with (objBKrock)
        {
            if (trigger_local_bosskill)
            {
                scrBosskill();
            }
            instance_destroy();
        }
    }
    if (instance_exists(objBlafknoft))
    {
        with (objBlafknoft)
        {
            instance_destroy();
        }
    }
    if (instance_exists(objBlione1))
    {
        with (objBlione1)
        {
            MOVE = 0;
            angry = false;
        }
    }
    if (instance_exists(objSpierBlione2_blafknoft))
    {
        with (objSpierBlione2_blafknoft)
        {
            MOVE = 0;
            angry = false;
            Hp[1] = Hp[2];
            if (move == 8)
            {
                move = 0;
            }
            if (INTRO == 100 && alarm[11] <= 0)
            {
                alarmSet(11, 45);
            }
        }
    }
    global.game_speed = 1;
    return 1;
}
function scrCoopCleanupDefeatedBossRemnants()
{
    if (instance_exists(objFishyboss))
    {
        with (objFishyboss)
        {
            if (Hp[1] <= 0 || (variable_instance_exists(id, "coop_boss_loot_done") && coop_boss_loot_done))
            {
                if (!variable_instance_exists(id, "coop_boss_loot_done") || !coop_boss_loot_done)
                {
                    Hp[1] = 0;
                    event_perform(ev_alarm, 2);
                }
                global.coop_handling_remote_bosskill = true;
                instance_destroy();
                global.coop_handling_remote_bosskill = false;
            }
        }
    }
    if (instance_exists(objBlendbjick))
    {
        with (objBlendbjick)
        {
            if (DYING || Hp[1] <= 0)
            {
                global.coop_handling_remote_bosskill = true;
                instance_destroy();
                global.coop_handling_remote_bosskill = false;
            }
        }
    }
    if (instance_exists(objBlafknoft))
    {
        var _bk_was_dead = false;
        with (objBlafknoft)
        {
            if (DEAD)
            {
                _bk_was_dead = true;
            }
        }
        if (_bk_was_dead)
        {
            var _need_bkill = (!global.boss[4] && scrCoopAmIBossAuthority(scrCoopGetActualRoom()));
            if (!_need_bkill)
            {
                global.coop_handling_remote_bosskill = true;
            }
            scrCoopFinalizeBlafknoftVictory(_need_bkill);
            global.coop_handling_remote_bosskill = false;
        }
    }
    if (instance_exists(objBossCameraV2) && !instance_exists(objBlafknoft) && room == rm_9_13)
    {
        scrBossCameraEnd();
    }
    if (instance_exists(objBossHP))
    {
        with (objBossHP)
        {
            instance_destroy();
        }
    }
    if (instance_exists(objBossCameraMini))
    {
        with (objBossCameraMini)
        {
            instance_destroy();
        }
    }
}
function scrCoopClampBossArenaBobo()
{
    if (!scrCoopIsBossArenaLocked() || !instance_exists(objBobo))
    {
        return 0;
    }
    with (objBobo)
    {
        if (x < 12)
        {
            x = 12;
            if (wspeed < 0) { wspeed = 0; }
            if (fhsp < 0) { fhsp = 0; }
        }
        else if (x > (room_width - 12))
        {
            x = room_width - 12;
            if (wspeed > 0) { wspeed = 0; }
            if (fhsp > 0) { fhsp = 0; }
        }
        if (y > (room_height + 16))
        {
            var safe_x = clamp(xstart, 64, max(64, room_width - 64));
            var safe_y = clamp(ystart, 64, max(64, room_height - 84));
            if (room == rm_18_9)
            {
                safe_x = 350;
                safe_y = 408;
            }
            else if (room == rm_9_13)
            {
                safe_x = 1120;
                safe_y = 762;
            }
            if (place_meeting(safe_x, safe_y, parSolid))
            {
                safe_x = room_width * 0.5;
                var scan_y = room_height - 96;
                repeat (12)
                {
                    if (!place_meeting(safe_x, scan_y, parSolid))
                    {
                        safe_y = scan_y;
                        break;
                    }
                    scan_y -= 24;
                }
            }
            x = safe_x;
            y = safe_y;
            xprevious = x;
            yprevious = y;
            vsp = -2;
            fvsp = 0;
            wspeed = 0;
            fhsp = 0;
        }
    }
    return 1;
}
function scrCoopOnLocalBossKilled(arg0, arg1)
{
    var b_obj = arg0;
    var bossid = arg1;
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
        buffer_write(tx_buf, buffer_s16, clamp(round(bossid), -1, 500));
        var sz = buffer_tell(tx_buf);

        if (global.coop_mode == 1)
        {
            for (var c = 2; c <= 4; c += 1)
            {
                if (slot_active[c] && slot_tcp_sock[c] >= 0 && slot_room[c] == my_rm)
                {
                    network_send_packet(slot_tcp_sock[c], tx_buf, sz);
                }
            }
        }
        else if (global.coop_mode == 2 && client_tcp_connected && tcp_client >= 0)
        {
            network_send_packet(tcp_client, tx_buf, sz);
        }
    }
    return 1;
}
function scrCoopHandleBossDefeatedPacket(arg0, arg1)
{
    var buf = arg0;
    var bsize = arg1;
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
    else if (b_obj == objBKrock || b_obj == objBlafknoft)
    {
        if (instance_exists(objBlafknoft))
        {
            scrCoopTriggerBlafknoftImplodeLoot();
        }
        scrCoopFinalizeBlafknoftVictory(false);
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
    }
    else if (b_obj > 0 && (b_obj == objBlendbjick || b_obj == objDustboss || b_obj == objKingCone || b_obj == objTLWF || b_obj == objChefnaquer || b_obj == objVerminCreator || b_obj == objKnevis || b_obj == objSlabFnakkerBoss || b_obj == objAllFnakkersAreAMiniBossController || b_obj == objBramFight || b_obj == objBankkrentBossController || b_obj == objBankkrentDefinitivePhase1Controller) && instance_exists(b_obj))
    {
        if (b_obj == objKnevis)
        {
            scrBossCameraEnd();
            global.game_speed = 1;
        }
        with (b_obj)
        {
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
