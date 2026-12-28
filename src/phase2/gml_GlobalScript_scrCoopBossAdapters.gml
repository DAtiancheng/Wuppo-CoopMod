function scrCoopHasStandingBramPeer()
{
    var plist = scrCoopCollectRoomLivingPlayers(false, false, true);
    return (plist[0] > 0);
}

function scrCoopIsTargetPlayerAlive(arg0)
{
    var inst = arg0;
    if (inst == noone || inst <= 0 || !instance_exists(inst))
    {
        return false;
    }
    if (inst.object_index == objBobo)
    {
        if (inst.DEAD != 0 || !inst.visible)
        {
            return false;
        }
        if (variable_global_exists("coop_downed") && global.coop_downed)
        {
            return false;
        }
        if (instance_exists(objDSboboCantDie) && objDSboboCantDie.DEAD)
        {
            return false;
        }
        return true;
    }
    if (inst.object_index == obj_remote_wum)
    {
        if (!inst.remote_active || inst.remote_room != scrCoopGetActualRoom() || inst.DEAD != 0)
        {
            return false;
        }
        if (variable_instance_exists(inst, "remote_hidden") && inst.remote_hidden)
        {
            return false;
        }
        var rpid = variable_instance_exists(inst, "remote_pid") ? inst.remote_pid : -1;
        if (rpid < 1 || rpid > 4 || !instance_exists(objCoopManager) || objCoopManager.slot_dead[rpid])
        {
            return false;
        }
        return true;
    }
    return false;
}

function scrCoopGetPlayerInstPid(arg0)
{
    var inst = arg0;
    if (inst == noone || inst <= 0 || !instance_exists(inst))
    {
        return 0;
    }
    if (inst.object_index == objBobo)
    {
        var lpid = variable_global_exists("coop_local_pid") ? global.coop_local_pid : 1;
        return max(1, lpid);
    }
    if (inst.object_index == obj_remote_wum)
    {
        return variable_instance_exists(inst, "remote_pid") ? inst.remote_pid : 0;
    }
    return 0;
}

function scrCoopResolveLivingPlayerByPid(arg0)
{
    var tpid = round(arg0);
    if (tpid < 1 || tpid > 4)
    {
        return noone;
    }
    var is_coop = (variable_global_exists("coop_mode") && global.coop_mode != 0 && instance_exists(objCoopManager));
    var lpid = (is_coop && variable_global_exists("coop_local_pid") && global.coop_local_pid >= 1) ? global.coop_local_pid : 1;
    if (tpid == lpid)
    {
        if (instance_exists(objBobo))
        {
            var lb = instance_find(objBobo, 0);
            if (scrCoopIsTargetPlayerAlive(lb))
            {
                return lb;
            }
        }
        return noone;
    }
    if (!is_coop)
    {
        return noone;
    }
    var av = objCoopManager.slot_avatar[tpid];
    if (av != noone && av > 0 && instance_exists(av) && av.object_index == obj_remote_wum && av.remote_pid == tpid && scrCoopIsTargetPlayerAlive(av))
    {
        return av;
    }
    var found_rw = noone;
    with (obj_remote_wum)
    {
        if (remote_pid == tpid && scrCoopIsTargetPlayerAlive(id))
        {
            found_rw = id;
            break;
        }
    }
    return found_rw;
}

