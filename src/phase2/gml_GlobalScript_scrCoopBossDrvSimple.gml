// Boss V2 首批样板 Boss 驱动卡（Strangler Fig Phase 1A: bkind = 1, 5, 15）
// 包含：
// - bkind = 1:  objFishyboss（沼跃鱼：标准单体 + 半空落水 + 360 帧翻 X 眼慢死亡保护）
// - bkind = 5:  objTLWF（红绿灯：常驻房间休眠 NPC -> ANGRY 唤醒）
// - bkind = 15: objVerminCreator（下水道虫灾：无实体波次聚合控制器，0 快照，纯 pkt=35/22/39）
// 约束：严禁在函数体外写顶层裸语句；严禁使用嵌套匿名 struct 方法闭包；严禁局部变量命名为 pi。

// ============================================================================
// bkind = 1: Fishyboss (rm_15_12 / rm_22_12)
// ============================================================================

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

function scrCoopBossDrv_Fishyboss(arg0, arg1, arg2)
{
    var op = arg0;
    var inst = arg1;
    var extra = arg2;

    switch (op)
    {
        // 1 = FIND_INST
        case 1:
            return instance_exists(objFishyboss) ? instance_find(objFishyboss, 0) : noone;

        // 2 = AUTH_STEP
        case 2:
            if (inst != noone && instance_exists(inst))
            {
                inst.depth = -5;
                if (variable_instance_exists(inst, "Hp") && inst.Hp[1] <= 0 && global.coop_kboss_phase == 2)
                {
                    scrCoopBossKernelSetPhase(scrCoopGetActualRoom(), 1, 3);
                }
                if ((variable_instance_exists(inst, "coop_boss_loot_done") && inst.coop_boss_loot_done) || (variable_instance_exists(inst, "Hp") && inst.Hp[1] <= -900))
                {
                    scrCoopBossKernelSlideOutBossHP();
                }
            }
            return 1;

        // 3 = PUPPET_STEP
        case 3:
            if (inst == noone || !instance_exists(inst))
            {
                return 0;
            }
            with (inst)
            {
                depth = -5;
                d_hspeed = 0;
                vsp = 0;
                var _fishy_dying_done = ((variable_instance_exists(id, "coop_boss_loot_done") && coop_boss_loot_done) || Hp[1] <= -900);
                if (_fishy_dying_done)
                {
                    scrCoopBossKernelSlideOutBossHP();
                }
                if (_fishy_dying_done && move != 2 && sprite_index != sprSuperFishySpew2 && move == 1)
                {
                    if (variable_instance_exists(id, "coop_kboss_net_vy") && coop_kboss_net_vy >= 0)
                    {
                        coop_kboss_net_y += (2.5 * global.DELTA);
                        y = coop_kboss_net_y;
                    }
                    if (y >= (ystart + 68))
                    {
                        var _prev_rbk_sink = (variable_global_exists("coop_handling_remote_bosskill") && global.coop_handling_remote_bosskill);
                        global.coop_handling_remote_bosskill = true;
                        instance_destroy();
                        global.coop_handling_remote_bosskill = _prev_rbk_sink;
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
            return 1;

        // 4 = TAKEOVER
        case 4:
            if (inst == noone || !instance_exists(inst))
            {
                return 0;
            }
            with (inst)
            {
                if (variable_instance_exists(id, "coop_kboss_net_vx") && variable_instance_exists(id, "coop_kboss_net_vy"))
                {
                    d_hspeed = coop_kboss_net_vx;
                    vsp = coop_kboss_net_vy;
                }
                if (move == 3 && abs(d_hspeed) < 0.5)
                {
                    var _fhsp = (variable_global_exists("difficulty_style") && global.difficulty_style == 1393) ? 6 : 5.5;
                    d_hspeed = (image_yscale == -1) ? -_fhsp : _fhsp;
                }
                if (Hp[1] > -900)
                {
                    if (CheckAlarm(0) <= 0) { alarmSet(0, 25); }
                    if (CheckAlarm(1) <= 0) { alarmSet(1, 10); }
                    if (Hp[1] <= 0 && move == 2 && (!variable_instance_exists(id, "coop_boss_loot_done") || !coop_boss_loot_done) && CheckAlarm(2) <= 0)
                    {
                        alarmSet(2, 24);
                    }
                }
            }
            return 1;

        // 5 = PACK_SNAP
        case 5:
            if (inst == noone || !instance_exists(inst))
            {
                return -1;
            }
            var allow_spawn = (extra != 0);
            with (inst)
            {
                if (variable_instance_exists(id, "twlkd") && twlkd) { global.coop_kboss_io_flags = global.coop_kboss_io_flags | 1; }
                if (mask_index == sprNothing || Hp[1] <= -900) { global.coop_kboss_io_flags = global.coop_kboss_io_flags | 2; }
                if (allow_spawn) { global.coop_kboss_io_flags = global.coop_kboss_io_flags | 128; }
                global.coop_kboss_io_vx = variable_instance_exists(id, "d_hspeed") ? d_hspeed : 0;
                global.coop_kboss_io_vy = variable_instance_exists(id, "vsp") ? vsp : 0;
                global.coop_kboss_io_sub = variable_instance_exists(id, "ind") ? ind : 0;
                global.coop_kboss_io_dir = (image_yscale < 0) ? -1 : 1;
                global.coop_kboss_io_bp1 = variable_instance_exists(id, "move") ? move : 0;
                global.coop_kboss_io_bp2 = variable_instance_exists(id, "BOUNCE_SCALE") ? BOUNCE_SCALE : 1;
                global.coop_kboss_io_bp3 = variable_instance_exists(id, "ANGLE") ? ANGLE : 0;
                global.coop_kboss_io_bp4 = ystart;
            }
            return 1;

        // 6 = APPLY_SNAP
        case 6:
            var can_spawn = (extra != 0);
            var rm_id = global.coop_kboss_io_rm;
            var fflags = global.coop_kboss_io_flags;
            var rx = global.coop_kboss_io_x;
            var ry = global.coop_kboss_io_y;
            var r_hp1 = global.coop_kboss_io_hp1;
            var r_bp1 = global.coop_kboss_io_bp1;
            var r_bp4 = global.coop_kboss_io_bp4;

            if (can_spawn)
            {
                if (instance_exists(objFishyCreator))
                {
                    with (objFishyCreator) { instance_destroy(); }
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
                        nfish.twlkd = ((fflags & 1) != 0);
                    }
                    global.coop_force_spawning_boss = false;
                    inst = nfish;
                }
            }
            if (inst == noone || !instance_exists(inst))
            {
                if (!instance_exists(objFishyboss))
                {
                    return noone;
                }
                inst = instance_find(objFishyboss, 0);
            }

            scrCoopBossKernelApplyCommonSnapVisualHp(inst, false);
            with (inst)
            {
                depth = -5;
                twlkd = ((fflags & 1) != 0);
                ind = round(global.coop_kboss_io_sub);
                move = r_bp1;
                BOUNCE_SCALE = global.coop_kboss_io_bp2;
                ANGLE = global.coop_kboss_io_bp3;
                if (r_bp4 > 0)
                {
                    ystart = r_bp4;
                }
                d_hspeed = 0;
                vsp = 0;

                if (((fflags & 2) != 0) || r_hp1 <= -900)
                {
                    if (!variable_instance_exists(id, "coop_boss_loot_done") || !coop_boss_loot_done)
                    {
                        var _prev_rbk_fb = (variable_global_exists("coop_handling_remote_bosskill") && global.coop_handling_remote_bosskill);
                        global.coop_handling_remote_bosskill = true;
                        Hp[1] = 0;
                        event_perform(ev_alarm, 2);
                        global.coop_handling_remote_bosskill = _prev_rbk_fb;
                        coop_boss_loot_done = true;
                        Hp[1] = -1000;
                    }
                    scrCoopBossKernelSlideOutBossHP();
                    if (move != 2 && sprite_index != sprSuperFishySpew2 && move == 1 && ry >= (ystart + 68))
                    {
                        var _prev_rbk_fb2 = (variable_global_exists("coop_handling_remote_bosskill") && global.coop_handling_remote_bosskill);
                        global.coop_handling_remote_bosskill = true;
                        instance_destroy();
                        global.coop_handling_remote_bosskill = _prev_rbk_fb2;
                        return noone;
                    }
                }
            }
            return inst;

        // 7 = ON_TRIGGER_TX
        case 7:
            if (inst != noone && instance_exists(inst))
            {
                if (variable_instance_exists(inst, "twlkd") && inst.twlkd)
                {
                    global.coop_kboss_io_flags = global.coop_kboss_io_flags | 1;
                }
                if (variable_instance_exists(inst, "ystart") && inst.ystart > 0)
                {
                    global.coop_kboss_io_y = inst.ystart;
                }
            }
            return 1;

        // 8 = ON_TRIGGER_RX
        case 8:
            if (instance_exists(objFishyCreator))
            {
                with (objFishyCreator) { instance_destroy(); }
            }
            var tr_rm = global.coop_kboss_io_rm;
            var tr_sender = global.coop_kboss_io_sender;
            var tr_flags = global.coop_kboss_io_flags;
            var tr_x = global.coop_kboss_io_x;
            var tr_y = global.coop_kboss_io_y;
            var tr_hp1 = global.coop_kboss_io_hp1;
            var tr_hp2 = global.coop_kboss_io_hp2;
            if (!instance_exists(objFishyboss) && tr_hp1 > 0)
            {
                var _trig_fy = (tr_y > 0) ? tr_y : ((tr_rm == rm_22_12) ? 452 : 400);
                global.coop_force_spawning_boss = true;
                var nfb = instance_create(tr_x, _trig_fy, objFishyboss);
                if (instance_exists(nfb))
                {
                    nfb.ystart = _trig_fy;
                    nfb.depth = -5;
                    if (scrCoopBossKernelTryGetAuthorityPid(tr_rm) == tr_sender)
                    {
                        nfb.twlkd = ((tr_flags & 1) != 0);
                    }
                    if (tr_hp2 > 0)
                    {
                        nfb.Hp[2] = tr_hp2;
                        nfb.Hp[1] = tr_hp1;
                        if (instance_exists(objBossHP))
                        {
                            with (nfb) { scrBossHPupdate(); }
                        }
                    }
                }
                global.coop_force_spawning_boss = false;
            }
            else if (instance_exists(objFishyboss))
            {
                objFishyboss.depth = -5;
                if (scrCoopBossKernelTryGetAuthorityPid(tr_rm) == tr_sender)
                {
                    objFishyboss.twlkd = ((tr_flags & 1) != 0);
                }
            }
            return 1;

        // 9 = ON_DEFEATED_RX
        case 9:
            if (instance_exists(objFishyboss))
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
            return 4;

        // 12 = WIPE_CLEAR
        case 12:
            if (instance_exists(objFishyboss))
            {
                with (objFishyboss) { instance_destroy(); }
            }
            if (instance_exists(objFishyBossBlop))
            {
                with (objFishyBossBlop) { instance_destroy(); }
            }
            return 1;

        // 13 = DEBUG_INSTAKILL
        case 13:
            if (!instance_exists(objFishyboss) && instance_exists(objFishyCreator))
            {
                var _fcx = objFishyCreator.x;
                var _fcy = objFishyCreator.y;
                with (objFishyCreator) { instance_destroy(); }
                instance_create(_fcx, _fcy, objFishyboss);
            }
            if (!instance_exists(objFishyboss))
            {
                return "";
            }
            with (objFishyboss)
            {
                Hp[1] = 0;
                if (move != 3)
                {
                    if (x > 185 && x < 515)
                    {
                        if (x < 350)
                        {
                            x = 120;
                            image_yscale = 1;
                        }
                        else
                        {
                            x = 580;
                            image_yscale = -1;
                        }
                    }
                    y = min(y, ystart + 8);
                    vsp = -2.5;
                    d_hspeed = 0;
                    move = 2;
                    ind = 0;
                    sprite_index = sprSuperFishySpew2;
                    alarmSet(1, 16);
                    if (!variable_instance_exists(id, "coop_boss_loot_done") || !coop_boss_loot_done)
                    {
                        alarmSet(2, 18);
                    }
                    alarmSet(0, 150);
                }
            }
            scrCoopSendBossSnapshotNow(true, 1);
            return "objFishyboss(沼跃鱼)";

        default:
            return 0;
    }
}

// ============================================================================
// bkind = 5: TLWF / Stoplight Boss (rm_2_12)
// ============================================================================

function scrCoopWakeUpStoplightBoss(arg0, arg1)
{
    var want_hp1 = arg0;
    var want_hp2 = arg1;
    if (!instance_exists(objTLWF))
    {
        return 0;
    }
    if (is_message())
    {
        scrCancelAllDialoguesAndChoices();
    }
    with (objTLWF)
    {
        var was_angry = (variable_instance_exists(id, "ANGRY") && ANGRY);
        AI_MOVE = 0;
        ANGRY = true;
        alarmSet(4, -1);
        alarmSet(5, -1);
        if (!was_angry)
        {
            move = 0;
            var _mel = scrMusicEventLayered(729, 730, 732);
            if (instance_exists(_mel))
            {
                _mel.crossfade = 0;
            }
            scrMusicEventLayeredGain(1, 0, 0);
            if (instance_exists(parNPC))
            {
                with (parNPC)
                {
                    scrNPCemotion(1);
                    if (other.x > x)
                    {
                        MOVE = -1;
                    }
                    else
                    {
                        MOVE = 1;
                    }
                    RandomMovement = false;
                    wspeedM = 2 + random(0.5);
                }
            }
        }
        var _base_tl = (variable_instance_exists(id, "coop_base_hp2") && coop_base_hp2 > 0) ? coop_base_hp2 : Hp[2];
        var _t_hp2 = (want_hp2 > 0) ? want_hp2 : max(1, round(_base_tl * max(1.0, scrCoopGetBossHpMultiplier())));
        var _t_hp1 = (want_hp1 > 0) ? want_hp1 : _t_hp2;
        scrCoopEnsureBossHPForInstance(id, _t_hp1, _t_hp2, "tlwf_wake");
    }
    if (instance_exists(objBobo) && (!variable_global_exists("coop_downed") || !global.coop_downed))
    {
        if (instance_exists(objDSparalyzeBoboAlarm))
        {
            with (objDSparalyzeBoboAlarm) { instance_destroy(); }
        }
        objBobo.PARALYZED = 0;
    }
    return 1;
}

function scrCoopPickStoplightTarget()
{
    var sx = x;
    var sy = y;
    var best_mov = noone;
    var best_mov_d = 999999;
    var best_close = noone;
    var best_close_d = 56;

    var plist = scrCoopCollectRoomLivingPlayers(true, false, false);
    var pcnt = plist[0];
    for (var _pi = 1; _pi <= pcnt; _pi += 1)
    {
        var p_inst = plist[_pi];
        var pd = point_distance(sx, sy, p_inst.x, p_inst.y);
        var pm = (abs(p_inst.wspeed) > 0.5) || (p_inst.move <= 2 && variable_instance_exists(p_inst, "fhsp") && abs(p_inst.fhsp) >= 1);
        if (pm && pd < best_mov_d)
        {
            best_mov = p_inst;
            best_mov_d = pd;
        }
        if (pd < best_close_d)
        {
            best_close = p_inst;
            best_close_d = pd;
        }
    }

    if (variable_instance_exists(id, "hand") && hand == 1 && best_mov != noone)
    {
        return best_mov;
    }
    if (best_close != noone)
    {
        return best_close;
    }
    return scrCoopBossTgtInst();
}

function scrCoopBossDrv_TLWF(arg0, arg1, arg2)
{
    var op = arg0;
    var inst = arg1;
    var extra = arg2;

    switch (op)
    {
        // 1 = FIND_INST (-2 表示常驻 NPC 尚未激怒，严禁误发 30Hz 快照)
        case 1:
            if (!instance_exists(objTLWF))
            {
                return noone;
            }
            var tl = instance_find(objTLWF, 0);
            if ((variable_instance_exists(tl, "ANGRY") && tl.ANGRY) || instance_exists(objBossHP))
            {
                return tl;
            }
            return -2;

        // 4 = TAKEOVER
        case 4:
            if (inst == noone || !instance_exists(inst))
            {
                return 0;
            }
            with (inst)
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
            return 1;

        // 5 = PACK_SNAP
        case 5:
            if (inst == noone || !instance_exists(inst))
            {
                return -1;
            }
            with (inst)
            {
                if (variable_instance_exists(id, "ANGRY") && ANGRY) { global.coop_kboss_io_flags = global.coop_kboss_io_flags | 1; }
                if (variable_instance_exists(id, "sleeping") && sleeping) { global.coop_kboss_io_flags = global.coop_kboss_io_flags | 2; }
                var _tlight = variable_instance_exists(id, "light") ? light : 0;
                global.coop_kboss_io_flags = global.coop_kboss_io_flags | ((clamp(round(_tlight), 0, 7)) << 2);
                global.coop_kboss_io_sub = variable_instance_exists(id, "img") ? img : 0;
                global.coop_kboss_io_dir = (variable_instance_exists(id, "dir") && dir < 0) ? -1 : 1;
                global.coop_kboss_io_bp1 = variable_instance_exists(id, "move") ? move : 0;
                global.coop_kboss_io_bp2 = variable_instance_exists(id, "yplus") ? yplus : 0;
                global.coop_kboss_io_bp3 = variable_instance_exists(id, "angL") ? angL : 0;
                global.coop_kboss_io_bp4 = variable_instance_exists(id, "angR") ? angR : 0;
                global.coop_kboss_io_bp5 = variable_instance_exists(id, "himgL") ? himgL : 0;
                global.coop_kboss_io_bp6 = variable_instance_exists(id, "himgR") ? himgR : 0;
            }
            return 1;

        // 6 = APPLY_SNAP
        case 6:
            var can_spawn = (extra != 0);
            var fflags = global.coop_kboss_io_flags;
            var want_angry = ((fflags & 1) != 0);
            var r_hp1 = global.coop_kboss_io_hp1;
            var r_hp2 = global.coop_kboss_io_hp2;

            if (!instance_exists(objTLWF) && can_spawn && want_angry && r_hp1 > 0)
            {
                global.coop_force_spawning_boss = true;
                instance_create(global.coop_kboss_io_x, global.coop_kboss_io_y, objTLWF);
                global.coop_force_spawning_boss = false;
            }
            if (!instance_exists(objTLWF))
            {
                return noone;
            }
            var tl_inst = (inst != noone && instance_exists(inst)) ? inst : instance_find(objTLWF, 0);
            if (want_angry && (!variable_instance_exists(tl_inst, "ANGRY") || !tl_inst.ANGRY))
            {
                scrCoopWakeUpStoplightBoss(r_hp1, r_hp2);
            }
            var prev_hp1 = scrCoopBossKernelApplyCommonSnapVisualHp(tl_inst, true);
            with (tl_inst)
            {
                sleeping = ((fflags & 2) != 0);
                light = (fflags >> 2) & 7;
                img = round(global.coop_kboss_io_sub);
                dir = (global.coop_kboss_io_dir < 0) ? -1 : 1;
                move = global.coop_kboss_io_bp1;
                yplus = global.coop_kboss_io_bp2;
                angL = global.coop_kboss_io_bp3;
                angR = global.coop_kboss_io_bp4;
                himgL = round(global.coop_kboss_io_bp5);
                himgR = round(global.coop_kboss_io_bp6);
                if (r_hp1 <= 0 && prev_hp1 > 0)
                {
                    var _prev_rbk_tl = (variable_global_exists("coop_handling_remote_bosskill") && global.coop_handling_remote_bosskill);
                    global.coop_handling_remote_bosskill = true;
                    Hp[1] = 0;
                    scrEnemyDie();
                    global.coop_handling_remote_bosskill = _prev_rbk_tl;
                }
            }
            return instance_exists(tl_inst) ? tl_inst : noone;

        // 8 = ON_TRIGGER_RX
        case 8:
            if (!instance_exists(objTLWF) && global.coop_kboss_io_hp1 > 0)
            {
                global.coop_force_spawning_boss = true;
                instance_create(global.coop_kboss_io_x, global.coop_kboss_io_y, objTLWF);
                global.coop_force_spawning_boss = false;
            }
            scrCoopWakeUpStoplightBoss(global.coop_kboss_io_hp1, global.coop_kboss_io_hp2);
            return 1;

        // 9 = ON_DEFEATED_RX
        case 9:
            if (instance_exists(objTLWFfist))
            {
                with (objTLWFfist) { instance_destroy(); }
            }
            if (instance_exists(objTLWF))
            {
                with (objTLWF)
                {
                    Hp[1] = 0;
                    scrEnemyDie();
                }
            }
            return 4;

        // 11 = APPLY_HP_SYNC
        case 11:
            if (instance_exists(objTLWF))
            {
                var tl_hp = instance_find(objTLWF, 0);
                if ((!variable_instance_exists(tl_hp, "ANGRY") || !tl_hp.ANGRY || !instance_exists(objBossHP)) && global.coop_kboss_io_hp1 > 0)
                {
                    scrCoopWakeUpStoplightBoss(global.coop_kboss_io_hp1, global.coop_kboss_io_hp2);
                }
                return tl_hp;
            }
            return noone;

        // 12 = WIPE_CLEAR (红绿灯为常驻房间 NPC，团灭仅退回非激怒态，绝不 instance_destroy 本体)
        case 12:
            if (instance_exists(objTLWFfist))
            {
                with (objTLWFfist) { instance_destroy(); }
            }
            if (instance_exists(objTLWF))
            {
                with (objTLWF) { ANGRY = false; }
            }
            return 1;

        // 13 = DEBUG_INSTAKILL
        case 13:
            if (!instance_exists(objTLWF))
            {
                return "";
            }
            with (objTLWF)
            {
                ANGRY = true;
                Hp[1] = 0;
                scrEnemyDie();
            }
            return "objTLWF(红绿灯)";

        default:
            return 0;
    }
}

// ============================================================================
// bkind = 15: VerminCreator / Sewer Vermin Wave Arena (rm_24_399)
// ============================================================================

function scrCoopBossDrv_VerminCreator(arg0, arg1, arg2)
{
    var op = arg0;
    var inst = arg1;

    switch (op)
    {
        // 1 = FIND_INST
        case 1:
            return instance_exists(objVerminCreator) ? instance_find(objVerminCreator, 0) : noone;

        // 7 = ON_TRIGGER_TX
        case 7:
            global.coop_kboss_io_x = (inst != noone && instance_exists(inst)) ? inst.x : 256;
            global.coop_kboss_io_y = (inst != noone && instance_exists(inst)) ? inst.y : 399;
            return 1;

        // 8 = ON_TRIGGER_RX
        case 8:
            var rhp1 = global.coop_kboss_io_hp1;
            var rhp2 = global.coop_kboss_io_hp2;
            if (!instance_exists(objVerminCreator) && rhp1 > 0)
            {
                var rx = (global.coop_kboss_io_x != 0) ? global.coop_kboss_io_x : 256;
                var ry = (global.coop_kboss_io_y != 0) ? global.coop_kboss_io_y : 399;
                global.coop_force_spawning_boss = true;
                var vc_new = instance_create(rx, ry, objVerminCreator);
                global.coop_force_spawning_boss = false;
                if (instance_exists(vc_new))
                {
                    scrCoopEnsureBossHPForInstance(vc_new, rhp1, rhp2, "pkt35_vermin_wake");
                }
            }
            else if (instance_exists(objVerminCreator) && rhp1 > 0)
            {
                var vc_cur = instance_find(objVerminCreator, 0);
                scrCoopEnsureBossHPForInstance(vc_cur, rhp1, rhp2, "pkt35_vermin_sync");
            }
            return 1;

        // 9 = ON_DEFEATED_RX
        case 9:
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
            return 4;

        // 11 = APPLY_HP_SYNC (pkt=22 统一驱动波次血条 + 晚进房唤醒 + Bulga/BulgaSelfdestruct 耦合)
        case 11:
            var auth_hp1 = global.coop_kboss_io_hp1;
            var auth_hp2 = global.coop_kboss_io_hp2;
            var rm_id = global.coop_kboss_io_rm;
            if (!instance_exists(objVerminCreator) && auth_hp1 > 0 && rm_id == rm_24_399)
            {
                global.coop_force_spawning_boss = true;
                var _vc_sp = instance_create(256, 399, objVerminCreator);
                global.coop_force_spawning_boss = false;
                if (instance_exists(_vc_sp))
                {
                    scrCoopEnsureBossHPForInstance(_vc_sp, auth_hp1, auth_hp2, "pkt22_vermin_wake");
                }
            }
            if (!instance_exists(objVerminCreator))
            {
                return noone;
            }
            var vc_inst = instance_find(objVerminCreator, 0);
            if (!instance_exists(objBossHP) && auth_hp1 > 0)
            {
                scrCoopEnsureBossHPForInstance(vc_inst, auth_hp1, auth_hp2, "pkt22_vermin_late");
            }
            if (auth_hp1 > 0)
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
            return vc_inst;

        // 12 = WIPE_CLEAR
        case 12:
            if (instance_exists(objBulgaSelfdestruct))
            {
                with (objBulgaSelfdestruct)
                {
                    explosion_size = 0;
                    instance_destroy();
                }
            }
            if (instance_exists(objKnepper))
            {
                with (objKnepper) { instance_destroy(); }
            }
            if (instance_exists(parSewerVermin))
            {
                with (parSewerVermin)
                {
                    x = -9999;
                    y = -9999;
                    instance_destroy();
                }
            }
            if (instance_exists(objVerminCreator))
            {
                with (objVerminCreator) { instance_destroy(); }
            }
            return 1;

        // 13 = DEBUG_INSTAKILL
        case 13:
            if (!instance_exists(objVerminCreator))
            {
                return "";
            }
            if (instance_exists(parSewerVermin)) { with (parSewerVermin) { instance_destroy(); } }
            if (instance_exists(objBulga)) { with (objBulga) { instance_destroy(); } }
            if (instance_exists(objBulgaSelfdestruct)) { with (objBulgaSelfdestruct) { instance_destroy(); } }
            if (instance_exists(objKnepper)) { with (objKnepper) { instance_destroy(); } }
            with (objVerminCreator)
            {
                count = 0;
                Hp[1] = 0;
                event_perform(ev_alarm, 0);
            }
            return "objVerminCreator(虫灾)";

        default:
            return 0;
    }
}
