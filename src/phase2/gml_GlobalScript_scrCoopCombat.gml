function scrCoopGetRawRoomAuthorityPid(arg0)
{
    var rm_id = arg0;
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0 || global.coop_local_pid <= 0 || rm_id < 0)
    {
        return 1;
    }
    var best_alive_pid = 0;
    var best_alive_seq = 2000000000;
    var found_alive = false;

    var best_any_pid = global.coop_local_pid;
    var best_any_seq = 2000000000;
    var found_any = false;

    with (objCoopManager)
    {
        for (var i = 1; i <= 4; i += 1)
        {
            if (slot_active[i] && slot_room[i] == rm_id)
            {
                var s = slot_room_seq[i];
                if (s <= 0)
                {
                    s = 1000000000 + i;
                }
                if (!found_any || s < best_any_seq || (s == best_any_seq && i < best_any_pid))
                {
                    found_any = true;
                    best_any_seq = s;
                    best_any_pid = i;
                }
                var is_dead = slot_dead[i];
                if (i == global.coop_local_pid)
                {
                    is_dead = ((variable_global_exists("coop_downed") && global.coop_downed) || (instance_exists(objBobo) && objBobo.DEAD != 0));
                    slot_dead[i] = is_dead;
                }
                if (!is_dead)
                {
                    if (!found_alive || s < best_alive_seq || (s == best_alive_seq && i < best_alive_pid))
                    {
                        found_alive = true;
                        best_alive_seq = s;
                        best_alive_pid = i;
                    }
                }
            }
        }
    }
    if (found_alive && best_alive_pid > 0)
    {
        return best_alive_pid;
    }
    return best_any_pid;
}

function scrCoopGetRoomAuthorityPid(arg0)
{
    var rm_id = arg0;
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0 || global.coop_local_pid <= 0 || rm_id < 0)
    {
        return 1;
    }
    if (rm_id == rm_8_205 || rm_id == rm_9_13 || rm_id == rm_11_8 || rm_id == rm_13_12 || rm_id == rm_15_12 || rm_id == rm_18_9 || rm_id == rm_19_12 || rm_id == rm_2_12 || rm_id == rm_24_399 || rm_id == rm_18_404 || rm_id == rm_42_402 || rm_id == rm_44_395 || rm_id == rm_45_398 || rm_id == rm_43_394 || rm_id == rm_39_402 || rm_id == rm_1002_8)
    {
        return scrCoopGetBossAuthorityPid(rm_id);
    }
    return scrCoopGetRawRoomAuthorityPid(rm_id);
}

function scrCoopAmIRoomAuthority(arg0)
{
    var rm_id = arg0;
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0 || global.coop_local_pid <= 0 || rm_id < 0)
    {
        return true;
    }
    return (scrCoopGetRoomAuthorityPid(rm_id) == global.coop_local_pid);
}

function scrCoopGetBossAuthorityPid(arg0)
{
    var rm_id = arg0;
    var _v2_owner = scrCoopBossKernelTryGetAuthorityPid(rm_id);
    if (_v2_owner > 0)
    {
        return _v2_owner;
    }
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0 || global.coop_local_pid <= 0 || rm_id < 0)
    {
        return 1;
    }
    var local_in_boss = scrCoopIsLocalInActiveBossFight();
    var local_elig = (local_in_boss || scrCoopIsLocalBossPrereqMet(rm_id, 0));

    var act_alive_pid = 0;
    var act_alive_seq = 2000000000;
    var found_act_alive = false;

    var act_any_pid = 0;
    var act_any_seq = 2000000000;
    var found_act_any = false;

    var best_alive_pid = 0;
    var best_alive_seq = 2000000000;
    var found_alive = false;

    var best_any_pid = 0;
    var best_any_seq = 2000000000;
    var found_any = false;

    with (objCoopManager)
    {
        for (var i = 1; i <= 4; i += 1)
        {
            if (slot_active[i] && slot_room[i] == rm_id)
            {
                var in_boss = (i == global.coop_local_pid) ? local_in_boss : slot_in_boss[i];
                var elig = (i == global.coop_local_pid) ? local_elig : (in_boss || slot_boss_ready[i]);
                var s = slot_room_seq[i];
                if (s <= 0)
                {
                    s = 1000000000 + i;
                }
                var is_dead = slot_dead[i];
                if (i == global.coop_local_pid)
                {
                    is_dead = ((variable_global_exists("coop_downed") && global.coop_downed) || (instance_exists(objBobo) && objBobo.DEAD != 0));
                    slot_dead[i] = is_dead;
                }
                if (in_boss)
                {
                    if (!found_act_any || s < act_any_seq || (s == act_any_seq && i < act_any_pid))
                    {
                        found_act_any = true;
                        act_any_seq = s;
                        act_any_pid = i;
                    }
                    if (!is_dead)
                    {
                        if (!found_act_alive || s < act_alive_seq || (s == act_alive_seq && i < act_alive_pid))
                        {
                            found_act_alive = true;
                            act_alive_seq = s;
                            act_alive_pid = i;
                        }
                    }
                }
                if (elig)
                {
                    if (!found_any || s < best_any_seq || (s == best_any_seq && i < best_any_pid))
                    {
                        found_any = true;
                        best_any_seq = s;
                        best_any_pid = i;
                    }
                    if (!is_dead)
                    {
                        if (!found_alive || s < best_alive_seq || (s == best_alive_seq && i < best_alive_pid))
                        {
                            found_alive = true;
                            best_alive_seq = s;
                            best_alive_pid = i;
                        }
                    }
                }
            }
        }
    }
    if (found_act_alive && act_alive_pid > 0)
    {
        return act_alive_pid;
    }
    if (found_act_any && act_any_pid > 0)
    {
        return act_any_pid;
    }
    if (found_alive && best_alive_pid > 0)
    {
        return best_alive_pid;
    }
    if (found_any && best_any_pid > 0)
    {
        return best_any_pid;
    }
    return scrCoopGetRawRoomAuthorityPid(rm_id);
}

function scrCoopAmIBossAuthority(arg0)
{
    var rm_id = arg0;
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0 || global.coop_local_pid <= 0 || rm_id < 0)
    {
        return true;
    }
    return (scrCoopGetBossAuthorityPid(rm_id) == global.coop_local_pid);
}

function scrCoopGetBossHpMultiplier()
{
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0)
    {
        return 1.0;
    }
    var mode = global.coop_boss_scale_mode;
    if (global.coop_mode == 2 && instance_exists(objCoopManager))
    {
        mode = objCoopManager.host_boss_scale_mode;
    }
    if (mode <= 0)
    {
        return 1.0;
    }
    var my_rm = scrCoopGetActualRoom();
    var pcount = 0;
    if (instance_exists(objCoopManager) && my_rm >= 0)
    {
        var local_elig = (scrCoopIsLocalInActiveBossFight() || scrCoopIsLocalBossPrereqMet(my_rm, 0));
        with (objCoopManager)
        {
            for (var i = 1; i <= 4; i += 1)
            {
                if (slot_active[i])
                {
                    if (i == global.coop_local_pid)
                    {
                        if (local_elig) { pcount += 1; }
                    }
                    else if (slot_room[i] == my_rm && !slot_in_boss[i] && !slot_boss_ready[i])
                    {
                        // 同房但尚未满足该 Boss 前置剧情的玩家不计入该 Boss 血量倍率
                    }
                    else
                    {
                        pcount += 1;
                    }
                }
            }
        }
    }
    else
    {
        pcount = scrCoopOnlineCount();
    }
    if (pcount <= 1)
    {
        return 1.0;
    }
    if (mode == 2)
    {
        return 1.0 + (1.0 * (pcount - 1));
    }
    return 1.0 + (0.5 * (pcount - 1));
}

function scrCoopEnsureAtkDummy()
{
    with (objCoopManager)
    {
        if (atk_dummy != noone && atk_dummy > 0 && instance_exists(atk_dummy))
        {
            atk_dummy.coop_is_remote = true;
            atk_dummy.coop_is_dummy = true;
            return atk_dummy;
        }
        var dm = instance_create_depth(-99999, -99999, 0, obj_coop_atk_dummy);
        dm.coop_is_remote = true;
        dm.coop_is_dummy = true;
        atk_dummy = dm;
        return dm;
    }
    return noone;
}

