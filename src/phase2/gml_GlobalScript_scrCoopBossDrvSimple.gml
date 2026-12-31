// Boss V2 简单单体与波次聚合型 Boss 驱动集（Strangler Fig Phase 1A + 1B: 共 9 场）
// 包含：
// - bkind = 1:  objFishyboss（沼跃鱼：标准单体 + 半空落水 + 360 帧翻 X 眼慢死亡保护）
// - bkind = 3:  objDustboss（灰尘怪：rm_11_8 与 BramFight 同房严格区分 + DustWall 钳制）
// - bkind = 5:  objTLWF（红绿灯：常驻休眠 NPC -> ANGRY 唤醒）
// - bkind = 6:  objChefnaquer（大厨：对话休眠保护 + TARGET 仇恨同步 + Fnakker 动画驱动）
// - bkind = 8:  objHarft（哈夫特：小写 hp 独立扣血 + ATTACK=99 大笑退场 + objDreamReward 兜底）
// - bkind = 14: objBramFight（布拉姆切磋：和平 objBram 转战斗态 + scrWumHurt + 胜负 bossid=-2）
// - bkind = 15: objVerminCreator（下水道虫灾：波次聚合血条 + Bulga 血量耦合）
// - bkind = 16: objSlabFnakkerBoss（石板双煞：rm_42_402 / rm_38_402 波次聚合血条）
// - bkind = 17: objAllFnakkersAreAMiniBossController（友人团 / 教堂鼓圈 / 通用群战波次聚合）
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
        case 1:
            if (!instance_exists(objFishyboss))
            {
                return noone;
            }
            var fb = instance_find(objFishyboss, 0);
            if (!instance_exists(fb))
            {
                return noone;
            }
            return fb;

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
                alarmSet(0, 90);
            }
            scrCoopSendBossSnapshotNow(true, 1);
            scrCoopBossKernelSendHpSync(1);
            return "objFishyboss(沼跃鱼)";

        default:
            return 0;
    }
}

// ============================================================================
// bkind = 3: Dustboss (rm_11_8, 严格与同房 BramFight 区分)
// ============================================================================

