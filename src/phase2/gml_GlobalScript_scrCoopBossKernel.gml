// Boss V2 微内核与双路由分发骨架（Strangler Fig Phase 0）
// 约束：
// 1. 严禁出现函数体外的顶层裸语句；严禁使用嵌套匿名 struct 方法闭包。
// 2. 除 scrCoopBossKernelInit 元数据注册表与 scrCoopBossResolveKindByObject 外，
//    所有内核流程函数禁止写针对具体 Boss 的 if (object_index == objXXX) 特判。
// 3. 房间阶段状态枚举：0=IDLE, 1=INTRO, 2=ACTIVE, 3=DYING, 4=CLEARED。
// 4. 驱动操作码 op：
//    1=FIND_INST (-2 表示实例在场但处于未开战休眠态), 2=AUTH_STEP, 3=PUPPET_STEP, 4=TAKEOVER,
//    5=PACK_SNAP, 6=APPLY_SNAP, 7=ON_TRIGGER_TX, 8=ON_TRIGGER_RX,
//    9=ON_DEFEATED_RX, 10=APPLY_REMOTE_DMG, 11=APPLY_HP_SYNC,
//    12=WIPE_CLEAR, 13=DEBUG_INSTAKILL, 14=ON_KILLED_TX (<0 拦截远端战后对话销毁重复发包).

function scrCoopBossRegisterMeta(arg0, arg1, arg2, arg3, arg4, arg5, arg6, arg7, arg8, arg9, arg10, arg11)
{
    var k = arg0;
    global.coop_bdrv_v2[k] = false;
    global.coop_bdrv_name[k] = arg1;
    global.coop_bdrv_main_obj[k] = arg2;
    global.coop_bdrv_hp_obj[k] = arg3;
    global.coop_bdrv_creator_obj[k] = arg4;
    global.coop_bdrv_room1[k] = arg5;
    global.coop_bdrv_room2[k] = arg6;
    global.coop_bdrv_boss_id[k] = arg7;
    global.coop_bdrv_puppet_alarm_mask[k] = arg8;
    global.coop_bdrv_is_wave[k] = arg9;
    global.coop_bdrv_protect_intro[k] = arg10;
    global.coop_bdrv_hit_triggers_die[k] = arg11;
    global.coop_bdrv_allow_hp_revive[k] = false;
    global.coop_bdrv_interp_rate[k] = 0.45;
    global.coop_bdrv_pred_lead[k] = 0.35;
    global.coop_bdrv_snap_dist[k] = 96;
    return 1;
}

function scrCoopBossKernelInit()
{
    global.coop_bdrv_count = 17;
    global.coop_bdrv_v2[0] = false;
    global.coop_bdrv_name[0] = "none";
    global.coop_bdrv_main_obj[0] = -1;
    global.coop_bdrv_hp_obj[0] = -1;
    global.coop_bdrv_creator_obj[0] = -1;
    global.coop_bdrv_room1[0] = -1;
    global.coop_bdrv_room2[0] = -1;
    global.coop_bdrv_boss_id[0] = -1;
    global.coop_bdrv_puppet_alarm_mask[0] = 0;
    global.coop_bdrv_is_wave[0] = false;
    global.coop_bdrv_protect_intro[0] = false;
    global.coop_bdrv_hit_triggers_die[0] = false;
    global.coop_bdrv_allow_hp_revive[0] = false;
    global.coop_bdrv_interp_rate[0] = 0.45;
    global.coop_bdrv_pred_lead[0] = 0.35;
    global.coop_bdrv_snap_dist[0] = 96;

    // 1..14: 实体型 Boss；15..17: 波次型控制器（Phase 0 基线全部保持 coop_bdrv_v2 = false）
    // 参数: (k, name, main_obj, hp_obj, creator_obj, room1, room2, boss_id, alarm_mask, is_wave, protect_intro, hit_triggers_die)
    scrCoopBossRegisterMeta(1,  "Fishyboss",       objFishyboss,                          objFishyboss,                          objFishyCreator,             rm_15_12, rm_22_12, 1,  3,    false, false, false);
    scrCoopBossRegisterMeta(2,  "Blendbjick",      objBlendbjick,                         objBlendbjick,                         -1,                          rm_19_12, -1,       3,  1031, false, true,  false);
    scrCoopBossRegisterMeta(3,  "Dustboss",        objDustboss,                           objDustboss,                           objDUSTBALL,                 rm_11_8,  -1,       6,  127,  false, true,  true);
    scrCoopBossRegisterMeta(4,  "KingCone",        objKingCone,                           objKingCone,                           -1,                          rm_13_12, -1,       5,  33,   false, true,  true);
    scrCoopBossRegisterMeta(5,  "TLWF",            objTLWF,                               objTLWF,                               -1,                          rm_2_12,  -1,       7,  10,   false, false, true);
    scrCoopBossRegisterMeta(6,  "Chefnaquer",      objChefnaquer,                         objChefnaquer,                         objChefnaquerController,     rm_43_394,-1,       13, 63,   false, true,  true);
    scrCoopBossRegisterMeta(7,  "SpierBlione",     objSpierBlione,                        objSpierBlione,                        objSpierBlioneCreator,       rm_18_9,  -1,       2,  3183, false, true,  false);
    scrCoopBossRegisterMeta(8,  "Harft",           objHarft,                              objHarft,                              objDreamBossController,      rm_dream, -1,       -1, 63,   false, true,  false);
    scrCoopBossRegisterMeta(9,  "Blafknoft",       objBlafknoft,                          objBKrock,                             -1,                          rm_9_13,  -1,       4,  1270, false, true,  false);
    scrCoopBossRegisterMeta(10, "Murk",            objMurk,                               objMurkMask,                           -1,                          rm_8_205, -1,       8,  3104, false, false, true);
    scrCoopBossRegisterMeta(11, "Knevis",          objKnevis,                             objKnevis,                             objKnevisCreator,            rm_18_404,-1,       10, 2099, false, true,  false);
    scrCoopBossRegisterMeta(12, "BankkrentP2",     objBankkrentDefinitiveController,      objBankkrentDefinitiveController,      -1,                          rm_1002_8,-1,       16, 0,    false, false, false);
    scrCoopBossRegisterMeta(13, "BankkrentP1",     objBankkrentDefinitivePhase1Controller,objBankkrentDefinitivePhase1Controller,objBankkrentBossController,  rm_39_402,-1,       15, 0,    false, false, false);
    scrCoopBossRegisterMeta(14, "BramFight",       objBramFight,                          objBramFight,                          objBram,                     rm_11_8,  -1,       -1, 63,   false, false, true);
    scrCoopBossRegisterMeta(15, "VerminCreator",   objVerminCreator,                      objVerminCreator,                      objTubias,                   rm_24_399,-1,       9,  0,    true,  false, false);
    scrCoopBossRegisterMeta(16, "SlabFnakkerBoss", objSlabFnakkerBoss,                    objSlabFnakkerBoss,                    -1,                          rm_42_402,rm_38_402,11, 0,    true,  false, false);
    scrCoopBossRegisterMeta(17, "FnakkerMiniBoss", objAllFnakkersAreAMiniBossController,  objAllFnakkersAreAMiniBossController,  objFnakkerVriendenCreator,   rm_44_395,rm_45_398,12, 0,    true,  false, false);

    // Phase 1A + 1B + 2A + 2B + 2C 已全量启用 17/17 场 Boss V2 微内核驱动
    global.coop_bdrv_v2[1] = true;
    global.coop_bdrv_v2[2] = true;
    global.coop_bdrv_v2[3] = true;
    global.coop_bdrv_v2[4] = true;
    global.coop_bdrv_v2[5] = true;
    global.coop_bdrv_v2[6] = true;
    global.coop_bdrv_v2[7] = true;
    global.coop_bdrv_v2[8] = true;
    global.coop_bdrv_v2[9] = true;
    global.coop_bdrv_v2[10] = true;
    global.coop_bdrv_v2[11] = true;
    global.coop_bdrv_v2[12] = true;
    global.coop_bdrv_v2[13] = true;
    global.coop_bdrv_v2[14] = true;
    global.coop_bdrv_v2[15] = true;
    global.coop_bdrv_v2[16] = true;
    global.coop_bdrv_v2[17] = true;

    global.coop_bdrv_snap_dist[9] = 160;
    global.coop_bdrv_snap_dist[11] = 240;
    global.coop_bdrv_interp_rate[12] = 0;
    global.coop_bdrv_interp_rate[13] = 0;
    global.coop_bdrv_allow_hp_revive[12] = true;

    // 房间五段状态与粘性控怪权字段
    global.coop_kboss_room = -1;
    global.coop_kboss_kind = 0;
    global.coop_kboss_phase = 0;
    global.coop_kboss_owner_pid = 0;
    global.coop_kboss_phase_ms = 0;
    global.coop_kboss_hp1 = 0;
    global.coop_kboss_hp2 = 0;
    global.coop_kboss_takeover_pending = false;

    // 驱动 IO 寄存器（零 GC 传递 pkt=33/35/39/21/22 字段，避免匿名 struct）
    global.coop_kboss_io_sender = 0;
    global.coop_kboss_io_rm = -1;
    global.coop_kboss_io_seq = 0;
    global.coop_kboss_io_obj = 0;
    global.coop_kboss_io_flags = 0;
    global.coop_kboss_io_x = 0;
    global.coop_kboss_io_y = 0;
    global.coop_kboss_io_vx = 0;
    global.coop_kboss_io_vy = 0;
    global.coop_kboss_io_spr = 0;
    global.coop_kboss_io_img = 0;
    global.coop_kboss_io_sub = 0;
    global.coop_kboss_io_xs = 1;
    global.coop_kboss_io_ys = 1;
    global.coop_kboss_io_ang = 0;
    global.coop_kboss_io_blend = 16777215;
    global.coop_kboss_io_alpha = 1;
    global.coop_kboss_io_hp1 = 0;
    global.coop_kboss_io_hp2 = 0;
    global.coop_kboss_io_dir = 1;
    global.coop_kboss_io_bp1 = 0;
    global.coop_kboss_io_bp2 = 0;
    global.coop_kboss_io_bp3 = 0;
    global.coop_kboss_io_bp4 = 0;
    global.coop_kboss_io_bp5 = 0;
    global.coop_kboss_io_bp6 = 0;
    global.coop_kboss_io_dmg = 0;
    global.coop_kboss_io_hx = 0;
    global.coop_kboss_io_hy = 0;
    global.coop_kboss_io_hcol = 16777215;
    global.coop_kboss_io_bossid = -1;
    global.coop_kboss_bound_mode = 0;
    global.coop_kboss_bound_pid = 0;

    global.coop_kboss_inited = true;
    return 1;
}