function scrCoopSendProjectile(arg0, arg1, arg2, arg3, arg4, arg5, arg6, arg7, arg8, arg9)
{
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0)
    {
        return 0;
    }
    if (scrCoopSameRoomCount() <= 0)
    {
        return 0;
    }
    var ptype = arg0;
    var px = arg1;
    var py = arg2;
    var vx = arg3;
    var vy = arg4;
    var grav = arg5;
    var blend = round(arg6);
    var spr = clamp(round(arg7), 0, 65000);
    var scl = arg8;
    var flags = clamp(round(arg9), 0, 255);
    var my_rm = scrCoopGetActualRoom();
    if (my_rm < 0)
    {
        return 0;
    }

    with (objCoopManager)
    {
        buffer_seek(tx_buf, buffer_seek_start, 0);
        buffer_write(tx_buf, buffer_u16, 22352);
        buffer_write(tx_buf, buffer_u8, 20);
        buffer_write(tx_buf, buffer_u8, global.coop_local_pid);
        buffer_write(tx_buf, buffer_s16, my_rm);
        buffer_write(tx_buf, buffer_u8, ptype);
        buffer_write(tx_buf, buffer_f32, px);
        buffer_write(tx_buf, buffer_f32, py);
        buffer_write(tx_buf, buffer_f32, vx);
        buffer_write(tx_buf, buffer_f32, vy);
        buffer_write(tx_buf, buffer_f32, grav);
        buffer_write(tx_buf, buffer_u32, blend);
        buffer_write(tx_buf, buffer_u16, spr);
        buffer_write(tx_buf, buffer_f32, scl);
        buffer_write(tx_buf, buffer_u8, flags);
        scrCoopSendTxBufToRoomPeers(my_rm, false);
    }
    return 1;
}

function scrCoopRelayPacketToRoomPeers(arg0, arg1, arg2, arg3)
{
    var sender_pid = arg0;
    var rm_id = arg1;
    var buf = arg2;
    var sz = arg3;
    with (objCoopManager)
    {
        if (global.coop_mode != 1)
        {
            exit;
        }
        for (var c = 2; c <= 4; c += 1)
        {
            if (c != sender_pid && slot_active[c] && slot_tcp_sock[c] >= 0 && slot_room[c] == rm_id)
            {
                network_send_packet(slot_tcp_sock[c], buf, sz);
            }
        }
    }
}

function scrCoopSpawnRemoteProjectile(arg0, arg1, arg2, arg3, arg4, arg5, arg6, arg7, arg8, arg9, arg10, arg11)
{
    var sender_pid = arg0;
    var rm_id = arg1;
    var ptype = arg2;
    var px = arg3;
    var py = arg4;
    var vx = arg5;
    var vy = arg6;
    var grav = arg7;
    var blend = arg8;
    var spr = arg9;
    var scl = arg10;
    var flags = arg11;

    if (sender_pid == global.coop_local_pid)
    {
        return 0;
    }
    if (scrCoopIsInTitleScreen() || scrCoopIsGameFrozenByPause())
    {
        return 0;
    }
    if (scrCoopGetActualRoom() != rm_id)
    {
        return 0;
    }

    var shooter_av = noone;
    if (instance_exists(objCoopManager) && sender_pid >= 1 && sender_pid <= 4)
    {
        shooter_av = objCoopManager.slot_avatar[sender_pid];
        if (shooter_av != noone && shooter_av > 0 && instance_exists(shooter_av))
        {
            shooter_av.img[4] = 4;
        }
    }

    var p_depth = 0;
    if (instance_exists(objBobo))
    {
        p_depth = objBobo.depth - 1;
    }

    var inst = noone;
    if (ptype == 1 || ptype == 4)
    {
        var obj_to_make = (ptype == 4) ? objBoboShockball : objBoboGumball;
        inst = instance_create_depth(px, py, p_depth, obj_to_make);
        if (instance_exists(inst))
        {
            inst.coop_is_remote = true;
            inst.Xspd = vx;
            inst.Yspd = vy;
            inst.cGRAV = grav;
            inst.image_blend = blend;
            if (spr > 0 && sprite_exists(spr))
            {
                inst.sprite_index = spr;
            }
            inst.image_xscale = scl;
            inst.image_yscale = abs(scl);
            inst.fire = (flags & 1) ? true : false;
            inst.glow = (flags & 2) ? true : false;
            inst.in_water = (flags & 4) ? true : false;
            inst.dmg = 0;
            inst.Hp = 1;
        }
        var mf = instance_create_depth(px, py, p_depth - 1, objGumballFire);
        if (instance_exists(mf))
        {
            if (ptype == 4)
            {
                mf.image_blend = c_aqua;
            }
        }
        scrSound(13);
    }
    else if (ptype == 2)
    {
        inst = instance_create_depth(px, py, p_depth, objBoboBazGumball);
        if (instance_exists(inst))
        {
            inst.coop_is_remote = true;
            inst.Xspd = vx;
            inst.Yspd = vy;
            inst.cGRAV = grav;
            inst.image_blend = blend;
            if (spr > 0 && sprite_exists(spr))
            {
                inst.sprite_index = spr;
            }
            inst.image_xscale = scl;
            inst.image_yscale = abs(scl);
            inst.fire = (flags & 1) ? true : false;
            inst.glow = (flags & 2) ? true : false;
            inst.in_water = (flags & 4) ? true : false;
            inst.cluster = (flags >> 4) & 15;
            inst.dmg = 0;
            inst.Hp = 1;
        }
        instance_create_depth(px, py, p_depth - 1, objGumballFire);
        scrSound(13);
    }
    else if (ptype == 3)
    {
        inst = instance_create_depth(px, py, p_depth, objBoboBluswaterShot3);
        if (instance_exists(inst))
        {
            inst.coop_is_remote = true;
            inst.Xspd = vx;
            inst.Yspd = vy;
            inst.cGRAV = grav;
            inst.image_blend = blend;
            if (spr > 0 && sprite_exists(spr))
            {
                inst.sprite_index = spr;
            }
            inst.image_xscale = scl;
            inst.image_yscale = abs(scl);
            inst.visible = true;
            inst.dmg = 0;
        }
    }
    else if (ptype == 5)
    {
        inst = instance_create_depth(px, py, p_depth, objBoboKrantShot);
        if (instance_exists(inst))
        {
            inst.coop_is_remote = true;
            inst.Tx = vx;
            inst.Ty = vy;
            inst.image_blend = blend;
            inst.dmg = 0;
        }
        scrSound(13);
    }
    else if (ptype == 6)
    {
        inst = instance_create_depth(px, py, p_depth, objBoboPopoATK);
        if (instance_exists(inst))
        {
            inst.coop_is_remote = true;
            inst.alarm[0] = -1;
            inst.image_angle = vx;
            inst.dmg = 0;
            if (shooter_av != noone && shooter_av > 0 && instance_exists(shooter_av))
            {
                inst.BOBO = shooter_av;
            }
        }
    }
    else if (ptype == 7)
    {
        inst = instance_create_depth(px, py, p_depth, objBoboTrap1);
        if (instance_exists(inst))
        {
            inst.coop_is_remote = true;
            inst.vsp = vy;
            inst.dmg = 0;
        }
    }
    if (inst != noone && instance_exists(inst) && instance_exists(objCoopManager) && sender_pid >= 1 && sender_pid <= 4)
    {
        if (!objCoopManager.slot_in_boss[sender_pid] && !objCoopManager.slot_boss_ready[sender_pid])
        {
            inst.coop_out_of_boss_phase = true;
        }
    }
    return 1;
}

function scrCoopIsBossInstance(arg0)
{
    var inst = arg0;
    if (inst <= 0 || !instance_exists(inst))
    {
        return false;
    }
    var res = false;
    with (inst)
    {
        if (is_boss() || scrBossID(object_index) != 99 || object_index == objBramFight || object_index == objBlafknoft || object_index == objMurk || object_index == objHarft || object_index == objSlabFnakkerBoss || object_index == objAllFnakkersAreAMiniBossController || object_index == objBankkrentDefinitiveController)
        {
            res = true;
        }
    }
    return res;
}

