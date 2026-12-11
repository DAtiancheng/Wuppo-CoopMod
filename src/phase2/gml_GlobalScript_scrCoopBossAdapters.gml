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
                    if (objCoopManager.slot_in_boss[remote_pid] || objCoopManager.slot_boss_ready[remote_pid])
                    {
                        cands[cnt] = id;
                        cnt += 1;
                    }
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
    var cur_fp = variable_global_exists("frames_passed") ? global.frames_passed : current_time;
    var new_frame = (!variable_instance_exists(id, "coop_auth_fp") || coop_auth_fp != cur_fp);
    coop_auth_fp = cur_fp;

    if (variable_instance_exists(id, "coop_was_puppet") && coop_was_puppet)
    {
        coop_was_puppet = false;
        coop_state_sig = -9999;
        coop_state_ticks = 0;

        if (object_index == objFishyboss)
        {
            if (variable_instance_exists(id, "coop_boss_net_vx") && variable_instance_exists(id, "coop_boss_net_vy"))
            {
                d_hspeed = coop_boss_net_vx;
                vsp = coop_boss_net_vy;
            }
            if (Hp[1] > 0 && (!variable_instance_exists(id, "coop_boss_loot_done") || !coop_boss_loot_done))
            {
                if (move == 3 && abs(d_hspeed) < 0.1)
                {
                    d_hspeed = (scrCoopBossTgtX() < x) ? -5.5 : 5.5;
                }
                if (CheckAlarm(0) <= 0) { alarmSet(0, 25); }
                if (CheckAlarm(1) <= 0) { alarmSet(1, 10); }
            }
        }
        else if (object_index == objBlendbjick)
        {
            if (variable_instance_exists(id, "coop_boss_net_vx") && variable_instance_exists(id, "coop_boss_net_vy"))
            {
                HSP = coop_boss_net_vx;
                VSP = coop_boss_net_vy;
            }
            if (CheckAlarm(0) <= 0) { alarmSet(0, 6); }

            // 按当前子状态精准恢复物理与状态机（严禁在非 M==1 状态挂载 Alarm[1]，否则会把倾倒中的石柱强切回倾斜悬空的 M==0）
            if (DYING || Hp[1] <= 0)
            {
                M = 0;
                VISIBLE = true;
                visible = true;
                sprite_index = sprBlendbjick1;
                img = 0;
                image_angle = 0;
                XSCALE = 1;
                YSCALE = 1;
                FLOATdir = 1;
                HSP = 0;
                VSP = 0;
                if (CheckAlarm(10) > 0) { alarmSet(10, -1); }
            }
            else if (M == 1)
            {
                VISIBLE = true;
                visible = true;
                sprite_index = sprBlendbjick1;
                image_angle = 0;
                XSCALE = 1;
                YSCALE = 1;
                FLOATdir = -1;
                if (CheckAlarm(1) <= 0) { alarmSet(1, 180); }
            }
            else if (M == 2)
            {
                VISIBLE = true;
                visible = true;
                image_angle = 0;
                XSCALE = 1;
                YSCALE = 1;
                FLOATdir = -1;
                if (sprite_index != sprBlendbjick1 && sprite_index != sprBlendbjick2 && sprite_index != sprBlendbjick3)
                {
                    sprite_index = sprBlendbjick1;
                    img = 0;
                }
            }
            else if (M == 2.1)
            {
                VISIBLE = true;
                visible = true;
                sprite_index = sprBlendbjick4;
                XSCALE = 1;
                YSCALE = 1;
                dir = (dir < 0) ? -1 : 1;
                fallspd = max(fallspd, 6);
                HSP = 0;
                VSP = 0;
            }
            else if (M == 2.2)
            {
                VISIBLE = true;
                visible = true;
                sprite_index = sprBlendbjick4;
                XSCALE = 1;
                YSCALE = -1;
                dir = (dir < 0) ? -1 : 1;
                fallspd = max(fallspd, 6);
                HSP = 0;
                VSP = 0;
            }
            else if (M == 2.3)
            {
                VISIBLE = true;
                visible = true;
                sprite_index = sprBlendbjick2;
                image_angle = 0;
                XSCALE = 1;
                YSCALE = 1;
                HSP = 0;
                VSP = 0;
            }
            else if (M == 3 || M == 3.1)
            {
                VISIBLE = true;
                visible = true;
                sprite_index = sprBlendbjick1;
                XSCALE = 1;
                YSCALE = 1;
                if (M == 3.1)
                {
                    image_angle = 0;
                    FLOATdir = -1;
                }
            }
            else if (M == 4 || M == 4.1 || !VISIBLE)
            {
                if (instance_exists(objMiniBlendbjick))
                {
                    with (objMiniBlendbjick)
                    {
                        instance_destroy();
                    }
                }
                BBat = 0;
                VISIBLE = true;
                visible = true;
                sprite_index = sprBlendbjick1;
                img = 0;
                image_angle = 0;
                XSCALE = 1;
                YSCALE = 1;
                HSP = 0;
                VSP = 0;
                FLOATdir = 1;
                M = 0;
            }
            else
            {
                M = 0;
                VISIBLE = true;
                visible = true;
                sprite_index = sprBlendbjick1;
                img = 0;
                image_angle = 0;
                XSCALE = 1;
                YSCALE = 1;
                FLOATdir = 1;
                VSP = 0;
                if (CheckAlarm(10) > 0 && (!instance_exists(objBobo) || !objBobo.PARALYZED))
                {
                    alarmSet(10, -1);
                }
            }
        }
        else if (object_index == objDustboss)
        {
            image_speed = (MOVE == 5) ? 0 : (0.1 * global.DELTA);
            if (CheckAlarm(0) <= 0) { alarmSet(0, 10); }
            if (CheckAlarm(5) <= 0) { alarmSet(5, 30); }
            if (MOVE == 6 && (AMMO <= 0 || CheckAlarm(6) <= 0))
            {
                AMMO = 4;
                alarmSet(6, 12);
            }
            else if (MOVE == 3 && JUMP[2] <= 0)
            {
                JUMP[1] = 0;
                JUMP[2] = 0.35;
            }
        }
        else if (object_index == objKingCone)
        {
            eatingBobo = false;
            if (CheckAlarm(0) <= 0) { alarmSet(0, 10); }
            if (ATK == 4 && ultra_aanval_ammo <= 0)
            {
                ATK = -1;
                ATKreadyIn = 0;
            }
            if (ATK == -1 && CheckAlarm(5) <= 0) { alarmSet(5, 35); }
        }
        else if (object_index == objTLWF)
        {
            if (ANGRY)
            {
                if (move == 2 && CheckAlarm(3) <= 0) { alarmSet(3, 90); }
                if (move == 5 && !instance_exists(objTLWFfist))
                {
                    move = 0;
                    ani = 0;
                    fallspd = 0;
                    yplus = 0;
                }
                if (CheckAlarm(1) <= 0) { alarmSet(1, 25); }
            }
        }
        else if (object_index == objChefnaquer)
        {
            NoMotion = false;
            violent = true;
            atkable = true;
            if (move == 3 || move == 3.1 || move == 3.5)
            {
                move = 0;
                M = 0;
            }
            if (CheckAlarm(0) <= 0) { alarmSet(0, 10); }
            if (CheckAlarm(4) <= 0 && CheckAlarm(5) <= 0) { alarmSet(5, 25); }
        }
        else if (object_index == objSpierBlione)
        {
            if (CheckAlarm(0) <= 0) { alarmSet(0, 10); }
            if (CheckAlarm(9) <= 0) { alarmSet(9, 30); }
            if (move >= 3 && move != 5 && move != 8 && CheckAlarm(2) <= 0)
            {
                alarmSet(2, 15);
            }
        }
        else if (object_index == objHarft)
        {
            if (ATTACK == 3 && M == 2 && !instance_exists(objDreamPumpkinBullet2))
            {
                img = 6;
                visible = true;
                M = 3;
            }
            else if (ATTACK == 2 && M == 2 && !instance_exists(objHarftBomb))
            {
                img = 6;
                visible = true;
                M = 3;
            }
        }
    }

    // 通用全 Boss 持续防卡死自愈巡检（每帧在当前控怪方执行，防止状态机因异常角度、浮点衰减或丢失 Alarm 悬停卡死）
    if (!variable_instance_exists(id, "coop_state_sig"))
    {
        coop_state_sig = -9999;
        coop_state_ticks = 0;
    }

    if (object_index == objBlendbjick)
    {
        if (CheckAlarm(0) <= 0) { alarmSet(0, 8); }
        if (M == 0 || M == 1 || M == 2 || M == 2.3 || M == 3.1 || M == 4 || M == 4.1)
        {
            if (image_angle != 0) { image_angle = 0; }
            if (YSCALE < 0) { YSCALE = 1; }
        }
        if ((M == 0 || M == 1 || M == 3 || M == 3.1) && sprite_index != sprBlendbjick1)
        {
            sprite_index = sprBlendbjick1;
            img = 0;
        }
        else if (M == 2 && sprite_index != sprBlendbjick1 && sprite_index != sprBlendbjick2 && sprite_index != sprBlendbjick3)
        {
            sprite_index = sprBlendbjick1;
            img = 0;
        }
        if (M == 0 && abs(VSP) < 0.15)
        {
            VSP = 0;
        }
        if (new_frame)
        {
            if (coop_state_sig == M)
            {
                coop_state_ticks += 1;
            }
            else
            {
                coop_state_sig = M;
                coop_state_ticks = 0;
            }
            if (M == 1 && CheckAlarm(1) <= 0)
            {
                alarmSet(1, 120);
            }
            else if ((M == 2.1 || M == 2.2 || M == 2.3) && coop_state_ticks > 180)
            {
                y = min(y, 298);
                M = 0;
                VISIBLE = true;
                visible = true;
                sprite_index = sprBlendbjick1;
                img = 0;
                image_angle = 0;
                XSCALE = 1;
                YSCALE = 1;
                FLOATdir = 1;
                HSP = 0;
                VSP = 0;
                coop_state_ticks = 0;
            }
            else if (M == 4 && (!variable_instance_exists(id, "miniBB") || (CheckAlarm(2) <= 0 && !instance_exists(objMiniBlendbjick))))
            {
                BBat = 0;
                VISIBLE = true;
                visible = true;
                sprite_index = sprBlendbjick1;
                img = 0;
                image_angle = 0;
                XSCALE = 1;
                YSCALE = 1;
                FLOATdir = 1;
                HSP = 0;
                VSP = 0;
                M = 0;
                coop_state_ticks = 0;
            }
            else if (M == 0 && CheckAlarm(10) <= 0 && coop_state_ticks > 210)
            {
                HSP = 0;
                VSP = 0;
                x = 350;
                y = 200;
                scrBlendbjickM(-1);
                coop_state_ticks = 0;
            }
        }
    }
    else if (object_index == objFishyboss)
    {
        if (Hp[1] > 0 && (!variable_instance_exists(id, "coop_boss_loot_done") || !coop_boss_loot_done))
        {
            if ((move == 0 || move == 1 || move == 2) && CheckAlarm(0) <= 0)
            {
                alarmSet(0, 45);
            }
            if (move == 2 && CheckAlarm(1) <= 0)
            {
                alarmSet(1, 15);
            }
            if (new_frame)
            {
                if (coop_state_sig == move) { coop_state_ticks += 1; } else { coop_state_sig = move; coop_state_ticks = 0; }
                if ((move == 1.5 || move == 3) && coop_state_ticks > 240)
                {
                    move = 1;
                    y = ystart + 70;
                    d_hspeed = 0;
                    vsp = 0;
                    alarmSet(0, 25);
                    coop_state_ticks = 0;
                }
            }
        }
    }
    else if (object_index == objDustboss)
    {
        if (Hp[1] > 0)
        {
            if (MOVE == 0 && CheckAlarm(5) <= 0)
            {
                alarmSet(5, 40);
            }
            else if (MOVE == 6 && CheckAlarm(6) <= 0)
            {
                if (AMMO > 0)
                {
                    alarmSet(6, 15);
                }
                else
                {
                    MOVE = 0;
                    sprite_index = sprDustbossBody;
                    image_speed = 0.1;
                    alarmSet(5, 35);
                }
            }
            if (new_frame)
            {
                if (coop_state_sig == MOVE) { coop_state_ticks += 1; } else { coop_state_sig = MOVE; coop_state_ticks = 0; }
                if (MOVE != 0 && coop_state_ticks > 360)
                {
                    MOVE = 0;
                    XSCALE = 1;
                    YSCALE = 1;
                    y = YYSTART;
                    sprite_index = sprDustbossBody;
                    image_speed = 0.1;
                    alarmSet(5, 30);
                    coop_state_ticks = 0;
                }
            }
        }
    }
    else if (object_index == objKingCone)
    {
        if (Hp[1] > 0)
        {
            if (CheckAlarm(0) <= 0) { alarmSet(0, 10); }
            if (ATK == -1 && CheckAlarm(5) <= 0 && !instance_exists(objKC_tongue))
            {
                alarmSet(5, 45);
            }
            if (new_frame)
            {
                if (coop_state_sig == ATK) { coop_state_ticks += 1; } else { coop_state_sig = ATK; coop_state_ticks = 0; }
                if (ATK != -1 && coop_state_ticks > 360)
                {
                    ATK = -1;
                    ATKreadyIn = 0;
                    alarmSet(5, 30);
                    coop_state_ticks = 0;
                }
            }
        }
    }
    else if (object_index == objTLWF)
    {
        if (ANGRY && Hp[1] > 0)
        {
            if (move == 2 && CheckAlarm(3) <= 0) { alarmSet(3, 90); }
            if (move == 5 && !instance_exists(objTLWFfist))
            {
                move = 0;
                ani = 0;
                fallspd = 0;
                yplus = 0;
            }
            if (AI_MOVE == 1 && CheckAlarm(1) <= 0) { alarmSet(1, 35); }
        }
    }
    else if (object_index == objChefnaquer)
    {
        if (instance_exists(objBossHP) && !scrAmITalking())
        {
            violent = true;
            if (!atkable && CheckAlarm(4) <= 0 && CheckAlarm(5) <= 0)
            {
                alarmSet(5, 25);
            }
        }
    }
    else if (object_index == objSpierBlione)
    {
        if ((angry == 1 || instance_exists(objBossHP)) && !scrAmITalking())
        {
            if (CheckAlarm(0) <= 0) { alarmSet(0, 10); }
            if (CheckAlarm(9) <= 0) { alarmSet(9, 30); }
            if (move >= 3 && move != 5 && move != 8 && CheckAlarm(2) <= 0)
            {
                alarmSet(2, 15);
            }
        }
    }
    else if (object_index == objHarft)
    {
        if (!TALKING && new_frame)
        {
            var hsig = (ATTACK * 10) + M;
            if (coop_state_sig == hsig) { coop_state_ticks += 1; } else { coop_state_sig = hsig; coop_state_ticks = 0; }
            if (ATTACK == 3 && M == 2 && !instance_exists(objDreamPumpkinBullet2))
            {
                img = 6;
                visible = true;
                M = 3;
            }
            else if (ATTACK == 2 && M == 2 && !instance_exists(objHarftBomb))
            {
                img = 6;
                visible = true;
                M = 3;
            }
            else if (ATTACK == 1 && M == 2 && coop_state_ticks > 180)
            {
                speed = 0;
                M = 0;
                ATTACK = -1;
                coop_state_ticks = 0;
            }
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
function scrCoopAnyLivingTargetInst()
{
    var ab = scrCoopFindActiveSyncBoss();
    if (ab != noone && instance_exists(ab))
    {
        var bt = noone;
        with (ab)
        {
            bt = scrCoopBossTgtInst();
        }
        if (bt != noone && instance_exists(bt))
        {
            return bt;
        }
    }
    var tgt = scrCoopGetBossAggroTarget();
    if (tgt != noone && instance_exists(tgt))
    {
        return tgt;
    }
    return instance_exists(objBobo) ? instance_find(objBobo, 0) : id;
}
function scrCoopAnyLivingTargetX(arg0)
{
    var t = scrCoopAnyLivingTargetInst();
    return instance_exists(t) ? t.x : arg0;
}
function scrCoopAnyLivingTargetY(arg0)
{
    var t = scrCoopAnyLivingTargetInst();
    return instance_exists(t) ? t.y : arg0;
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