function scrCoopBossDrv_Dustboss(arg0, arg1, arg2)
{
    var op = arg0;
    var inst = arg1;
    var extra = arg2;

    switch (op)
    {
        case 1:
            return instance_exists(objDustboss) ? instance_find(objDustboss, 0) : noone;

        case 3:
            if (inst == noone || !instance_exists(inst))
            {
                return 0;
            }
            with (inst)
            {
                if (!variable_instance_exists(id, "img")) { img = 0; }
                if (!variable_instance_exists(id, "DustWall")) { DustWall = -1; }
                if (DustWall != -1 && instance_exists(DustWall) && DustWall.y >= 328)
                {
                    DustWall.y = 328;
                    DustWall.vspeed = 0;
                }
            }
            return 1;

        case 4:
            if (inst == noone || !instance_exists(inst))
            {
                return 0;
            }
            with (inst)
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
            return 1;

        case 5:
            if (inst == noone || !instance_exists(inst))
            {
                return -1;
            }
            with (inst)
            {
                global.coop_kboss_io_vx = hspeed;
                global.coop_kboss_io_vy = vspeed;
                global.coop_kboss_io_sub = variable_instance_exists(id, "img") ? img : 0;
                global.coop_kboss_io_dir = (variable_instance_exists(id, "DIR") && DIR < 0) ? -1 : 1;
                global.coop_kboss_io_bp1 = variable_instance_exists(id, "SCALE") ? SCALE : 1;
                global.coop_kboss_io_bp2 = variable_instance_exists(id, "XSCALE") ? XSCALE : 1;
                global.coop_kboss_io_bp3 = variable_instance_exists(id, "YSCALE") ? YSCALE : 1;
                global.coop_kboss_io_bp4 = variable_instance_exists(id, "EYE_Yscale") ? EYE_Yscale : 0;
                global.coop_kboss_io_bp5 = variable_instance_exists(id, "MOVE") ? MOVE : 1;
                global.coop_kboss_io_bp6 = variable_instance_exists(id, "PD") ? PD : 0;
            }
            return 1;

        case 6:
            var can_spawn = (extra != 0);
            var rx = global.coop_kboss_io_x;
            var ry = global.coop_kboss_io_y;
            var r_hp1 = global.coop_kboss_io_hp1;

            if (can_spawn && !instance_exists(objDustboss) && r_hp1 > 0)
            {
                if (instance_exists(objDUSTBALL))
                {
                    with (objDUSTBALL) { instance_destroy(); }
                }
                global.coop_force_spawning_boss = true;
                var ndb = instance_create(rx, ry, objDustboss);
                global.coop_force_spawning_boss = false;
                if (instance_exists(ndb))
                {
                    if (!variable_instance_exists(ndb, "img")) { ndb.img = 0; }
                    if (!variable_instance_exists(ndb, "DustWall")) { ndb.DustWall = -1; }
                }
                inst = ndb;
            }
            if (inst == noone || !instance_exists(inst))
            {
                if (!instance_exists(objDustboss))
                {
                    return noone;
                }
                inst = instance_find(objDustboss, 0);
            }

            var prev_hp1 = scrCoopBossKernelApplyCommonSnapVisualHp(inst, true);
            with (inst)
            {
                if (!variable_instance_exists(id, "DustWall")) { DustWall = -1; }
                img = round(global.coop_kboss_io_sub);
                DIR = (global.coop_kboss_io_dir < 0) ? -1 : 1;
                SCALE = global.coop_kboss_io_bp1;
                XSCALE = global.coop_kboss_io_bp2;
                YSCALE = global.coop_kboss_io_bp3;
                EYE_Yscale = global.coop_kboss_io_bp4;
                MOVE = global.coop_kboss_io_bp5;
                PD = global.coop_kboss_io_bp6;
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
            return instance_exists(inst) ? inst : noone;

        case 8:
            if (instance_exists(objDUSTBALL))
            {
                with (objDUSTBALL) { instance_destroy(); }
            }
            var tr_hp1 = global.coop_kboss_io_hp1;
            var tr_hp2 = global.coop_kboss_io_hp2;
            if (!instance_exists(objDustboss) && tr_hp1 > 0)
            {
                global.coop_force_spawning_boss = true;
                var db_sp = instance_create(global.coop_kboss_io_x, global.coop_kboss_io_y, objDustboss);
                global.coop_force_spawning_boss = false;
                if (instance_exists(db_sp))
                {
                    if (!variable_instance_exists(db_sp, "img")) { db_sp.img = 0; }
                    if (!variable_instance_exists(db_sp, "DustWall")) { db_sp.DustWall = -1; }
                }
            }
            if (instance_exists(objDustboss) && tr_hp1 > 0)
            {
                scrCoopEnsureBossHPForInstance(instance_find(objDustboss, 0), tr_hp1, tr_hp2, "pkt35_dustboss");
            }
            return 1;

        case 9:
            if (instance_exists(objDustboss))
            {
                with (objDustboss)
                {
                    if (variable_instance_exists(id, "Hp")) { Hp[1] = 0; }
                    instance_destroy();
                }
            }
            return 4;

        case 11:
            if (instance_exists(objDustboss))
            {
                var db_hp = instance_find(objDustboss, 0);
                if (!instance_exists(objBossHP) && global.coop_kboss_io_hp1 > 0)
                {
                    scrCoopEnsureBossHPForInstance(db_hp, global.coop_kboss_io_hp1, global.coop_kboss_io_hp2, "pkt22_dustboss");
                }
                return db_hp;
            }
            return noone;

        case 12:
            if (instance_exists(objDustbossatk1)) { with (objDustbossatk1) { instance_destroy(); } }
            if (instance_exists(objDustbossatk2)) { with (objDustbossatk2) { instance_destroy(); } }
            if (instance_exists(objDustbossatk3)) { with (objDustbossatk3) { instance_destroy(); } }
            if (instance_exists(objDustboss)) { with (objDustboss) { instance_destroy(); } }
            return 1;

        case 13:
            if (!instance_exists(objDustboss) && instance_exists(objDUSTBALL))
            {
                var _dbx = objDUSTBALL.x;
                var _dby = objDUSTBALL.y;
                with (objDUSTBALL) { instance_destroy(); }
                instance_create(_dbx, _dby, objDustboss);
            }
            if (!instance_exists(objDustboss))
            {
                return "";
            }
            with (objDustboss)
            {
                Hp[1] = 0;
                scrEnemyDie();
            }
            return "objDustboss(污妖王)";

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

        case 8:
            if (!instance_exists(objTLWF) && global.coop_kboss_io_hp1 > 0)
            {
                global.coop_force_spawning_boss = true;
                instance_create(global.coop_kboss_io_x, global.coop_kboss_io_y, objTLWF);
                global.coop_force_spawning_boss = false;
            }
            scrCoopWakeUpStoplightBoss(global.coop_kboss_io_hp1, global.coop_kboss_io_hp2);
            return 1;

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
// bkind = 6: Chefnaquer (rm_43_394)
// ============================================================================

function scrCoopCleanupChefnaquerIntroForCombat(arg0)
{
    var ch_target = arg0;
    if (instance_exists(objChefnaquerIntroController))
    {
        var _ci_x = ch_target != noone && instance_exists(ch_target) ? ch_target.x : 275;
        var _ci_y = ch_target != noone && instance_exists(ch_target) ? ch_target.y : 341;
        with (objChefnaquerIntroController)
        {
            _ci_x = x;
            _ci_y = y;
            if (variable_instance_exists(id, "DJBLOCK") && DJBLOCK != -1 && instance_exists(DJBLOCK) && variable_instance_exists(id, "XXX"))
            {
                if (DJBLOCK.x >= 900)
                {
                    DJBLOCK.x = XXX;
                }
            }
            if (variable_instance_exists(id, "PARALYZE") && PARALYZE != -1 && instance_exists(PARALYZE))
            {
                with (PARALYZE) { instance_destroy(); }
                PARALYZE = -1;
            }
            instance_destroy();
        }
        if (!instance_exists(objChefnaquerController))
        {
            instance_create(_ci_x, _ci_y, objChefnaquerController);
        }
        if (instance_exists(objBobo) && (!variable_global_exists("coop_downed") || !global.coop_downed))
        {
            objBobo.PARALYZED = 0;
        }
    }
    if (instance_exists(objChefnaquerDoor))
    {
        with (objChefnaquerDoor)
        {
            if (y < (ystart + sprite_height - 2))
            {
                M = 1;
            }
        }
    }
    if (ch_target != noone && instance_exists(ch_target))
    {
        with (ch_target)
        {
            if (y > 260)
            {
                y = 255;
            }
            special = -1;
            NoMotion = false;
            violent = scrCoopHasChefUpperPlatformPlayer(0);
            if (!violent)
            {
                i_reflect_bullets = false;
            }
            atkable = true;
        }
    }
    return 1;
}

function scrCoopEnsureChefWaterBlock()
{
    instance_activate_object(objWaterBlock);
    return instance_exists(objWaterBlock);
}

function scrCoopHasChefUpperPlatformPlayer(arg0)
{
    var mode_chk = arg0;
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0)
    {
        if (!instance_exists(objBobo))
        {
            return false;
        }
        if (mode_chk == 2)
        {
            return (!objBobo.free);
        }
        if (objBobo.y > 284)
        {
            return false;
        }
        return (mode_chk == 1) ? (!objBobo.free) : true;
    }

    var my_rm = scrCoopGetActualRoom();
    if (instance_exists(objBobo) && objBobo.visible && objBobo.DEAD == 0 && (!variable_global_exists("coop_downed") || !global.coop_downed))
    {
        if (mode_chk == 2)
        {
            if (!objBobo.free) { return true; }
        }
        else if (objBobo.y <= 284 && (mode_chk == 0 || !objBobo.free))
        {
            return true;
        }
    }
    if (instance_exists(obj_remote_wum))
    {
        var _rw_cnt = instance_number(obj_remote_wum);
        for (var _rwi = 0; _rwi < _rw_cnt; _rwi += 1)
        {
            var _rw = instance_find(obj_remote_wum, _rwi);
            if (instance_exists(_rw) && _rw.remote_active && _rw.remote_room == my_rm && !_rw.DEAD && (!variable_instance_exists(_rw, "remote_hidden") || !_rw.remote_hidden))
            {
                var _rpid = _rw.remote_pid;
                var _sdead = (_rpid >= 1 && _rpid <= 4 && instance_exists(objCoopManager)) ? objCoopManager.slot_dead[_rpid] : false;
                if (!_sdead)
                {
                    var _rw_grounded = (!variable_instance_exists(_rw, "free") || !_rw.free);
                    if (mode_chk == 2)
                    {
                        if (_rw_grounded) { return true; }
                    }
                    else if (_rw.y <= 284 && (mode_chk == 0 || _rw_grounded))
                    {
                        return true;
                    }
                }
            }
        }
    }
    return false;
}

function scrCoopPickChefCombatTarget()
{
    var my_rm = scrCoopGetActualRoom();
    var best_upper = noone;
    var best_d = 999999;
    if (instance_exists(objBobo) && objBobo.visible && objBobo.DEAD == 0 && (!variable_global_exists("coop_downed") || !global.coop_downed) && objBobo.y <= 284)
    {
        best_upper = objBobo.id;
        best_d = point_distance(x, y, objBobo.x, objBobo.y);
    }
    if (instance_exists(obj_remote_wum))
    {
        var _rw_cnt = instance_number(obj_remote_wum);
        for (var _rwi = 0; _rwi < _rw_cnt; _rwi += 1)
        {
            var _rw = instance_find(obj_remote_wum, _rwi);
            if (instance_exists(_rw) && _rw.remote_active && _rw.remote_room == my_rm && !_rw.DEAD && (!variable_instance_exists(_rw, "remote_hidden") || !_rw.remote_hidden) && _rw.y <= 284)
            {
                var _rpid = _rw.remote_pid;
                var _sdead = (_rpid >= 1 && _rpid <= 4 && instance_exists(objCoopManager)) ? objCoopManager.slot_dead[_rpid] : false;
                if (!_sdead)
                {
                    var _d = point_distance(x, y, _rw.x, _rw.y);
                    if (_d < best_d)
                    {
                        best_d = _d;
                        best_upper = _rw;
                    }
                }
            }
        }
    }
    if (best_upper != noone && instance_exists(best_upper))
    {
        return best_upper;
    }
    return scrCoopPickFnakkerTarget();
}

function scrCoopBossDrv_Chefnaquer(arg0, arg1, arg2)
{
    var op = arg0;
    var inst = arg1;
    var extra = arg2;

    switch (op)
    {
        case 1:
            if (!instance_exists(objChefnaquer))
            {
                return noone;
            }
            var ch = instance_find(objChefnaquer, 0);
            var ch_talking = false;
            with (ch)
            {
                if (scrAmITalking())
                {
                    ch_talking = true;
                }
            }
            if (instance_exists(objBossHP) && !ch_talking)
            {
                return ch;
            }
            return -2;

        case 2:
            if (inst != noone && instance_exists(inst))
            {
                with (inst)
                {
                    var _cf_t = noone;
                    if (variable_instance_exists(id, "coop_tgt_inst") && coop_tgt_inst != noone && coop_tgt_inst > 0 && instance_exists(coop_tgt_inst) && scrCoopIsTargetPlayerAlive(coop_tgt_inst) && (!violent || coop_tgt_inst.y <= 284 || !scrCoopHasChefUpperPlatformPlayer(0)))
                    {
                        _cf_t = coop_tgt_inst;
                    }
                    else
                    {
                        _cf_t = scrCoopPickChefCombatTarget();
                    }
                    if (_cf_t != noone && _cf_t > 0 && instance_exists(_cf_t))
                    {
                        TARGET = _cf_t;
                    }
                    else if (!variable_instance_exists(id, "TARGET") || TARGET <= 0 || !instance_exists(TARGET))
                    {
                        TARGET = instance_exists(objBobo) ? objBobo.id : id;
                    }
                }
            }
            return 1;

        case 3:
            if (inst == noone || !instance_exists(inst))
            {
                return 0;
            }
            with (inst)
            {
                TABLETARGET = -1;
                if (!variable_instance_exists(id, "TARGET") || TARGET <= 0 || !instance_exists(TARGET))
                {
                    TARGET = instance_exists(objBobo) ? objBobo.id : id;
                }
                scrFnakkerAnimations();
                scrNPCbasicStepWepSwap();
            }
            return 1;

        case 4:
            if (inst == noone || !instance_exists(inst))
            {
                return 0;
            }
            with (inst)
            {
                if (y > 260)
                {
                    y = 255;
                }
                NoMotion = false;
                violent = (instance_exists(objChefnaquerController) && objChefnaquerController.CF_STATE == 3) ? true : scrCoopHasChefUpperPlatformPlayer(0);
                atkable = true;
                if (move == 3 || move == 3.1 || move == 3.5)
                {
                    move = 0;
                    M = 0;
                }
                if (CheckAlarm(0) <= 0) { alarmSet(0, 10); }
                if (CheckAlarm(4) <= 0 && CheckAlarm(5) <= 0) { alarmSet(5, 25); }
            }
            return 1;

        case 5:
            if (inst == noone || !instance_exists(inst))
            {
                return -1;
            }
            with (inst)
            {
                if (variable_instance_exists(id, "violent") && violent) { global.coop_kboss_io_flags = global.coop_kboss_io_flags | 1; }
                if (variable_instance_exists(id, "free") && free) { global.coop_kboss_io_flags = global.coop_kboss_io_flags | 2; }
                global.coop_kboss_io_vx = variable_instance_exists(id, "wspeed") ? wspeed : 0;
                global.coop_kboss_io_vy = variable_instance_exists(id, "vsp") ? vsp : 0;
                global.coop_kboss_io_sub = variable_instance_exists(id, "img") ? img[1] : 0;
                global.coop_kboss_io_dir = (variable_instance_exists(id, "dir") && dir < 0) ? -1 : 1;
                global.coop_kboss_io_bp1 = variable_instance_exists(id, "move") ? move : 0;
                global.coop_kboss_io_bp2 = variable_instance_exists(id, "scale") ? scale : 1;
                global.coop_kboss_io_bp3 = variable_instance_exists(id, "duck") ? duck : 0;
                global.coop_kboss_io_bp4 = instance_exists(objChefnaquerController) ? objChefnaquerController.waterheight : 0;
            }
            return 1;

        case 6:
            var can_spawn = (extra != 0);
            var fflags = global.coop_kboss_io_flags;
            var r_hp1 = global.coop_kboss_io_hp1;
            var r_hp2 = global.coop_kboss_io_hp2;

            if (!instance_exists(objChefnaquer) && can_spawn && r_hp1 > 0)
            {
                global.coop_force_spawning_boss = true;
                instance_create(global.coop_kboss_io_x, global.coop_kboss_io_y, objChefnaquer);
                global.coop_force_spawning_boss = false;
            }
            if (!instance_exists(objChefnaquer))
            {
                return noone;
            }
            var ch_inst = (inst != noone && instance_exists(inst)) ? inst : instance_find(objChefnaquer, 0);
            if ((((fflags & 1) != 0) || ((fflags & 16384) != 0)) && r_hp1 > 0 && (instance_exists(objChefnaquerIntroController) || !instance_exists(objBossHP)))
            {
                scrCoopCleanupChefnaquerIntroForCombat(ch_inst);
                if (!instance_exists(objBossHP))
                {
                    scrCoopEnsureBossHPForInstance(ch_inst, r_hp1, r_hp2, "pkt33_chefnaquer");
                }
            }
            if (instance_exists(objChefnaquerController))
            {
                objChefnaquerController.waterheight = global.coop_kboss_io_bp4;
            }
            var prev_hp1 = scrCoopBossKernelApplyCommonSnapVisualHp(ch_inst, true);
            with (ch_inst)
            {
                violent = ((fflags & 1) != 0);
                free = ((fflags & 2) != 0) ? 1 : 0;
                if (!variable_instance_exists(id, "img"))
                {
                    img[1] = 0;
                }
                dir = (global.coop_kboss_io_dir < 0) ? -1 : 1;
                wspeed = global.coop_kboss_io_vx;
                vsp = global.coop_kboss_io_vy;
                var cmv = global.coop_kboss_io_bp1;
                if (cmv == 2 || cmv == 32)
                {
                    cmv = 2.1;
                }
                else if (cmv == 3 || cmv == 3.5)
                {
                    cmv = 3.1;
                }
                else if (cmv == 8)
                {
                    cmv = 8.1;
                }
                else if (cmv == 9)
                {
                    cmv = (dir < 0) ? 9.1 : 9.2;
                }
                else if (cmv == 10 || cmv == 10.1)
                {
                    cmv = (move == 10 || move == 10.1) ? move : 10;
                }
                else if (cmv == 0 && (move == 10 || (move == 10.1 && variable_instance_exists(id, "A") && A > 1)))
                {
                    cmv = move;
                }
                else if (cmv == 33)
                {
                    cmv = 33.1;
                }
                if (move != cmv || !variable_instance_exists(id, "A"))
                {
                    if (cmv == 5)
                    {
                        A = 15;
                    }
                    else if (cmv == 10.1 || cmv == 33.1 || floor(cmv) == 20)
                    {
                        A = 20;
                    }
                    else if (cmv == 3.1 || cmv == 8.1)
                    {
                        A = 40;
                    }
                    else if (cmv == 9.1)
                    {
                        A = ang[5];
                    }
                    else if (cmv == 9.2)
                    {
                        A = ang[4];
                    }
                    else if (!variable_instance_exists(id, "A"))
                    {
                        A = 0;
                    }
                }
                move = cmv;
                scale = global.coop_kboss_io_bp2;
                if (cmv != 1 && cmv != 2.1)
                {
                    duck = global.coop_kboss_io_bp3;
                }
                if (r_hp1 <= 0 && prev_hp1 > 0)
                {
                    var _prev_rbk_cf = (variable_global_exists("coop_handling_remote_bosskill") && global.coop_handling_remote_bosskill);
                    global.coop_handling_remote_bosskill = true;
                    Hp[1] = 0;
                    scrEnemyDie();
                    global.coop_handling_remote_bosskill = _prev_rbk_cf;
                }
            }
            return instance_exists(ch_inst) ? ch_inst : noone;

        case 8:
            if (instance_exists(objChefnaquer))
            {
                var ch_tr = instance_find(objChefnaquer, 0);
                scrCoopCleanupChefnaquerIntroForCombat(ch_tr);
                scrCoopEnsureBossHPForInstance(ch_tr, global.coop_kboss_io_hp1, global.coop_kboss_io_hp2, "pkt35_chefnaquer");
            }
            return 1;

        case 9:
            if (instance_exists(objChefnaquerRock))
            {
                with (objChefnaquerRock) { instance_destroy(); }
            }
            if (instance_exists(objChefnaquer))
            {
                with (objChefnaquer)
                {
                    if (variable_instance_exists(id, "Hp")) { Hp[1] = 0; }
                    instance_destroy();
                }
            }
            return 4;

        case 11:
            if (instance_exists(objChefnaquer))
            {
                var ch_hp = instance_find(objChefnaquer, 0);
                if (global.coop_kboss_io_hp1 > 0 && (instance_exists(objChefnaquerIntroController) || !instance_exists(objBossHP)))
                {
                    scrCoopCleanupChefnaquerIntroForCombat(ch_hp);
                    if (!instance_exists(objBossHP))
                    {
                        scrCoopEnsureBossHPForInstance(ch_hp, global.coop_kboss_io_hp1, global.coop_kboss_io_hp2, "pkt22_chefnaquer");
                    }
                }
                return ch_hp;
            }
            return noone;

        case 12:
            if (instance_exists(objChefnaquerRock))
            {
                with (objChefnaquerRock) { instance_destroy(); }
            }
            if (instance_exists(objChefnaquer))
            {
                with (objChefnaquer)
                {
                    Hp[1] = 10;
                    instance_destroy();
                }
            }
            return 1;

        case 13:
            if (!instance_exists(objChefnaquer))
            {
                return "";
            }
            var _ch = instance_find(objChefnaquer, 0);
            scrCoopEnsureBossHPForInstance(_ch, _ch.Hp[1], _ch.Hp[2], "f3_instakill_chef");
            with (_ch)
            {
                violent = true;
                Hp[1] = 0;
                scrEnemyDie();
            }
            return "objChefnaquer(大厨)";

        default:
            return 0;
    }
}

// ============================================================================
// bkind = 8: Harft (rm_dream)
// ============================================================================

function scrCoopBossDrv_Harft(arg0, arg1, arg2)
{
    var op = arg0;
    var inst = arg1;

    switch (op)
    {
        case 1:
            if (!instance_exists(objHarft))
            {
                return noone;
            }
            var hf = instance_find(objHarft, 0);
            if ((variable_instance_exists(hf, "TALKING") && hf.TALKING) || (variable_instance_exists(hf, "coop_harft_dying") && hf.coop_harft_dying))
            {
                return -2;
            }
            return hf;

        case 2:
            if (inst != noone && instance_exists(inst))
            {
                with (inst)
                {
                    scrCoopScaleHarftHpTick();
                }
            }
            return 1;

        case 3:
            if (inst == noone || !instance_exists(inst))
            {
                return 0;
            }
            with (inst)
            {
                if (variable_instance_exists(id, "ATTACK") && ATTACK == 99)
                {
                    coop_kboss_lock_pos = true;
                    sprite_index = sprHarft_laugh;
                    visible = true;
                    if (M == 0)
                    {
                        targx = centerx;
                        targy = centery;
                        speed = 0;
                        image_angle = 0;
                        direction = 0;
                        M = 1;
                        prog = 0;
                        hp = max(2, (hp > 2) ? hp : 100);
                        scrMusicEvent(-1);
                        if (instance_exists(objHarftRocket)) { with (objHarftRocket) { instance_destroy(); } }
                        if (instance_exists(objHarftRocketDeath)) { with (objHarftRocketDeath) { instance_destroy(); } }
                        if (instance_exists(objHarftBomb))
                        {
                            with (objHarftBomb)
                            {
                                var _hb_exp = instance_create(x, y, objDreamExplosion);
                                _hb_exp.image_blend = image_blend;
                                instance_destroy();
                            }
                        }
                        if (instance_exists(objDreamPumpkinBullet1)) { with (objDreamPumpkinBullet1) { instance_destroy(); } }
                        if (instance_exists(objDreamPumpkinBullet2)) { with (objDreamPumpkinBullet2) { instance_destroy(); } }
                        if (instance_exists(objDreamPumpkinBullet3)) { with (objDreamPumpkinBullet3) { instance_destroy(); } }
                        scrShakeScreen(15);
                        scrSoundSpec(420);
                        scrCreateDialogueBGsmall("ETC", "zwepel2", id);
                        global.RVAR[165] = true;
                        prog = 1;
                    }
                    else if (M == 1)
                    {
                        prog += 1;
                        if (prog == 1)
                        {
                            hp = max(2, hp - 2);
                            scrShakeScreen(0.05 * max(0, 100 - hp));
                            x = centerx + (hp - random(2 * hp));
                            y = centery + (hp - random(2 * hp));
                            angle = 50 - random(100);
                            scrSoundSpec(420);
                            repeat (10)
                            {
                                var _de = instance_create(bbox_left + random(sprite_width), bbox_top + random(sprite_height), objDreamExplosion);
                                _de.image_blend = image_blend;
                                _de.imgspd *= (0.5 + random(0.5));
                            }
                        }
                        else if (prog > (10 + (0.2 * hp)))
                        {
                            prog = 0;
                        }
                        hp = max(2, hp);
                    }
                }
                scrDreamBlendProgression(1, 0.5);
            }
            return 1;

        case 4:
            if (inst == noone || !instance_exists(inst))
            {
                return 0;
            }
            with (inst)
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
            return 1;

        case 5:
            if (inst == noone || !instance_exists(inst))
            {
                return -1;
            }
            with (inst)
            {
                if (!visible)
                {
                    global.coop_kboss_io_flags = global.coop_kboss_io_flags | 1;
                }
                global.coop_kboss_io_vx = hspeed;
                global.coop_kboss_io_vy = vspeed;
                global.coop_kboss_io_sub = variable_instance_exists(id, "img") ? img : 0;
                global.coop_kboss_io_dir = 1;
                global.coop_kboss_io_hp1 = variable_instance_exists(id, "hp") ? hp : 0;
                global.coop_kboss_io_hp2 = (variable_instance_exists(id, "coop_base_harft_hp") && variable_instance_exists(id, "coop_applied_mult")) ? max(1, round(coop_base_harft_hp * coop_applied_mult)) : 150;
                global.coop_kboss_io_bp1 = variable_instance_exists(id, "ATTACK") ? ATTACK : 0;
                global.coop_kboss_io_bp2 = variable_instance_exists(id, "M") ? M : 0;
                global.coop_kboss_io_bp3 = variable_instance_exists(id, "angle") ? angle : 0;
            }
            return 1;

        case 6:
            if (!instance_exists(objHarft))
            {
                return noone;
            }
            var hf_inst = (inst != noone && instance_exists(inst)) ? inst : instance_find(objHarft, 0);
            var r_hp1 = global.coop_kboss_io_hp1;
            var r_hp2 = global.coop_kboss_io_hp2;
            var r_bp1 = global.coop_kboss_io_bp1;
            var r_bp2 = global.coop_kboss_io_bp2;
            var r_bp3 = global.coop_kboss_io_bp3;
            var r_sub = global.coop_kboss_io_sub;
            var r_flags = global.coop_kboss_io_flags;

            scrCoopBossKernelApplyCommonSnapVisualHp(hf_inst, false);
            with (hf_inst)
            {
                if (round(r_bp1) == 99)
                {
                    if (!variable_instance_exists(id, "ATTACK") || ATTACK != 99)
                    {
                        sprite_index = sprHarft_laugh;
                        visible = true;
                        attack_order_at = 9999;
                        TALKING = false;
                        ani = 0;
                        hp = max(2, (r_hp1 > 2) ? r_hp1 : 100);
                        prog = 0;
                        ATTACK = 99;
                        x = centerx;
                        y = centery;
                        M = 0;
                        speed = 0;
                        coop_kboss_lock_pos = true;
                    }
                    else
                    {
                        sprite_index = sprHarft_laugh;
                        visible = true;
                        coop_kboss_lock_pos = true;
                        if (r_hp1 > 0)
                        {
                            hp = max(2, min(hp, r_hp1));
                        }
                        hp = max(2, hp);
                    }
                }
                else
                {
                    coop_kboss_lock_pos = false;
                    visible = ((r_flags & 1) == 0);
                    img = r_sub;
                    ATTACK = r_bp1;
                    M = r_bp2;
                    angle = r_bp3;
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
            return hf_inst;

        case 9:
            if (instance_exists(objHarft))
            {
                with (objHarft)
                {
                    coop_harft_dying = true;
                    hp = 0;
                    instance_destroy();
                }
            }
            if (!instance_exists(objHarft) && !instance_exists(objDreamReward))
            {
                instance_create(room_width * 0.5, room_height * 0.5, objDreamReward);
            }
            return 4;

        case 10:
            if (!instance_exists(objHarft))
            {
                return 1;
            }
            var hf_dmg = (inst != noone && instance_exists(inst)) ? inst : instance_find(objHarft, 0);
            var dmg_val = global.coop_kboss_io_dmg;
            var hx = global.coop_kboss_io_hx;
            var hy = global.coop_kboss_io_hy;
            var rm_id = global.coop_kboss_io_rm;
            with (hf_dmg)
            {
                if (variable_instance_exists(id, "hp") && ATTACK < 99)
                {
                    var _hdmg = scrDmg(choose(1, 2, 3), 0, hx, hy);
                    _hdmg.COLOR = image_blend;
                    if (scrCoopAmIBossAuthority(rm_id))
                    {
                        hp -= max(1, dmg_val);
                        Hp[1] = max(0, hp);
                    }
                    else
                    {
                        hp = max(1, hp - max(1, dmg_val));
                        Hp[1] = max(1, hp);
                    }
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

        case 12:
            if (instance_exists(objHarft))
            {
                with (objHarft)
                {
                    ATTACK = 0;
                    speed = 0;
                    alarm[0] = -1;
                    alarm[1] = -1;
                    alarm[2] = -1;
                }
            }
            return 1;

        case 13:
            if (!instance_exists(objHarft))
            {
                return "";
            }
            with (objHarft)
            {
                TALKING = false;
                hp = 0;
                Hp[1] = 0;
                scrEnemyDie();
            }
            return "objHarft";

        case 14:
            if (inst != noone && instance_exists(inst) && variable_instance_exists(inst, "coop_harft_dying") && inst.coop_harft_dying)
            {
                return -1;
            }
            return 1;

        default:
            return 0;
    }
}

// ============================================================================
// bkind = 14: BramFight (rm_11_8 切磋支线 Boss)
// ============================================================================

function scrCoopWakeOrSpawnBramFight(arg0, arg1, arg2, arg3)
{
    var rx = arg0;
    var ry = arg1;
    var rhp1 = arg2;
    var rhp2 = arg3;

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
        var bf_inst = instance_find(objBramFight, 0);
        var _use_hp1 = rhp1;
        var _use_hp2 = rhp2;
        if (_use_hp1 <= 0 && variable_instance_exists(bf_inst, "Hp"))
        {
            var _bf_mult = max(1.0, scrCoopGetBossHpMultiplier());
            if (_bf_mult > 1.01 && (!variable_instance_exists(bf_inst, "coop_bram_scaled") || !bf_inst.coop_bram_scaled))
            {
                bf_inst.Hp[2] = max(1, round(bf_inst.Hp[2] * _bf_mult));
                bf_inst.Hp[1] = bf_inst.Hp[2];
                bf_inst.coop_bram_scaled = true;
            }
            _use_hp2 = (_use_hp2 > 0) ? _use_hp2 : bf_inst.Hp[2];
            _use_hp1 = (bf_inst.Hp[1] > 0) ? bf_inst.Hp[1] : _use_hp2;
        }
        scrCoopEnsureBossHPForInstance(bf_inst, _use_hp1, _use_hp2, "pkt35_bramfight");
        return bf_inst;
    }
    return noone;
}

function scrCoopBossDrv_BramFight(arg0, arg1, arg2)
{
    var op = arg0;
    var inst = arg1;
    var extra = arg2;

    switch (op)
    {
        case 1:
            if (instance_exists(objBramFight))
            {
                return instance_find(objBramFight, 0);
            }
            if (instance_exists(objBram))
            {
                return -2;
            }
            return noone;

        case 3:
            if (inst == noone || !instance_exists(inst))
            {
                return 0;
            }
            with (inst)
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
            return 1;

        case 5:
            if (inst == noone || !instance_exists(inst))
            {
                return -1;
            }
            with (inst)
            {
                if (variable_instance_exists(id, "free") && free) { global.coop_kboss_io_flags = global.coop_kboss_io_flags | 1; }
                if (!variable_instance_exists(id, "FIGHT_WON") || FIGHT_WON) { global.coop_kboss_io_flags = global.coop_kboss_io_flags | 2; }
                global.coop_kboss_io_vx = variable_instance_exists(id, "wspeed") ? wspeed : 0;
                global.coop_kboss_io_vy = variable_instance_exists(id, "vsp") ? vsp : 0;
                global.coop_kboss_io_sub = variable_instance_exists(id, "curItem") ? curItem : 62;
                global.coop_kboss_io_dir = (variable_instance_exists(id, "dir") && dir < 0) ? -1 : 1;
                global.coop_kboss_io_bp1 = variable_instance_exists(id, "move") ? move : 0;
                global.coop_kboss_io_bp2 = variable_instance_exists(id, "pd") ? pd : 0;
                global.coop_kboss_io_bp3 = variable_instance_exists(id, "FIGHT_chargebullet") ? FIGHT_chargebullet : 0;
                global.coop_kboss_io_bp4 = variable_instance_exists(id, "FIGHT_nextcolor") ? FIGHT_nextcolor : 16711680;
                global.coop_kboss_io_bp5 = variable_instance_exists(id, "FIGHT_healers") ? FIGHT_healers : 0;
                global.coop_kboss_io_bp6 = variable_instance_exists(id, "MOVE") ? MOVE : 0;
            }
            return 1;

        case 6:
            var can_spawn = (extra != 0);
            var fflags = global.coop_kboss_io_flags;
            var r_hp1 = global.coop_kboss_io_hp1;
            var r_hp2 = global.coop_kboss_io_hp2;

            if (!instance_exists(objBramFight) && r_hp1 > 0 && (can_spawn || instance_exists(objBram)))
            {
                inst = scrCoopWakeOrSpawnBramFight(global.coop_kboss_io_x, global.coop_kboss_io_y, r_hp1, r_hp2);
            }
            if (!instance_exists(objBramFight))
            {
                return noone;
            }
            var bf_inst = (inst != noone && instance_exists(inst)) ? inst : instance_find(objBramFight, 0);
            scrCoopBossKernelApplyCommonSnapVisualHp(bf_inst, true);
            with (bf_inst)
            {
                free = ((fflags & 1) != 0) ? 1 : 0;
                FIGHT_WON = ((fflags & 2) != 0);
                var _bf_item = round(global.coop_kboss_io_sub);
                FIGHT_healers = round(global.coop_kboss_io_bp5);
                if (_bf_item > 0 && curItem != _bf_item && wepswap == 0)
                {
                    scrWEAPTO(_bf_item, 16777215, max(1, FIGHT_healers));
                }
                dir = (global.coop_kboss_io_dir < 0) ? -1 : 1;
                wspeed = global.coop_kboss_io_vx;
                vsp = global.coop_kboss_io_vy;
                move = global.coop_kboss_io_bp1;
                pd = global.coop_kboss_io_bp2;
                FIGHT_chargebullet = round(global.coop_kboss_io_bp3);
                FIGHT_nextcolor = round(global.coop_kboss_io_bp4);
                MOVE = 0;
                if (!instance_exists(objBossHP) && r_hp1 > 0)
                {
                    scrCoopEnsureBossHPForInstance(id, r_hp1, r_hp2, "pkt33_bramfight");
                }
            }
            return instance_exists(bf_inst) ? bf_inst : noone;

        case 8:
            if (global.coop_kboss_io_hp1 > 0)
            {
                scrCoopWakeOrSpawnBramFight(global.coop_kboss_io_x, global.coop_kboss_io_y, global.coop_kboss_io_hp1, global.coop_kboss_io_hp2);
            }
            return 1;

        case 9:
            var bossid = extra;
            if (instance_exists(objBramFight))
            {
                with (objBramFight)
                {
                    FIGHT_WON = (bossid != -2);
                    if (variable_instance_exists(id, "Hp"))
                    {
                        Hp[1] = 0;
                    }
                    instance_destroy();
                }
            }
            return 4;

        case 10:
            var bf_hit = (inst != noone && instance_exists(inst)) ? inst : (instance_exists(objBramFight) ? instance_find(objBramFight, 0) : noone);
            if (bf_hit != noone && instance_exists(bf_hit))
            {
                with (bf_hit)
                {
                    scrWumHurt(0, 3, 5, global.coop_kboss_io_dmg, false);
                }
            }
            return 0;

        case 11:
            if (!instance_exists(objBramFight) && global.coop_kboss_io_hp1 > 0 && instance_exists(objBram))
            {
                scrCoopWakeOrSpawnBramFight(global.coop_kboss_io_x, global.coop_kboss_io_y, global.coop_kboss_io_hp1, global.coop_kboss_io_hp2);
            }
            if (instance_exists(objBramFight))
            {
                var bf_hp = instance_find(objBramFight, 0);
                if (!instance_exists(objBossHP) && global.coop_kboss_io_hp1 > 0)
                {
                    scrCoopEnsureBossHPForInstance(bf_hp, global.coop_kboss_io_hp1, global.coop_kboss_io_hp2, "pkt22_bramfight");
                }
                return bf_hp;
            }
            return noone;

        case 12:
            if (instance_exists(objEnemyGumball))
            {
                with (objEnemyGumball) { instance_destroy(); }
            }
            if (instance_exists(objBramFight))
            {
                with (objBramFight) { instance_destroy(); }
            }
            return 1;

        case 13:
            if (!instance_exists(objBramFight))
            {
                return "";
            }
            with (objBramFight)
            {
                FIGHT_WON = true;
                Hp[1] = 0;
                instance_destroy();
            }
            return "objBramFight(布拉姆)";

        case 14:
            if (inst != noone && instance_exists(inst) && variable_instance_exists(inst, "FIGHT_WON") && !inst.FIGHT_WON)
            {
                global.coop_kboss_io_bossid = -2;
            }
            return 1;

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
        case 1:
            return instance_exists(objVerminCreator) ? instance_find(objVerminCreator, 0) : noone;

        case 7:
            global.coop_kboss_io_x = (inst != noone && instance_exists(inst)) ? inst.x : 256;
            global.coop_kboss_io_y = (inst != noone && instance_exists(inst)) ? inst.y : 399;
            return 1;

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

// ============================================================================
// bkind = 16: SlabFnakkerBoss / Bib Fnakkers (rm_42_402 / rm_38_402)
// ============================================================================

function scrCoopBossDrv_SlabFnakkerBoss(arg0, arg1, arg2)
{
    var op = arg0;
    var inst = arg1;

    switch (op)
    {
        case 1:
            if (!instance_exists(objSlabFnakkerBoss))
            {
                return noone;
            }
            var sfb = instance_find(objSlabFnakkerBoss, 0);
            if ((variable_instance_exists(sfb, "BOSS_STARTED") && sfb.BOSS_STARTED) || instance_exists(objBossHP))
            {
                return sfb;
            }
            return -2;

        case 8:
            var rhp1 = global.coop_kboss_io_hp1;
            var rhp2 = global.coop_kboss_io_hp2;
            if (!instance_exists(objSlabFnakkerBoss) && rhp1 > 0)
            {
                global.coop_force_spawning_boss = true;
                instance_create(global.coop_kboss_io_x, global.coop_kboss_io_y, objSlabFnakkerBoss);
                global.coop_force_spawning_boss = false;
            }
            if (instance_exists(objSlabFnakkerBoss) && rhp1 > 0)
            {
                var sfb_tr = instance_find(objSlabFnakkerBoss, 0);
                with (sfb_tr)
                {
                    BOSS_STARTED = true;
                    fightSTARTED = true;
                }
                scrCoopEnsureBossHPForInstance(sfb_tr, rhp1, rhp2, "pkt35_slab_fnak");
            }
            return 1;

        case 9:
            if (instance_exists(objFnakSlab1)) { with (objFnakSlab1) { Hp[1] = 0; scrEnemyDie(); } }
            if (instance_exists(objFnakSlab2)) { with (objFnakSlab2) { Hp[1] = 0; scrEnemyDie(); } }
            if (instance_exists(objSlabFnakkerBoss)) { with (objSlabFnakkerBoss) { instance_destroy(); } }
            return 4;

        case 11:
            var auth_hp1 = global.coop_kboss_io_hp1;
            var auth_hp2 = global.coop_kboss_io_hp2;
            if (!instance_exists(objSlabFnakkerBoss) && auth_hp1 > 0)
            {
                global.coop_force_spawning_boss = true;
                instance_create(304, 328, objSlabFnakkerBoss);
                global.coop_force_spawning_boss = false;
            }
            if (instance_exists(objSlabFnakkerBoss))
            {
                var sfb_hp = instance_find(objSlabFnakkerBoss, 0);
                if (!instance_exists(objBossHP) && auth_hp1 > 0)
                {
                    with (sfb_hp)
                    {
                        BOSS_STARTED = true;
                        fightSTARTED = true;
                    }
                    scrCoopEnsureBossHPForInstance(sfb_hp, auth_hp1, auth_hp2, "pkt22_slab_fnak");
                }
                return sfb_hp;
            }
            return noone;

        case 12:
            if (instance_exists(objSlabFnakkerBoss))
            {
                with (objSlabFnakkerBoss) { instance_destroy(); }
            }
            return 1;

        case 13:
            if (!instance_exists(objSlabFnakkerBoss))
            {
                return "";
            }
            with (objSlabFnakkerBoss)
            {
                BOSS_STARTED = true;
                fightSTARTED = true;
            }
            if (instance_exists(objFnakSlab1)) { with (objFnakSlab1) { Hp[1] = 0; scrEnemyDie(); } }
            if (instance_exists(objFnakSlab2)) { with (objFnakSlab2) { Hp[1] = 0; scrEnemyDie(); } }
            return "objSlabFnakkerBoss(双煞)";

        default:
            return 0;
    }
}

// ============================================================================
// bkind = 17: AllFnakkersAreAMiniBossController / Vrienden / Drumcirkel
// ============================================================================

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
    if (instance_exists(objBossHP))
    {
        with (objBossHP)
        {
            HpCur = 0;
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

function scrCoopBossDrv_FnakkerMiniBoss(arg0, arg1, arg2)
{
    var op = arg0;
    var inst = arg1;

    switch (op)
    {
        case 1:
            return instance_exists(objAllFnakkersAreAMiniBossController) ? instance_find(objAllFnakkersAreAMiniBossController, 0) : noone;

        case 7:
            var tx_rm = scrCoopGetActualRoom();
            if (tx_rm >= 0 && scrCoopAmIRoomAuthority(tx_rm))
            {
                scrCoopSendEnemySnapshotFullTcpNow();
            }
            return 1;

        case 8:
            var rm_id = global.coop_kboss_io_rm;
            var rx = global.coop_kboss_io_x;
            var ry = global.coop_kboss_io_y;
            var rhp1 = global.coop_kboss_io_hp1;
            var rhp2 = global.coop_kboss_io_hp2;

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
                if (instance_exists(objFnakPelvin1))
                {
                    with (objFnakPelvin1) { alarmSet(1, -1); alarm[1] = -1; }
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
            else if (rhp1 > 0 && (global.music_event != 1 || global.music_event_song_playing != 667))
            {
                scrMusicEvent(667);
            }
            if (rm_id == rm_45_398 && !instance_exists(objDSFnakkerDrumcirkelChecker))
            {
                instance_create(rx, ry, objDSFnakkerDrumcirkelChecker);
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

        case 9:
            var b_obj = global.coop_kboss_io_obj;
            if (b_obj == objFnakkerVriendenCreator)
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
            else
            {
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
                if (instance_exists(objFnakPelvin1))
                {
                    with (objFnakPelvin1) { alarmSet(1, -1); alarm[1] = -1; }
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
            if (room == rm_44_395 && b_obj != objFnakkerVriendenCreator)
            {
                if (global.music_event != 1 || global.music_event_song_playing != 667)
                {
                    scrMusicEvent(667);
                }
                return 5;
            }
            return 4;

        case 11:
            if (global.coop_kboss_io_hp1 <= 0)
            {
                if (room == rm_44_395 && instance_exists(objFnakkerVriendenCreator))
                {
                    with (objFnakkerVriendenCreator)
                    {
                        if (STAGE >= 0 && STAGE < 5)
                        {
                            scrCancelAllDialoguesAndChoices();
                            if (PARALYZE != -1 && instance_exists(PARALYZE))
                            {
                                with (PARALYZE) { instance_destroy(); }
                                PARALYZE = -1;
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
                scrCoopForceClearNonSlabParFnaks();
                return noone;
            }
            if (global.coop_kboss_io_hp1 > 0 && room == rm_44_395)
            {
                if (instance_exists(objFnakkerVriendenCreator) && objFnakkerVriendenCreator.STAGE >= 6)
                {
                    return noone;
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
                if (instance_exists(objFnakPelvin1))
                {
                    with (objFnakPelvin1) { alarmSet(1, -1); alarm[1] = -1; }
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
            }
            if (!instance_exists(objAllFnakkersAreAMiniBossController) && global.coop_kboss_io_hp1 > 0)
            {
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
                scrMusicEvent(667);
                global.coop_force_spawning_boss = true;
                instance_create(200, 280, objAllFnakkersAreAMiniBossController);
                global.coop_force_spawning_boss = false;
            }
            if (room == rm_45_398 && global.coop_kboss_io_hp1 > 0 && !instance_exists(objDSFnakkerDrumcirkelChecker))
            {
                instance_create(200, 280, objDSFnakkerDrumcirkelChecker);
            }
            if (instance_exists(objAllFnakkersAreAMiniBossController))
            {
                if (global.coop_kboss_io_hp1 > 0 && (global.music_event != 1 || global.music_event_song_playing != 667))
                {
                    scrMusicEvent(667);
                }
                var afc_hp = instance_find(objAllFnakkersAreAMiniBossController, 0);
                if (!instance_exists(objBossHP) && global.coop_kboss_io_hp1 > 0)
                {
                    scrCoopEnsureBossHPForInstance(afc_hp, global.coop_kboss_io_hp1, global.coop_kboss_io_hp2, "pkt22_fnak_gang");
                }
                return afc_hp;
            }
            return noone;

        case 12:
            if (instance_exists(objAllFnakkersAreAMiniBossController))
            {
                with (objAllFnakkersAreAMiniBossController) { instance_destroy(); }
            }
            return 1;

        case 13:
            if (room == rm_45_398 && (instance_exists(objDSFnakkerDrumcirkelChecker) || instance_exists(objFnakkerDrumcirkelController) || instance_exists(objFnakTrommel) || instance_exists(objFnakGnurk1)))
            {
                if (instance_exists(objFnakkerDrumcirkelController)) { with (objFnakkerDrumcirkelController) { instance_destroy(); } }
                if (instance_exists(objFnakker1)) { with (objFnakker1) { Hp[1] = 0; scrEnemyDie(); } }
                if (instance_exists(objFnakTrommel)) { with (objFnakTrommel) { Hp[1] = 0; scrEnemyDie(); } }
                if (instance_exists(objFnakGnurk1)) { with (objFnakGnurk1) { Hp[1] = 0; scrEnemyDie(); } }
                scrCoopOnAllFnakkersMiniBossCleared();
                scrCoopForceClearNonSlabParFnaks();
                if (variable_global_exists("coop_mode") && global.coop_mode != 0)
                {
                    scrCoopOnLocalBossKilled(objAllFnakkersAreAMiniBossController, -1);
                    scrCoopSendEnemySnapshotFullTcpNow();
                }
                return "ChurchFnakkers(教堂鼓圈)";
            }
            if (instance_exists(objAllFnakkersAreAMiniBossController) || (room == rm_44_395 && instance_exists(objFnakkerVriendenCreator) && instance_exists(parFnak)))
            {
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
                            with (objFnakdoorUp) { M = 1; }
                            STAGE = 5;
                        }
                    }
                }
                with (parFnak)
                {
                    if (object_index == objFnakker1 || (object_index != objFnakSlab1 && object_index != objFnakSlab2 && variable_instance_exists(id, "Hp")))
                    {
                        Hp[1] = 0;
                        scrEnemyDie();
                    }
                }
                scrCoopOnAllFnakkersMiniBossCleared();
                scrCoopForceClearNonSlabParFnaks();
                if (variable_global_exists("coop_mode") && global.coop_mode != 0)
                {
                    scrCoopOnLocalBossKilled(objAllFnakkersAreAMiniBossController, -1);
                    scrCoopSendEnemySnapshotFullTcpNow();
                }
                return "FnakkerFriends(友人团)";
            }
            if (instance_exists(objFnakTrommel) || instance_exists(objFnakGnurk1))
            {
                if (instance_exists(objFnakTrommel)) { with (objFnakTrommel) { Hp[1] = 0; scrEnemyDie(); } }
                if (instance_exists(objFnakGnurk1)) { with (objFnakGnurk1) { Hp[1] = 0; scrEnemyDie(); } }
                return "ChurchFnakkers(教堂鼓圈)";
            }
            return "";

        case 14:
            if (global.coop_kboss_io_obj == objFnakkerVriendenCreator && inst != noone && instance_exists(inst) && variable_instance_exists(inst, "coop_remote_vrienden_done") && inst.coop_remote_vrienden_done)
            {
                return -1;
            }
            return 1;

        default:
            return 0;
    }
}