function scrCoopAllowLocalHitOnTarget(arg0, arg1)
{
    var target = arg0;
    var bullet = arg1;
    if (bullet <= 0 || !instance_exists(bullet))
    {
        return true;
    }
    if (bullet.object_index == obj_coop_atk_dummy || (variable_instance_exists(bullet, "coop_is_dummy") && bullet.coop_is_dummy))
    {
        bullet.x = -99999;
        bullet.y = -99999;
        return false;
    }
    if (variable_instance_exists(bullet, "coop_out_of_boss_phase") && bullet.coop_out_of_boss_phase && scrCoopIsBossInstance(target))
    {
        return false;
    }
    if (variable_instance_exists(bullet, "coop_is_remote") && bullet.coop_is_remote)
    {
        with (bullet)
        {
            plop = 1;
            instance_destroy();
        }
        return false;
    }
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0 || target <= 0 || !instance_exists(target))
    {
        return true;
    }
    if (!scrCoopIsBossInstance(target))
    {
        return true;
    }

    var my_rm = scrCoopGetActualRoom();
    if (!scrCoopIsLocalBossPrereqMet(my_rm, target.object_index))
    {
        return false;
    }

    var is_proj = object_is_ancestor(bullet.object_index, parBoboAtkProjectile);
    if (is_proj)
    {
        if (variable_instance_exists(bullet, "coop_hit_boss_id") && bullet.coop_hit_boss_id == target.id)
        {
            with (bullet)
            {
                plop = 1;
                instance_destroy();
            }
            return false;
        }
        bullet.coop_hit_boss_id = target.id;
    }
    else if (bullet.object_index != objDSboboAtkAllEnemiesOnce && bullet.object_index != objBoboShockspike && bullet.object_index != objBoboTrap1)
    {
        if (variable_instance_exists(target, "coop_nonproj_hit_ms") && (current_time - target.coop_nonproj_hit_ms) < 85)
        {
            return false;
        }
        target.coop_nonproj_hit_ms = current_time;
    }

    var is_pup = false;
    with (target)
    {
        if (object_index == objBKrock && instance_exists(objBlafknoft))
        {
            with (objBlafknoft) { is_pup = scrCoopIsBossPuppet(); }
        }
        else if (object_index == objMurkMask && instance_exists(objMurk))
        {
            with (objMurk) { is_pup = scrCoopIsBossPuppet(); }
        }
        else
        {
            is_pup = scrCoopIsBossPuppet();
        }
    }
    if (is_pup)
    {
        if (!variable_instance_exists(target, "coop_pup_win_ms") || (current_time - target.coop_pup_win_ms) > 50)
        {
            target.coop_pup_win_ms = current_time;
            target.coop_pup_win_cnt = 0;
        }
        if (bullet.object_index != objBoboGumball && bullet.object_index != objDSboboAtkAllEnemiesOnce)
        {
            if (variable_instance_exists(target, "coop_pup_last_ms") && (current_time - target.coop_pup_last_ms) < 22 && target.coop_pup_last_bobj == bullet.object_index)
            {
                if (is_proj)
                {
                    with (bullet)
                    {
                        plop = 1;
                        instance_destroy();
                    }
                }
                return false;
            }
        }
        if (target.coop_pup_win_cnt >= 6)
        {
            if (is_proj)
            {
                with (bullet)
                {
                    plop = 1;
                    instance_destroy();
                }
            }
            return false;
        }
        target.coop_pup_win_cnt += 1;
        target.coop_pup_last_ms = current_time;
        target.coop_pup_last_bobj = bullet.object_index;
    }
    return true;
}

function scrCoopOnLocalEnemyDamaged(arg0, arg1, arg2, arg3, arg4)
{
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0)
    {
        return 0;
    }
    if (variable_global_exists("coop_applying_remote_dmg") && global.coop_applying_remote_dmg)
    {
        return 0;
    }
    if (scrCoopSameRoomCount() <= 0)
    {
        return 0;
    }

    var target = arg0;
    var bullet = arg1;
    var dmg_val = clamp(round(arg2), 1, 65000);
    var hx = arg3;
    var hy = arg4;
    if (target <= 0 || !instance_exists(target))
    {
        return 0;
    }
    if (bullet > 0 && instance_exists(bullet))
    {
        if (bullet.object_index == obj_coop_atk_dummy || (variable_instance_exists(bullet, "coop_is_dummy") && bullet.coop_is_dummy) || (variable_instance_exists(bullet, "coop_is_remote") && bullet.coop_is_remote))
        {
            return 0;
        }
    }

    var my_rm = scrCoopGetActualRoom();
    if (my_rm < 0)
    {
        return 0;
    }

    var hcol = 16777215;
    if (bullet > 0 && instance_exists(bullet))
    {
        hcol = round(bullet.image_blend);
    }

    var obj_idx = target.object_index;
    var tx = target.x;
    var ty = target.y;
    if (!variable_instance_exists(target, "Hp"))
    {
        return 0;
    }
    var post_hp1 = target.Hp[1];
    var post_hp2 = target.Hp[2];
    var boss_flag = scrCoopIsBossInstance(target) ? 1 : 0;
    if (my_rm == rm_18_9 && !scrCoopIsLocalBossPrereqMet(rm_18_9, objSpierBlione))
    {
        return 0;
    }
    if (boss_flag == 1)
    {
        if (!scrCoopIsLocalBossPrereqMet(my_rm, obj_idx))
        {
            return 0;
        }
        if (bullet > 0 && instance_exists(bullet) && object_is_ancestor(bullet.object_index, parBoboAtkProjectile))
        {
            if (variable_instance_exists(bullet, "coop_sent_boss_dmg_id") && bullet.coop_sent_boss_dmg_id == target.id)
            {
                return 0;
            }
            bullet.coop_sent_boss_dmg_id = target.id;
        }
    }

    with (objCoopManager)
    {
        buffer_seek(tx_buf, buffer_seek_start, 0);
        buffer_write(tx_buf, buffer_u16, 22352);
        buffer_write(tx_buf, buffer_u8, 21);
        buffer_write(tx_buf, buffer_u8, global.coop_local_pid);
        buffer_write(tx_buf, buffer_s16, my_rm);
        buffer_write(tx_buf, buffer_u16, obj_idx);
        buffer_write(tx_buf, buffer_f32, tx);
        buffer_write(tx_buf, buffer_f32, ty);
        buffer_write(tx_buf, buffer_u16, dmg_val);
        buffer_write(tx_buf, buffer_f32, post_hp1);
        buffer_write(tx_buf, buffer_f32, post_hp2);
        buffer_write(tx_buf, buffer_u8, boss_flag);
        buffer_write(tx_buf, buffer_f32, hx);
        buffer_write(tx_buf, buffer_f32, hy);
        buffer_write(tx_buf, buffer_u32, hcol);
        scrCoopSendTxBufToRoomPeers(my_rm, boss_flag != 0);
    }
    return 1;
}