function scrCoopBossKernelSyncSessionBinding()
{
    scrCoopBossEnsureKernelInited();
    var _cm = variable_global_exists("coop_mode") ? global.coop_mode : 0;
    var _cp = variable_global_exists("coop_local_pid") ? global.coop_local_pid : 0;
    if (_cm != global.coop_kboss_bound_mode || _cp != global.coop_kboss_bound_pid)
    {
        global.coop_kboss_bound_mode = _cm;
        global.coop_kboss_bound_pid = _cp;
        scrCoopBossKernelOnRoomStart();
    }
    return 1;
}

function scrCoopBossEnsureKernelInited()
{
    if (!variable_global_exists("coop_kboss_inited") || !global.coop_kboss_inited)
    {
        scrCoopBossKernelInit();
    }
    return 1;
}

function scrCoopBossIsKindV2(arg0)
{
    scrCoopBossEnsureKernelInited();
    var k = arg0;
    if (k < 1 || k > global.coop_bdrv_count)
    {
        return false;
    }
    return (global.coop_bdrv_v2[k] == true);
}

function scrCoopBossResolveKindByObject(arg0, arg1)
{
    scrCoopBossEnsureKernelInited();
    var rm_id = arg0;
    var obj_idx = arg1;

    if (obj_idx > 0)
    {
        switch (obj_idx)
        {
            case objFishyboss:
            case objFishyCreator:
                return 1;

            case objBlendbjick:
            case objBlendbjickDeath:
            case objMiniBlendbjick:
            case objBlendbjickMask:
                return 2;

            case objDustboss:
            case objDUSTBALL:
                return 3;

            case objKingCone:
            case objKingConeRemains:
            case objDSKCintro:
                return 4;

            case objTLWF:
            case objTLWFfist:
                return 5;

            case objChefnaquer:
            case objChefnaquerController:
            case objChefnaquerIntroController:
                return 6;

            case objSpierBlione:
            case objSpierBlioneCreator:
            case objDefinitiveSpierBlioneBossBattle:
                return (rm_id == rm_9_13) ? 0 : 7;

            case objHarft:
            case objDreamBossController:
            case objHarftBomb:
            case objHarftRocket:
                return 8;

            case objBlafknoft:
            case objBKrock:
            case objBlafknoftFoot:
            case objBlafknoftSharkATK:
            case objDSblafknoftImplode:
                return 9;

            case objMurk:
            case objMurkMask:
                return 10;

            case objKnevis:
            case objKnevisCreator:
            case objKnevisSuckin:
            case objKnevisMask:
            case objKnevisLimb:
            case objKnevisTand:
            case objKnevisUltraSuck:
                return 11;

            case objBankkrentDefinitiveController:
            case objBankkrentFase2RoomController:
            case objDSendgameController:
            case objBankkrentSpiritBomb:
            case objMinikrentBash:
                return 12;

            case objBankkrentDefinitivePhase1Controller:
                return 13;

            case objBankkrentBossController:
                return (rm_id == rm_1002_8 || rm_id == rm_1002_8_undefinitive) ? 12 : 13;

            case objBankkrent:
            case objBankkrentHyperCrack:
            case objBankkrentTetrisBlock:
                return (rm_id == rm_39_402) ? 13 : 12;

            case objBramFight:
                return 14;

            case objBram:
                return (rm_id == rm_11_8) ? 14 : 0;

            case objVerminCreator:
            case objBulga:
            case objBulgaSelfdestruct:
            case objWaterKneft:
            case objOldTwnKneft1:
            case objKnijp:
            case objKnef:
            case objKregp:
            case objMuilkruip:
                return (rm_id < 0 || rm_id == rm_24_399) ? 15 : 0;

            case objSlabFnakkerBoss:
                return 16;

            case objFnakSlab1:
            case objFnakSlab2:
                if (rm_id == rm_42_402 || rm_id == rm_38_402)
                {
                    return 16;
                }
                if (instance_exists(objAllFnakkersAreAMiniBossController))
                {
                    return 17;
                }
                return 0;

            case objAllFnakkersAreAMiniBossController:
            case objFnakkerVriendenCreator:
            case objFnakkerDrumcirkelController:
            case objDSFnakkerDrumcirkelChecker:
            case objFnakkerKerkBattleController:
                return 17;

            default:
                return 0;
        }
    }

    if (rm_id < 0)
    {
        return 0;
    }

    if (global.coop_kboss_room == rm_id && global.coop_kboss_kind >= 1 && global.coop_kboss_kind <= global.coop_bdrv_count)
    {
        return global.coop_kboss_kind;
    }

    if (instance_exists(objCoopManager) && objCoopManager.pending_boss_rm == rm_id && objCoopManager.pending_boss_obj > 0)
    {
        var pend_k = scrCoopBossResolveKindByObject(rm_id, objCoopManager.pending_boss_obj);
        if (pend_k > 0)
        {
            return pend_k;
        }
    }

    if (rm_id == scrCoopGetActualRoom())
    {
        if (instance_exists(objAllFnakkersAreAMiniBossController))
        {
            return 17;
        }
        if (instance_exists(objSlabFnakkerBoss))
        {
            return 16;
        }
        if (rm_id == rm_11_8)
        {
            if (instance_exists(objBramFight))
            {
                return 14;
            }
            if (instance_exists(objDustboss) || instance_exists(objDUSTBALL))
            {
                return 3;
            }
            if (instance_exists(objBram))
            {
                return 14;
            }
            return 0;
        }
    }

    switch (rm_id)
    {
        case rm_15_12:
        case rm_22_12:
            return 1;
        case rm_19_12:
            return 2;
        case rm_11_8:
            return (variable_global_exists("boss") && global.boss[6] >= 1) ? 14 : 3;
        case rm_13_12:
            return 4;
        case rm_2_12:
            return 5;
        case rm_43_394:
            return 6;
        case rm_18_9:
            return 7;
        case rm_dream:
            return 8;
        case rm_9_13:
            return 9;
        case rm_8_205:
            return 10;
        case rm_18_404:
            return 11;
        case rm_1002_8:
        case rm_1002_8_undefinitive:
            return 12;
        case rm_39_402:
            return 13;
        case rm_24_399:
            return 15;
        case rm_42_402:
        case rm_38_402:
            return 16;
        case rm_44_395:
        case rm_45_398:
            return 17;
        default:
            return 0;
    }
}

function scrCoopBossKernelOnRoomStart()
{
    scrCoopBossEnsureKernelInited();
    var cur_rm = scrCoopGetActualRoom();
    global.coop_kboss_room = cur_rm;
    global.coop_kboss_kind = 0;
    global.coop_kboss_phase = 0;
    global.coop_kboss_owner_pid = 0;
    global.coop_kboss_phase_ms = current_time;
    global.coop_kboss_hp1 = 0;
    global.coop_kboss_hp2 = 0;
    global.coop_kboss_takeover_pending = false;
    return 1;
}

function scrCoopBossKernelSetPhase(arg0, arg1, arg2)
{
    scrCoopBossEnsureKernelInited();
    var rm_id = arg0;
    var bkind = arg1;
    var new_phase = clamp(round(arg2), 0, 4);
    if (rm_id >= 0)
    {
        global.coop_kboss_room = rm_id;
    }
    if (bkind >= 1 && bkind <= global.coop_bdrv_count)
    {
        global.coop_kboss_kind = bkind;
    }
    if (global.coop_kboss_phase != new_phase)
    {
        global.coop_kboss_phase = new_phase;
        global.coop_kboss_phase_ms = current_time;
    }
    if (new_phase == 0 || new_phase == 4)
    {
        global.coop_kboss_owner_pid = 0;
        global.coop_kboss_takeover_pending = false;
    }
    return new_phase;
}

function scrCoopBossKernelIsSlotConnectedInRoom(arg0, arg1)
{
    var pid = arg0;
    var rm_id = arg1;
    if (pid < 1 || pid > 4 || rm_id < 0 || !instance_exists(objCoopManager))
    {
        return false;
    }
    if (pid == global.coop_local_pid)
    {
        return (!scrCoopIsInTitleScreen() && scrCoopGetActualRoom() == rm_id);
    }
    return (objCoopManager.slot_active[pid] && objCoopManager.slot_room[pid] == rm_id);
}

function scrCoopBossKernelIsSlotDead(arg0)
{
    var pid = arg0;
    if (pid < 1 || pid > 4 || !instance_exists(objCoopManager))
    {
        return false;
    }
    if (pid == global.coop_local_pid)
    {
        var local_is_dead = ((variable_global_exists("coop_downed") && global.coop_downed) || (instance_exists(objBobo) && objBobo.DEAD != 0));
        objCoopManager.slot_dead[pid] = local_is_dead;
        return local_is_dead;
    }
    return objCoopManager.slot_dead[pid];
}

function scrCoopBossKernelHasLivingSlotInRoom(arg0)
{
    var rm_id = arg0;
    if (rm_id < 0 || !instance_exists(objCoopManager))
    {
        return false;
    }
    for (var s_i = 1; s_i <= 4; s_i += 1)
    {
        if (scrCoopBossKernelIsSlotConnectedInRoom(s_i, rm_id) && !scrCoopBossKernelIsSlotDead(s_i))
        {
            return true;
        }
    }
    return false;
}