function scrCoopPickDeterministicLivingPlayer(arg0)
{
    var slot_seed = arg0;
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0 || !instance_exists(objCoopManager))
    {
        if (instance_exists(objBobo))
        {
            var sp_bobo = instance_find(objBobo, 0);
            return sp_bobo;
        }
        return id;
    }
    var _in_boss_combat = (scrCoopIsLocalInActiveBossFight() || (room == rm_18_9 && scrCoopIsRm18_9CombatActive()));
    var raw_ordered;
    var raw_k = 0;
    var flt_ordered;
    var flt_k = 0;
    for (var _pid = 1; _pid <= 4; _pid += 1)
    {
        var _pinst = scrCoopResolveLivingPlayerByPid(_pid);
        if (_pinst != noone)
        {
            raw_ordered[raw_k] = _pinst;
            raw_k += 1;
            if (_in_boss_combat)
            {
                var _elig = false;
                if (_pinst.object_index == objBobo)
                {
                    _elig = (!scrCoopIsLocalInDialogueOrCutscene() || instance_exists(objBossHP));
                }
                else
                {
                    _elig = (objCoopManager.slot_in_boss[_pid] || (room != rm_18_9 && objCoopManager.slot_boss_ready[_pid]));
                }
                if (_elig)
                {
                    flt_ordered[flt_k] = _pinst;
                    flt_k += 1;
                }
            }
        }
    }
    if (_in_boss_combat && flt_k > 0)
    {
        var f_idx = abs(round(slot_seed)) mod flt_k;
        return flt_ordered[f_idx];
    }
    if (raw_k > 0)
    {
        var r_idx = abs(round(slot_seed)) mod raw_k;
        return raw_ordered[r_idx];
    }
    return instance_exists(objBobo) ? instance_find(objBobo, 0) : id;
}

function scrCoopCountBankkrentLivingPlayers()
{
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0 || !instance_exists(objCoopManager))
    {
        return 1;
    }
    var _in_boss_combat = (scrCoopIsLocalInActiveBossFight() || (room == rm_18_9 && scrCoopIsRm18_9CombatActive()));
    var raw_k = 0;
    var flt_k = 0;
    for (var _pid = 1; _pid <= 4; _pid += 1)
    {
        var _pinst = scrCoopResolveLivingPlayerByPid(_pid);
        if (_pinst != noone)
        {
            raw_k += 1;
            if (_in_boss_combat)
            {
                var _elig = false;
                if (_pinst.object_index == objBobo)
                {
                    _elig = (!scrCoopIsLocalInDialogueOrCutscene() || instance_exists(objBossHP));
                }
                else
                {
                    _elig = (objCoopManager.slot_in_boss[_pid] || (room != rm_18_9 && objCoopManager.slot_boss_ready[_pid]));
                }
                if (_elig)
                {
                    flt_k += 1;
                }
            }
        }
    }
    if (_in_boss_combat && flt_k > 0)
    {
        return clamp(flt_k, 1, 4);
    }
    return clamp(max(1, raw_k), 1, 4);
}

function scrCoopCalcBankkrentMinikrentPairs()
{
    var _alv = scrCoopCountBankkrentLivingPlayers();
    return clamp(1 + _alv, 2, 5);
}

function scrCoopFilterActiveBossTargets(arg0)
{
    var plist = arg0;
    var _in_boss_combat = (variable_global_exists("coop_mode") && global.coop_mode != 0 && instance_exists(objCoopManager) && (scrCoopIsLocalInActiveBossFight() || (room == rm_18_9 && scrCoopIsRm18_9CombatActive())));
    if (!_in_boss_combat)
    {
        return plist;
    }
    var cnt = plist[0];
    var flist;
    flist[0] = 0;
    var fcnt = 0;
    for (var i = 1; i <= cnt; i += 1)
    {
        var p_inst = plist[i];
        if (p_inst != noone && p_inst > 0 && instance_exists(p_inst))
        {
            if (p_inst.object_index == objBobo)
            {
                if (!scrCoopIsLocalInDialogueOrCutscene() || instance_exists(objBossHP))
                {
                    fcnt += 1;
                    flist[fcnt] = p_inst;
                }
            }
            else if (p_inst.object_index == obj_remote_wum)
            {
                var rpid = variable_instance_exists(p_inst, "remote_pid") ? p_inst.remote_pid : -1;
                if (rpid >= 1 && rpid <= 4 && (objCoopManager.slot_in_boss[rpid] || (room != rm_18_9 && objCoopManager.slot_boss_ready[rpid])))
                {
                    fcnt += 1;
                    flist[fcnt] = p_inst;
                }
            }
        }
    }
    flist[0] = fcnt;
    if (fcnt <= 0 && cnt > 0 && room != rm_18_9)
    {
        return plist;
    }
    return flist;
}