function scrCoopApplyRemoteEnemyDamage(arg0, arg1, arg2, arg3, arg4, arg5, arg6, arg7, arg8, arg9, arg10, arg11)
{
    var sender_pid = arg0;
    var rm_id = arg1;
    var obj_idx = arg2;
    var tx = arg3;
    var ty = arg4;
    var dmg_val = arg5;
    var post_hp1 = arg6;
    var post_hp2 = arg7;
    var boss_flag = arg8;
    var hx = arg9;
    var hy = arg10;
    var hcol = arg11;

    if (boss_flag != 0)
    {
        var _kb_dkind = scrCoopBossResolveKindByObject(rm_id, obj_idx);
        if (scrCoopBossIsKindV2(_kb_dkind))
        {
            return scrCoopBossKernelHandleRemoteDamage(_kb_dkind, sender_pid, rm_id, obj_idx, tx, ty, dmg_val, post_hp1, post_hp2, hx, hy, hcol);
        }
    }

    if (sender_pid == global.coop_local_pid)
    {
        return 0;
    }
    if (scrCoopIsInTitleScreen() || scrCoopGetActualRoom() != rm_id || scrCoopIsWipeFrozen())
    {
        return 0;
    }
    if (obj_idx <= 0 || !object_exists(obj_idx))
    {
        return 0;
    }
    if (!instance_exists(objBossHP) && scrCoopIsLocalInDialogueOrCutscene())
    {
        return 0;
    }
    if (rm_id == rm_18_9)
    {
        if (!scrCoopIsLocalBossPrereqMet(rm_18_9, objSpierBlione))
        {
            return 0;
        }
        if (instance_exists(objCoopManager) && sender_pid >= 1 && sender_pid <= 4 && !objCoopManager.slot_in_boss[sender_pid] && !objCoopManager.slot_boss_ready[sender_pid])
        {
            return 0;
        }
    }
    if (boss_flag)
    {
        if (!scrCoopIsLocalBossPrereqMet(rm_id, obj_idx))
        {
            return 0;
        }
        if (instance_exists(objCoopManager) && sender_pid >= 1 && sender_pid <= 4)
        {
            if (!objCoopManager.slot_in_boss[sender_pid] && !objCoopManager.slot_boss_ready[sender_pid])
            {
                return 0;
            }
        }
    }

    var best_inst = noone;
    var best_dist = 999999;
    with (obj_idx)
    {
        if (object_index == obj_idx)
        {
            var d = point_distance(x, y, tx, ty);
            if (d < best_dist)
            {
                best_dist = d;
                best_inst = id;
            }
        }
    }

    if (best_inst == noone)
    {
        return 0;
    }
    var _gang_unique = (instance_exists(objAllFnakkersAreAMiniBossController) && scrCoopIsNamedGangFnakObj(obj_idx));
    if (!boss_flag && !_gang_unique && best_dist > 280)
    {
        return 0;
    }
    if (boss_flag && instance_exists(best_inst))
    {
        if (!variable_instance_exists(best_inst, "coop_rx_hit_win_ms") || (current_time - best_inst.coop_rx_hit_win_ms) > 50)
        {
            best_inst.coop_rx_hit_win_ms = current_time;
            best_inst.coop_rx_hit_win_cnt = 0;
        }
        if (best_inst.coop_rx_hit_win_cnt >= 6)
        {
            return 0;
        }
        best_inst.coop_rx_hit_win_cnt += 1;
    }

    var dummy = scrCoopEnsureAtkDummy();
    if (dummy == noone || !instance_exists(dummy))
    {
        return 0;
    }
    if (best_inst.object_index == objBankkrentBossController && (!variable_instance_exists(best_inst, "Hp") || best_inst.STAGE < 1) && post_hp2 > 0)
    {
        scrCoopWakeUpBankkrentPhase1(max(1, post_hp1 + dmg_val), post_hp2);
    }
    else if (best_inst.object_index == objBankkrentDefinitiveController && !best_inst.ACTIVE && !best_inst.final_cutscene && post_hp2 > 0)
    {
        scrCoopWakeUpBankkrentPhase2(max(1, post_hp1 + dmg_val), post_hp2);
    }
    if (best_inst.object_index == objHarft)
    {
        with (best_inst)
        {
            if (variable_instance_exists(id, "hp") && ATTACK < 99)
            {
                var _hdmg = scrDmg(choose(1, 2, 3), 0, hx, hy);
                _hdmg.COLOR = image_blend;
                hp -= max(1, dmg_val);
                Hp[1] = max(0, hp);
                if (CheckAlarm(10) < 120)
                {
                    alarmSet(10, alarm[10] + 10);
                }
                if (hp <= 0 && scrCoopAmIBossAuthority(rm_id))
                {
                    sprite_index = sprHarft_laugh;
                    attack_order_at = 9999;
                    TALKING = false;
                    ani = 0;
                    hp = 0;
                    Hp[1] = 0;
                    prog = 0;
                    ATTACK = 99;
                    x = centerx;
                    y = centery;
                    M = 0;
                    scrCoopSendBossSnapshotNow(true, 1);
                }
            }
        }
        return 1;
    }
    if (!variable_instance_exists(best_inst, "Hp"))
    {
        return 0;
    }
    var _pre_hit_hp1 = best_inst.Hp[1];
    var _is_sewer_vermin = (best_inst.object_index == parSewerVermin || object_is_ancestor(best_inst.object_index, parSewerVermin));
    var _is_bulga_hit = (best_inst.object_index == objBulga || best_inst.object_index == objBulgaSelfdestruct);
    dummy.coop_is_remote = true;
    dummy.coop_is_dummy = true;
    dummy.x = hx;
    dummy.y = hy;
    dummy.image_blend = hcol;
    dummy.dmg = dmg_val;
    dummy.hspeed = (tx >= hx) ? 2 : -2;

    global.coop_applying_remote_dmg = true;
    with (best_inst)
    {
        if (post_hp2 > Hp[2])
        {
            Hp[2] = post_hp2;
        }
        scrEnemyGotHit(id, dummy, 1, hx, hy, dmg_val, true);
    }
    if (instance_exists(dummy))
    {
        dummy.x = -99999;
        dummy.y = -99999;
    }
    if (_is_sewer_vermin && instance_exists(objVerminCreator) && scrCoopAmIBossAuthority(rm_id))
    {
        var _post_vhp1 = instance_exists(best_inst) ? max(0, best_inst.Hp[1]) : 0;
        var _dif_vhp = max(0, _pre_hit_hp1 - _post_vhp1);
        if (_dif_vhp > 0)
        {
            objVerminCreator.Hp[1] = max(0, objVerminCreator.Hp[1] - _dif_vhp);
            with (objVerminCreator)
            {
                if (instance_exists(objBossHP))
                {
                    scrBossHPupdate();
                }
                scrCoopSendBossHpSyncNow(id);
            }
            if (_is_bulga_hit && instance_exists(best_inst))
            {
                best_inst.Hp[1] = objVerminCreator.Hp[1];
                if (best_inst.Hp[1] <= 0)
                {
                    with (best_inst)
                    {
                        scrEnemyDie();
                    }
                }
            }
        }
    }
    if (instance_exists(best_inst))
    {
        with (best_inst)
        {
            if (object_index == objBramFight)
            {
                scrWumHurt(0, 3, 5, dmg_val, false);
                if (instance_exists(objBossHP))
                {
                    scrBossHPupdate();
                }
            }
            else if (object_index == objBKrock)
            {
                instance_create(hx, hy, objBKrockBreak);
                var _bk_is_pup = false;
                if (instance_exists(objBlafknoft))
                {
                    with (objBlafknoft)
                    {
                        _bk_is_pup = scrCoopIsBossPuppet();
                    }
                }
                if (_bk_is_pup)
                {
                    if (Hp[1] < 0 && (!instance_exists(objBlafknoft) || !objBlafknoft.readyforEND))
                    {
                        Hp[1] = 0;
                    }
                    image_index = clamp(round((1 - (Hp[1] / max(1, Hp[2]))) * 4), 0, 4);
                    AngShake2 = 2;
                }
                else
                {
                    scrBKhpDown();
                }
                if (instance_exists(objBossHP))
                {
                    scrBossHPupdate();
                }
            }
            else if (object_index == objBankkrentDefinitivePhase1Controller || object_index == objBankkrentDefinitiveController)
            {
                if (instance_exists(objBankkrent))
                {
                    if (!irandom(3))
                    {
                        if (hx > (objBankkrent.x - 25))
                        {
                            with (objBankkrent)
                            {
                                EyeHitRight = 2;
                                scrParticle(LEFT_EYE_X + (SCALE * 14), LEFT_EYE_Y + (SCALE * 4), 61, 5);
                                scrWaterUps(1, 14529691);
                            }
                        }
                        else
                        {
                            with (objBankkrent)
                            {
                                EyeHitLeft = 2;
                                scrParticle(RIGHT_EYE_X - (SCALE * 17), RIGHT_EYE_Y + (SCALE * 8), 61, 5);
                                scrWaterUps(1, 14529691);
                            }
                        }
                    }
                    with (objBankkrent)
                    {
                        var _tranwi = random(0.25);
                        if (FlashRed < _tranwi)
                        {
                            FlashRed = _tranwi;
                        }
                    }
                }
                if (instance_exists(objBossHP))
                {
                    scrBossHPupdate();
                }
                if (object_index == objBankkrentDefinitivePhase1Controller)
                {
                    if (Hp[1] <= 0)
                    {
                        if (scrCoopAmIBossAuthority(rm_id))
                        {
                            global.coop_applying_remote_dmg = false;
                            scrCoopFinalizeBankkrentPhase1();
                            return 1;
                        }
                        else
                        {
                            Hp[1] = 0;
                            if (instance_exists(objBossHP)) { scrBossHPupdate(); }
                        }
                    }
                    else if ((_pre_hit_hp1 > (0.8 * Hp[2]) && Hp[1] <= (0.8 * Hp[2])) || (_pre_hit_hp1 > (0.6 * Hp[2]) && Hp[1] <= (0.6 * Hp[2])) || (_pre_hit_hp1 > (0.4 * Hp[2]) && Hp[1] <= (0.4 * Hp[2])) || (_pre_hit_hp1 > (0.2 * Hp[2]) && Hp[1] <= (0.2 * Hp[2])))
                    {
                        repeat (HEAL_bonus_bar)
                        {
                            instance_create(x, y, objHp1);
                        }
                        scrSoundSpec(378);
                        scrWaterUps(20, 8388736);
                        scrShakeScreen(15);
                        if (instance_exists(objBankkrent))
                        {
                            with (objBankkrent)
                            {
                                FlashWhite = 2;
                                FlashRed = 2;
                                AniBlink = 3;
                            }
                        }
                    }
                }
                else
                {
                    if (Hp[1] <= 0)
                    {
                        if (scrCoopAmIBossAuthority(rm_id))
                        {
                            if (state != 10 && state != 11 && state != 12)
                            {
                                prog = 0;
                                progstate = 13;
                                state = 12;
                                Hp[1] = 1;
                                with (objMinikrentBash) { instance_destroy(); }
                                with (parEnemyProjectile) { instance_destroy(); }
                                if (instance_exists(objBossHP)) { scrBossHPupdate(); }
                                scrCoopSendBossSnapshotNow(true, 0);
                                scrCoopSendBossHpSyncNow(id);
                            }
                        }
                        else
                        {
                            Hp[1] = 1;
                            if (instance_exists(objBossHP)) { scrBossHPupdate(); }
                        }
                    }
                    else if ((_pre_hit_hp1 > (0.8 * Hp[2]) && Hp[1] <= (0.8 * Hp[2])) || (_pre_hit_hp1 > (0.6 * Hp[2]) && Hp[1] <= (0.6 * Hp[2])) || (_pre_hit_hp1 > (0.4 * Hp[2]) && Hp[1] <= (0.4 * Hp[2])) || (_pre_hit_hp1 > (0.2 * Hp[2]) && Hp[1] <= (0.2 * Hp[2])))
                    {
                        repeat (HEAL_bonus_bar)
                        {
                            instance_create(x, y, objHp1);
                        }
                        scrSoundSpec(378);
                        scrWaterUps(20, 8388736);
                        scrShakeScreen(15);
                        knockback_animation = 50;
                        if (instance_exists(objBankkrent))
                        {
                            with (objBankkrent)
                            {
                                FlashWhite = 2;
                                FlashRed = 2;
                                AniBlink = 3;
                            }
                        }
                    }
                }
            }
            else if (boss_flag && instance_exists(objBossHP) && object_index != objMiniBlendbjick)
            {
                scrBossHPupdate();
            }
        }
    }
    global.coop_applying_remote_dmg = false;
    return 1;
}

