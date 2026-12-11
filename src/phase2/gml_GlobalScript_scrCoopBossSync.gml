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
                if ((angry == 1 || instance_exists(objBossHP)) && !scrAmITalking())
                {
                    bkind = 7;
                }
                break;

            case objHarft:
                if (!TALKING)
                {
                    bkind = 8;
                }
                break;

            default:
                bkind = 0;
                break;
        }
    }
    return bkind;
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
    var my_rm = scrCoopGetActualRoom();
    if (my_rm < 0 || scrCoopAmIRoomAuthority(my_rm))
    {
        return false;
    }
    return (scrCoopBossGetSyncKind(id) > 0);
}

function scrCoopFindActiveSyncBoss()
{
    if (instance_exists(objFishyboss)) { return instance_find(objFishyboss, 0); }
    if (instance_exists(objBlendbjick)) { return instance_find(objBlendbjick, 0); }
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

function scrCoopSendReqRoomSync(arg0)
{
    var rm_id = arg0;
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0 || rm_id < 0)
    {
        return 0;
    }
    if (scrCoopAmIRoomAuthority(rm_id))
    {
        return 0;
    }
    var auth_pid = scrCoopGetRoomAuthorityPid(rm_id);
    if (auth_pid <= 0 || auth_pid == global.coop_local_pid)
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
            if (auth_pid >= 2 && auth_pid <= 4 && slot_active[auth_pid] && slot_tcp_sock[auth_pid] >= 0)
            {
                network_send_packet(slot_tcp_sock[auth_pid], tx_buf, sz);
            }
        }
        else if (global.coop_mode == 2 && client_tcp_connected && tcp_client >= 0)
        {
            network_send_packet(tcp_client, tx_buf, sz);
        }
    }
    return 1;
}

function scrCoopIsWipeFrozen()
{
    if (instance_exists(objDSreturntocheckpoint))
    {
        return true;
    }
    if (instance_exists(objCoopManager) && objCoopManager.wipe_freeze_timer > 0)
    {
        return true;
    }
    return false;
}

function scrCoopSilentClearBossForWipe()
{
    global.coop_silent_boss_cleanup = true;
    if (instance_exists(objBossHP))
    {
        with (objBossHP) { instance_destroy(); }
    }
    if (instance_exists(objBossCameraMini))
    {
        with (objBossCameraMini) { instance_destroy(); }
    }
    if (instance_exists(objFishyboss))
    {
        with (objFishyboss) { instance_destroy(); }
    }
    if (instance_exists(objFishyBossBlop))
    {
        with (objFishyBossBlop) { instance_destroy(); }
    }
    if (instance_exists(objBlendbjick))
    {
        with (objBlendbjick) { instance_destroy(); }
    }
    if (instance_exists(objMiniBlendbjick))
    {
        with (objMiniBlendbjick) { instance_destroy(); }
    }
    if (instance_exists(objDustboss))
    {
        with (objDustboss) { instance_destroy(); }
    }
    if (instance_exists(objKingCone))
    {
        with (objKingCone) { instance_destroy(); }
    }
    if (instance_exists(objVerminCreator))
    {
        with (objVerminCreator) { instance_destroy(); }
    }
    global.coop_silent_boss_cleanup = false;
}

