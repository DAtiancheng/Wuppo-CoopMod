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
    if (coop_aggro_inst != noone && coop_aggro_inst > 0 && instance_exists(coop_aggro_inst))
    {
        for (var i = 0; i < cnt; i += 1)
        {
            if (cands[i] == coop_aggro_inst)
            {
                cur_valid = true;
                break;
            }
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

    if (cur_valid && coop_aggro_timer > 0 && instance_exists(coop_aggro_inst))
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
        scrCoopLog("[BOSS_TAKEOVER] Local player became Boss Authority for " + scrCoopDescribeObject(object_index) + " at (" + string(round(x)) + "," + string(round(y)) + ")");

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
            if (move == 3 && CheckAlarm(2) <= 0)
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
            else if (ATTACK == 1 && M == 2 && abs(speed) < 0.1)
            {
                speed = 0;
                M = 0;
                ATTACK = -1;
            }
        }
        else if (object_index == objBlafknoft)
        {
            if (CheckAlarm(0) <= 0) { alarmSet(0, 8); }
            if (CheckAlarm(10) <= 0) { alarmSet(10, 80); }
            if (!DEAD && CheckAlarm(9) <= 0) { alarmSet(9, 150); }

            FootTurn = clamp(round(FootTurn), 1, 4);
            if (M != 5 && M != 5.1 && M != 7.1 && M != 7.2 && M != 7.3 && instance_exists(objBKpath))
            {
                for (var _fi = 1; _fi <= 4; _fi += 1)
                {
                    if (instance_exists(foot[_fi]))
                    {
                        with (foot[_fi])
                        {
                            if (instance_exists(TARGET))
                            {
                                with (TARGET)
                                {
                                    scrBK_ConnectToPath(FOOT.x, FOOT.y);
                                    image_angle = 90 + scrBK_pathAngle();
                                    path_position = path_get_nearest_pos(objBKpath.mypath, x, y);
                                    pOsition = path_position;
                                    SetStep = 0;
                                }
                                x = TARGET.x;
                                y = TARGET.y;
                                ANGLE = TARGET.image_angle;
                                oldX = x;
                                oldY = y;
                                targX = x;
                                targY = y;
                                targAng = ANGLE;
                                oldAng = ANGLE;
                            }
                            M = 2;
                            PROG = 0;
                        }
                    }
                }
                if (instance_exists(foot[FootTurn]))
                {
                    foot[FootTurn].M = 0;
                }
            }

            if (DEAD)
            {
                d_gravity = 0;
                d_hspeed = 0;
                d_vspeed = 0;
                if (M == 7.3)
                {
                    M = 7.1;
                    UPPP = -186;
                    UPPPspd = 0;
                }
                else if (M == 0 && CheckAlarm(4) <= 0 && CheckAlarm(5) <= 0 && CheckAlarm(6) <= 0)
                {
                    alarmSet(4, 30);
                }
                else if (M != 0 && M != 1 && M != 7 && M != 7.1)
                {
                    M = 1;
                    startupPROG = 1;
                }
            }
            else if (M == 5)
            {
                d_gravity = 0.5;
                d_vspeed = max(coop_boss_net_vy, 4);
                for (var _f5 = 1; _f5 <= 4; _f5 += 1)
                {
                    if (instance_exists(foot[_f5]))
                    {
                        with (foot[_f5])
                        {
                            flPdst = point_distance(x, y, other.x, other.y);
                            flPdir = point_direction(other.x, other.y, x, y);
                            AngleOffset = other.ANGLE;
                        }
                    }
                }
            }
            else if (M == 5.1)
            {
                d_gravity = 0.5;
                angleSpd = max(angleSpd, 6);
            }
            else
            {
                d_gravity = 0;
                d_hspeed = 0;
                d_vspeed = 0;
                if (M == 7.3 && CheckAlarm(1) <= 0)
                {
                    alarmSet(1, 120);
                }
                else if (M == 7.2 && INTRODUCTION && CheckAlarm(1) <= 0)
                {
                    alarmSet(1, 15);
                }
                else if (M == 9.2 && CheckAlarm(2) <= 0)
                {
                    alarmSet(2, 60);
                }
                else if (M == 9.1)
                {
                    barfspd = variable_instance_exists(id, "barfspd") ? min(barfspd, -0.5) : -0.5;
                }
                else if (M == 0 && CheckAlarm(4) <= 0 && CheckAlarm(5) <= 0 && CheckAlarm(6) <= 0 && CheckAlarm(7) <= 0)
                {
                    alarmSet(4, 25);
                }
                else if (M == 1)
                {
                    startupPROG = max(startupPROG, 0.5);
                }
            }
        }
        else if (object_index == objMurk)
        {
            if (CheckAlarm(0) <= 0) { alarmSet(0, 8); }
            if (CheckAlarm(10) <= 0) { alarmSet(10, 80); }
            if (LIVE && !DEAD && CheckAlarm(5) <= 0)
            {
                alarmSet(5, 120);
            }
        }
    }

    var tgt = scrCoopGetBossAggroTarget();
    if (tgt != noone && instance_exists(tgt))
    {
        coop_tgt_inst = tgt;
        coop_tgt_x = tgt.x;
        coop_tgt_y = tgt.y;
        if (object_index == objChefnaquer)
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
function scrCoopCanOpenFG18_9()
{
    if (variable_global_exists("bossmode_active") && global.bossmode_active)
    {
        return false;
    }
    if (!global.boss[2] && global.RVAR[4] != 1)
    {
        return false;
    }
    if (instance_exists(objSpierBlione) || instance_exists(objSpierBlioneCreator) || instance_exists(objBossHP))
    {
        return false;
    }
    if (instance_exists(objSpierBlioneHuis1))
    {
        var huis_busy = false;
        with (objSpierBlioneHuis1)
        {
            if (CheckAlarm(0) > 0 || CheckAlarm(1) > 0 || (variable_instance_exists(id, "fleeback") && fleeback == 1))
            {
                huis_busy = true;
            }
        }
        if (huis_busy)
        {
            return false;
        }
    }
    return true;
}
function scrCoopEnsureBlafknoftBossHP(arg0, arg1)
{
    var cur_hp1 = arg0;
    var max_hp2 = arg1;
    if (!instance_exists(objBKrock))
    {
        return 0;
    }
    var _ens_ok = 0;
    with (objBKrock)
    {
        _ens_ok = scrCoopEnsureBossHPForInstance(id, cur_hp1, max_hp2, "blafknoft_sync");
    }
    if (!instance_exists(objBossCameraV2) && instance_exists(objCamera) && instance_exists(objBlafknoft) && !objBlafknoft.DEAD)
    {
        scrBossCameraCreate();
    }
    return _ens_ok;
}
function scrCoopDescribeObject(arg0)
{
    var o = round(arg0);
    if (o >= 0 && object_exists(o))
    {
        return object_get_name(o) + "(#" + string(o) + ")";
    }
    return "obj#" + string(o);
}
function scrCoopEnsureBossHPForInstance(arg0, arg1, arg2, arg3)
{
    var t_inst = arg0;
    var cur_hp1 = arg1;
    var max_hp2 = arg2;
    var src_tag = string(arg3);
    if (t_inst == noone || t_inst <= 0 || !instance_exists(t_inst))
    {
        return 0;
    }
    with (t_inst)
    {
        if (object_index == objMiniBlendbjick || object_index == objFishyboss || object_index == objHarft)
        {
            return 0;
        }
        if (variable_instance_exists(id, "Hp"))
        {
            if (max_hp2 > 0)
            {
                Hp[2] = max_hp2;
            }
            if (cur_hp1 >= 0 || Hp[1] > cur_hp1)
            {
                Hp[1] = max(0, cur_hp1);
            }
        }
        if (object_index == objKingCone)
        {
            if (instance_exists(objDSKCintro))
            {
                with (objDSKCintro)
                {
                    if (variable_instance_exists(id, "PARALYZE") && PARALYZE != -1 && instance_exists(PARALYZE))
                    {
                        with (PARALYZE) { instance_destroy(); }
                    }
                    instance_destroy();
                }
                if (instance_exists(objDSboboMoveToX))
                {
                    with (objDSboboMoveToX) { instance_destroy(); }
                }
                if (instance_exists(objDSparalyzeBoboAlarm))
                {
                    with (objDSparalyzeBoboAlarm) { instance_destroy(); }
                }
                if (instance_exists(objBobo) && !global.coop_downed)
                {
                    objBobo.PARALYZED = 0;
                }
            }
            if (instance_exists(objHoteldoor))
            {
                with (objHoteldoor) { open = false; }
            }
        }
        else if (object_index == objChefnaquer)
        {
            if (instance_exists(objChefnaquerIntroController))
            {
                with (objChefnaquerIntroController) { instance_destroy(); }
            }
        }

        if (!instance_exists(objBossHP))
        {
            var _saved_fspawn = (variable_global_exists("coop_force_spawning_boss") && global.coop_force_spawning_boss);
            global.coop_force_spawning_boss = true;
            var _want_hp2 = (max_hp2 > 0) ? max_hp2 : (variable_instance_exists(id, "Hp") ? Hp[2] : 150);
            var _want_hp1 = max(0, cur_hp1);
            if (object_index == objBankkrentDefinitiveController && variable_instance_exists(id, "LightHP"))
            {
                scrBossInitialize(_want_hp2, _want_hp1, LightHP);
            }
            else
            {
                scrBossInitialize(_want_hp2, _want_hp1);
            }
            if (variable_instance_exists(id, "Hp"))
            {
                Hp[2] = _want_hp2;
                Hp[1] = _want_hp1;
            }
            var _ens_mult = max(1.0, scrCoopGetBossHpMultiplier());
            coop_base_hp2 = max(1, round(_want_hp2 / _ens_mult));
            coop_applied_mult = _ens_mult;
            if (object_index == objKnevis && !instance_exists(objBossCameraV2) && instance_exists(objCamera))
            {
                scrBossCameraCreate();
            }
            if (instance_exists(objBossHP))
            {
                HPdisplay = instance_find(objBossHP, 0);
                HPdisplay.HpMax = _want_hp2;
                HPdisplay.HpCur = _want_hp1;
            }
            global.coop_force_spawning_boss = _saved_fspawn;
            scrCoopLog("[BOSS_HP_ENSURE] Created objBossHP via " + src_tag + " for " + scrCoopDescribeObject(object_index) + " hp=" + string(_want_hp1) + "/" + string(_want_hp2));
        }
        if (instance_exists(objBossHP))
        {
            scrBossHPupdate();
        }
    }
    return 1;
}
function scrCoopFindAnyLiveBoss()
{
    if (instance_exists(objFishyboss))
    {
        var fb = instance_find(objFishyboss, 0);
        if (instance_exists(fb) && fb.Hp[1] > 0 && (!variable_instance_exists(fb, "coop_boss_loot_done") || !fb.coop_boss_loot_done))
        {
            return fb;
        }
    }
    if (instance_exists(objBlafknoft))
    {
        var bk = instance_find(objBlafknoft, 0);
        if (instance_exists(bk) && variable_instance_exists(bk, "DEAD"))
        {
            if (!bk.DEAD && (bk.INTRODUCTION || bk.M != 7.2 || bk.alarm[1] > 0 || instance_exists(objBossHP) || instance_exists(objBKrockdoor)))
            {
                return bk;
            }
            if (bk.DEAD && !bk.readyforEND && instance_exists(objBKrock))
            {
                return bk;
            }
        }
    }
    if (instance_exists(objBlendbjick))
    {
        var bb = instance_find(objBlendbjick, 0);
        if (instance_exists(bb) && !bb.DYING && bb.Hp[1] > 0)
        {
            return bb;
        }
    }
    if (instance_exists(objMurk))
    {
        var mk = instance_find(objMurk, 0);
        if (instance_exists(mk) && mk.LIVE && !mk.DEAD && instance_exists(objMurkMask) && objMurkMask.Hp[1] > 0)
        {
            return mk;
        }
    }
    if (instance_exists(objDustboss))
    {
        var db = instance_find(objDustboss, 0);
        if (instance_exists(db) && db.Hp[1] > 0) { return db; }
    }
    if (instance_exists(objKingCone))
    {
        var kc = instance_find(objKingCone, 0);
        if (instance_exists(kc) && variable_instance_exists(kc, "Hp") && kc.Hp[1] > 0 && (instance_exists(objBossHP) || (variable_instance_exists(kc, "ATK") && kc.ATK >= 0) || kc.alarm[5] > 0)) { return kc; }
    }
    if (instance_exists(objTLWF))
    {
        var tl = instance_find(objTLWF, 0);
        if (instance_exists(tl) && tl.ANGRY && tl.Hp[1] > 0) { return tl; }
    }
    if (instance_exists(objChefnaquer))
    {
        var ch = instance_find(objChefnaquer, 0);
        if (instance_exists(ch) && scrCoopBossGetSyncKind(ch) > 0 && ch.Hp[1] > 0) { return ch; }
    }
    if (room != rm_9_13 && instance_exists(objSpierBlione))
    {
        var sb = instance_find(objSpierBlione, 0);
        if (instance_exists(sb) && sb.object_index == objSpierBlione && scrCoopBossGetSyncKind(sb) > 0 && sb.Hp[1] > 0) { return sb; }
    }
    if (instance_exists(objHarft))
    {
        var hf = instance_find(objHarft, 0);
        if (instance_exists(hf) && scrCoopBossGetSyncKind(hf) > 0 && (!variable_instance_exists(hf, "Hp") || hf.Hp[1] > 0)) { return hf; }
    }
    if (instance_exists(objVerminCreator))
    {
        return instance_find(objVerminCreator, 0);
    }
    if (instance_exists(objKnevis))
    {
        var kn = instance_find(objKnevis, 0);
        if (instance_exists(kn) && (!variable_instance_exists(kn, "LAST_KOTS") || !kn.LAST_KOTS || kn.barf_ani <= 1500)) { return kn; }
    }
    if (instance_exists(objSlabFnakkerBoss))
    {
        var sfb = instance_find(objSlabFnakkerBoss, 0);
        if (instance_exists(sfb) && sfb.BOSS_STARTED && (instance_exists(objFnakSlab1) || instance_exists(objFnakSlab2))) { return sfb; }
    }
    if (instance_exists(objAllFnakkersAreAMiniBossController))
    {
        var afc = instance_find(objAllFnakkersAreAMiniBossController, 0);
        if (instance_exists(afc) && afc.Hp[1] > 0) { return afc; }
    }
    if (instance_exists(objBramFight))
    {
        var bf = instance_find(objBramFight, 0);
        if (instance_exists(bf) && bf.Hp[1] > 0) { return bf; }
    }
    if (instance_exists(objBankkrentDefinitivePhase1Controller))
    {
        var bkp1 = instance_find(objBankkrentDefinitivePhase1Controller, 0);
        if (instance_exists(bkp1) && bkp1.Hp[1] > 0) { return bkp1; }
    }
    if (instance_exists(objBankkrentDefinitiveController))
    {
        var bkp2 = instance_find(objBankkrentDefinitiveController, 0);
        if (instance_exists(bkp2) && bkp2.ACTIVE && !bkp2.final_cutscene && bkp2.LightHP > 0) { return bkp2; }
    }
    if (instance_exists(objBankkrentBossController))
    {
        var bkold = instance_find(objBankkrentBossController, 0);
        if (instance_exists(bkold) && bkold.Hitable && bkold.Hp[1] > 0) { return bkold; }
    }
    if (instance_exists(objBossHP))
    {
        var _any_owner = noone;
        with (all)
        {
            if (variable_instance_exists(id, "HPdisplay") && HPdisplay > 0 && instance_exists(HPdisplay) && HPdisplay.object_index == objBossHP)
            {
                if (!variable_instance_exists(id, "Hp") || Hp[1] > 0)
                {
                    _any_owner = id;
                }
            }
        }
        if (_any_owner != noone)
        {
            return _any_owner;
        }
    }
    return noone;
}
function scrCoopTriggerBlafknoftImplodeLoot()
{
    if (!instance_exists(objBlafknoft))
    {
        return 0;
    }
    with (objBlafknoft)
    {
        if (variable_instance_exists(id, "coop_bk_imploded") && coop_bk_imploded)
        {
            return 0;
        }
        coop_bk_imploded = true;
        if (SPITOUTBOBO && instance_exists(objBobo) && (!variable_global_exists("coop_downed") || !global.coop_downed))
        {
            SPITOUTBOBO = false;
            objBobo.visible = true;
            objBobo.y = min(y - 80, 820);
        }
    }
    if (instance_exists(objBKrock))
    {
        with (objBKrock)
        {
            Hp[1] = 0;
            image_index = 4;
            AngShake2 = 3;
            repeat (35)
            {
                var _hx = x + lengthdir_x(random(292) - 72, ANG) + lengthdir_x(random(300) - 320, ANG - 90);
                var _hy = y + lengthdir_y(random(292) - 72, ANG) + lengthdir_y(random(300) - 320, ANG - 90);
                instance_create(_hx, _hy, objHp1);
            }
        }
    }
    if (!instance_exists(objDSblafknoftImplode) && instance_exists(objBlafknoft) && instance_exists(objBKrock))
    {
        with (objBlafknoft)
        {
            instance_create(x, y, objDSblafknoftImplode);
        }
        with (objBlione1)
        {
            scrCreateDialogueBGsmall("Blione", "BlafknoftDEAD", id);
        }
        with (objSpierBlione2_blafknoft)
        {
            scrCreateDialogueBGsmall("Blione", "BlafknoftDEAD", id);
        }
        scrShakeScreen(4);
        scrScreenFlash(16777215, 0.02, 0.1, 0);
        scrSound(6);
        scrSound(16);
    }
    return 1;
}
function scrCoopDescribeLiveBossState()
{
    var lb = scrCoopFindAnyLiveBoss();
    if (lb == noone || !instance_exists(lb))
    {
        return "none";
    }
    var desc = scrCoopDescribeObject(lb.object_index) + "#" + string(lb.id);
    if (lb.object_index == objBlafknoft)
    {
        var rhp = instance_exists(objBKrock) ? (string(objBKrock.Hp[1]) + "/" + string(objBKrock.Hp[2])) : "no_rock";
        desc += "(M=" + string(lb.M) + ",INTRO=" + string(lb.INTRODUCTION) + ",DEAD=" + string(lb.DEAD) + ",rockHP=" + rhp + ")";
    }
    else if (lb.object_index == objMurk)
    {
        var mhp = instance_exists(objMurkMask) ? (string(objMurkMask.Hp[1]) + "/" + string(objMurkMask.Hp[2])) : "no_mask";
        desc += "(M=" + string(lb.M) + ",LIVE=" + string(lb.LIVE) + ",DEAD=" + string(lb.DEAD) + ",maskHP=" + mhp + ")";
    }
    else if (variable_instance_exists(lb, "Hp") && is_array(lb.Hp) && array_length(lb.Hp) > 2)
    {
        desc += "(HP=" + string(lb.Hp[1]) + "/" + string(lb.Hp[2]) + ")";
    }
    return desc;
}
function scrCoopLogRoomEnterDiag()
{
    var cur_rm = scrCoopGetActualRoom();
    if (cur_rm < 0)
    {
        return 0;
    }
    var same_n = scrCoopSameRoomCount();
    var r_auth = scrCoopGetRoomAuthorityPid(cur_rm);
    var b_auth = scrCoopGetBossAuthorityPid(cur_rm);
    var am_bauth = scrCoopAmIBossAuthority(cur_rm);
    var pre_ok = scrCoopIsLocalBossPrereqMet(cur_rm, 0);
    var in_cut = scrCoopIsLocalInDialogueOrCutscene();
    var in_act = scrCoopIsLocalInActiveBossFight();
    var ar_lck = scrCoopIsBossArenaLocked();
    var has_bhp = instance_exists(objBossHP);
    var lb_str = scrCoopDescribeLiveBossState();
    if (same_n > 0 || has_bhp || in_act || ar_lck || lb_str != "none")
    {
        scrCoopLog("[ROOM_ENTER] same_rm=" + string(same_n) + " room_auth=P" + string(r_auth) + " boss_auth=P" + string(b_auth) + "(me=" + string(am_bauth) + ") prereq=" + string(pre_ok) + " cutscene=" + string(in_cut) + " active_boss=" + string(in_act) + " arena_lock=" + string(ar_lck) + " has_BossHP=" + string(has_bhp) + " live_boss=" + lb_str);
    }
    return 1;
}
function scrCoopLogMissingBossHpDiag(arg0)
{
    var rm_id = arg0;
    var reason = "UNKNOWN";
    if (rm_id == rm_15_12 || rm_id == rm_22_12)
    {
        reason = "FISHYBOSS_HAS_NO_HP_BAR_IN_STORY_MODE";
    }
    else if (!scrCoopIsLocalBossPrereqMet(rm_id, 0))
    {
        reason = "PREREQ_NOT_MET (local story flag/boss defeated flag blocks sync)";
    }
    else if (scrCoopIsLocalInDialogueOrCutscene())
    {
        reason = "IN_DIALOGUE_OR_CUTSCENE (waiting for local dialogue/intro to finish)";
    }
    else if (scrCoopFindAnyLiveBoss() == noone)
    {
        reason = "NO_LOCAL_LIVE_BOSS_INSTANCE (requesting full room sync from authority)";
        scrCoopSendReqRoomSync(rm_id);
    }
    else
    {
        reason = "BOSS_EXISTS_WITHOUT_OBJBOSSHP (requesting pkt22/pkt33 resync from authority)";
        scrCoopSendReqRoomSync(rm_id);
    }
    var b_auth = scrCoopGetBossAuthorityPid(rm_id);
    var rx_seq = (instance_exists(objCoopManager) && b_auth >= 1 && b_auth <= 4) ? objCoopManager.boss_rx_seq[b_auth] : -1;
    scrCoopLog("[BOSS_HP_WATCHDOG_DIAG] Teammate in_boss=1 for 2s while local objBossHP=0 -> reason=" + reason + " | boss_auth=P" + string(b_auth) + " auth_rx_seq=" + string(rx_seq) + " live_boss=" + scrCoopDescribeLiveBossState());
    return 1;
}
function scrCoopShowDebugToast(arg0)
{
    var tmsg = string(arg0);
    if (instance_exists(objCoopManager))
    {
        objCoopManager.debug_toast_msg = tmsg;
        objCoopManager.debug_toast_timer = 240;
    }
    scrCoopLog("[DEBUG_HOTKEY] " + tmsg);
    return 1;
}
function scrCoopParseAnyRoomXY(arg0)
{
    var rm_id = arg0;
    var res;
    res[0] = false;
    res[1] = 0;
    res[2] = 0;
    if (rm_id < 0 || !room_exists(rm_id))
    {
        return res;
    }
    var rname = room_get_name(rm_id);
    if (string_pos("rm_", rname) != 1)
    {
        return res;
    }
    var rest = string_delete(rname, 1, 3);
    var upos = string_pos("_", rest);
    if (upos <= 1 || upos >= string_length(rest))
    {
        return res;
    }
    var sx = string_copy(rest, 1, upos - 1);
    var sy = string_copy(rest, upos + 1, string_length(rest) - upos);
    if (string_pos("_", sy) > 0)
    {
        return res;
    }
    var neg_x = false;
    var c1x = string_char_at(sx, 1);
    if (c1x == "m" || c1x == "-")
    {
        neg_x = true;
        sx = string_delete(sx, 1, 1);
    }
    var neg_y = false;
    var c1y = string_char_at(sy, 1);
    if (c1y == "m" || c1y == "-")
    {
        neg_y = true;
        sy = string_delete(sy, 1, 1);
    }
    if (string_length(sx) <= 0 || string_digits(sx) != sx || string_length(sy) <= 0 || string_digits(sy) != sy)
    {
        return res;
    }
    var rx = round(real(sx)) * (neg_x ? -1 : 1);
    var ry = round(real(sy)) * (neg_y ? -1 : 1);
    if (abs(rx) > 5000 || abs(ry) > 5000 || (rx == 111 && ry == 111))
    {
        return res;
    }
    res[0] = true;
    res[1] = rx;
    res[2] = ry;
    return res;
}
function scrCoopGuardLiftCrush(arg0, arg1)
{
    var lift_inst = arg0;
    var lift_vsp = arg1;
    if (!instance_exists(objBobo) || !instance_exists(lift_inst))
    {
        return 0;
    }
    if (lift_inst.BOBO_INSIDE || lift_vsp <= 0)
    {
        return 0;
    }
    with (objBobo)
    {
        var pinched_solid = place_meeting(x, y, parSolid);
        var pinched_lift_floor = (room == rm_12_12 && y > 430 && bbox_right > (lift_inst.bbox_left + 4) && bbox_left < (lift_inst.bbox_right - 4) && bbox_top < (lift_inst.bbox_bottom + 8));
        if (pinched_solid || pinched_lift_floor)
        {
            y -= lift_vsp;
            if (room == rm_12_12 || place_meeting(x, y, lift_inst))
            {
                if (x < lift_inst.x)
                {
                    x = lift_inst.bbox_left - 15;
                }
                else
                {
                    x = lift_inst.bbox_right + 15;
                }
                if (room == rm_12_12 && y > 416)
                {
                    y = 398;
                }
                yprevious = y;
                vsp = 0;
                fvsp = 0;
                d_vspeed = 0;
            }
        }
    }
    return 1;
}
function scrCoopPreRoomChangeGuard(arg0)
{
    var swap_dir = arg0;
    if (room_width > 0 && room_width <= 700 && room_height > 0 && room_height <= 500)
    {
        var p = scrCoopParseAnyRoomXY(room);
        if (p[0] && (global.room_x != p[1] || global.room_y != p[2]))
        {
            scrCoopLog("[ROOM_SYNC_FIX] Resynced drifted global.room_x/y (" + string(global.room_x) + "," + string(global.room_y) + ") -> (" + string(p[1]) + "," + string(p[2]) + ") in " + room_get_name(room));
            global.room_x = p[1];
            global.room_y = p[2];
            global.room_x_previous = p[1];
            global.room_y_previous = p[2];
        }
    }
    if (room == rm_12_12 && swap_dir == 4)
    {
        global.room_x = 12;
        global.room_y = 12;
        global.room_x_previous = 12;
        global.room_y_previous = 12;
        if (instance_exists(objBobo))
        {
            with (objBobo)
            {
                x = (x < 344) ? 250 : 438;
                y = 398;
                xprevious = x;
                yprevious = y;
                vsp = 0;
                fvsp = 0;
                d_vspeed = 0;
            }
        }
        scrCoopLog("[ROOM_GUARD] Prevented #1337 elevator shaft clip rm_12_12 -> rm_12_13; rescued Bobo onto ground floor.");
        return true;
    }
    return false;
}
function scrCoopResetBossCamerasAndView()
{
    if (instance_exists(objBossCameraV2))
    {
        scrBossCameraEnd();
        with (objBossCameraV2) { instance_destroy(); }
    }
    if (instance_exists(objBossCameraMini))
    {
        with (objBossCameraMini) { instance_destroy(); }
    }
    if (instance_exists(objBankCam))
    {
        with (objBankCam) { instance_destroy(); }
    }
    if (variable_global_exists("view_width") && variable_global_exists("view_height") && global.view_width > 0 && global.view_height > 0)
    {
        camera_set_view_size(view_camera[0], global.view_width, global.view_height);
        global.view0_width = global.view_width;
        global.view0_height = global.view_height;
    }
    return 1;
}
function scrCoopGrantBossTestLoadout(arg0)
{
    var rname = string(arg0);
    if (!instance_exists(objBobo))
    {
        return "no_bobo";
    }
    var granted = "";
    if (scrCheckWehaQ(1) <= 0)
    {
        scrAddItemToInventory(1);
        granted += "+胶胶枪";
    }
    if (scrCheckWehaQ(2) <= 0)
    {
        scrAddItemToInventory(2);
        granted += "+水桶";
    }
    global.powerup[2] = max(global.powerup[2], 1);
    global.powerup[5] = max(global.powerup[5], 1);
    if (instance_exists(objBluswdisp))
    {
        with (objBluswdisp)
        {
            water = maxwater;
        }
    }

    var is_dark_boss = (rname == "rm_9_13" || rname == "rm_8_205");
    if (is_dark_boss)
    {
        if (scrCheckWehaQ(13) <= 0)
        {
            scrAddItemToInventory(13);
            granted += "+矿工帽";
        }
        if (scrCheckWehaQ(5) <= 0)
        {
            scrAddItemToInventory(5);
        }
        if (scrCheckWehaQ(105) <= 0)
        {
            scrAddItemToInventory(105, 16777215, 3);
            granted += "+照明灯泡";
        }
    }

    var is_mid_late = (rname == "rm_2_12" || rname == "rm_8_205" || rname == "rm_24_399" || rname == "rm_18_404" || rname == "rm_44_395" || rname == "rm_42_402" || rname == "rm_45_398" || rname == "rm_43_394" || rname == "rm_39_402" || rname == "rm_1002_8");
    if (is_mid_late)
    {
        if (scrCheckWehaQ(97) <= 0) { scrAddItemToInventory(97); }
        if (scrCheckWehaQ(98) <= 0) { scrAddItemToInventory(98); }
        if (scrCheckWehaQ(99) <= 0) { scrAddItemToInventory(99); }
        global.powerup[1] = max(global.powerup[1], 1);
        if (scrCheckWehaQ(15) <= 0)
        {
            scrAddItemToInventory(15);
            granted += "+重炮";
        }
        if (scrCheckWehaQ(53) <= 0)
        {
            scrAddItemToInventory(53);
        }
    }

    if (rname == "rm_18_404")
    {
        if (scrCheckWehaQ(42) <= 0)
        {
            scrAddItemToInventory(42);
            granted += "+潜水服";
        }
    }

    if (rname == "rm_39_402" || rname == "rm_1002_8")
    {
        if (scrCheckWehaQ(75) <= 0)
        {
            scrAddItemToInventory(75);
            granted += "+布莱克斯";
        }
        if (scrCheckWehaQ(76) <= 0)
        {
            scrAddItemToInventory(76);
            granted += "+布莱卡斯";
        }
    }

    with (objBobo)
    {
        gotGumgumgun = true;
        if (scrCheckWehaQ(15) > 0)
        {
            gotBazooka = true;
        }
        PARALYZED = 0;
        heath = 0;
        poison = 0;
        DEAD = 0;
        visible = true;
        mask_index = sprBoboMask;
        Hp[2] = max(Hp[2], 50);
        Hp[1] = Hp[2];
        if (rname == "rm_18_404")
        {
            curItem = 42;
            scrWepAdObj();
            scrWEAPTO(42);
        }
        else if (curItem <= 0 || (curItem == 42 && rname != "rm_18_404"))
        {
            curItem = 1;
            scrWepAdObj();
            scrWEAPTO(1);
        }
    }
    if (string_length(granted) <= 0)
    {
        granted = "道具已齐";
    }
    return granted;
}
function scrCoopApplyPostBossWarpSetup()
{
    if (!instance_exists(objCoopManager))
    {
        return 0;
    }
    var wx = objCoopManager.debug_pending_warp_x;
    var wy = objCoopManager.debug_pending_warp_y;
    objCoopManager.debug_pending_warp_rm = -1;

    if (instance_exists(objBobo))
    {
        with (objBobo)
        {
            x = wx;
            y = wy;
            xprevious = wx;
            yprevious = wy;
            xstart = wx;
            ystart = wy;
            wspeed = 0;
            vsp = 0;
            fhsp = 0;
            fvsp = 0;
            d_hspeed = 0;
            d_vspeed = 0;
            PARALYZED = 0;
            DEAD = 0;
            visible = true;
            if (room == rm_18_404)
            {
                move = 9;
                swim_float = false;
                if (curItem != 42)
                {
                    curItem = 42;
                    scrWepAdObj();
                    scrWEAPTO(42);
                }
            }
            else
            {
                if (move >= 9 && move < 10)
                {
                    move = 0;
                }
            }
        }
        if (instance_exists(objCamera))
        {
            objCamera.x = wx;
            objCamera.y = wy;
        }
        if (room == rm_9_13 || room == rm_8_205)
        {
            var has_glow = false;
            if (instance_exists(objDSfoodeffectMain))
            {
                with (objDSfoodeffectMain)
                {
                    if (BOBO == objBobo.id && (ITEM == 105 || ITEM == 83))
                    {
                        ALARM = max(ALARM, 28800);
                        has_glow = true;
                    }
                }
            }
            if (!has_glow)
            {
                var fe = instance_create(objBobo.x, objBobo.y, objDSfoodeffectMain);
                fe.BOBO = objBobo.id;
                fe.ITEM = 105;
            }
        }
    }
    if (room == rm_45_398 && !global.boss[12] && !instance_exists(objFnakkerDrumcirkelController))
    {
        global.RVAR[38] = -1050;
        instance_create(wx, wy, objFnakkerDrumcirkelController);
    }
    return 1;
}
function scrCoopResetRoomBossFlag(arg0)
{
    var rm_id = arg0;
    var rname = (rm_id >= 0 && room_exists(rm_id)) ? room_get_name(rm_id) : "";
    var reset_tag = "none";
    if (rname == "rm_20_10") { global.boss[0] = false; reset_tag = "boss[0]=0(Slak)"; }
    else if (rname == "rm_15_12" || rname == "rm_22_12")
    {
        global.boss[1] = false;
        global.Quest[1] = max(global.Quest[1], 2);
        global.Quest[4] = max(global.Quest[4], 1);
        reset_tag = "boss[1]=0,Quest[4]=1(Fishyboss)";
    }
    else if (rname == "rm_18_9")
    {
        global.boss[2] = false;
        global.boss[4] = false;
        global.RVAR[1] = max(global.RVAR[1], 3);
        global.RVAR[3] = 0;
        global.RVAR[4] = 0;
        reset_tag = "boss[2]=0,boss[4]=0(SpierBlione)";
    }
    else if (rname == "rm_19_12")
    {
        global.boss[3] = false;
        global.Quest[5] = max(global.Quest[5], 1);
        reset_tag = "boss[3]=0,Quest[5]=1(Blendbjick)";
    }
    else if (rname == "rm_9_13") { global.boss[4] = false; reset_tag = "boss[4]=0(Blafknoft)"; }
    else if (rname == "rm_13_12") { global.boss[5] = false; reset_tag = "boss[5]=0(KingCone)"; }
    else if (rname == "rm_11_8") { global.boss[6] = false; reset_tag = "boss[6]=0(Dustboss)"; }
    else if (rname == "rm_2_12") { global.boss[7] = false; reset_tag = "boss[7]=0(Stoplight/TLWF)"; }
    else if (rname == "rm_8_205") { global.boss[8] = false; reset_tag = "boss[8]=0(Murk)"; }
    else if (rname == "rm_24_399")
    {
        global.boss[9] = false;
        global.CurrentWorld = 8;
        var pstage = scrPopostadStoryStage();
        if (pstage >= 1 && pstage <= 3)
        {
            global.RVAR[104] = 1;
        }
        reset_tag = "boss[9]=0(Vermin)";
    }
    else if (rname == "rm_18_404") { global.boss[10] = false; reset_tag = "boss[10]=0(Breevis/Knevis)"; }
    else if (rname == "rm_42_402")
    {
        global.boss[11] = false;
        global.boss[13] = false;
        global.boss[14] = true;
        global.RVAR[43] = false;
        global.RVAR[44] = false;
        reset_tag = "boss[11]=0(BibFnakkers)";
    }
    else if (rname == "rm_38_402")
    {
        global.boss[11] = false;
        global.boss[13] = true;
        global.boss[14] = true;
        global.RVAR[43] = false;
        global.RVAR[44] = false;
        reset_tag = "boss[11]=0(BibFnakkersAlt)";
    }
    else if (rname == "rm_45_398") { global.boss[12] = false; global.RVAR[38] = -1050; reset_tag = "boss[12]=0(ChurchFnak)"; }
    else if (rname == "rm_43_394") { global.boss[13] = false; global.RVAR[45] = 1; reset_tag = "boss[13]=0(Chefnaquer)"; }
    else if (rname == "rm_44_395") { global.boss[14] = false; reset_tag = "boss[14]=0(FnakkerFriends)"; }
    else if (rname == "rm_39_402") { global.boss[15] = false; global.boss[14] = true; global.boss[13] = true; reset_tag = "boss[15]=0(BankkrentP1)"; }
    else if (rname == "rm_1002_8") { global.boss[16] = false; global.CurrentWorld = 98; reset_tag = "boss[16]=0(BankkrentP2)"; }
    else if (instance_exists(objHarft)) { global.boss[19] = false; reset_tag = "boss[19]=0(Zwepel/Harft)"; }
    return reset_tag;
}
function scrCoopDebugWarpBossRoom(arg0)
{
    if (!instance_exists(objCoopManager))
    {
        return 0;
    }
    var step_dir = (arg0 < 0) ? -1 : 1;
    var total_warps = 16;
    var next_idx = 0;
    if (objCoopManager.debug_boss_warp_idx < 0)
    {
        next_idx = (step_dir < 0) ? (total_warps - 1) : 0;
    }
    else
    {
        next_idx = objCoopManager.debug_boss_warp_idx + step_dir;
        if (next_idx >= total_warps || next_idx < 0)
        {
            next_idx = (next_idx + total_warps) mod total_warps;
        }
    }
    objCoopManager.debug_boss_warp_idx = next_idx;

    var rname = "rm_9_13";
    var label = "#4 Blafknoft(巨岩怪)";
    var rx = 9;
    var ry = 13;
    var wx = 1250;
    var wy = 762;
    switch (next_idx)
    {
        case 0: rname = "rm_9_13"; label = "#4 Blafknoft(巨岩怪)"; rx = 9; ry = 13; wx = 1250; wy = 762; break;
        case 1: rname = "rm_15_12"; label = "#1 Fishyboss(沼跃鱼)"; rx = 15; ry = 12; wx = 380; wy = 229; break;
        case 2: rname = "rm_18_9"; label = "#2 SpierBlione(花狮王)"; rx = 18; ry = 9; wx = 259; wy = 301; break;
        case 3: rname = "rm_19_12"; label = "#3 Blendbjick(巨灵板)"; rx = 19; ry = 12; wx = 225; wy = 301; break;
        case 4: rname = "rm_13_12"; label = "#5 KingCone(甜筒怪)"; rx = 13; ry = 12; wx = 174; wy = 290; break;
        case 5: rname = "rm_11_8"; label = "#6 Dustboss(污妖王)"; rx = 11; ry = 8; wx = 431; wy = 269; break;
        case 6: rname = "rm_2_12"; label = "#7 Stoplight(红绿灯)"; rx = 2; ry = 12; wx = 334; wy = 269; break;
        case 7: rname = "rm_8_205"; label = "#8 Murk(大锅怪)"; rx = 8; ry = 205; wx = 176; wy = 192; break;
        case 8: rname = "rm_24_399"; label = "#9 Vermin(虫灾)"; rx = 24; ry = 399; wx = 525; wy = 333; break;
        case 9: rname = "rm_18_404"; label = "#10 Breevis(海底布瑞维斯)"; rx = 18; ry = 404; wx = 700; wy = 612; break;
        case 10: rname = "rm_44_395"; label = "#14 FnakFriends(友人团)"; rx = 44; ry = 395; wx = 458; wy = 205; break;
        case 11: rname = "rm_42_402"; label = "#11 BibFnakkers(双煞)"; rx = 42; ry = 402; wx = 324; wy = 221; break;
        case 12: rname = "rm_45_398"; label = "#12 ChurchFnak(教堂)"; rx = 45; ry = 398; wx = 195; wy = 317; break;
        case 13: rname = "rm_43_394"; label = "#13 Chefnaquer(大厨)"; rx = 43; ry = 394; wx = 275; wy = 341; break;
        case 14: rname = "rm_39_402"; label = "#15 Bankkrent1(班克伦特1)"; rx = 39; ry = 402; wx = 510; wy = 317; break;
        case 15: rname = "rm_1002_8"; label = "#16 Bankkrent2(班克伦特2)"; rx = 1002; ry = 8; wx = 992; wy = 910; break;
    }

    var target_rm = asset_get_index(rname);
    if (target_rm < 0 || !room_exists(target_rm))
    {
        scrCoopShowDebugToast("Warp failed: room not found " + rname);
        return 0;
    }
    if (variable_global_exists("coop_downed") && global.coop_downed)
    {
        scrCoopReviveLocalPlayer(1.0, false);
    }
    scrCancelAllDialoguesAndChoices();
    scrMusicEvent(-1);
    scrResetKillAllPersistentObjects();
    scrCoopResetBossCamerasAndView();
    if (instance_exists(objBossHP))
    {
        with (objBossHP) { instance_destroy(); }
    }

    global.room_x_previous = rx;
    global.room_y_previous = ry;
    global.room_x = rx;
    global.room_y = ry;
    scrGetCurrentWorld();

    var rtag = scrCoopResetRoomBossFlag(target_rm);
    var ltag = scrCoopGrantBossTestLoadout(rname);

    objCoopManager.debug_pending_warp_rm = target_rm;
    objCoopManager.debug_pending_warp_x = wx;
    objCoopManager.debug_pending_warp_y = wy;

    if (instance_exists(objBobo))
    {
        objBobo.x = wx;
        objBobo.y = wy;
        objBobo.xprevious = wx;
        objBobo.yprevious = wy;
        objBobo.xstart = wx;
        objBobo.ystart = wy;
        objBobo.wspeed = 0;
        objBobo.vsp = 0;
        objBobo.fhsp = 0;
        objBobo.fvsp = 0;
        objBobo.d_hspeed = 0;
        objBobo.d_vspeed = 0;
        objBobo.DEAD = 0;
        objBobo.visible = true;
    }
    if (instance_exists(objCamera))
    {
        objCamera.x = wx;
        objCamera.y = wy;
    }
    var dir_lbl = (step_dir < 0) ? scrCoopText("上个Boss", "PrevBoss") : scrCoopText("下个Boss", "NextBoss");
    scrCoopShowDebugToast(dir_lbl + " [" + string(next_idx + 1) + "/" + string(total_warps) + "] -> " + label + " [" + rname + "] (" + ltag + " | " + rtag + ")");
    room_goto(target_rm);
    return 1;
}
function scrCoopUpdateDebugHotkeys()
{
    if (!window_has_focus())
    {
        return 0;
    }
    if (instance_exists(objCoopMenu) && objCoopMenu.edit_field != -1)
    {
        return 0;
    }
    var ctrl_held = keyboard_check(vk_control);
    var shift_held = keyboard_check(vk_shift);

    if (ctrl_held && shift_held && keyboard_check_pressed(vk_f9))
    {
        if (!variable_global_exists("coop_debug_hotkeys"))
        {
            global.coop_debug_hotkeys = false;
        }
        global.coop_debug_hotkeys = !global.coop_debug_hotkeys;
        scrCoopSaveConfig();
        if (global.coop_debug_hotkeys)
        {
            scrCoopShowDebugToast(scrCoopText("调试热键已开启: F6上个Boss | F7下个Boss | F9自杀 | F10复活 | F11重进 | Shift+F11重置", "DEBUG_HOTKEYS ON: F6=PrevBoss | F7=NextBoss | F9=Suicide | F10=Revive | F11=Reload | Shift+F11=Reset"));
        }
        else
        {
            scrCoopShowDebugToast(scrCoopText("调试热键已关闭 (Ctrl+Shift+F9 可重新开启)", "DEBUG_HOTKEYS OFF (Ctrl+Shift+F9 to enable)"));
        }
        return 1;
    }

    if (!variable_global_exists("coop_debug_hotkeys") || !global.coop_debug_hotkeys)
    {
        return 0;
    }
    if (scrCoopIsInTitleScreen() || scrCoopIsGameFrozenByPause())
    {
        return 0;
    }

    if (keyboard_check_pressed(vk_f6) || (ctrl_held && !shift_held && keyboard_check_pressed(vk_f10)))
    {
        scrCoopDebugWarpBossRoom(-1);
        return 1;
    }

    if (keyboard_check_pressed(vk_f7) || (ctrl_held && !shift_held && keyboard_check_pressed(vk_f11)))
    {
        scrCoopDebugWarpBossRoom(1);
        return 1;
    }

    if (!ctrl_held && !shift_held && keyboard_check_pressed(vk_f9))
    {
        if (instance_exists(objBobo))
        {
            if (variable_global_exists("coop_downed") && global.coop_downed)
            {
                scrCoopShowDebugToast(scrCoopText("F9: 当前已处于倒地观战状态 (按 F10 可立刻复活)", "F9: Already downed/spectating (Press F10 to revive)"));
            }
            else if (objBobo.DEAD == 0)
            {
                if (instance_exists(objDSboboCantDie))
                {
                    with (objDSboboCantDie) { instance_destroy(); }
                }
                scrCoopShowDebugToast(scrCoopText("F9: 触发快速自杀 -> 检测观战拦截", "F9: Triggering suicide -> testing death-to-spectate intercept"));
                with (objBobo)
                {
                    Hp[1] = 0;
                    visible = true;
                    scrBoboDead();
                }
            }
        }
        return 1;
    }

    if (!ctrl_held && !shift_held && keyboard_check_pressed(vk_f10))
    {
        if (variable_global_exists("coop_downed") && global.coop_downed)
        {
            scrCoopReviveLocalPlayer(1.0, true);
            scrCoopShowDebugToast(scrCoopText("F10: 已从倒地观战满血复活", "F10: Revived from downed/spectate at 100% HP"));
        }
        else if (instance_exists(objBobo))
        {
            objBobo.Hp[1] = max(objBobo.Hp[2], 10);
            objBobo.heath = 0;
            objBobo.poison = 0;
            objBobo.PARALYZED = 0;
            objBobo.visible = true;
            scrCoopShowDebugToast(scrCoopText("F10: 本地血量与异常状态已回满", "F10: Local HP restored & status cleared"));
        }
        return 1;
    }

    if (!ctrl_held && keyboard_check_pressed(vk_f11))
    {
        if (variable_global_exists("coop_downed") && global.coop_downed)
        {
            scrCoopReviveLocalPlayer(1.0, false);
        }
        scrCancelAllDialoguesAndChoices();
        scrCoopResetBossCamerasAndView();
        if (instance_exists(objBossHP))
        {
            with (objBossHP) { instance_destroy(); }
        }
        var cur_parsed = scrCoopParseAnyRoomXY(room);
        if (cur_parsed[0])
        {
            global.room_x = cur_parsed[1];
            global.room_y = cur_parsed[2];
            global.room_x_previous = cur_parsed[1];
            global.room_y_previous = cur_parsed[2];
        }
        if (shift_held)
        {
            var rtag2 = scrCoopResetRoomBossFlag(room);
            scrCoopShowDebugToast(scrCoopText("Shift+F11: 重置当前房间 Boss 并重进 (" + rtag2 + ")", "Shift+F11: Reset room Boss & reload (" + rtag2 + ")"));
        }
        else
        {
            scrCoopShowDebugToast(scrCoopText("F11: 重新进入当前房间 (测试晚进房同步)", "F11: Re-entering current room (late-join sync test)"));
        }
        room_goto(room);
        return 1;
    }

    return 0;
}