function scrCoopScaleVerminWaveMobHp(arg0)
{
    var base_hp2 = arg0;
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0)
    {
        return base_hp2;
    }
    if (instance_exists(objVerminCreator) && (object_index == parSewerVermin || object_is_ancestor(object_index, parSewerVermin)) && object_index != objBulga && object_index != objBulgaSelfdestruct)
    {
        var _vc_inst = instance_find(objVerminCreator, 0);
        var _v_mult = (instance_exists(_vc_inst) && variable_instance_exists(_vc_inst, "coop_applied_mult") && _vc_inst.coop_applied_mult > 1.01) ? _vc_inst.coop_applied_mult : scrCoopGetBossHpMultiplier();
        if (_v_mult > 1.01)
        {
            return max(1, round(base_hp2 * _v_mult));
        }
    }
    if ((object_index == objKnevisWaste || object_index == objKnevisTand) && (room == rm_18_404 || instance_exists(objKnevis)))
    {
        var _kn_inst = instance_find(objKnevis, 0);
        var _kn_mult = (instance_exists(_kn_inst) && variable_instance_exists(_kn_inst, "coop_applied_mult") && _kn_inst.coop_applied_mult > 1.01) ? _kn_inst.coop_applied_mult : scrCoopGetBossHpMultiplier();
        if (_kn_mult > 1.01)
        {
            return max(1, round(base_hp2 * _kn_mult));
        }
    }
    return base_hp2;
}

function scrCoopScaleSpierBlioneGuards(arg0)
{
    var _gmult = max(1.0, arg0);
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0 || room != rm_18_9 || !instance_exists(objBlione1))
    {
        return 0;
    }
    with (objBlione1)
    {
        if (object_index == objBlione1 && (!variable_instance_exists(id, "CONVERSATION") || CONVERSATION == ""))
        {
            if (!variable_instance_exists(id, "coop_guard_base_hp2") || coop_guard_base_hp2 <= 0)
            {
                coop_guard_base_hp2 = max(1, Hp[2]);
                coop_guard_mult = 1.0;
            }
            if (abs(coop_guard_mult - _gmult) > 0.05 && Hp[1] > 0)
            {
                var _g_ratio = clamp(Hp[1] / max(1, Hp[2]), 0.01, 1.0);
                Hp[2] = max(1, round(coop_guard_base_hp2 * _gmult));
                Hp[1] = clamp(round(Hp[2] * _g_ratio), 1, Hp[2]);
                coop_guard_mult = _gmult;
            }
        }
    }
    return 1;
}

function scrCoopScaleHarftHpTick()
{
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0 || !variable_instance_exists(id, "hp"))
    {
        return 0;
    }
    if ((variable_instance_exists(id, "ATTACK") && ATTACK >= 99) || (variable_instance_exists(id, "coop_harft_dying") && coop_harft_dying))
    {
        return 0;
    }
    if (!variable_instance_exists(id, "coop_base_harft_hp") || coop_base_harft_hp <= 0)
    {
        coop_base_harft_hp = max(1, hp);
        coop_applied_mult = 1.0;
        Hp[2] = coop_base_harft_hp;
        Hp[1] = max(0, hp);
    }
    var _hmult = max(1.0, scrCoopGetBossHpMultiplier());
    if (abs(coop_applied_mult - _hmult) > 0.05)
    {
        var _old_max = max(1, round(coop_base_harft_hp * coop_applied_mult));
        var _new_max = max(1, round(coop_base_harft_hp * _hmult));
        var _ratio = clamp(hp / _old_max, 0.01, 1.0);
        hp = clamp(round(_new_max * _ratio), 1, _new_max);
        coop_applied_mult = _hmult;
        Hp[2] = _new_max;
        Hp[1] = hp;
        scrCoopLog("[BOSS_HP_SCALE] Scaled objHarft base=" + string(coop_base_harft_hp) + " -> " + string(hp) + "/" + string(_new_max) + " (mult=" + string_format(_hmult, 1, 2) + "x)");
    }
    else
    {
        Hp[2] = max(1, round(coop_base_harft_hp * coop_applied_mult));
        Hp[1] = max(0, hp);
    }
    return 1;
}