function scrCoopPushFullRoomStateNow()
{
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0 || scrCoopIsWipeFrozen())
    {
        return 0;
    }
    var my_rm = scrCoopGetActualRoom();
    if (my_rm < 0 || scrCoopIsInTitleScreen() || !scrCoopAmIRoomAuthority(my_rm))
    {
        return 0;
    }
    scrCoopSendBossSnapshotNow(true, 1);
    scrCoopSendEnemySnapshotFullTcpNow();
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

    var auth_pid = scrCoopGetRoomAuthorityPid(rm_id);
    if (auth_pid == global.coop_local_pid && scrCoopGetActualRoom() == rm_id)
    {
        scrCoopPushFullRoomStateNow();
        return 1;
    }

    if (global.coop_mode == 1 && auth_pid >= 2 && auth_pid <= 4 && auth_pid != req_pid)
    {
        with (objCoopManager)
        {
            if (slot_active[auth_pid] && slot_tcp_sock[auth_pid] >= 0)
            {
                network_send_packet(slot_tcp_sock[auth_pid], buf, bsize);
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
    if (my_rm < 0 || scrCoopSameRoomCount() <= 0 || !scrCoopAmIRoomAuthority(my_rm))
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
    var b_hp1 = boss_inst.Hp[1];
    var b_hp2 = boss_inst.Hp[2];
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
                if (slot_active[c] && slot_room[c] == my_rm)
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
            if (c != s_pid && slot_active[c] && slot_room[c] == rm_id)
            {
                scrCoopSendUdpOrTcpToPeer(c, buf, bsize);
            }
        }
    }

    if (scrCoopIsInTitleScreen() || scrCoopGetActualRoom() != rm_id || scrCoopIsWipeFrozen())
    {
        return 0;
    }
    if (scrCoopGetRoomAuthorityPid(rm_id) != s_pid)
    {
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
        else if (!instance_exists(b_obj) && r_hp1 > 0)
        {
            if (b_obj == objBlendbjick || b_obj == objDustboss || b_obj == objKingCone)
            {
                global.coop_force_spawning_boss = true;
                instance_create(rx, ry, b_obj);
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
        if (instance_exists(objBossHP))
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
            image_speed = 0;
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
            flx = x - 34;
            fly = y;
            frx = x + 34;
            fry = y;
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
            angry = (form_flags & 1) ? 1 : 0;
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
    }
    return 1;
}

function scrCoopPuppetStepBoss()
{
    coop_was_puppet = true;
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
        if (!instance_exists(TARGET))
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
    else if (object_index == objKingCone)
    {
        flx = x - 34;
        fly = y;
        frx = x + 34;
        fry = y;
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
    if (my_rm < 0 || scrCoopSameRoomCount() <= 0 || !scrCoopAmIRoomAuthority(my_rm))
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
    if (scrCoopGetRoomAuthorityPid(rm_id) != s_pid)
    {
        return 0;
    }

    var bp = instance_create(px, py, obj_idx);
    if (instance_exists(bp))
    {
        bp.hspeed = vx;
        bp.vspeed = vy;
        bp.gravity = grav;
        with (bp)
        {
            deltamove_convert();
        }
        if (obj_idx == objFishyBossBlop)
        {
            scrSoundSpec(118);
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
    var bkind = scrCoopBossGetSyncKind(id);
    if (bkind <= 0)
    {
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
    var bhp1 = Hp[1];
    var bhp2 = Hp[2];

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

    if (scrCoopAmIRoomAuthority(my_rm))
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

    if (!instance_exists(b_obj) && rhp1 > 0)
    {
        global.coop_force_spawning_boss = true;
        var nb = instance_create(rx, ry, b_obj);
        if (instance_exists(nb))
        {
            if (b_obj == objFishyboss && scrCoopGetRoomAuthorityPid(rm_id) == s_pid)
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
    else if (b_obj == objFishyboss && instance_exists(objFishyboss) && scrCoopGetRoomAuthorityPid(rm_id) == s_pid)
    {
        objFishyboss.twlkd = ((fflags & 1) != 0);
    }

    if (scrCoopAmIRoomAuthority(rm_id))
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
    if (variable_global_exists("coop_mode") && global.coop_mode != 0 && instance_exists(objBossHP))
    {
        var ab = scrCoopFindActiveSyncBoss();
        if (ab != noone && instance_exists(ab) && ab.Hp[1] > 0)
        {
            return true;
        }
        if (instance_exists(objVerminCreator))
        {
            return true;
        }
    }
    return false;
}

function scrCoopIsRoomBossDeadOrGone()
{
    if (instance_exists(objVerminCreator))
    {
        return false;
    }
    if (instance_exists(objFishyboss))
    {
        var fb = instance_find(objFishyboss, 0);
        if (instance_exists(fb))
        {
            if (fb.Hp[1] <= 0 || (variable_instance_exists(fb, "coop_boss_loot_done") && fb.coop_boss_loot_done))
            {
                return true;
            }
            return false;
        }
    }
    var b = scrCoopFindActiveSyncBoss();
    if (b == noone || !instance_exists(b))
    {
        return true;
    }
    if (b.Hp[1] <= 0)
    {
        return true;
    }
    if (b.object_index == objBlendbjick && b.DYING)
    {
        return true;
    }
    return false;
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
    }
    return 1;
}

function scrCoopHasSurvivingTeammate()
{
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0 || !instance_exists(objCoopManager))
    {
        return false;
    }
    var my_rm = scrCoopGetActualRoom();
    if (my_rm < 0)
    {
        return false;
    }
    with (objCoopManager)
    {
        for (var i = 1; i <= 4; i += 1)
        {
            if (slot_active[i] && i != global.coop_local_pid && slot_room[i] == my_rm && !slot_dead[i])
            {
                return true;
            }
        }
    }
    return false;
}

function scrCoopSendPlayerDownedState(arg0)
{
    var is_down = arg0;
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0)
    {
        return 0;
    }
    var my_rm = scrCoopGetActualRoom();
    var bx = instance_exists(objBobo) ? objBobo.x : 0;
    var by = instance_exists(objBobo) ? objBobo.y : 0;

    with (objCoopManager)
    {
        if (global.coop_local_pid >= 1 && global.coop_local_pid <= 4)
        {
            slot_dead[global.coop_local_pid] = is_down ? true : false;
        }
        buffer_seek(tx_buf, buffer_seek_start, 0);
        buffer_write(tx_buf, buffer_u16, 22352);
        buffer_write(tx_buf, buffer_u8, 36);
        buffer_write(tx_buf, buffer_u8, global.coop_local_pid);
        buffer_write(tx_buf, buffer_s16, my_rm);
        buffer_write(tx_buf, buffer_u8, is_down ? 1 : 0);
        buffer_write(tx_buf, buffer_f32, bx);
        buffer_write(tx_buf, buffer_f32, by);
        var sz = buffer_tell(tx_buf);

        if (global.coop_mode == 1)
        {
            for (var c = 2; c <= 4; c += 1)
            {
                if (slot_active[c] && slot_tcp_sock[c] >= 0)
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

function scrCoopSendPartyWipe(arg0)
{
    var rm_id = arg0;
    with (objCoopManager)
    {
        buffer_seek(tx_buf, buffer_seek_start, 0);
        buffer_write(tx_buf, buffer_u16, 22352);
        buffer_write(tx_buf, buffer_u8, 38);
        buffer_write(tx_buf, buffer_u8, global.coop_local_pid);
        buffer_write(tx_buf, buffer_s16, rm_id);
        var sz = buffer_tell(tx_buf);

        if (global.coop_mode == 1)
        {
            for (var c = 2; c <= 4; c += 1)
            {
                if (slot_active[c] && slot_tcp_sock[c] >= 0 && slot_room[c] == rm_id)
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
}

function scrCoopInterceptBoboDead()
{
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0)
    {
        return false;
    }
    if (scrCoopOnlineCount() <= 1)
    {
        return false;
    }
    if (curItem == 80)
    {
        return false;
    }
    if (variable_global_exists("coop_wiping") && global.coop_wiping)
    {
        global.coop_wiping = false;
        global.coop_downed = false;
        return false;
    }
    if (variable_global_exists("coop_downed") && global.coop_downed)
    {
        return true;
    }

    var in_boss = (instance_exists(objBossHP) || scrCoopIsBossArenaLocked());
    if (!in_boss)
    {
        // 非 Boss 普通房间：直接走原版消失死亡并自己读档
        return false;
    }

    var my_rm = scrCoopGetActualRoom();
    if (scrCoopSameRoomCount() <= 0)
    {
        return false;
    }

    if (scrCoopHasSurvivingTeammate())
    {
        // Boss 房且同房仍有存活队友：播放 100% 原版消失特效并隐藏自身，静默观战队友
        global.coop_downed = true;
        with (objCoopManager)
        {
            downed_timer = 0;
            downed_in_boss = true;
            revive_hold_timer = 0;
            revive_target_pid = 0;
        }
        global.game_speed = 1;
        scrCloseAllWindows();
        if (instance_exists(parBoboCarry))
        {
            with (parBoboCarry) { instance_destroy(); }
        }
        with (parBoboLight)
        {
            instance_destroy();
        }
        repeat (12)
        {
            var pc = instance_create(x, y, objBoboPiece2);
            pc.vspeed += vsp;
            pc.hspeed += fhsp + wspeed;
            if (pc.speed > 3) { pc.speed = 3; }
            pc.image_blend = col[1];
        }
        with (objCamera)
        {
            PTC_smkXPL1 = part_type_create();
            part_type_sprite(PTC_smkXPL1, 1342, false, 0, false);
            part_type_size(PTC_smkXPL1, 0.3, 1, -0.02, 0);
            part_type_scale(PTC_smkXPL1, 1, 1);
            part_type_color1(PTC_smkXPL1, 16777215);
            part_type_alpha2(PTC_smkXPL1, 1, 0);
            part_type_speed(PTC_smkXPL1, 1, 6, -0.1, 0.2);
            part_type_gravity(PTC_smkXPL1, 0.05, 90);
            part_type_direction(PTC_smkXPL1, 0, 360, 0, 0);
            part_type_orientation(PTC_smkXPL1, 0, 360, 0, 1, 1);
            part_type_life(PTC_smkXPL1, 30, 120);
        }
        scrParticle(x, y, 10, 4);
        scrSound(9);
        var fe = scrFnuistDeathEffect();
        fe.style = 2;
        if (instance_exists(HPdisp))
        {
            with (HPdisp) { alarmSet(1, 1); }
        }
        coop_saved_mask = mask_index;
        mask_index = sprNothing;
        Hp[1] = 0;
        DEAD = 1;
        hitable = 0;
        PARALYZED = 1;
        wspeed = 0;
        vsp = 0;
        fhsp = 0;
        fvsp = 0;
        visible = false;
        scrCoopSendPlayerDownedState(true);
        return true;
    }

    // Boss 房全员阵亡（团灭）：立即静默清理残血 Boss 与血条、冻结快照收发，并广播全房一起读档
    objCoopManager.wipe_freeze_timer = 240;
    scrCoopSendPlayerDownedState(true);
    scrCoopSendPartyWipe(my_rm);
    scrCoopSilentClearBossForWipe();
    global.coop_downed = false;
    return false;
}

function scrCoopReviveLocalPlayer(arg0, arg1)
{
    var hp_ratio = clamp(arg0, 0.2, 1.0);
    var snap_to_mate = arg1;
    if (!instance_exists(objBobo))
    {
        return 0;
    }
    global.coop_downed = false;
    with (objCoopManager)
    {
        downed_timer = 0;
        downed_in_boss = false;
        ko_victory_watchdog = 0;
        if (global.coop_local_pid >= 1 && global.coop_local_pid <= 4)
        {
            slot_dead[global.coop_local_pid] = false;
        }
    }

    var mate = scrCoopGetSpectateTarget();
    with (objBobo)
    {
        var rev_x = x;
        var rev_y = y;
        if (snap_to_mate && mate != noone && instance_exists(mate))
        {
            var side_off = ((global.coop_local_pid mod 2) == 0) ? 14 : -14;
            rev_x = mate.x + side_off;
            rev_y = mate.y;
        }

        // 对复活 X 坐标做场地中间安全区 clamp，防止复活在边缘反复触发小鸟推人剧情或落入深水
        if (room == rm_15_12)
        {
            var raw_rx = rev_x;
            rev_x = clamp(rev_x, 280, 440);
            if (raw_rx < 260 || raw_rx > 470 || rev_y > 356)
            {
                rev_y = 342;
            }
        }
        else if (room == rm_22_12)
        {
            var raw_rx2 = rev_x;
            rev_x = clamp(rev_x, 276, 428);
            if (raw_rx2 < 256 || raw_rx2 > 448 || rev_y > 412)
            {
                rev_y = 398;
            }
        }
        else if (room_width > 200)
        {
            var safe_margin = clamp(round(room_width * 0.16), 72, 120);
            var clamped_rx = clamp(rev_x, safe_margin, max(safe_margin, room_width - safe_margin));
            mask_index = sprBoboMask;
            if (!place_meeting(clamped_rx, rev_y, parSolid))
            {
                rev_x = clamped_rx;
            }
            else if (mate != noone && instance_exists(mate) && !place_meeting(clamp(mate.x, 64, max(64, room_width - 64)), mate.y, parSolid))
            {
                rev_x = clamp(mate.x, 64, max(64, room_width - 64));
                rev_y = mate.y;
            }
        }

        x = rev_x;
        y = rev_y;
        xprevious = x;
        yprevious = y;
        Hp[1] = max(12, round(Hp[2] * hp_ratio));
        DEAD = 0;
        PARALYZED = 0;
        visible = true;
        if (variable_instance_exists(id, "coop_saved_mask") && coop_saved_mask != sprNothing && coop_saved_mask >= 0)
        {
            mask_index = coop_saved_mask;
        }
        else
        {
            mask_index = sprBoboMask;
        }
        wspeed = 0;
        vsp = -2;
        fhsp = 0;
        fvsp = 0;
        hitable = 0;
        alarmSet(5, 90);
        image_alpha = 0.85;
        scrParticle(x, y, 48, 8);
        scrSound(25);
        if (instance_exists(HPdisp))
        {
            with (HPdisp)
            {
                scrShowHPdisp(false);
            }
        }
    }
    scrCoopSendPlayerDownedState(false);
    return 1;
}

function scrCoopGetSpectateTarget()
{
    var my_rm = scrCoopGetActualRoom();
    if (my_rm < 0)
    {
        return noone;
    }
    var best = noone;
    with (obj_remote_wum)
    {
        if (remote_active && remote_room == my_rm && DEAD == 0)
        {
            if (remote_pid >= 1 && remote_pid <= 4 && !objCoopManager.slot_dead[remote_pid])
            {
                best = id;
                break;
            }
        }
    }
    return best;
}

function scrCoopUpdateDownedAndRevive()
{
    if (wipe_freeze_timer > 0)
    {
        wipe_freeze_timer -= 1;
    }
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0)
    {
        if (variable_global_exists("coop_downed") && global.coop_downed)
        {
            scrCoopReviveLocalPlayer(0.5, false);
        }
        return 0;
    }
    if (scrCoopIsInTitleScreen() || scrCoopIsGameFrozenByPause() || !instance_exists(objBobo))
    {
        return 0;
    }
    if (instance_exists(objDSreturntocheckpoint))
    {
        ko_victory_watchdog = 0;
        stuck_bosshp_watchdog = 0;
        return 0;
    }

    var boss_dead_or_gone = scrCoopIsRoomBossDeadOrGone();
    if (wipe_freeze_timer <= 0 && instance_exists(objBossHP) && boss_dead_or_gone)
    {
        stuck_bosshp_watchdog += 1;
        if (stuck_bosshp_watchdog >= 60)
        {
            stuck_bosshp_watchdog = 0;
            scrCoopCleanupDefeatedBossRemnants();
        }
    }
    else
    {
        stuck_bosshp_watchdog = 0;
    }

    var in_boss = (instance_exists(objBossHP) || scrCoopIsBossArenaLocked());
    if (variable_global_exists("coop_downed") && global.coop_downed)
    {
        with (objBobo)
        {
            DEAD = 1;
            Hp[1] = 0;
            hitable = 0;
            PARALYZED = 1;
            wspeed = 0;
            vsp = 0;
            fhsp = 0;
            fvsp = 0;
            mask_index = sprNothing;
            visible = false;
        }

        if (wipe_freeze_timer <= 0 && boss_dead_or_gone)
        {
            ko_victory_watchdog += 1;
        }
        else
        {
            ko_victory_watchdog = 0;
        }

        // 双保险复活（1. in_boss 结束立即复活；2. 本地检测到 Boss 血量 <= 0 / 已死亡或消失持续满 1 秒 = 60 帧兜底强制清理血条并复活）
        if (wipe_freeze_timer <= 0 && ((downed_in_boss && !in_boss) || ko_victory_watchdog >= 60))
        {
            ko_victory_watchdog = 0;
            scrCoopCleanupDefeatedBossRemnants();
            scrCoopReviveLocalPlayer(0.45, true);
            return 1;
        }

        // 若同房存活队友全部断线/死亡，触发本地团灭读档
        if (in_boss && !scrCoopHasSurvivingTeammate())
        {
            wipe_freeze_timer = 240;
            global.coop_downed = false;
            scrCoopSilentClearBossForWipe();
            scrMusicEvent(0);
            if (!instance_exists(objDSreturntocheckpoint))
            {
                var rtc = instance_create(objBobo.x, objBobo.y, objDSreturntocheckpoint);
                with (rtc) { alarmSet(0, 95); }
                rtc.dont_load_playtime = true;
            }
            return 1;
        }
    }
    return 1;
}

function scrCoopHandlePlayerDownedPacket(arg0, arg1)
{
    var buf = arg0;
    var bsize = arg1;
    var s_pid = buffer_read(buf, buffer_u8);
    var rm_id = buffer_read(buf, buffer_s16);
    var is_down = buffer_read(buf, buffer_u8);
    var px = buffer_read(buf, buffer_f32);
    var py = buffer_read(buf, buffer_f32);

    if (s_pid <= 0 || s_pid > 4 || s_pid == global.coop_local_pid)
    {
        return 0;
    }
    if (global.coop_mode == 1)
    {
        for (var c = 2; c <= 4; c += 1)
        {
            if (c != s_pid && slot_active[c] && slot_tcp_sock[c] >= 0)
            {
                network_send_packet(slot_tcp_sock[c], buf, bsize);
            }
        }
    }

    objCoopManager.slot_dead[s_pid] = (is_down != 0);
    var av = scrCoopEnsureAvatar(s_pid);
    if (av != noone && av > 0 && instance_exists(av))
    {
        var was_dead = (av.DEAD == 1);
        av.DEAD = (is_down != 0) ? 1 : 0;
        if (is_down != 0 && !was_dead && rm_id == scrCoopGetActualRoom() && !scrCoopIsInTitleScreen())
        {
            repeat (10)
            {
                var rpc = instance_create(px, py, objBoboPiece2);
                if (rpc.speed > 3) { rpc.speed = 3; }
                rpc.image_blend = av.col[1];
            }
            scrParticle(px, py, 10, 4);
            scrSound(9);
        }
    }
    if (is_down != 0 && rm_id == scrCoopGetActualRoom() && scrCoopAmIRoomAuthority(rm_id))
    {
        scrCoopPushFullRoomStateNow();
    }
    return 1;
}

function scrCoopHandlePlayerRevivePacket(arg0, arg1)
{
    var buf = arg0;
    var bsize = arg1;
    var rescuer_pid = buffer_read(buf, buffer_u8);
    var target_pid = buffer_read(buf, buffer_u8);
    var rm_id = buffer_read(buf, buffer_s16);

    if (global.coop_mode == 1)
    {
        for (var c = 2; c <= 4; c += 1)
        {
            if (c != rescuer_pid && slot_active[c] && slot_tcp_sock[c] >= 0)
            {
                network_send_packet(slot_tcp_sock[c], buf, bsize);
            }
        }
    }

    if (target_pid >= 1 && target_pid <= 4)
    {
        objCoopManager.slot_dead[target_pid] = false;
    }
    if (target_pid == global.coop_local_pid)
    {
        if (variable_global_exists("coop_downed") && global.coop_downed)
        {
            scrCoopReviveLocalPlayer(0.5, false);
        }
    }
    else if (target_pid >= 1 && target_pid <= 4)
    {
        var av = objCoopManager.slot_avatar[target_pid];
        if (av != noone && av > 0 && instance_exists(av))
        {
            av.DEAD = 0;
        }
    }
    return 1;
}

function scrCoopHandlePartyWipePacket(arg0, arg1)
{
    var buf = arg0;
    var bsize = arg1;
    var s_pid = buffer_read(buf, buffer_u8);
    var rm_id = buffer_read(buf, buffer_s16);

    if (s_pid <= 0 || s_pid > 4 || s_pid == global.coop_local_pid)
    {
        return 0;
    }
    if (global.coop_mode == 1)
    {
        scrCoopRelayPacketToRoomPeers(s_pid, rm_id, buf, bsize);
    }

    if (!scrCoopIsInTitleScreen() && scrCoopGetActualRoom() == rm_id)
    {
        objCoopManager.wipe_freeze_timer = 240;
        scrCoopSilentClearBossForWipe();
        if (instance_exists(objBobo))
        {
            if (variable_global_exists("coop_downed") && global.coop_downed)
            {
                global.coop_downed = false;
                scrMusicEvent(0);
                if (!instance_exists(objDSreturntocheckpoint))
                {
                    var rtc2 = instance_create(objBobo.x, objBobo.y, objDSreturntocheckpoint);
                    with (rtc2) { alarmSet(0, 95); }
                    rtc2.dont_load_playtime = true;
                }
            }
            else if (objBobo.DEAD == 0)
            {
                global.coop_wiping = true;
                with (objBobo)
                {
                    visible = true;
                    scrBoboDead();
                }
            }
        }
    }
    return 1;
}

function scrCoopGetBossAggroTarget()
{
    if (!variable_instance_exists(id, "coop_aggro_inst") || !variable_instance_exists(id, "coop_aggro_timer") || !variable_instance_exists(id, "coop_aggro_frame"))
    {
        coop_aggro_inst = noone;
        coop_aggro_timer = 0;
        coop_aggro_frame = -1;
    }

    var my_rm = scrCoopGetActualRoom();
    var cands;
    var cnt = 0;

    if (instance_exists(objBobo))
    {
        var b_inst = instance_find(objBobo, 0);
        var local_dead = (b_inst.DEAD != 0 || !b_inst.visible || (variable_global_exists("coop_downed") && global.coop_downed));
        if (!local_dead)
        {
            cands[cnt] = b_inst;
            cnt += 1;
        }
    }

    if (variable_global_exists("coop_mode") && global.coop_mode != 0 && my_rm >= 0 && instance_exists(objCoopManager))
    {
        with (obj_remote_wum)
        {
            if (remote_active && remote_room == my_rm && DEAD == 0)
            {
                if (remote_pid >= 1 && remote_pid <= 4 && !objCoopManager.slot_dead[remote_pid])
                {
                    cands[cnt] = id;
                    cnt += 1;
                }
            }
        }
    }

    if (cnt <= 0)
    {
        if (instance_exists(objBobo))
        {
            return instance_find(objBobo, 0);
        }
        return id;
    }
    if (cnt == 1)
    {
        coop_aggro_inst = cands[0];
        return cands[0];
    }

    var cur_valid = false;
    for (var i = 0; i < cnt; i += 1)
    {
        if (cands[i] == coop_aggro_inst)
        {
            cur_valid = true;
            break;
        }
    }

    var cur_fp = variable_global_exists("frames_passed") ? global.frames_passed : current_time;
    if (coop_aggro_frame != cur_fp)
    {
        coop_aggro_frame = cur_fp;
        if (coop_aggro_timer > 0)
        {
            coop_aggro_timer -= 1;
        }
    }

    if (cur_valid && coop_aggro_timer > 0)
    {
        var cur_d = point_distance(x, y, coop_aggro_inst.x, coop_aggro_inst.y);
        if (coop_aggro_timer < 90 && cur_d > 96)
        {
            for (var i = 0; i < cnt; i += 1)
            {
                if (cands[i] != coop_aggro_inst)
                {
                    var od = point_distance(x, y, cands[i].x, cands[i].y);
                    if (od < (cur_d * 0.55))
                    {
                        coop_aggro_inst = cands[i];
                        coop_aggro_timer = irandom_range(135, 210);
                        return coop_aggro_inst;
                    }
                }
            }
        }
        return coop_aggro_inst;
    }

    var prev_inst = coop_aggro_inst;
    var chosen = cands[0];
    if (irandom(99) < 65)
    {
        var best_d = 999999;
        var found_other = false;
        for (var i = 0; i < cnt; i += 1)
        {
            var td = point_distance(x, y, cands[i].x, cands[i].y);
            if (cands[i] == prev_inst && cnt > 1)
            {
                td += 110;
            }
            if (!found_other || td < best_d)
            {
                found_other = true;
                best_d = td;
                chosen = cands[i];
            }
        }
    }
    else
    {
        chosen = cands[irandom(cnt - 1)];
    }

    coop_aggro_inst = chosen;
    coop_aggro_timer = irandom_range(135, 225);
    return chosen;
}

function scrCoopOnBossAuthorityStep()
{
    if (variable_instance_exists(id, "coop_was_puppet") && coop_was_puppet)
    {
        coop_was_puppet = false;
        if (object_index == objFishyboss)
        {
            if (variable_instance_exists(id, "coop_boss_net_vx") && variable_instance_exists(id, "coop_boss_net_vy"))
            {
                d_hspeed = coop_boss_net_vx;
                vsp = coop_boss_net_vy;
            }
            if (CheckAlarm(0) <= 0) { alarmSet(0, 25); }
            if (CheckAlarm(1) <= 0) { alarmSet(1, 10); }
        }
        else if (object_index == objBlendbjick)
        {
            if (variable_instance_exists(id, "coop_boss_net_vx") && variable_instance_exists(id, "coop_boss_net_vy"))
            {
                HSP = coop_boss_net_vx;
                VSP = coop_boss_net_vy;
            }
            if (CheckAlarm(0) <= 0) { alarmSet(0, 8); }
            if (M != 0 && CheckAlarm(1) <= 0 && CheckAlarm(2) <= 0) { alarmSet(1, 30); }
        }
        else if (object_index == objDustboss)
        {
            if (CheckAlarm(5) <= 0) { alarmSet(5, 30); }
        }
        else if (object_index == objKingCone)
        {
            if (CheckAlarm(0) <= 0) { alarmSet(0, 10); }
            if (ATK == -1 && CheckAlarm(5) <= 0) { alarmSet(5, 35); }
        }
        else if (object_index == objTLWF)
        {
            if (ANGRY && CheckAlarm(1) <= 0) { alarmSet(1, 25); }
        }
        else if (object_index == objChefnaquer)
        {
            if (CheckAlarm(4) <= 0 && CheckAlarm(5) <= 0) { alarmSet(5, 25); }
        }
    }

    var tgt = scrCoopGetBossAggroTarget();
    if (tgt != noone && instance_exists(tgt))
    {
        coop_tgt_inst = tgt;
        coop_tgt_x = tgt.x;
        coop_tgt_y = tgt.y;
        if (object_index == objChefnaquer || object_index == objSpierBlione)
        {
            TARGET = tgt;
        }
    }
    return 1;
}

function scrCoopBossTgtInst()
{
    if (variable_instance_exists(id, "coop_tgt_inst") && coop_tgt_inst != noone && instance_exists(coop_tgt_inst))
    {
        return coop_tgt_inst;
    }
    var tgt = scrCoopGetBossAggroTarget();
    if (tgt != noone && instance_exists(tgt))
    {
        coop_tgt_inst = tgt;
        coop_tgt_x = tgt.x;
        coop_tgt_y = tgt.y;
        return tgt;
    }
    return instance_exists(objBobo) ? instance_find(objBobo, 0) : id;
}

function scrCoopBossTgtX()
{
    var t = scrCoopBossTgtInst();
    return instance_exists(t) ? t.x : x;
}

function scrCoopBossTgtY()
{
    var t = scrCoopBossTgtInst();
    return instance_exists(t) ? t.y : y;
}

function scrCoopIsUniqueSingleWeapon(arg0)
{
    switch (arg0)
    {
        case 0:
        case 1:
        case 2:
        case 3:
        case 5:
        case 12:
        case 15:
        case 25:
        case 42:
        case 55:
        case 59:
        case 63:
        case 65:
        case 75:
        case 76:
        case 78:
        case 80:
        case 114:
        case 117:
        case 118:
        case 121:
        case 125:
        case 126:
        case 127:
        case 128:
        case 158:
        case 159:
        case 160:
        case 161:
        case 162:
        case 163:
        case 164:
        case 165:
        case 166:
        case 167:
        case 168:
        case 176:
        case 182:
            return true;
        default:
            return false;
    }
}

function scrCoopSpawnFishyBossLoot()
{
    if (variable_instance_exists(id, "coop_boss_loot_done") && coop_boss_loot_done)
    {
        return 0;
    }
    coop_boss_loot_done = true;

    // 仅对掉落物生成的 X 坐标限制在中央小岛安全区（远离左右 <50 / >room_width-50 的乌鸦边缘对话触发区，并防止落入两侧无底深水）
    var safe_min_x = 308;
    var safe_max_x = 404;
    if (room_width > 0 && room_width < 600)
    {
        safe_min_x = max(96, round(room_width * 0.38));
        safe_max_x = min(room_width - 96, round(room_width * 0.62));
    }
    var spawn_x = clamp(x, safe_min_x, safe_max_x);
    var mid_x = (safe_min_x + safe_max_x) * 0.5;
    var spawn_y = y - 28;
    if (room == rm_15_12)
    {
        spawn_y = min(y - 12, 336);
    }
    else if (room == rm_22_12)
    {
        spawn_y = min(y - 12, 392);
    }

    // 房间级单水桶限制 + 玩家单次获得幂等保护：场上已有水桶或本地背包已拥有水桶时，不再重复生成
    var bucket_exists = false;
    if (instance_exists(objWehaPickup))
    {
        with (objWehaPickup)
        {
            if (WEAPON == 2)
            {
                bucket_exists = true;
            }
        }
    }
    var already_owned = (scrCheckWehaID(2) >= 0);

    if (!bucket_exists && !already_owned)
    {
        gift = instance_create(spawn_x, spawn_y, objWehaPickup);
        gift.WEAPON = 2;
        gift.hsp = (spawn_x > mid_x) ? -1.2 : 1.2;
        gift.vsp = -5.5;
        if (!instance_exists(objDSmakeSureBoboGrabsItem))
        {
            instance_create(spawn_x, spawn_y, objDSmakeSureBoboGrabsItem);
        }
    }

    if (!instance_exists(objHpFull))
    {
        gift2 = instance_create(spawn_x, spawn_y, objHpFull);
        gift2.hsp = (spawn_x > mid_x) ? -1.8 : 1.8;
        gift2.vsp = -6.5;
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
    else if (b_obj > 0 && (b_obj == objDustboss || b_obj == objKingCone || b_obj == objTLWF || b_obj == objChefnaquer || b_obj == objVerminCreator) && instance_exists(b_obj))
    {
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