function scrCoopBossKernelElectOwnerInRoom(arg0)
{
    var rm_id = arg0;
    if (!instance_exists(objCoopManager) || rm_id < 0)
    {
        return max(1, global.coop_local_pid);
    }

    var local_in_boss = scrCoopIsLocalInActiveBossFight();
    var best_act_alive_pid = 0;
    var best_act_alive_seq = 2000000000;
    var best_any_alive_pid = 0;
    var best_any_alive_seq = 2000000000;
    var best_act_pid = 0;
    var best_act_seq = 2000000000;
    var best_any_pid = 0;
    var best_any_seq = 2000000000;

    for (var s_i = 1; s_i <= 4; s_i += 1)
    {
        if (scrCoopBossKernelIsSlotConnectedInRoom(s_i, rm_id))
        {
            var seq_val = objCoopManager.slot_room_seq[s_i];
            if (seq_val <= 0)
            {
                seq_val = 1000000000 + s_i;
            }
            var in_boss = (s_i == global.coop_local_pid) ? local_in_boss : objCoopManager.slot_in_boss[s_i];
            var is_dead = scrCoopBossKernelIsSlotDead(s_i);
            if (in_boss)
            {
                if (!is_dead && (best_act_alive_pid == 0 || seq_val < best_act_alive_seq || (seq_val == best_act_alive_seq && s_i < best_act_alive_pid)))
                {
                    best_act_alive_seq = seq_val;
                    best_act_alive_pid = s_i;
                }
                if (best_act_pid == 0 || seq_val < best_act_seq || (seq_val == best_act_seq && s_i < best_act_pid))
                {
                    best_act_seq = seq_val;
                    best_act_pid = s_i;
                }
            }
            if (!is_dead && (best_any_alive_pid == 0 || seq_val < best_any_alive_seq || (seq_val == best_any_alive_seq && s_i < best_any_alive_pid)))
            {
                best_any_alive_seq = seq_val;
                best_any_alive_pid = s_i;
            }
            if (best_any_pid == 0 || seq_val < best_any_seq || (seq_val == best_any_seq && s_i < best_any_pid))
            {
                best_any_seq = seq_val;
                best_any_pid = s_i;
            }
        }
    }

    if (best_act_alive_pid > 0)
    {
        return best_act_alive_pid;
    }
    if (best_any_alive_pid > 0)
    {
        return best_any_alive_pid;
    }
    if (best_act_pid > 0)
    {
        return best_act_pid;
    }
    if (best_any_pid > 0)
    {
        return best_any_pid;
    }
    return max(1, global.coop_local_pid);
}

function scrCoopBossKernelTryGetAuthorityPid(arg0)
{
    scrCoopBossEnsureKernelInited();
    scrCoopBossKernelSyncSessionBinding();
    var rm_id = arg0;
    if (rm_id < 0)
    {
        return 0;
    }

    var bkind = scrCoopBossResolveKindByObject(rm_id, 0);
    if (!scrCoopBossIsKindV2(bkind))
    {
        return 0;
    }

    if (!variable_global_exists("coop_mode") || global.coop_mode == 0 || global.coop_local_pid <= 0 || !instance_exists(objCoopManager))
    {
        return 1;
    }

    // 粘性同房控怪权：一旦锁定 owner_pid，只要该玩家未断线、仍在 rm_id 房间内且仍存活（或同房已无其他存活玩家），保持锁定不抖动；
    // 一旦当前 owner 倒地观战（coop_downed / slot_dead）且同房有存活队友，或离房/断线，立即按进房顺位无缝移交控怪权！
    // 注意：本读函数可能在 objCoopManager 收包上下文调用，重选后仅置 takeover_pending 标志，
    // 严禁在此处直接调用 op=4，统一交由下一帧 Boss 实例自身的 AuthorityStep 消费执行。
    if (global.coop_kboss_room == rm_id && global.coop_kboss_owner_pid >= 1 && global.coop_kboss_owner_pid <= 4)
    {
        var cur_owner = global.coop_kboss_owner_pid;
        var owner_connected = scrCoopBossKernelIsSlotConnectedInRoom(cur_owner, rm_id);
        var owner_downed_with_survivor = (owner_connected && scrCoopBossKernelIsSlotDead(cur_owner) && scrCoopBossKernelHasLivingSlotInRoom(rm_id));
        if (owner_connected && !owner_downed_with_survivor)
        {
            return cur_owner;
        }

        var next_owner = scrCoopBossKernelElectOwnerInRoom(rm_id);
        global.coop_kboss_owner_pid = next_owner;
        var _reason_s = owner_downed_with_survivor ? "downed" : "left/disconnected";
        scrCoopLog("[KBOSS_AUTH] Sticky owner P" + string(cur_owner) + " " + _reason_s + " in rm=" + string(rm_id) + " -> takeover P" + string(next_owner) + " kind=" + global.coop_bdrv_name[bkind]);
        if (next_owner == global.coop_local_pid && scrCoopGetActualRoom() == rm_id)
        {
            global.coop_kboss_takeover_pending = true;
        }
        return next_owner;
    }

    var elected = scrCoopBossKernelElectOwnerInRoom(rm_id);
    if (global.coop_kboss_room == rm_id && global.coop_kboss_phase >= 2 && global.coop_kboss_phase <= 3 && elected >= 1 && elected <= 4)
    {
        global.coop_kboss_owner_pid = elected;
    }
    return elected;
}

function scrCoopBossKernelFindKindInstance(arg0)
{
    scrCoopBossEnsureKernelInited();
    var bkind = arg0;
    if (bkind < 1 || bkind > global.coop_bdrv_count)
    {
        return noone;
    }
    var drv_inst = scrCoopBossDrvDispatch(bkind, 1, noone, 0);
    // -2 表示实例在场但处于未开战休眠态（如未激怒的 TLWF / 战前对话 NPC），严禁回退 instance_find 误发快照
    if (drv_inst == -2)
    {
        return noone;
    }
    if (drv_inst != noone && drv_inst > 0 && instance_exists(drv_inst))
    {
        return drv_inst;
    }
    var m_obj = global.coop_bdrv_main_obj[bkind];
    if (m_obj >= 0 && object_exists(m_obj) && instance_exists(m_obj))
    {
        return instance_find(m_obj, 0);
    }
    return noone;
}

function scrCoopBossKernelFindHpCarrier(arg0, arg1)
{
    scrCoopBossEnsureKernelInited();
    var bkind = arg0;
    var fallback_inst = arg1;
    if (bkind >= 1 && bkind <= global.coop_bdrv_count)
    {
        var h_obj = global.coop_bdrv_hp_obj[bkind];
        if (h_obj >= 0 && object_exists(h_obj) && instance_exists(h_obj))
        {
            return instance_find(h_obj, 0);
        }
    }
    return fallback_inst;
}

function scrCoopBossKernelFindActiveV2Kind(arg0)
{
    scrCoopBossEnsureKernelInited();
    var rm_id = arg0;
    if (rm_id < 0)
    {
        return 0;
    }
    var cand_k = scrCoopBossResolveKindByObject(rm_id, 0);
    if (scrCoopBossIsKindV2(cand_k))
    {
        var c_inst = scrCoopBossKernelFindKindInstance(cand_k);
        if (c_inst != noone && instance_exists(c_inst))
        {
            return cand_k;
        }
    }
    for (var k = 1; k <= global.coop_bdrv_count; k += 1)
    {
        if (global.coop_bdrv_v2[k])
        {
            var r1 = global.coop_bdrv_room1[k];
            var r2 = global.coop_bdrv_room2[k];
            if (r1 < 0 || r1 == rm_id || r2 == rm_id)
            {
                var k_inst = scrCoopBossKernelFindKindInstance(k);
                if (k_inst != noone && instance_exists(k_inst))
                {
                    return k;
                }
            }
        }
    }
    return 0;
}

function scrCoopBossKernelSilencePuppetAlarms(arg0, arg1)
{
    var inst = arg0;
    var amask = round(arg1);
    if (amask <= 0 || inst == noone || !instance_exists(inst))
    {
        return 0;
    }
    // 推迟而非抹零：将即将到期的循环计时器推迟至 60 帧，确保离房/断线 TAKEOVER 后原版计时循环自然恢复
    with (inst)
    {
        for (var a_idx = 0; a_idx < 12; a_idx += 1)
        {
            if (((amask >> a_idx) & 1) != 0)
            {
                var cur_al = CheckAlarm(a_idx);
                if (cur_al <= 0 && alarm[a_idx] > 0)
                {
                    cur_al = alarm[a_idx];
                }
                if (cur_al > 0 && cur_al < 45)
                {
                    alarmSet(a_idx, 60);
                }
            }
        }
    }
    return 1;
}