function scrCoopApplyBossInitScaling(arg0, arg1, arg2)
{
    var raw_hp2 = arg0;
    var raw_hp1 = arg1;
    var raw_hp_extra = arg2;
    var _is_remote_init = (variable_global_exists("coop_force_spawning_boss") && global.coop_force_spawning_boss);
    var _bmult = scrCoopGetBossHpMultiplier();
    if (object_index == objKnevis)
    {
        var _kn_base_bmax = (variable_instance_exists(id, "coop_base_buik_max") && coop_base_buik_max > 0) ? coop_base_buik_max : max(1, ballen_in_mijn_buik_max);
        coop_base_buik_max = _kn_base_bmax;
        coop_base_hp2 = Hp[2];
        var _kn_eff = max(1.0, _bmult);
        coop_applied_mult = _kn_eff;
        ballen_in_mijn_buik_max = (_kn_eff > 1.01) ? max(1, round(_kn_base_bmax * _kn_eff)) : _kn_base_bmax;
        if (_kn_eff > 1.01)
        {
            scrCoopLog("[BOSS_HP_SCALE] Init scaled objKnevis stomach threshold base=" + string(_kn_base_bmax) + " -> " + string(ballen_in_mijn_buik_max) + " (segments=" + string(Hp[2]) + ", mult=" + string_format(_kn_eff, 1, 2) + "x)");
        }
        return raw_hp_extra;
    }
    if (_is_remote_init)
    {
        var _eff_m = max(1.0, _bmult);
        if (object_index == objSpierBlione && room == rm_18_9)
        {
            scrCoopScaleSpierBlioneGuards(_eff_m);
        }
        if (object_index == objAllFnakkersAreAMiniBossController && variable_instance_exists(id, "TOTAL_FNAKKERS") && _eff_m > 1.01)
        {
            var _rsum_fnak = 0;
            for (var _rfi = 0; _rfi <= TOTAL_FNAKKERS; _rfi += 1)
            {
                if (instance_exists(fnak[_rfi]))
                {
                    if (!variable_instance_exists(fnak[_rfi], "coop_hp_scaled") || !fnak[_rfi].coop_hp_scaled)
                    {
                        fnak[_rfi].Hp[2] = max(1, round(fnak[_rfi].Hp[2] * _eff_m));
                        fnak[_rfi].Hp[1] = max(1, round(fnak[_rfi].Hp[1] * _eff_m));
                        fnak[_rfi].coop_hp_scaled = true;
                    }
                    fnakHap[_rfi] = fnak[_rfi].Hp[1];
                    _rsum_fnak += fnak[_rfi].Hp[1];
                }
            }
            if (_rsum_fnak > 0)
            {
                Hp[2] = _rsum_fnak;
                Hp[1] = _rsum_fnak;
            }
        }
        coop_base_hp2 = max(1, round(Hp[2] / _eff_m));
        coop_applied_mult = _eff_m;
        return raw_hp_extra;
    }

    var _already_scaled = (variable_instance_exists(id, "coop_base_hp2") && coop_base_hp2 > 0);
    var _base_max = _already_scaled ? max(1, coop_base_hp2) : max(1, Hp[2]);
    var _cur_max = max(1, Hp[2]);
    var _cur_dmg = clamp(_cur_max - Hp[1], 0, max(0, _cur_max - 1));
    var _target_max = (_bmult > 1.01) ? max(1, round(_base_max * _bmult)) : _base_max;
    var _pre_dmg = _already_scaled ? clamp(round(_cur_dmg * (_target_max / _cur_max)), 0, max(0, _target_max - 1)) : clamp(_base_max - Hp[1], 0, max(0, _base_max - 1));
    coop_base_hp2 = _base_max;
    coop_applied_mult = 1.0;

    if (_bmult > 1.01)
    {
        Hp[2] = _target_max;
        Hp[1] = clamp(Hp[2] - _pre_dmg, 1, Hp[2]);
        coop_applied_mult = _bmult;

        if (object_index == objSpierBlione && room == rm_18_9)
        {
            scrCoopScaleSpierBlioneGuards(_bmult);
        }
        if (object_index == objSlabFnakkerBoss && variable_instance_exists(id, "slabber"))
        {
            var _sum_slab = 0;
            for (var _si = 0; _si <= 1; _si += 1)
            {
                if (slabber[_si] != -1 && instance_exists(slabber[_si]))
                {
                    if (!variable_instance_exists(slabber[_si], "coop_hp_scaled") || !slabber[_si].coop_hp_scaled)
                    {
                        slabber[_si].Hp[2] = max(1, round(slabber[_si].Hp[2] * _bmult));
                        slabber[_si].Hp[1] = max(1, round(slabber[_si].Hp[1] * _bmult));
                        slabber[_si].coop_hp_scaled = true;
                    }
                    _sum_slab += slabber[_si].Hp[1];
                }
            }
            if (_sum_slab > 0)
            {
                Hp[2] = _sum_slab;
                Hp[1] = _sum_slab;
            }
        }
        else if (object_index == objAllFnakkersAreAMiniBossController && variable_instance_exists(id, "TOTAL_FNAKKERS"))
        {
            var _sum_fnak = 0;
            for (var _fi = 0; _fi <= TOTAL_FNAKKERS; _fi += 1)
            {
                if (instance_exists(fnak[_fi]))
                {
                    if (!variable_instance_exists(fnak[_fi], "coop_hp_scaled") || !fnak[_fi].coop_hp_scaled)
                    {
                        fnak[_fi].Hp[2] = max(1, round(fnak[_fi].Hp[2] * _bmult));
                        fnak[_fi].Hp[1] = max(1, round(fnak[_fi].Hp[1] * _bmult));
                        fnak[_fi].coop_hp_scaled = true;
                    }
                    fnakHap[_fi] = fnak[_fi].Hp[1];
                    _sum_fnak += fnak[_fi].Hp[1];
                }
            }
            if (_sum_fnak > 0)
            {
                Hp[2] = _sum_fnak;
                Hp[1] = _sum_fnak;
            }
        }
        scrCoopLog("[BOSS_HP_SCALE] Init scaled " + scrCoopDescribeObject(object_index) + " base=" + string(_base_max) + " -> " + string(Hp[1]) + "/" + string(Hp[2]) + " (pre_dmg=" + string(_pre_dmg) + ", mult=" + string_format(_bmult, 1, 2) + "x)");
    }
    return raw_hp_extra;
}

function scrCoopSendBossHpSyncNow(arg0)
{
    var boss_inst = arg0;
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0 || scrCoopIsWipeFrozen())
    {
        return 0;
    }
    var my_rm = scrCoopGetActualRoom();
    if (my_rm < 0 || scrCoopIsInTitleScreen() || scrCoopSameRoomCount() <= 0 || !scrCoopAmIBossAuthority(my_rm))
    {
        return 0;
    }
    if (boss_inst == noone || boss_inst <= 0 || !instance_exists(boss_inst) || !variable_instance_exists(boss_inst, "Hp"))
    {
        return 0;
    }
    var b_obj = boss_inst.object_index;
    var b_hp1 = boss_inst.Hp[1];
    var b_hp2 = boss_inst.Hp[2];
    with (objCoopManager)
    {
        buffer_seek(tx_buf, buffer_seek_start, 0);
        buffer_write(tx_buf, buffer_u16, 22352);
        buffer_write(tx_buf, buffer_u8, 22);
        buffer_write(tx_buf, buffer_u8, global.coop_local_pid);
        buffer_write(tx_buf, buffer_s16, my_rm);
        buffer_write(tx_buf, buffer_u16, b_obj);
        buffer_write(tx_buf, buffer_f32, b_hp1);
        buffer_write(tx_buf, buffer_f32, b_hp2);
        scrCoopSendTxBufToRoomPeers(my_rm, false);
    }
    return 1;
}