function scrCoopGetBossAggroTarget()
{
    if (!variable_instance_exists(id, "coop_aggro_inst") || !variable_instance_exists(id, "coop_aggro_timer") || !variable_instance_exists(id, "coop_aggro_frame"))
    {
        coop_aggro_inst = noone;
        coop_aggro_timer = 0;
        coop_aggro_frame = -1;
    }

    var plist = scrCoopCollectRoomLivingPlayers(true, true, true);
    if (scrCoopIsLocalInActiveBossFight() || (room == rm_18_9 && scrCoopIsRm18_9CombatActive()))
    {
        plist = scrCoopFilterActiveBossTargets(plist);
    }
    var cnt = plist[0];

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
        coop_aggro_inst = plist[1];
        return plist[1];
    }

    var cur_valid = false;
    if (coop_aggro_inst != noone && coop_aggro_inst > 0 && instance_exists(coop_aggro_inst))
    {
        for (var i = 1; i <= cnt; i += 1)
        {
            if (plist[i] == coop_aggro_inst)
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
            for (var i = 1; i <= cnt; i += 1)
            {
                if (plist[i] != coop_aggro_inst)
                {
                    var od = point_distance(x, y, plist[i].x, plist[i].y);
                    if (od < (cur_d * 0.55))
                    {
                        coop_aggro_inst = plist[i];
                        coop_aggro_timer = irandom_range(135, 210);
                        return coop_aggro_inst;
                    }
                }
            }
        }
        return coop_aggro_inst;
    }

    var prev_inst = coop_aggro_inst;
    var chosen = plist[1];
    if (irandom(99) < 65)
    {
        var best_d = 999999;
        var found_other = false;
        for (var i = 1; i <= cnt; i += 1)
        {
            var td = point_distance(x, y, plist[i].x, plist[i].y);
            if (plist[i] == prev_inst && cnt > 1)
            {
                td += 110;
            }
            if (!found_other || td < best_d)
            {
                found_other = true;
                best_d = td;
                chosen = plist[i];
            }
        }
    }
    else
    {
        chosen = plist[1 + irandom(cnt - 1)];
    }

    coop_aggro_inst = chosen;
    coop_aggro_timer = irandom_range(135, 225);
    return chosen;
}
function scrCoopOnBossAuthorityStep()
{
    var _kb_akind = scrCoopBossResolveKindByObject(scrCoopGetActualRoom(), object_index);
    if (scrCoopBossIsKindV2(_kb_akind))
    {
        return scrCoopBossKernelAuthorityStep(_kb_akind);
    }
    if (variable_instance_exists(id, "coop_was_puppet") && coop_was_puppet)
    {
        coop_was_puppet = false;
        scrCoopLog("[BOSS_TAKEOVER] Local player became Boss Authority for " + scrCoopDescribeObject(object_index) + " at (" + string(round(x)) + "," + string(round(y)) + ")");
    }

    var tgt = scrCoopGetBossAggroTarget();
    if (tgt != noone && instance_exists(tgt))
    {
        coop_tgt_inst = tgt;
        coop_tgt_x = tgt.x;
        coop_tgt_y = tgt.y;
    }
    return 1;
}
function scrCoopAnyLivingTargetInst()
{
    var _kb_trm = scrCoopGetActualRoom();
    var _kb_tkind = scrCoopBossKernelFindActiveV2Kind(_kb_trm);
    var ab = (_kb_tkind > 0) ? scrCoopBossKernelFindKindInstance(_kb_tkind) : scrCoopFindActiveSyncBoss();
    if (ab != noone && instance_exists(ab))
    {
        var bt = noone;
        with (ab)
        {
            bt = scrCoopBossTgtInst();
        }
        if (bt != noone && instance_exists(bt) && scrCoopIsTargetPlayerAlive(bt))
        {
            return bt;
        }
    }
    if (object_index == objKingCone)
    {
        scrCoopTickKingConeSwallow();
    }

    var det_t = scrCoopPickDeterministicLivingPlayer(0);
    if (det_t != noone && instance_exists(det_t) && scrCoopIsTargetPlayerAlive(det_t))
    {
        return det_t;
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
    var _is_pup = scrCoopIsBossPuppet();
    if (_is_pup && variable_instance_exists(id, "coop_net_tgt_pid") && coop_net_tgt_pid >= 1 && coop_net_tgt_pid <= 4)
    {
        var _nt = scrCoopResolveLivingPlayerByPid(coop_net_tgt_pid);
        if (_nt != noone)
        {
            coop_tgt_inst = _nt;
            coop_tgt_x = _nt.x;
            coop_tgt_y = _nt.y;
            return _nt;
        }
    }
    if (variable_instance_exists(id, "coop_tgt_inst") && coop_tgt_inst != noone && instance_exists(coop_tgt_inst) && scrCoopIsTargetPlayerAlive(coop_tgt_inst))
    {
        coop_tgt_x = coop_tgt_inst.x;
        coop_tgt_y = coop_tgt_inst.y;
        return coop_tgt_inst;
    }
    coop_tgt_inst = noone;
    if (object_index == objKingCone)
    {
        scrCoopTickKingConeSwallow();
    }

    var tgt = _is_pup ? scrCoopPickDeterministicLivingPlayer(0) : scrCoopGetBossAggroTarget();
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
    if (instance_exists(objChefnaquerDoor))
    {
        with (objChefnaquerDoor)
        {
            if (variable_instance_exists(id, "SOUND") && SOUND != -1)
            {
                audio_stop_sound(SOUND);
                scrSoundStop(SOUND);
                SOUND = -1;
            }
            M = 0;
            vsp = 0;
        }
    }
    audio_stop_sound(106);
    if (instance_exists(objDSbliekMovie2Controller))
    {
        with (objDSbliekMovie2Controller)
        {
            if (variable_instance_exists(id, "SCHUIF_SOUND") && SCHUIF_SOUND != -1)
            {
                audio_stop_sound(SCHUIF_SOUND);
                scrSoundStop(SCHUIF_SOUND);
                SCHUIF_SOUND = -1;
            }
        }
    }
    return false;
}
function scrCoopDrawDarknessSupportLights()
{
    if (!variable_global_exists("lightSurface") || !surface_exists(global.lightSurface))
    {
        return 0;
    }
    if (variable_global_exists("lightSurface_update") && !global.lightSurface_update)
    {
        return 0;
    }
    if (variable_instance_exists(id, "darknessALPHA") && darknessALPHA <= 0.02)
    {
        return 0;
    }
    if (instance_exists(objDSendgameController) || global.CurrentWorld == 99 || room == rm_111_111)
    {
        return 0;
    }

    var _glow_rot = 0.01 * current_time;
    var _cw = global.CurrentWorld;
    var _is_bk2_room = (_cw == 98 || room == rm_1002_8 || room == rm_1002_8_undefinitive || instance_exists(objBankkrentDefinitiveController) || instance_exists(objBankkrentFase2RoomController));
    var _bk2_dark_phase = (instance_exists(objBankkrentDefinitiveController) && objBankkrentDefinitiveController.ACTIVE && objBankkrentDefinitiveController.LightHP <= 0);

    // 仅显式黑洞穴白名单 + 世界 1.7/3 下无 objLightMask 且 darknessALPHA > 0.75 的真暗室 + 班克伦特 P2 熄灯阶段算作真黑房
    var _tunnel_unmasked_dark = ((_cw == 1.7 || _cw == 3) && !_is_bk2_room && !instance_exists(objLightMask) && variable_instance_exists(id, "darknessALPHA") && darknessALPHA > 0.75);
    var _is_true_dark_room = (room == rm_9_13 || room == rm_8_205 || room == rm_24_402 || room == rm_m1_13 || room == rm_m1_14 || room == rm_8_13 || room == rm_8_14 || _tunnel_unmasked_dark || _bk2_dark_phase);

    // 读取当前房间 Shader 对比度与 BossHP LightChanges 的 RGB 正向曝光增益，自动压低叠加 alpha 防过曝
    var _sh_con = variable_instance_exists(id, "var_shader_contrast") ? max(0, var_shader_contrast) : 0.25;
    var _sh_rgb = 0;
    if (variable_instance_exists(id, "RGB_r"))
    {
        _sh_rgb = max(0, max(RGB_r, max(RGB_g, RGB_b)));
    }
    var _exp_load = max(0, (_sh_con - 0.25) * 0.55) + (_sh_rgb * 0.45);
    var _exp_damp = clamp(1.0 / (1.0 + _exp_load), 0.32, 1.0);

    var _warm_col = merge_colour(c_orange, merge_colour(c_yellow, c_white, 0.5), 0.65);
    var _bulb_col = merge_colour(c_yellow, c_white, 0.75);
    var _candle_alpha = (_is_bk2_room ? 0.34 : 0.58) * _exp_damp;

    var _rlist = scrCoopCollectRoomLivingPlayers(false, false, false);
    var _rcnt = _rlist[0];
    for (var _ri = 1; _ri <= _rcnt; _ri += 1)
    {
        with (_rlist[_ri])
        {
            if (curItem == 13)
            {
                var _hdir = (dir < 0) ? -1 : 1;
                var _hang = ang[1] + ang[2] + ang[4];
                var _helm_a = (_is_bk2_room ? 0.42 : 0.85) * _exp_damp;
                scrDrawLightExt(sprHelmetLight, 0, x, y - 6, _hdir, 1, _hang, 16777215, _helm_a);
                if (_is_true_dark_room)
                {
                    scrDrawLightExt(sprLight6, 0, x, y, 0.75, 0.75, 90, 16777215, 0.28 * _exp_damp);
                }
            }
            else if (curItem == 42)
            {
                var _in_water = ((variable_instance_exists(id, "swimming") && swimming) || collision_point(x, y, parWaterBlock, true, true));
                if (_in_water)
                {
                    var _sang = ang[1] + ang[2] + ang[4];
                    scrDrawLightExt(sprBoboSwimSuitLight, 0, x, y, 2.6, 2.6, _sang, 16777215, 0.35 * _exp_damp);
                }
            }
            else if (_is_true_dark_room && (curItem == 5 || curItem == 27))
            {
                var _fy = (curItem == 27) ? (y - 18) : (y - 22);
                var _flame_wet = (collision_point(x, _fy, parWaterBlock, true, true) || collision_point(x, _fy, objRain, true, true) || collision_point(x, _fy, objMudblock, true, true) || collision_point(x, _fy, objMudblock2, true, true));
                if (!_flame_wet)
                {
                    var _f_sc = (curItem == 27) ? 0.52 : 1.0;
                    scrDrawLightExt(sprLight6, 0, x, _fy, _f_sc, _f_sc, 90, _warm_col, _candle_alpha);
                }
            }
            else if (_is_true_dark_room && curItem == 105)
            {
                scrDrawLightExt(sprLight6, 0, x, y - 16, 0.55, 0.55, 90, _bulb_col, min(0.45, _candle_alpha));
            }
        }
    }

    var _swallowed = (room == rm_9_13 && ((instance_exists(objBlafknoft) && objBlafknoft.SPITOUTBOBO) || (instance_exists(objBlafknoftSharkATK) && instance_exists(objBobo) && !objBobo.visible)));
    var _downed_spec = (_is_true_dark_room && !_is_bk2_room && ((variable_global_exists("coop_downed") && global.coop_downed) || (instance_exists(objBobo) && objBobo.DEAD != 0)));
    if (_swallowed || _downed_spec)
    {
        var _fx = global.view0_left + (0.5 * global.view0_width);
        var _fy2 = global.view0_top + (0.5 * global.view0_height);
        if (_swallowed)
        {
            if (instance_exists(objBlafknoftSharkATK))
            {
                _fx = objBlafknoftSharkATK.x;
                _fy2 = clamp(objBlafknoftSharkATK.y, 180, 900);
            }
            else if (instance_exists(objBlafknoft))
            {
                _fx = objBlafknoft.x;
                _fy2 = clamp(objBlafknoft.y, 160, 900);
            }
        }
        scrDrawLightExt(sprLight5, 0, _fx, _fy2, 2.0, 2.0, _glow_rot, 16777215, 0.78 * _exp_damp);
    }
    return 1;
}