function scrCoopBossKernelInterpolatePuppetPos(arg0, arg1)
{
    scrCoopBossEnsureKernelInited();
    var inst = arg0;
    var bkind = arg1;
    if (inst == noone || !instance_exists(inst))
    {
        return 0;
    }

    var rate = (bkind >= 1 && bkind <= global.coop_bdrv_count) ? global.coop_bdrv_interp_rate[bkind] : 0.45;
    var lead = (bkind >= 1 && bkind <= global.coop_bdrv_count) ? global.coop_bdrv_pred_lead[bkind] : 0.35;
    var sdist = (bkind >= 1 && bkind <= global.coop_bdrv_count) ? global.coop_bdrv_snap_dist[bkind] : 96;

    var ready = false;
    with (inst)
    {
        hspeed = 0;
        vspeed = 0;
        speed = 0;
        gravity = 0;
        if (variable_instance_exists(id, "d_hspeed")) { d_hspeed = 0; }
        if (variable_instance_exists(id, "d_vspeed")) { d_vspeed = 0; }
        if (variable_instance_exists(id, "d_speed")) { d_speed = 0; }
        if (variable_instance_exists(id, "d_gravity")) { d_gravity = 0; }

        if (variable_instance_exists(id, "coop_kboss_lock_pos") && coop_kboss_lock_pos)
        {
            ready = true;
        }
        else if (!variable_instance_exists(id, "coop_kboss_has_net") || !coop_kboss_has_net)
        {
            if (!variable_instance_exists(id, "coop_kboss_wait_ticks"))
            {
                coop_kboss_wait_ticks = 0;
            }
            coop_kboss_wait_ticks += 1;
            if (coop_kboss_wait_ticks >= 45)
            {
                coop_kboss_wait_ticks = 0;
                var w_rm = scrCoopGetActualRoom();
                if (w_rm >= 0 && scrCoopSameRoomCount() > 0)
                {
                    scrCoopSendReqRoomSync(w_rm);
                }
            }
        }
        else
        {
            ready = true;
            if (rate > 0)
            {
                var dt_step = clamp(global.DELTA, 0.25, 2.5);
                if (!variable_instance_exists(id, "coop_kboss_extrap_f"))
                {
                    coop_kboss_extrap_f = 0;
                }
                if (variable_instance_exists(id, "coop_kboss_pkt_fresh") && coop_kboss_pkt_fresh)
                {
                    coop_kboss_pkt_fresh = false;
                }
                else if (coop_kboss_extrap_f < 3.0 && (abs(coop_kboss_net_vx) > 0.01 || abs(coop_kboss_net_vy) > 0.01))
                {
                    var step_f = min(dt_step, 3.0 - coop_kboss_extrap_f);
                    var damp = clamp(1.0 - (0.22 * coop_kboss_extrap_f), 0.30, 1.0);
                    coop_kboss_net_x += (coop_kboss_net_vx * step_f * damp);
                    coop_kboss_net_y += (coop_kboss_net_vy * step_f * damp);
                    coop_kboss_extrap_f += step_f;
                }
                var eff_lead = lead * clamp(1.0 - (coop_kboss_extrap_f / 3.0), 0.0, 1.0);
                var px = coop_kboss_net_x + (coop_kboss_net_vx * eff_lead);
                var py = coop_kboss_net_y + (coop_kboss_net_vy * eff_lead);
                var dist = point_distance(x, y, px, py);
                if (dist > sdist)
                {
                    x = coop_kboss_net_x;
                    y = coop_kboss_net_y;
                }
                else if (dist > 0.3)
                {
                    var dt_f = clamp(rate * dt_step, 0.2, 0.85);
                    x = lerp(x, px, dt_f);
                    y = lerp(y, py, dt_f);
                }
                else
                {
                    x = px;
                    y = py;
                }
            }
        }
    }
    return ready ? 1 : 0;
}

function scrCoopBossKernelAuthorityStep(arg0)
{
    scrCoopBossEnsureKernelInited();
    scrCoopBossKernelSyncSessionBinding();
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0 || scrCoopIsInTitleScreen())
    {
        return 0;
    }
    var bkind = arg0;
    if (scrCoopBossKernelFindKindInstance(bkind) == noone)
    {
        return 0;
    }
    var cur_rm = scrCoopGetActualRoom();
    if (cur_rm < 0 || !scrCoopAmIBossAuthority(cur_rm))
    {
        return 0;
    }
    if (global.coop_kboss_room != cur_rm || global.coop_kboss_kind != bkind || global.coop_kboss_phase < 2)
    {
        if (instance_exists(objBossHP) || global.coop_kboss_phase < 2)
        {
            scrCoopBossKernelSetPhase(cur_rm, bkind, 2);
            if (global.coop_kboss_owner_pid <= 0)
            {
                global.coop_kboss_owner_pid = scrCoopBossKernelElectOwnerInRoom(cur_rm);
            }
        }
    }
    var did_takeover = false;
    if (global.coop_kboss_takeover_pending || (variable_instance_exists(id, "coop_was_puppet") && coop_was_puppet))
    {
        coop_was_puppet = false;
        global.coop_kboss_takeover_pending = false;
        did_takeover = true;
        scrCoopLog("[KBOSS_TAKEOVER] Local authority assumed for kind=" + global.coop_bdrv_name[bkind] + " at (" + string(round(x)) + "," + string(round(y)) + ")");
        scrCoopBossDrvDispatch(bkind, 4, id, 0);
    }
    var agg_tgt = scrCoopGetBossAggroTarget();
    if (agg_tgt != noone && instance_exists(agg_tgt))
    {
        coop_tgt_inst = agg_tgt;
        coop_tgt_x = agg_tgt.x;
        coop_tgt_y = agg_tgt.y;
    }
    scrCoopBossDrvDispatch(bkind, 2, id, did_takeover ? 1 : 0);
    return 1;
}

function scrCoopBossKernelPuppetStep(arg0)
{
    scrCoopBossEnsureKernelInited();
    var bkind = arg0;
    coop_was_puppet = true;
    scrCoopBossKernelSilencePuppetAlarms(id, global.coop_bdrv_puppet_alarm_mask[bkind]);
    if (!global.coop_bdrv_is_wave[bkind])
    {
        var has_net = scrCoopBossKernelInterpolatePuppetPos(id, bkind);
        if (!has_net)
        {
            return 0;
        }
    }
    scrCoopBossDrvDispatch(bkind, 3, id, 0);
    return 1;
}

function scrCoopBossKernelSlideOutBossHP()
{
    if (instance_exists(objBossHP))
    {
        with (objBossHP)
        {
            if (vspeed == 0)
            {
                vspeed = -10;
                alarmSet(1, 20);
            }
        }
    }
    return 1;
}

function scrCoopBossKernelCleanupClearedHUD(arg0)
{
    scrCoopBossEnsureKernelInited();
    var rm_id = arg0;
    // 安全铁律：仅在 4=CLEARED 阶段滑出顶部 objBossHP，绝不 instance_destroy Boss 本体！
    if (global.coop_kboss_room == rm_id && global.coop_kboss_phase == 4)
    {
        scrCoopBossKernelSlideOutBossHP();
        return 1;
    }
    return 0;
}

function scrCoopBossKernelSilentClearForWipe(arg0)
{
    scrCoopBossEnsureKernelInited();
    var bkind = arg0;
    var cur_rm = scrCoopGetActualRoom();
    global.coop_silent_boss_cleanup = true;
    if (instance_exists(objBossHP))
    {
        with (objBossHP) { instance_destroy(); }
    }
    if (instance_exists(objBossCameraMini))
    {
        with (objBossCameraMini) { instance_destroy(); }
    }
    if (instance_exists(objBossCameraV2))
    {
        with (objBossCameraV2) { instance_destroy(); }
    }
    if (instance_exists(objBClookerV2))
    {
        with (objBClookerV2) { instance_destroy(); }
    }
    global.game_speed = 1;
    var drv_wiped = scrCoopBossDrvDispatch(bkind, 12, noone, cur_rm);
    if (drv_wiped <= 0)
    {
        var m_obj = global.coop_bdrv_main_obj[bkind];
        var h_obj = global.coop_bdrv_hp_obj[bkind];
        if (h_obj >= 0 && h_obj != m_obj && object_exists(h_obj) && instance_exists(h_obj))
        {
            with (h_obj) { instance_destroy(); }
        }
        if (m_obj >= 0 && object_exists(m_obj) && instance_exists(m_obj))
        {
            with (m_obj) { instance_destroy(); }
        }
    }
    scrCoopBossKernelSetPhase(cur_rm, bkind, 0);
    global.coop_silent_boss_cleanup = false;
    return 1;
}

function scrCoopBossKernelExecuteInstantKill(arg0)
{
    scrCoopBossEnsureKernelInited();
    var bkind = arg0;
    var b_inst = scrCoopBossKernelFindKindInstance(bkind);
    var handled = scrCoopBossDrvDispatch(bkind, 13, b_inst, 0);
    if (is_string(handled) && string_length(handled) > 0)
    {
        return handled;
    }
    return "";
}

function scrCoopBossKernelApplyCommonSnapVisualHp(arg0, arg1)
{
    var inst = arg0;
    var sync_bosshp = arg1;
    var r_hp1 = global.coop_kboss_io_hp1;
    var r_hp2 = global.coop_kboss_io_hp2;
    if (inst == noone || !instance_exists(inst))
    {
        return r_hp1;
    }
    var prev_hp1 = r_hp1;
    with (inst)
    {
        if (global.coop_kboss_io_spr >= 0)
        {
            sprite_index = global.coop_kboss_io_spr;
        }
        image_index = global.coop_kboss_io_img;
        image_xscale = global.coop_kboss_io_xs;
        image_yscale = global.coop_kboss_io_ys;
        image_angle = global.coop_kboss_io_ang;
        image_blend = global.coop_kboss_io_blend;
        image_alpha = global.coop_kboss_io_alpha;

        if (variable_instance_exists(id, "Hp"))
        {
            if (r_hp2 > 0)
            {
                Hp[2] = r_hp2;
            }
            prev_hp1 = Hp[1];
            if ((variable_instance_exists(id, "coop_boss_loot_done") && coop_boss_loot_done) || prev_hp1 <= -900)
            {
                Hp[1] = -1000;
            }
            else if (!(prev_hp1 <= 0 && r_hp1 > prev_hp1))
            {
                Hp[1] = r_hp1;
            }
        }
        if (sync_bosshp && ((global.coop_kboss_io_flags & 16384) != 0) && r_hp1 > 0 && !instance_exists(objBossHP))
        {
            scrCoopEnsureBossHPForInstance(id, r_hp1, r_hp2, "kboss_pkt33_bosshp");
        }
        else if (instance_exists(objBossHP))
        {
            scrBossHPupdate();
        }
    }
    return prev_hp1;
}