function scrCoopUpdateDynamicBossScaling()
{
    if (global.coop_mode == 0 || scrCoopIsInTitleScreen() || !instance_exists(objBossHP) || scrCoopIsWipeFrozen())
    {
        return 0;
    }
    var mult = scrCoopGetBossHpMultiplier();
    var my_rm = scrCoopGetActualRoom();
    var am_auth = scrCoopAmIBossAuthority(my_rm);
    var boss_found = scrCoopFindAnyLiveBoss();
    if (boss_found != noone && instance_exists(boss_found))
    {
        if (boss_found.object_index == objBlafknoft && instance_exists(objBKrock))
        {
            boss_found = instance_find(objBKrock, 0);
        }
        else if (boss_found.object_index == objMurk && instance_exists(objMurkMask))
        {
            boss_found = instance_find(objMurkMask, 0);
        }
    }
    else if (instance_exists(objBKrock))
    {
        boss_found = instance_find(objBKrock, 0);
    }
    else if (instance_exists(objMurkMask))
    {
        boss_found = instance_find(objMurkMask, 0);
    }
    else if (instance_exists(objMiniBlendbjick))
    {
        boss_found = instance_find(objMiniBlendbjick, 0);
    }
    if (boss_found == noone || !instance_exists(boss_found) || !variable_instance_exists(boss_found, "HPdisplay") || boss_found.HPdisplay <= 0 || !instance_exists(boss_found.HPdisplay) || boss_found.HPdisplay.object_index != objBossHP)
    {
        return 0;
    }

    var _rescaled_wave_boss = false;
    with (boss_found)
    {
        if (!variable_instance_exists(id, "coop_base_hp2"))
        {
            coop_base_hp2 = Hp[2];
            coop_applied_mult = 1.0;
        }
        if (object_index == objKnevis)
        {
            if (abs(coop_applied_mult - mult) > 0.05)
            {
                if (!variable_instance_exists(id, "coop_base_buik_max") || coop_base_buik_max <= 0)
                {
                    coop_base_buik_max = max(1, ballen_in_mijn_buik_max);
                }
                var _kn_ratio = mult / max(0.1, coop_applied_mult);
                ballen_in_mijn_buik_max = max(1, round(coop_base_buik_max * mult));
                ballen_in_mijn_buik = clamp(round(ballen_in_mijn_buik * _kn_ratio), 0, ballen_in_mijn_buik_max);
                ballen_in_mijn_buik_prev = clamp(round(ballen_in_mijn_buik_prev * _kn_ratio), 0, ballen_in_mijn_buik);
                with (objKnevisTand)
                {
                    Hp[2] = max(1, round(Hp[2] * _kn_ratio));
                    Hp[1] = clamp(round(Hp[1] * _kn_ratio), 1, Hp[2]);
                }
                with (objKnevisWaste)
                {
                    Hp[2] = max(1, round(Hp[2] * _kn_ratio));
                    Hp[1] = clamp(round(Hp[1] * _kn_ratio), 1, Hp[2]);
                }
                coop_applied_mult = mult;
                scrCoopLog("[BOSS_HP_SCALE] Dynamic rescaled objKnevis stomach threshold -> " + string(ballen_in_mijn_buik_max) + " (mult=" + string_format(mult, 1, 2) + "x)");
            }
        }
        else if (abs(coop_applied_mult - mult) > 0.05 && ((object_index != objAllFnakkersAreAMiniBossController && object_index != objSlabFnakkerBoss && object_index != objVerminCreator) || am_auth))
        {
            var _old_hp2 = Hp[2];
            var _m_ratio = mult / max(0.1, coop_applied_mult);
            if (object_index == objAllFnakkersAreAMiniBossController && variable_instance_exists(id, "TOTAL_FNAKKERS"))
            {
                var _dsum_fnak = 0;
                for (var _dfi = 0; _dfi <= TOTAL_FNAKKERS; _dfi += 1)
                {
                    if (instance_exists(fnak[_dfi]))
                    {
                        fnak[_dfi].Hp[2] = max(1, round(fnak[_dfi].Hp[2] * _m_ratio));
                        fnak[_dfi].Hp[1] = max(1, round(fnak[_dfi].Hp[1] * _m_ratio));
                        fnak[_dfi].coop_hp_scaled = true;
                        fnakHap[_dfi] = fnak[_dfi].Hp[1];
                        _dsum_fnak += fnak[_dfi].Hp[1];
                    }
                }
                Hp[2] = max(1, round(coop_base_hp2 * mult));
                Hp[1] = clamp(_dsum_fnak, 1, Hp[2]);
                _rescaled_wave_boss = true;
            }
            else if (object_index == objSlabFnakkerBoss && variable_instance_exists(id, "slabber"))
            {
                var _dsum_slab = 0;
                for (var _dsi = 0; _dsi <= 1; _dsi += 1)
                {
                    if (slabber[_dsi] != -1 && instance_exists(slabber[_dsi]))
                    {
                        slabber[_dsi].Hp[2] = max(1, round(slabber[_dsi].Hp[2] * _m_ratio));
                        slabber[_dsi].Hp[1] = clamp(round(slabber[_dsi].Hp[1] * _m_ratio), 1, slabber[_dsi].Hp[2]);
                        slabber[_dsi].coop_hp_scaled = true;
                        _dsum_slab += slabber[_dsi].Hp[1];
                    }
                }
                Hp[2] = max(1, round(coop_base_hp2 * mult));
                Hp[1] = (_dsum_slab > 0) ? clamp(_dsum_slab, 1, Hp[2]) : max(1, round(Hp[2] * clamp(Hp[1] / max(1, _old_hp2), 0.01, 1.0)));
                _rescaled_wave_boss = true;
            }
            else
            {
                var ratio = 1.0;
                if (Hp[2] > 0)
                {
                    ratio = clamp(Hp[1] / Hp[2], 0.01, 1.0);
                }
                Hp[2] = max(1, round(coop_base_hp2 * mult));
                Hp[1] = max(1, round(Hp[2] * ratio));
                if (object_index == objVerminCreator)
                {
                    var _vc_nhp1 = Hp[1];
                    var _vc_nhp2 = Hp[2];
                    if (instance_exists(objBulga))
                    {
                        with (objBulga)
                        {
                            Hp[2] = max(_vc_nhp2, _vc_nhp1);
                            Hp[1] = _vc_nhp1;
                        }
                    }
                    if (instance_exists(objBulgaSelfdestruct))
                    {
                        with (objBulgaSelfdestruct)
                        {
                            if (Hp[1] > 0)
                            {
                                Hp[2] = max(Hp[2], _vc_nhp1);
                                Hp[1] = _vc_nhp1;
                            }
                        }
                    }
                    with (parSewerVermin)
                    {
                        if (object_index != objBulga && object_index != objBulgaSelfdestruct)
                        {
                            Hp[2] = max(1, round(Hp[2] * _m_ratio));
                            Hp[1] = clamp(round(Hp[1] * _m_ratio), 1, Hp[2]);
                        }
                    }
                    _rescaled_wave_boss = true;
                }
                else if (object_index == objSpierBlione && room == rm_18_9)
                {
                    scrCoopScaleSpierBlioneGuards(mult);
                    _rescaled_wave_boss = true;
                }
            }
            coop_applied_mult = mult;
            scrBossHPupdate();
            scrCoopLog("[BOSS_HP_SCALE] Dynamic rescaled " + scrCoopDescribeObject(object_index) + " base=" + string(coop_base_hp2) + " prevMax=" + string(_old_hp2) + " -> " + string(Hp[1]) + "/" + string(Hp[2]) + " (mult=" + string_format(mult, 1, 2) + "x)");
        }
    }

    if (am_auth && instance_exists(boss_found) && boss_found.object_index != objKnevis)
    {
        scrCoopSendBossHpSyncNow(boss_found);
        if (_rescaled_wave_boss)
        {
            scrCoopSendEnemySnapshotFullTcpNow();
        }
    }
    return 1;
}

