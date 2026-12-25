function scrCoopHasStandingBramPeer()
{
    var plist = scrCoopCollectRoomLivingPlayers(false, false, true);
    return (plist[0] > 0);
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
                if (rpid >= 1 && rpid <= 4 && objCoopManager.slot_in_boss[rpid])
                {
                    fcnt += 1;
                    flist[fcnt] = p_inst;
                }
            }
        }
    }
    flist[0] = fcnt;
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
        if (bt != noone && instance_exists(bt))
        {
            return bt;
        }
    }
    if (object_index == objKingCone)
    {
        scrCoopTickKingConeSwallow();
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
    if (object_index == objKingCone)
    {
        scrCoopTickKingConeSwallow();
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

    var _glow_rot = 0.01 * current_time;
    var _is_true_dark_room = (room == rm_9_13 || room == rm_8_205 || room == rm_24_402 || room == rm_m1_13 || room == rm_m1_14 || room == rm_8_13 || room == rm_8_14 || (!instance_exists(objLightMask) && variable_instance_exists(id, "darknessALPHA") && darknessALPHA > 0.75));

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
                scrDrawLightExt(sprHelmetLight, 0, x, y - 6, _hdir, 1, _hang, 16777215, 0.95);
                scrDrawLightExt(sprLight5, 0, x, y, 1.15, 1.15, _glow_rot, 16777215, 0.85);
            }
            else if (_is_true_dark_room && (curItem == 169 || curItem == 105 || curItem == 83 || curItem == 5 || curItem == 27))
            {
                scrDrawLightExt(sprLight5, 0, x, y, 1.75, 1.75, _glow_rot, 16777215, 0.95);
            }
        }
    }

    var _swallowed = (room == rm_9_13 && ((instance_exists(objBlafknoft) && objBlafknoft.SPITOUTBOBO) || (instance_exists(objBlafknoftSharkATK) && instance_exists(objBobo) && !objBobo.visible)));
    var _downed_spec = (_is_true_dark_room && ((variable_global_exists("coop_downed") && global.coop_downed) || (instance_exists(objBobo) && objBobo.DEAD != 0)));
    if (_swallowed || _downed_spec)
    {
        var _fx = global.view0_left + (0.5 * global.view0_width);
        var _fy = global.view0_top + (0.5 * global.view0_height);
        if (_swallowed)
        {
            if (instance_exists(objBlafknoftSharkATK))
            {
                _fx = objBlafknoftSharkATK.x;
                _fy = clamp(objBlafknoftSharkATK.y, 180, 900);
            }
            else if (instance_exists(objBlafknoft))
            {
                _fx = objBlafknoft.x;
                _fy = clamp(objBlafknoft.y, 160, 900);
            }
        }
        scrDrawLightExt(sprLight5, 0, _fx, _fy, 2.2, 2.2, _glow_rot, 16777215, 0.85);
    }
    return 1;
}