function scrCoopBossKernelSendSnapshot(arg0, arg1, arg2)
{
    scrCoopBossEnsureKernelInited();
    var force_tcp = arg0;
    var allow_spawn = arg1;
    var bkind = arg2;

    if (!scrCoopBossIsKindV2(bkind) || global.coop_bdrv_is_wave[bkind] || !variable_global_exists("coop_mode") || global.coop_mode == 0 || scrCoopIsWipeFrozen())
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

    var boss_inst = scrCoopBossKernelFindKindInstance(bkind);
    if (boss_inst == noone || !instance_exists(boss_inst))
    {
        return 0;
    }
    var hp_inst = scrCoopBossKernelFindHpCarrier(bkind, boss_inst);

    global.coop_kboss_io_obj = boss_inst.object_index;
    global.coop_kboss_io_flags = instance_exists(objBossHP) ? 16384 : 0;
    if (allow_spawn)
    {
        global.coop_kboss_io_flags = global.coop_kboss_io_flags | 128;
    }
    var _def_vx = (variable_instance_exists(boss_inst, "d_hspeed") && boss_inst.d_hspeed != 0) ? boss_inst.d_hspeed : boss_inst.hspeed;
    var _def_vy = (variable_instance_exists(boss_inst, "d_vspeed") && boss_inst.d_vspeed != 0) ? boss_inst.d_vspeed : boss_inst.vspeed;
    global.coop_kboss_io_x = boss_inst.x;
    global.coop_kboss_io_y = boss_inst.y;
    global.coop_kboss_io_vx = (_def_vx != 0) ? _def_vx : (boss_inst.x - boss_inst.xprevious);
    global.coop_kboss_io_vy = (_def_vy != 0) ? _def_vy : (boss_inst.y - boss_inst.yprevious);
    global.coop_kboss_io_spr = clamp(round(boss_inst.sprite_index), 0, 65000);
    global.coop_kboss_io_img = boss_inst.image_index;
    global.coop_kboss_io_sub = 0;
    global.coop_kboss_io_xs = boss_inst.image_xscale;
    global.coop_kboss_io_ys = boss_inst.image_yscale;
    global.coop_kboss_io_ang = boss_inst.image_angle;
    global.coop_kboss_io_blend = round(boss_inst.image_blend);
    global.coop_kboss_io_alpha = boss_inst.image_alpha;
    global.coop_kboss_io_hp1 = (hp_inst != noone && instance_exists(hp_inst) && variable_instance_exists(hp_inst, "Hp")) ? hp_inst.Hp[1] : 0;
    global.coop_kboss_io_hp2 = (hp_inst != noone && instance_exists(hp_inst) && variable_instance_exists(hp_inst, "Hp")) ? hp_inst.Hp[2] : 0;
    global.coop_kboss_io_dir = 1;
    global.coop_kboss_io_bp1 = 0;
    global.coop_kboss_io_bp2 = 0;
    global.coop_kboss_io_bp3 = 0;
    global.coop_kboss_io_bp4 = 0;
    global.coop_kboss_io_bp5 = 0;
    global.coop_kboss_io_bp6 = 0;

    var pack_ok = scrCoopBossDrvDispatch(bkind, 5, boss_inst, allow_spawn);
    if (pack_ok < 0)
    {
        return 0;
    }
    if (allow_spawn)
    {
        global.coop_kboss_io_flags = global.coop_kboss_io_flags | 128;
    }

    with (objCoopManager)
    {
        buffer_seek(tx_buf, buffer_seek_start, 0);
        buffer_write(tx_buf, buffer_u16, 22352);
        buffer_write(tx_buf, buffer_u8, 33);
        buffer_write(tx_buf, buffer_u8, global.coop_local_pid);
        buffer_write(tx_buf, buffer_s16, my_rm);
        buffer_write(tx_buf, buffer_u32, boss_tx_seq);
        buffer_write(tx_buf, buffer_u16, global.coop_kboss_io_obj);
        buffer_write(tx_buf, buffer_u16, global.coop_kboss_io_flags);
        buffer_write(tx_buf, buffer_f32, global.coop_kboss_io_x);
        buffer_write(tx_buf, buffer_f32, global.coop_kboss_io_y);
        buffer_write(tx_buf, buffer_f32, global.coop_kboss_io_vx);
        buffer_write(tx_buf, buffer_f32, global.coop_kboss_io_vy);
        buffer_write(tx_buf, buffer_u16, global.coop_kboss_io_spr);
        buffer_write(tx_buf, buffer_f32, global.coop_kboss_io_img);
        buffer_write(tx_buf, buffer_f32, global.coop_kboss_io_sub);
        buffer_write(tx_buf, buffer_f32, global.coop_kboss_io_xs);
        buffer_write(tx_buf, buffer_f32, global.coop_kboss_io_ys);
        buffer_write(tx_buf, buffer_f32, global.coop_kboss_io_ang);
        buffer_write(tx_buf, buffer_u32, global.coop_kboss_io_blend);
        buffer_write(tx_buf, buffer_f32, global.coop_kboss_io_alpha);
        buffer_write(tx_buf, buffer_f32, global.coop_kboss_io_hp1);
        buffer_write(tx_buf, buffer_f32, global.coop_kboss_io_hp2);
        buffer_write(tx_buf, buffer_s8, global.coop_kboss_io_dir);
        buffer_write(tx_buf, buffer_f32, global.coop_kboss_io_bp1);
        buffer_write(tx_buf, buffer_f32, global.coop_kboss_io_bp2);
        buffer_write(tx_buf, buffer_f32, global.coop_kboss_io_bp3);
        buffer_write(tx_buf, buffer_f32, global.coop_kboss_io_bp4);
        buffer_write(tx_buf, buffer_f32, global.coop_kboss_io_bp5);
        buffer_write(tx_buf, buffer_f32, global.coop_kboss_io_bp6);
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
                if (slot_active[c] && slot_proto_ok[c] && slot_room[c] == my_rm && (slot_in_boss[c] || slot_boss_ready[c]))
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

function scrCoopBossKernelHandleSnapshotPacket(arg0, arg1, arg2, arg3)
{
    scrCoopBossEnsureKernelInited();
    var n_id = arg0;
    var buf = arg1;
    var bsize = arg2;
    var bkind = arg3;

    if (bsize != 93)
    {
        return 0;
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
    if (rm_id < 0 || !room_exists(rm_id) || b_obj <= 0 || !object_exists(b_obj))
    {
        return 0;
    }

    if (global.coop_mode == 1 && instance_exists(objCoopManager))
    {
        if (r_hp1 > 0 && objCoopManager.slot_room[s_pid] == rm_id)
        {
            if (!objCoopManager.slot_in_boss[s_pid])
            {
                scrCoopNoteSlotEnteredBoss(s_pid, rm_id);
            }
            objCoopManager.slot_in_boss[s_pid] = true;
        }
        var _allow_spawn_pkt = ((form_flags & 128) != 0);
        var _force_tcp_b33 = (_allow_spawn_pkt || n_id != objCoopManager.udp_sock);
        for (var c = 2; c <= 4; c += 1)
        {
            if (c != s_pid && objCoopManager.slot_active[c] && objCoopManager.slot_proto_ok[c] && objCoopManager.slot_room[c] == rm_id && (_allow_spawn_pkt || objCoopManager.slot_in_boss[c] || objCoopManager.slot_boss_ready[c]))
            {
                if (_force_tcp_b33)
                {
                    if (objCoopManager.slot_tcp_sock[c] >= 0)
                    {
                        network_send_packet(objCoopManager.slot_tcp_sock[c], buf, bsize);
                    }
                }
                else
                {
                    scrCoopSendUdpOrTcpToPeer(c, buf, bsize);
                }
            }
        }
    }

    if (scrCoopIsInTitleScreen() || scrCoopGetActualRoom() != rm_id || scrCoopIsWipeFrozen())
    {
        return 0;
    }
    scrCoopBossKernelSyncSessionBinding();
    if (!scrCoopIsLocalBossPrereqMet(rm_id, b_obj))
    {
        return 0;
    }

    if (instance_exists(objCoopManager) && r_hp1 > 0)
    {
        if (!objCoopManager.slot_in_boss[s_pid])
        {
            scrCoopNoteSlotEnteredBoss(s_pid, rm_id);
        }
        objCoopManager.slot_in_boss[s_pid] = true;
    }

    var _in_intro_wait = (global.coop_bdrv_protect_intro[bkind] && !instance_exists(objBossHP) && scrCoopIsLocalInDialogueOrCutscene());
    if (r_hp1 > 0 && (global.coop_kboss_room != rm_id || global.coop_kboss_owner_pid <= 0 || (_in_intro_wait && global.coop_kboss_owner_pid == global.coop_local_pid)))
    {
        global.coop_kboss_room = rm_id;
        global.coop_kboss_kind = bkind;
        global.coop_kboss_owner_pid = s_pid;
        if (global.coop_kboss_phase < 1)
        {
            scrCoopBossKernelSetPhase(rm_id, bkind, 1);
        }
    }

    if (_in_intro_wait)
    {
        scrCoopCachePendingBossState(rm_id, b_obj, r_hp1, r_hp2, rx, ry, true);
        return 0;
    }

    if (global.coop_kboss_room != rm_id || global.coop_kboss_owner_pid <= 0)
    {
        global.coop_kboss_room = rm_id;
        global.coop_kboss_kind = bkind;
        global.coop_kboss_owner_pid = s_pid;
    }
    if (scrCoopBossKernelTryGetAuthorityPid(rm_id) != s_pid)
    {
        return 0;
    }

    if (instance_exists(objCoopManager))
    {
        if (seq <= objCoopManager.boss_rx_seq[s_pid] && (objCoopManager.boss_rx_seq[s_pid] - seq) <= 10000)
        {
            return 0;
        }
        objCoopManager.boss_rx_seq[s_pid] = seq;
    }

    global.coop_kboss_io_sender = s_pid;
    global.coop_kboss_io_rm = rm_id;
    global.coop_kboss_io_seq = seq;
    global.coop_kboss_io_obj = b_obj;
    global.coop_kboss_io_flags = form_flags;
    global.coop_kboss_io_x = rx;
    global.coop_kboss_io_y = ry;
    global.coop_kboss_io_vx = rvx;
    global.coop_kboss_io_vy = rvy;
    global.coop_kboss_io_spr = r_spr;
    global.coop_kboss_io_img = r_img_idx;
    global.coop_kboss_io_sub = r_sub_img;
    global.coop_kboss_io_xs = r_xs;
    global.coop_kboss_io_ys = r_ys;
    global.coop_kboss_io_ang = r_ang;
    global.coop_kboss_io_blend = r_blend;
    global.coop_kboss_io_alpha = r_alpha;
    global.coop_kboss_io_hp1 = r_hp1;
    global.coop_kboss_io_hp2 = r_hp2;
    global.coop_kboss_io_dir = r_dir;
    global.coop_kboss_io_bp1 = r_bp1;
    global.coop_kboss_io_bp2 = r_bp2;
    global.coop_kboss_io_bp3 = r_bp3;
    global.coop_kboss_io_bp4 = r_bp4;
    global.coop_kboss_io_bp5 = r_bp5;
    global.coop_kboss_io_bp6 = r_bp6;

    global.coop_kboss_hp1 = r_hp1;
    global.coop_kboss_hp2 = r_hp2;
    if (global.coop_kboss_phase < 2)
    {
        scrCoopBossKernelSetPhase(rm_id, bkind, (r_hp1 > 0) ? 2 : 3);
    }
    else if (r_hp1 <= 0 && global.coop_kboss_phase == 2)
    {
        scrCoopBossKernelSetPhase(rm_id, bkind, 3);
    }
    else if (global.coop_bdrv_allow_hp_revive[bkind] && r_hp1 > 0 && global.coop_kboss_phase == 3)
    {
        scrCoopBossKernelSetPhase(rm_id, bkind, 2);
    }

    var can_spawn = ((form_flags & 128) != 0) ? 1 : 0;
    var b_inst = scrCoopBossKernelFindKindInstance(bkind);
    if (b_inst != noone && instance_exists(b_inst) && !(variable_instance_exists(b_inst, "coop_kboss_lock_pos") && b_inst.coop_kboss_lock_pos))
    {
        var had_net = (variable_instance_exists(b_inst, "coop_kboss_has_net") && b_inst.coop_kboss_has_net);
        b_inst.coop_kboss_net_x = rx;
        b_inst.coop_kboss_net_y = ry;
        b_inst.coop_kboss_net_vx = rvx;
        b_inst.coop_kboss_net_vy = rvy;
        b_inst.coop_kboss_pkt_fresh = true;
        b_inst.coop_kboss_extrap_f = 0;
        b_inst.coop_kboss_has_net = true;
        var sdist = global.coop_bdrv_snap_dist[bkind];
        if ((!had_net || point_distance(b_inst.x, b_inst.y, rx, ry) > sdist) && !global.coop_bdrv_is_wave[bkind])
        {
            b_inst.x = rx;
            b_inst.y = ry;
            b_inst.xprevious = rx;
            b_inst.yprevious = ry;
        }
    }

    var drv_inst = scrCoopBossDrvDispatch(bkind, 6, b_inst, can_spawn);
    if ((b_inst == noone || !instance_exists(b_inst)) && drv_inst > 0 && instance_exists(drv_inst))
    {
        b_inst = drv_inst;
    }
    else if (b_inst == noone || !instance_exists(b_inst))
    {
        b_inst = scrCoopBossKernelFindKindInstance(bkind);
    }
    if (b_inst != noone && instance_exists(b_inst) && (!variable_instance_exists(b_inst, "coop_kboss_has_net") || !b_inst.coop_kboss_has_net))
    {
        b_inst.coop_kboss_net_x = rx;
        b_inst.coop_kboss_net_y = ry;
        b_inst.coop_kboss_net_vx = rvx;
        b_inst.coop_kboss_net_vy = rvy;
        b_inst.coop_kboss_pkt_fresh = true;
        b_inst.coop_kboss_extrap_f = 0;
        b_inst.coop_kboss_has_net = true;
        if (!global.coop_bdrv_is_wave[bkind])
        {
            b_inst.x = rx;
            b_inst.y = ry;
            b_inst.xprevious = rx;
            b_inst.yprevious = ry;
        }
    }
    return 1;
}

function scrCoopBossKernelOnLocalTriggered(arg0, arg1)
{
    scrCoopBossEnsureKernelInited();
    scrCoopBossKernelSyncSessionBinding();
    var bkind = arg0;
    var inst = arg1;

    if (!scrCoopBossIsKindV2(bkind) || !variable_global_exists("coop_mode") || global.coop_mode == 0 || scrCoopIsWipeFrozen())
    {
        return 0;
    }
    if (variable_global_exists("coop_force_spawning_boss") && global.coop_force_spawning_boss)
    {
        return 0;
    }
    var my_rm = scrCoopGetActualRoom();
    if (my_rm < 0 || scrCoopIsInTitleScreen())
    {
        return 0;
    }

    var exp_main = global.coop_bdrv_main_obj[bkind];
    if (exp_main >= 0 && inst != noone && instance_exists(inst) && inst.object_index != exp_main)
    {
        inst = noone;
    }
    var main_inst = (inst != noone && instance_exists(inst)) ? inst : scrCoopBossKernelFindKindInstance(bkind);
    var hp_inst = scrCoopBossKernelFindHpCarrier(bkind, main_inst);

    var peer_already_in_boss = false;
    if (instance_exists(objCoopManager) && global.coop_local_pid >= 1 && global.coop_local_pid <= 4)
    {
        for (var pbi = 1; pbi <= 4; pbi += 1)
        {
            if (pbi != global.coop_local_pid && objCoopManager.slot_active[pbi] && objCoopManager.slot_room[pbi] == my_rm && objCoopManager.slot_in_boss[pbi])
            {
                peer_already_in_boss = true;
                break;
            }
        }
        if (!objCoopManager.slot_in_boss[global.coop_local_pid])
        {
            scrCoopNoteSlotEnteredBoss(global.coop_local_pid, my_rm);
        }
        objCoopManager.slot_in_boss[global.coop_local_pid] = true;
    }

    scrCoopBossKernelSetPhase(my_rm, bkind, 2);
    if (!peer_already_in_boss)
    {
        global.coop_kboss_owner_pid = global.coop_local_pid;
        global.coop_kboss_takeover_pending = false;
        if (main_inst != noone && instance_exists(main_inst))
        {
            main_inst.coop_was_puppet = false;
        }
    }
    else if (global.coop_kboss_owner_pid <= 0 || !scrCoopBossKernelIsSlotConnectedInRoom(global.coop_kboss_owner_pid, my_rm))
    {
        global.coop_kboss_owner_pid = scrCoopBossKernelElectOwnerInRoom(my_rm);
    }

    if (peer_already_in_boss && instance_exists(objCoopManager))
    {
        if (objCoopManager.pending_boss_rm == my_rm && (current_time - objCoopManager.pending_boss_ms) < 180000)
        {
            if (objCoopManager.pending_boss_hp1 > 0 && hp_inst != noone && instance_exists(hp_inst) && variable_instance_exists(hp_inst, "Hp"))
            {
                if (objCoopManager.pending_boss_hp2 > 0)
                {
                    hp_inst.Hp[2] = objCoopManager.pending_boss_hp2;
                }
                hp_inst.Hp[1] = clamp(objCoopManager.pending_boss_hp1, 1, max(1, hp_inst.Hp[2]));
                if (instance_exists(objBossHP))
                {
                    with (hp_inst) { scrBossHPupdate(); }
                }
            }
        }
        if (!scrCoopAmIBossAuthority(my_rm))
        {
            scrCoopSendReqRoomSync(my_rm);
            return 1;
        }
    }

    if (scrCoopSameRoomCount() <= 0)
    {
        return 1;
    }

    global.coop_kboss_io_obj = (main_inst != noone && instance_exists(main_inst)) ? main_inst.object_index : global.coop_bdrv_main_obj[bkind];
    global.coop_kboss_io_flags = 0;
    global.coop_kboss_io_x = (main_inst != noone && instance_exists(main_inst)) ? main_inst.x : 0;
    global.coop_kboss_io_y = (main_inst != noone && instance_exists(main_inst)) ? main_inst.y : 0;
    global.coop_kboss_io_hp1 = (hp_inst != noone && instance_exists(hp_inst) && variable_instance_exists(hp_inst, "Hp")) ? hp_inst.Hp[1] : 0;
    global.coop_kboss_io_hp2 = (hp_inst != noone && instance_exists(hp_inst) && variable_instance_exists(hp_inst, "Hp")) ? hp_inst.Hp[2] : 0;

    var trig_ok = scrCoopBossDrvDispatch(bkind, 7, main_inst, 0);
    if (trig_ok < 0)
    {
        return 0;
    }

    with (objCoopManager)
    {
        buffer_seek(tx_buf, buffer_seek_start, 0);
        buffer_write(tx_buf, buffer_u16, 22352);
        buffer_write(tx_buf, buffer_u8, 35);
        buffer_write(tx_buf, buffer_u8, global.coop_local_pid);
        buffer_write(tx_buf, buffer_s16, my_rm);
        buffer_write(tx_buf, buffer_u16, global.coop_kboss_io_obj);
        buffer_write(tx_buf, buffer_u16, global.coop_kboss_io_flags);
        buffer_write(tx_buf, buffer_f32, global.coop_kboss_io_x);
        buffer_write(tx_buf, buffer_f32, global.coop_kboss_io_y);
        buffer_write(tx_buf, buffer_f32, global.coop_kboss_io_hp1);
        buffer_write(tx_buf, buffer_f32, global.coop_kboss_io_hp2);
        scrCoopSendTxBufToRoomPeers(my_rm, false);
    }

    if (!global.coop_bdrv_is_wave[bkind] && scrCoopAmIBossAuthority(my_rm))
    {
        scrCoopBossKernelSendSnapshot(true, 1, bkind);
    }
    return 1;
}

function scrCoopBossKernelHandleTriggerPacket(arg0, arg1, arg2)
{
    scrCoopBossEnsureKernelInited();
    var buf = arg0;
    var bsize = arg1;
    var bkind = arg2;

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
        if (instance_exists(objCoopManager) && rhp1 > 0 && objCoopManager.slot_room[s_pid] == rm_id)
        {
            if (!objCoopManager.slot_in_boss[s_pid])
            {
                scrCoopNoteSlotEnteredBoss(s_pid, rm_id);
            }
            objCoopManager.slot_in_boss[s_pid] = true;
        }
        scrCoopRelayPacketToRoomPeers(s_pid, rm_id, buf, bsize);
    }
    if (scrCoopIsInTitleScreen() || scrCoopGetActualRoom() != rm_id || scrCoopIsWipeFrozen())
    {
        return 0;
    }
    scrCoopBossKernelSyncSessionBinding();
    if (!scrCoopIsLocalBossPrereqMet(rm_id, b_obj))
    {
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

    var _trig_intro_wait = (global.coop_bdrv_protect_intro[bkind] && !instance_exists(objBossHP) && scrCoopIsLocalInDialogueOrCutscene());
    if (rhp1 > 0 && (global.coop_kboss_room != rm_id || global.coop_kboss_owner_pid <= 0 || (_trig_intro_wait && global.coop_kboss_owner_pid == global.coop_local_pid)))
    {
        global.coop_kboss_room = rm_id;
        global.coop_kboss_kind = bkind;
        global.coop_kboss_owner_pid = s_pid;
        if (global.coop_kboss_phase < 1)
        {
            scrCoopBossKernelSetPhase(rm_id, bkind, 1);
        }
    }

    if (_trig_intro_wait)
    {
        scrCoopCachePendingBossState(rm_id, b_obj, rhp1, rhp2, rx, ry, true);
        return 0;
    }

    scrCoopBossKernelSetPhase(rm_id, bkind, 2);
    if (global.coop_kboss_owner_pid <= 0 || !scrCoopBossKernelIsSlotConnectedInRoom(global.coop_kboss_owner_pid, rm_id))
    {
        global.coop_kboss_owner_pid = s_pid;
    }

    global.coop_kboss_io_sender = s_pid;
    global.coop_kboss_io_rm = rm_id;
    global.coop_kboss_io_obj = b_obj;
    global.coop_kboss_io_flags = fflags;
    global.coop_kboss_io_x = rx;
    global.coop_kboss_io_y = ry;
    global.coop_kboss_io_hp1 = rhp1;
    global.coop_kboss_io_hp2 = rhp2;
    global.coop_kboss_hp1 = rhp1;
    global.coop_kboss_hp2 = rhp2;

    var b_inst = scrCoopBossKernelFindKindInstance(bkind);
    scrCoopBossDrvDispatch(bkind, 8, b_inst, 0);
    if (scrCoopAmIBossAuthority(rm_id) && !global.coop_bdrv_is_wave[bkind])
    {
        scrCoopBossKernelSendSnapshot(true, 1, bkind);
    }
    return 1;
}

function scrCoopBossKernelOnLocalKilled(arg0, arg1, arg2)
{
    scrCoopBossEnsureKernelInited();
    var bkind = arg0;
    var b_obj = arg1;
    var bossid = arg2;

    if (!scrCoopBossIsKindV2(bkind) || !variable_global_exists("coop_mode") || global.coop_mode == 0)
    {
        return 0;
    }
    if ((variable_global_exists("coop_silent_boss_cleanup") && global.coop_silent_boss_cleanup) || scrCoopIsWipeFrozen() || scrCoopIsInTitleScreen())
    {
        return 0;
    }

    var my_rm = scrCoopGetActualRoom();
    if (my_rm < 0)
    {
        return 0;
    }

    if (variable_global_exists("coop_downed") && global.coop_downed)
    {
        scrCoopReviveLocalPlayer(0.45, true);
    }
    if (variable_global_exists("coop_handling_remote_bosskill") && global.coop_handling_remote_bosskill)
    {
        scrCoopBossKernelSetPhase(my_rm, bkind, 4);
        scrCoopBossKernelCleanupClearedHUD(my_rm);
        return 0;
    }

    global.coop_kboss_io_rm = my_rm;
    global.coop_kboss_io_obj = b_obj;
    global.coop_kboss_io_bossid = bossid;
    var tx_kill_ok = scrCoopBossDrvDispatch(bkind, 14, id, bossid);
    if (tx_kill_ok < 0)
    {
        return 0;
    }
    bossid = global.coop_kboss_io_bossid;

    scrCoopBossKernelSetPhase(my_rm, bkind, 4);
    scrCoopBossKernelCleanupClearedHUD(my_rm);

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

function scrCoopBossKernelHandleDefeatedPacket(arg0, arg1, arg2)
{
    scrCoopBossEnsureKernelInited();
    var buf = arg0;
    var bsize = arg1;
    var bkind = arg2;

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
        if (instance_exists(objCoopManager))
        {
            for (var _ci = 1; _ci <= 4; _ci += 1)
            {
                if (objCoopManager.slot_room[_ci] == rm_id)
                {
                    objCoopManager.slot_in_boss[_ci] = false;
                }
            }
        }
        scrCoopRelayPacketToRoomPeers(s_pid, rm_id, buf, bsize);
    }
    if (scrCoopIsInTitleScreen() || scrCoopGetActualRoom() != rm_id || scrCoopIsWipeFrozen())
    {
        return 0;
    }

    global.coop_kboss_io_sender = s_pid;
    global.coop_kboss_io_rm = rm_id;
    global.coop_kboss_io_obj = b_obj;
    global.coop_kboss_io_bossid = bossid;
    global.coop_kboss_hp1 = 0;

    if (bossid >= 0 && bossid < 32 && variable_global_exists("boss"))
    {
        global.boss[bossid] = 1;
    }

    scrCoopBossKernelSetPhase(rm_id, bkind, 3);
    var b_inst = scrCoopBossKernelFindKindInstance(bkind);
    var prev_rbk = (variable_global_exists("coop_handling_remote_bosskill") && global.coop_handling_remote_bosskill);
    global.coop_handling_remote_bosskill = true;
    var drv_phase = scrCoopBossDrvDispatch(bkind, 9, b_inst, bossid);
    if (drv_phase != 3)
    {
        scrCoopBossKernelSetPhase(rm_id, bkind, 4);
        scrCoopBossKernelCleanupClearedHUD(rm_id);
        if (drv_phase != 5)
        {
            scrMusicEvent(-1);
        }
        scrMinimapUpdate();
    }
    global.coop_handling_remote_bosskill = prev_rbk;

    if (variable_global_exists("coop_downed") && global.coop_downed)
    {
        scrCoopReviveLocalPlayer(0.45, true);
    }
    return 1;
}

function scrCoopBossKernelSendHpSync(arg0)
{
    scrCoopBossEnsureKernelInited();
    var bkind = arg0;
    if (!scrCoopBossIsKindV2(bkind) || !variable_global_exists("coop_mode") || global.coop_mode == 0 || scrCoopIsWipeFrozen())
    {
        return 0;
    }
    var my_rm = scrCoopGetActualRoom();
    if (my_rm < 0 || scrCoopIsInTitleScreen() || scrCoopSameRoomCount() <= 0 || !scrCoopAmIBossAuthority(my_rm))
    {
        return 0;
    }
    var main_inst = scrCoopBossKernelFindKindInstance(bkind);
    var hp_inst = scrCoopBossKernelFindHpCarrier(bkind, main_inst);
    if (hp_inst == noone || !instance_exists(hp_inst) || !variable_instance_exists(hp_inst, "Hp"))
    {
        return 0;
    }
    var b_obj = hp_inst.object_index;
    var b_hp1 = hp_inst.Hp[1];
    var b_hp2 = hp_inst.Hp[2];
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

function scrCoopBossKernelHandleHpSync(arg0, arg1, arg2, arg3, arg4, arg5)
{
    scrCoopBossEnsureKernelInited();
    var bkind = arg0;
    var sender_pid = arg1;
    var rm_id = arg2;
    var b_obj = arg3;
    var auth_hp1 = arg4;
    var auth_hp2 = arg5;

    if (sender_pid == global.coop_local_pid || scrCoopIsInTitleScreen() || scrCoopGetActualRoom() != rm_id || scrCoopIsWipeFrozen())
    {
        return 0;
    }
    scrCoopBossKernelSyncSessionBinding();
    if (!scrCoopIsLocalBossPrereqMet(rm_id, b_obj))
    {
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
    var _hp_intro_wait = (global.coop_bdrv_protect_intro[bkind] && !instance_exists(objBossHP) && scrCoopIsLocalInDialogueOrCutscene());
    if (auth_hp1 > 0 && sender_pid >= 1 && sender_pid <= 4 && (global.coop_kboss_room != rm_id || global.coop_kboss_owner_pid <= 0 || (_hp_intro_wait && global.coop_kboss_owner_pid == global.coop_local_pid)))
    {
        global.coop_kboss_room = rm_id;
        global.coop_kboss_kind = bkind;
        global.coop_kboss_owner_pid = sender_pid;
        if (global.coop_kboss_phase < 1)
        {
            scrCoopBossKernelSetPhase(rm_id, bkind, 1);
        }
    }
    if (_hp_intro_wait)
    {
        scrCoopCachePendingBossState(rm_id, b_obj, auth_hp1, auth_hp2, 0, 0, false);
        return 0;
    }
    if (global.coop_kboss_room != rm_id || global.coop_kboss_owner_pid <= 0)
    {
        global.coop_kboss_room = rm_id;
        global.coop_kboss_kind = bkind;
        global.coop_kboss_owner_pid = sender_pid;
    }
    if (scrCoopBossKernelTryGetAuthorityPid(rm_id) != sender_pid)
    {
        return 0;
    }

    global.coop_kboss_io_sender = sender_pid;
    global.coop_kboss_io_rm = rm_id;
    global.coop_kboss_io_obj = b_obj;
    global.coop_kboss_io_hp1 = auth_hp1;
    global.coop_kboss_io_hp2 = auth_hp2;
    global.coop_kboss_hp1 = auth_hp1;
    global.coop_kboss_hp2 = auth_hp2;

    if (global.coop_kboss_phase < 2)
    {
        scrCoopBossKernelSetPhase(rm_id, bkind, (auth_hp1 > 0) ? 2 : 3);
    }
    else if (global.coop_bdrv_allow_hp_revive[bkind] && auth_hp1 > 0 && global.coop_kboss_phase == 3)
    {
        scrCoopBossKernelSetPhase(rm_id, bkind, 2);
    }

    var main_inst = scrCoopBossKernelFindKindInstance(bkind);
    var hp_inst = scrCoopBossKernelFindHpCarrier(bkind, main_inst);
    var drv_hp = scrCoopBossDrvDispatch(bkind, 11, main_inst, hp_inst);
    if (drv_hp > 0 && instance_exists(drv_hp))
    {
        hp_inst = drv_hp;
    }
    else if (hp_inst == noone || !instance_exists(hp_inst))
    {
        main_inst = scrCoopBossKernelFindKindInstance(bkind);
        hp_inst = scrCoopBossKernelFindHpCarrier(bkind, main_inst);
    }

    if (hp_inst != noone && instance_exists(hp_inst) && variable_instance_exists(hp_inst, "Hp"))
    {
        if ((!variable_instance_exists(hp_inst, "coop_boss_loot_done") || !hp_inst.coop_boss_loot_done) && hp_inst.Hp[1] > -900)
        {
            var prev_hp1 = hp_inst.Hp[1];
            if (auth_hp2 > 0)
            {
                hp_inst.Hp[2] = auth_hp2;
            }
            if (global.coop_bdrv_allow_hp_revive[bkind] || !(prev_hp1 <= 0 && auth_hp1 > prev_hp1))
            {
                hp_inst.Hp[1] = (auth_hp1 <= -900) ? -1000 : max(0, auth_hp1);
            }
            if (hp_inst.Hp[1] <= 0 && prev_hp1 > 0 && global.coop_bdrv_hit_triggers_die[bkind])
            {
                var prev_rbk_hp = (variable_global_exists("coop_handling_remote_bosskill") && global.coop_handling_remote_bosskill);
                var prev_rem_hp = (variable_global_exists("coop_applying_remote_dmg") && global.coop_applying_remote_dmg);
                global.coop_handling_remote_bosskill = true;
                global.coop_applying_remote_dmg = true;
                with (hp_inst)
                {
                    scrEnemyDie();
                }
                global.coop_applying_remote_dmg = prev_rem_hp;
                global.coop_handling_remote_bosskill = prev_rbk_hp;
            }
        }
    }
    if (instance_exists(objBossHP))
    {
        with (objBossHP)
        {
            if (auth_hp2 > 0) { HpMax = auth_hp2; }
            HpCur = max(0, auth_hp1);
        }
        if (hp_inst != noone && instance_exists(hp_inst))
        {
            with (hp_inst) { scrBossHPupdate(); }
        }
    }
    return 1;
}

function scrCoopBossKernelHandleRemoteDamage(arg0, arg1, arg2, arg3, arg4, arg5, arg6, arg7, arg8, arg9, arg10, arg11)
{
    scrCoopBossEnsureKernelInited();
    var bkind = arg0;
    var sender_pid = arg1;
    var rm_id = arg2;
    var obj_idx = arg3;
    var tx = arg4;
    var ty = arg5;
    var dmg_val = arg6;
    var post_hp1 = arg7;
    var post_hp2 = arg8;
    var hx = arg9;
    var hy = arg10;
    var hcol = arg11;

    if (sender_pid == global.coop_local_pid || scrCoopIsInTitleScreen() || scrCoopGetActualRoom() != rm_id || scrCoopIsWipeFrozen())
    {
        return 0;
    }
    if (!instance_exists(objBossHP) && scrCoopIsLocalInDialogueOrCutscene())
    {
        return 0;
    }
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

    var main_inst = scrCoopBossKernelFindKindInstance(bkind);
    var hp_inst = scrCoopBossKernelFindHpCarrier(bkind, main_inst);
    if (hp_inst != noone && instance_exists(hp_inst))
    {
        if (!variable_instance_exists(hp_inst, "coop_rx_hit_win_ms") || (current_time - hp_inst.coop_rx_hit_win_ms) > 50)
        {
            hp_inst.coop_rx_hit_win_ms = current_time;
            hp_inst.coop_rx_hit_win_cnt = 0;
        }
        if (hp_inst.coop_rx_hit_win_cnt >= 6)
        {
            return 0;
        }
        hp_inst.coop_rx_hit_win_cnt += 1;
    }

    global.coop_kboss_io_sender = sender_pid;
    global.coop_kboss_io_rm = rm_id;
    global.coop_kboss_io_obj = obj_idx;
    global.coop_kboss_io_x = tx;
    global.coop_kboss_io_y = ty;
    global.coop_kboss_io_dmg = dmg_val;
    global.coop_kboss_io_hp1 = post_hp1;
    global.coop_kboss_io_hp2 = post_hp2;
    global.coop_kboss_io_hx = hx;
    global.coop_kboss_io_hy = hy;
    global.coop_kboss_io_hcol = hcol;

    var prev_rem = (variable_global_exists("coop_applying_remote_dmg") && global.coop_applying_remote_dmg);
    global.coop_applying_remote_dmg = true;
    var handled = scrCoopBossDrvDispatch(bkind, 10, main_inst, hp_inst);
    if (handled == 0)
    {
        var hit_inst = hp_inst;
        if (obj_idx > 0 && object_exists(obj_idx) && instance_exists(obj_idx))
        {
            var near_inst = instance_nearest(tx, ty, obj_idx);
            if (near_inst != noone && instance_exists(near_inst))
            {
                hit_inst = near_inst;
            }
        }
        if (hit_inst != noone && instance_exists(hit_inst) && variable_instance_exists(hit_inst, "Hp"))
        {
            var dummy = scrCoopEnsureAtkDummy();
            if (dummy != noone && instance_exists(dummy))
            {
                dummy.coop_is_remote = true;
                dummy.coop_is_dummy = true;
                dummy.x = hx;
                dummy.y = hy;
                dummy.image_blend = hcol;
                dummy.dmg = dmg_val;
                dummy.hspeed = (tx >= hx) ? 2 : -2;

                if (scrCoopAmIBossAuthority(rm_id))
                {
                    with (hit_inst)
                    {
                        if (post_hp2 > Hp[2])
                        {
                            Hp[2] = post_hp2;
                        }
                        scrEnemyGotHit(id, dummy, 1, hx, hy, dmg_val, true);
                    }
                    scrCoopParkAtkDummy();
                    if (instance_exists(hit_inst))
                    {
                        if (instance_exists(objBossHP))
                        {
                            with (hit_inst) { scrBossHPupdate(); }
                        }
                        scrCoopBossKernelSendHpSync(bkind);
                        if (hit_inst.Hp[1] <= 0 && global.coop_bdrv_hit_triggers_die[bkind] && instance_exists(hit_inst))
                        {
                            with (hit_inst)
                            {
                                scrEnemyDie();
                            }
                        }
                    }
                }
                else
                {
                    // 傀儡端复用 scrEnemyGotHit 播放原版受击闪白、受击动作、音效与跳字，
                    // 但受击前先垫高临时血量防 scrEnemyGotHit 内部私自触发 scrEnemyDie()，受击后严格钳制 >= 1
                    var auth_pid_cur = scrCoopBossKernelTryGetAuthorityPid(rm_id);
                    var pup_target_hp1 = (sender_pid == auth_pid_cur) ? max(1, post_hp1) : max(1, hit_inst.Hp[1] - max(0, dmg_val));
                    with (hit_inst)
                    {
                        if (sender_pid == auth_pid_cur && post_hp2 > 0)
                        {
                            Hp[2] = post_hp2;
                        }
                        Hp[1] = max(Hp[1], max(1, dmg_val) + 1);
                        scrEnemyGotHit(id, dummy, 1, hx, hy, dmg_val, true);
                        if (instance_exists(id))
                        {
                            Hp[1] = max(1, pup_target_hp1);
                            if (instance_exists(objBossHP))
                            {
                                scrBossHPupdate();
                            }
                        }
                    }
                    scrCoopParkAtkDummy();
                }
            }
        }
    }
    global.coop_applying_remote_dmg = prev_rem;
    if (!prev_rem && instance_exists(obj_coop_atk_dummy))
    {
        scrCoopParkAtkDummy();
    }
    return 1;
}

function scrCoopBossKernelPushRoomState(arg0, arg1)
{
    scrCoopBossEnsureKernelInited();
    var rm_id = arg0;
    var bkind = arg1;
    if (!scrCoopBossIsKindV2(bkind) || !scrCoopAmIBossAuthority(rm_id))
    {
        return 0;
    }
    var main_inst = scrCoopBossKernelFindKindInstance(bkind);
    if (main_inst == noone || !instance_exists(main_inst))
    {
        return 0;
    }
    if (!global.coop_bdrv_is_wave[bkind])
    {
        scrCoopBossKernelSendSnapshot(true, 1, bkind);
    }
    else
    {
        scrCoopBossKernelOnLocalTriggered(bkind, main_inst);
    }
    scrCoopBossKernelSendHpSync(bkind);
    return 1;
}

function scrCoopBossDrvDispatch(arg0, arg1, arg2, arg3)
{
    var bkind = arg0;
    var op = arg1;
    var inst = arg2;
    var extra = arg3;

    // Phase 1A + 1B + 2A + 2B + 2C: {1,3,5,6,8,14,15,16,17}->Simple; {2,4,7}->Medium; {9,10,11,12,13}->Heavy
    switch (bkind)
    {
        case 1:
            return scrCoopBossDrv_Fishyboss(op, inst, extra);
        case 2:
            return scrCoopBossDrv_Blendbjick(op, inst, extra);
        case 3:
            return scrCoopBossDrv_Dustboss(op, inst, extra);
        case 4:
            return scrCoopBossDrv_KingCone(op, inst, extra);
        case 5:
            return scrCoopBossDrv_TLWF(op, inst, extra);
        case 6:
            return scrCoopBossDrv_Chefnaquer(op, inst, extra);
        case 7:
            return scrCoopBossDrv_SpierBlione(op, inst, extra);
        case 8:
            return scrCoopBossDrv_Harft(op, inst, extra);
        case 9:
            return scrCoopBossDrv_Blafknoft(op, inst, extra);
        case 10:
            return scrCoopBossDrv_Murk(op, inst, extra);
        case 11:
            return scrCoopBossDrv_Knevis(op, inst, extra);
        case 12:
            return scrCoopBossDrv_BankkrentP2(op, inst, extra);
        case 13:
            return scrCoopBossDrv_BankkrentP1(op, inst, extra);
        case 14:
            return scrCoopBossDrv_BramFight(op, inst, extra);
        case 15:
            return scrCoopBossDrv_VerminCreator(op, inst, extra);
        case 16:
            return scrCoopBossDrv_SlabFnakkerBoss(op, inst, extra);
        case 17:
            return scrCoopBossDrv_FnakkerMiniBoss(op, inst, extra);
        default:
            break;
    }
    if (op == 1)
    {
        return noone;
    }
    return 0;
}