function scrCoopApplyBossHpSync(arg0, arg1, arg2, arg3, arg4)
{
    var sender_pid = arg0;
    var rm_id = arg1;
    var b_obj = arg2;
    var auth_hp1 = arg3;
    var auth_hp2 = arg4;

    var _kb_hkind = scrCoopBossResolveKindByObject(rm_id, b_obj);
    if (scrCoopBossIsKindV2(_kb_hkind))
    {
        return scrCoopBossKernelHandleHpSync(_kb_hkind, sender_pid, rm_id, b_obj, auth_hp1, auth_hp2);
    }

    if (sender_pid == global.coop_local_pid)
    {
        return 0;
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
        scrCoopLogThrottled("hp_prereq_" + string(rm_id), "[BOSS_SYNC_DROP] pkt=22(BossHpSync) blocked: PREREQ_NOT_MET b_obj=" + scrCoopDescribeObject(b_obj));
        return 0;
    }
    if (instance_exists(objCoopManager) && sender_pid >= 1 && sender_pid <= 4 && auth_hp1 > 0)
    {
        if (!objCoopManager.slot_in_boss[sender_pid])
        {
            scrCoopNoteSlotEnteredBoss(sender_pid, rm_id);
        }
        objCoopManager.slot_in_boss[sender_pid] = true;
    }
    if (!instance_exists(objBossHP) && scrCoopIsLocalInDialogueOrCutscene() && b_obj != objFishyboss)
    {
        scrCoopCachePendingBossState(rm_id, b_obj, auth_hp1, auth_hp2, 0, 0, false);
        scrCoopLogThrottled("hp_cut_" + string(rm_id), "[BOSS_SYNC_DROP] pkt=22(BossHpSync) blocked: IN_DIALOGUE_OR_CUTSCENE b_obj=" + scrCoopDescribeObject(b_obj));
        return 0;
    }
    if (scrCoopGetBossAuthorityPid(rm_id) != sender_pid)
    {
        scrCoopLogThrottled("hp_auth_" + string(rm_id), "[BOSS_SYNC_DROP] pkt=22(BossHpSync) blocked: AUTHORITY_MISMATCH sender=" + string(sender_pid) + " auth=" + string(scrCoopGetBossAuthorityPid(rm_id)));
        return 0;
    }

    if (b_obj == objMurkMask && !instance_exists(objMurkMask) && instance_exists(objMurk) && auth_hp1 > 0)
    {
        scrCoopWakeUpMurkBoss(auth_hp1, auth_hp2);
    }
    else if (b_obj == objBankkrentBossController && instance_exists(objBankkrentBossController) && auth_hp1 > 0)
    {
        var _bkc_chk = instance_find(objBankkrentBossController, 0);
        if (!variable_instance_exists(_bkc_chk, "Hp") || _bkc_chk.STAGE < 1)
        {
            scrCoopWakeUpBankkrentPhase1(auth_hp1, auth_hp2);
        }
    }
    else if (b_obj == objBankkrentDefinitiveController && instance_exists(objBankkrentDefinitiveController) && auth_hp1 > 0)
    {
        var _bk2_chk = instance_find(objBankkrentDefinitiveController, 0);
        if (!_bk2_chk.ACTIVE && !_bk2_chk.INIT && !_bk2_chk.final_cutscene)
        {
            scrCoopWakeUpBankkrentPhase2(auth_hp1, auth_hp2);
        }
    }
    else if (b_obj == objVerminCreator && !instance_exists(objVerminCreator) && auth_hp1 > 0 && rm_id == rm_24_399)
    {
        global.coop_force_spawning_boss = true;
        var _vc_sp = instance_create(256, 399, objVerminCreator);
        global.coop_force_spawning_boss = false;
        if (instance_exists(_vc_sp))
        {
            scrCoopEnsureBossHPForInstance(_vc_sp, auth_hp1, auth_hp2, "pkt22_vermin_wake");
        }
    }

    with (b_obj)
    {
        if (object_index == b_obj && variable_instance_exists(id, "Hp"))
        {
            if ((variable_instance_exists(id, "coop_boss_loot_done") && coop_boss_loot_done) || Hp[1] <= -900)
            {
                Hp[1] = -1000;
                break;
            }
            if (object_index == objBankkrentDefinitiveController && INIT && !ACTIVE)
            {
                if (auth_hp2 > 0) { Hp[2] = auth_hp2; }
                Hp[1] = max(1, auth_hp1);
                break;
            }
            if (Hp[1] <= 0 && auth_hp1 > Hp[1] && object_index != objBankkrentDefinitiveController)
            {
                break;
            }
            var prev_hp2 = Hp[2];
            if (auth_hp2 > 0)
            {
                Hp[2] = auth_hp2;
            }
            var prev_hp1 = Hp[1];
            if (!instance_exists(objBossHP) && auth_hp1 > 0 && object_index != objMiniBlendbjick && object_index != objFishyboss)
            {
                scrCoopEnsureBossHPForInstance(id, auth_hp1, auth_hp2, "pkt22_late_join");
            }
            if (object_index == objSpierBlione && auth_hp1 <= 0)
            {
                scrCoopTriggerRemoteSpierBlioneMercy();
                break;
            }
            var hp_changed = (object_index == objAllFnakkersAreAMiniBossController || object_index == objVerminCreator) ? (Hp[1] != auth_hp1 || Hp[2] != prev_hp2) : (abs(Hp[1] - auth_hp1) >= 2 || (auth_hp1 <= 0 && prev_hp1 > 0));
            if (hp_changed)
            {
                Hp[1] = auth_hp1;
                if (object_index == objVerminCreator && auth_hp1 > 0)
                {
                    if (instance_exists(objBulga))
                    {
                        with (objBulga)
                        {
                            Hp[1] = auth_hp1;
                            if (Hp[2] < auth_hp1) { Hp[2] = auth_hp1; }
                        }
                    }
                    if (instance_exists(objBulgaSelfdestruct))
                    {
                        with (objBulgaSelfdestruct)
                        {
                            Hp[1] = auth_hp1;
                            if (Hp[2] < auth_hp1) { Hp[2] = auth_hp1; }
                        }
                    }
                }
                if (instance_exists(objBossHP) && object_index != objMiniBlendbjick)
                {
                    scrBossHPupdate();
                }
                if (Hp[1] <= 0 && prev_hp1 > 0)
                {
                    var _prev_rbk_p22 = (variable_global_exists("coop_handling_remote_bosskill") && global.coop_handling_remote_bosskill);
                    global.coop_handling_remote_bosskill = true;
                    if (object_index == objBKrock)
                    {
                        var _bkhp_pup = false;
                        if (instance_exists(objBlafknoft))
                        {
                            with (objBlafknoft) { _bkhp_pup = scrCoopIsBossPuppet(); }
                        }
                        if (!_bkhp_pup)
                        {
                            scrBKhpDown();
                        }
                    }
                    else if (object_index != objBankkrentDefinitiveController && object_index != objBankkrentDefinitivePhase1Controller && object_index != objBankkrentBossController && object_index != objSlabFnakkerBoss && object_index != objAllFnakkersAreAMiniBossController && object_index != objVerminCreator)
                    {
                        var _p22_kcx = x;
                        var _p22_is_kc = (object_index == objKingCone);
                        if (_p22_is_kc)
                        {
                            TALK_AFTER = true;
                        }
                        global.coop_applying_remote_dmg = true;
                        scrEnemyDie();
                        global.coop_applying_remote_dmg = false;
                        if (_p22_is_kc)
                        {
                            scrCoopFinalizeKingConeVictory(_p22_kcx);
                        }
                    }
                    global.coop_handling_remote_bosskill = _prev_rbk_p22;
                }
            }
            break;
        }
    }
    return 1;
}

function scrCoopSendPlayerHurt(arg0, arg1)
{
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0)
    {
        return 0;
    }
    if (scrCoopSameRoomCount() <= 0)
    {
        return 0;
    }
    var my_rm = scrCoopGetActualRoom();
    if (my_rm < 0)
    {
        return 0;
    }

    var dmg_val = clamp(round(arg0), 1, 9999);
    var hurt_style = clamp(round(arg1), 0, 10);
    var bx = 0;
    var by = 0;
    var cur_hp1 = 0;
    var max_hp2 = 100;
    if (instance_exists(objBobo))
    {
        bx = objBobo.x;
        by = objBobo.y;
        cur_hp1 = clamp(round(objBobo.Hp[1]), -999, 9999);
        max_hp2 = clamp(round(objBobo.Hp[2]), 1, 9999);
    }

    with (objCoopManager)
    {
        buffer_seek(tx_buf, buffer_seek_start, 0);
        buffer_write(tx_buf, buffer_u16, 22352);
        buffer_write(tx_buf, buffer_u8, 23);
        buffer_write(tx_buf, buffer_u8, global.coop_local_pid);
        buffer_write(tx_buf, buffer_s16, my_rm);
        buffer_write(tx_buf, buffer_f32, bx);
        buffer_write(tx_buf, buffer_f32, by);
        buffer_write(tx_buf, buffer_u16, dmg_val);
        buffer_write(tx_buf, buffer_s16, cur_hp1);
        buffer_write(tx_buf, buffer_s16, max_hp2);
        buffer_write(tx_buf, buffer_u8, hurt_style);
        scrCoopSendTxBufToRoomPeers(my_rm, false);
    }
    return 1;
}

function scrCoopApplyRemotePlayerHurt(arg0, arg1, arg2, arg3, arg4, arg5, arg6, arg7)
{
    var sender_pid = arg0;
    var rm_id = arg1;
    var px = arg2;
    var py = arg3;
    var dmg_val = arg4;
    var cur_hp1 = arg5;
    var max_hp2 = arg6;
    var hurt_style = arg7;

    if (sender_pid <= 0 || sender_pid > 4 || sender_pid == global.coop_local_pid)
    {
        return 0;
    }
    if (scrCoopIsInTitleScreen() || scrCoopGetActualRoom() != rm_id || scrCoopIsWipeFrozen())
    {
        return 0;
    }

    var spawn_x = px;
    var spawn_y = py;
    var got_id = -1;
    var av = scrCoopEnsureAvatar(sender_pid);
    if (av != noone && av > 0 && instance_exists(av))
    {
        if (av.has_first_pos)
        {
            spawn_x = av.x;
            spawn_y = av.y;
        }
        got_id = av;
        av.remote_hp1 = cur_hp1;
        av.remote_hp2 = max_hp2;
        if (hurt_style == 1)
        {
            av.alarm[5] = max(av.alarm[5], 25);
        }
    }

    var d = scrDmg(dmg_val, 1, spawn_x, spawn_y, got_id);
    if (hurt_style == 0)
    {
        if (instance_exists(d))
        {
            d.AnimationStyle = 0;
        }
        scrSound(22);
    }
    else
    {
        scrSound(3);
    }
    return 1;
}
