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

        if (object_index == objBlafknoft)
        {
            var _snapped_m = scrCoopSnapBlafknoftMode(M);
            if (_snapped_m == -999)
            {
                M = 1;
                startupPROG = 1;
                STARTED = true;
            }
            else
            {
                M = _snapped_m;
            }
            if (!variable_instance_exists(id, "YBACKUP"))
            {
                YBACKUP = y;
            }
            if (!variable_instance_exists(id, "barfspd"))
            {
                barfspd = 0;
            }

            if (CheckAlarm(0) <= 0) { alarmSet(0, 8); }
            if (CheckAlarm(10) <= 0) { alarmSet(10, 80); }
            if (!DEAD && CheckAlarm(9) <= 0) { alarmSet(9, 150); }

            FootTurn = clamp(round(FootTurn), 1, 4);
            for (var _fri = 1; _fri <= 4; _fri += 1)
            {
                if (instance_exists(foot[_fri]))
                {
                    with (foot[_fri])
                    {
                        if (!variable_instance_exists(id, "YBACKUP") || YBACKUP <= 0)
                        {
                            YBACKUP = (y > 860) ? y : 944;
                        }
                        if (instance_exists(TARGET) && variable_instance_exists(TARGET, "RAGE") && TARGET.RAGE < 161)
                        {
                            TARGET.RAGE = 161;
                        }
                    }
                }
            }
            if (M != 5 && M != 5.1 && M != 7.1 && M != 7.2 && M != 7.3 && instance_exists(objBKpath))
            {
                scrCoopSnapBlafknoftFeetCohesive((M == 8 || M == 9.1 || M == 9.2) && y > 700);
            }
            if ((M == 1 || M == 2) && instance_exists(foot[FootTurn]))
            {
                foot[FootTurn].M = 0;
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
            else if (M == 5 || M == 5.1)
            {
                d_gravity = 0.5;
                if (M == 5)
                {
                    d_vspeed = max(coop_boss_net_vy, 4);
                }
                else
                {
                    angleSpd = max(angleSpd, 6);
                }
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
        else if (object_index == objKnevis)
        {
            if (CheckAlarm(1) <= 0) { alarmSet(1, 12); }
            if (CheckAlarm(11) <= 0) { alarmSet(11, 120); }
            if (STAGE == 1.2 && CheckAlarm(2) <= 0) { alarmSet(2, 90); }
            if (STAGE == 2 && CheckAlarm(4) <= 0) { alarmSet(4, 100); }
            if ((STAGE == 1 || STAGE == 2) && CheckAlarm(5) <= 0) { alarmSet(5, 180); }
        }
    }

    if (object_index == objBlafknoft && !DEAD)
    {
        if (M != 5 && M != 5.1)
        {
            ANGLE = ((ANGLE mod 360) + 360) mod 360;
        }
        var _prev_bkm = variable_instance_exists(id, "coop_bk_prev_m") ? coop_bk_prev_m : M;
        coop_bk_prev_m = M;
        if ((_prev_bkm == 5 || _prev_bkm == 5.1 || _prev_bkm == 8) && M == 9.1 && y > 700)
        {
            scrCoopSnapBlafknoftFeetCohesive(true);
        }
        else if ((M == 0 || M == 1 || M == 2) && instance_exists(objBKpath))
        {
            var _min_fy = 999999;
            var _max_fy = -999999;
            var _max_fdist = 0;
            var _fcnt = 0;
            var _any_stepping = false;
            var _fpp;
            for (var _cfi = 1; _cfi <= 4; _cfi += 1)
            {
                if (instance_exists(foot[_cfi]))
                {
                    _fcnt += 1;
                    var _cf_inst = foot[_cfi];
                    var _cfy = _cf_inst.y;
                    if (_cfy < _min_fy) { _min_fy = _cfy; }
                    if (_cfy > _max_fy) { _max_fy = _cfy; }
                    var _cfd = point_distance(x, y, _cf_inst.x, _cfy);
                    if (_cfd > _max_fdist) { _max_fdist = _cfd; }
                    if (_cf_inst.M == 1 || (instance_exists(_cf_inst.TARGET) && variable_instance_exists(_cf_inst.TARGET, "SetStep") && _cf_inst.TARGET.SetStep >= 1))
                    {
                        _any_stepping = true;
                    }
                    _fpp[_fcnt] = path_get_nearest_pos(objBKpath.mypath, _cf_inst.x, _cfy);
                }
            }
            var _min_arc = 0;
            if (_fcnt == 4)
            {
                _min_arc = 1;
                for (var _ai = 1; _ai <= 4; _ai += 1)
                {
                    var _max_cw = 0;
                    for (var _aj = 1; _aj <= 4; _aj += 1)
                    {
                        var _cw = _fpp[_aj] - _fpp[_ai];
                        if (_cw < 0) { _cw += 1; }
                        if (_cw > _max_cw) { _max_cw = _cw; }
                    }
                    if (_max_cw < _min_arc) { _min_arc = _max_cw; }
                }
            }
            if (_fcnt == 4 && ((_max_fy - _min_fy) > 620 || _max_fdist > 620 || (!_any_stepping && _min_arc > 0.34)))
            {
                scrCoopSnapBlafknoftFeetCohesive(false);
                if (M == 1 || M == 2)
                {
                    FootTurn = clamp(round(FootTurn), 1, 4);
                    if (instance_exists(foot[FootTurn]))
                    {
                        foot[FootTurn].M = 0;
                    }
                }
            }
        }
    }

    if (object_index == objBlafknoft && !DEAD && M == 1)
    {
        startupPROG = max(startupPROG, 0.25);
        var _active_feet = 0;
        for (var _wfi = 1; _wfi <= 4; _wfi += 1)
        {
            if (instance_exists(foot[_wfi]) && (foot[_wfi].M == 0 || foot[_wfi].M == 1))
            {
                _active_feet += 1;
            }
        }
        if (_active_feet == 0)
        {
            if (!variable_instance_exists(id, "coop_bk_foot_stall"))
            {
                coop_bk_foot_stall = 0;
            }
            coop_bk_foot_stall += 1;
            if (coop_bk_foot_stall >= 12)
            {
                coop_bk_foot_stall = 0;
                FootTurn = clamp(round(FootTurn), 1, 4);
                if (instance_exists(foot[FootTurn]))
                {
                    if (instance_exists(foot[FootTurn].TARGET) && variable_instance_exists(foot[FootTurn].TARGET, "RAGE") && foot[FootTurn].TARGET.RAGE < 161)
                    {
                        foot[FootTurn].TARGET.RAGE = 161;
                    }
                    foot[FootTurn].M = 0;
                }
            }
        }
        else
        {
            coop_bk_foot_stall = 0;
        }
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
function scrCoopSnapBlafknoftFeetCohesive(arg0)
{
    var _force_ground = (arg0 != 0);
    var _foff;
    _foff[1] = 108;
    _foff[2] = 44;
    _foff[3] = -64;
    _foff[4] = -128;

    if (!instance_exists(objBKpath))
    {
        if (_force_ground)
        {
            ANGLE = 0;
            UPPP = 66;
            for (var _gfi = 1; _gfi <= 4; _gfi += 1)
            {
                if (instance_exists(foot[_gfi]))
                {
                    with (foot[_gfi])
                    {
                        x = other.x + _foff[_gfi];
                        y = (variable_instance_exists(id, "YBACKUP") && YBACKUP > 860) ? YBACKUP : 944;
                        ANGLE = 0;
                        oldX = x;
                        oldY = y;
                        targX = x;
                        targY = y;
                        targAng = 0;
                        oldAng = 0;
                        M = 2;
                        PROG = 0;
                    }
                }
            }
        }
        return 0;
    }

    var _qx = _force_ground ? clamp(x, 220, 1320) : x;
    var _qy = _force_ground ? 944 : y;
    var _base_p = path_get_nearest_pos(objBKpath.mypath, _qx, _qy);
    var _bx = path_get_x(objBKpath.mypath, _base_p);
    var _by = path_get_y(objBKpath.mypath, _base_p);
    var _or_p = path_get_nearest_pos(objBKpath.pathOrient, _bx, _by);
    var _ox = path_get_x(objBKpath.pathOrient, _or_p);
    var _oy = path_get_y(objBKpath.pathOrient, _or_p);
    var _base_ang = _force_ground ? 0 : (90 + point_direction(_bx, _by, _ox, _oy));

    if (_force_ground)
    {
        ANGLE = 0;
        UPPP = 66;
    }
    else
    {
        ANGLE = ((_base_ang mod 360) + 360) mod 360;
    }

    for (var _fi = 1; _fi <= 4; _fi += 1)
    {
        var _qfx = _bx + lengthdir_x(_foff[_fi], _base_ang);
        var _qfy = _by + lengthdir_y(_foff[_fi], _base_ang);
        if (_force_ground)
        {
            _qfy = 944;
        }
        if (instance_exists(foot[_fi]))
        {
            with (foot[_fi])
            {
                if (instance_exists(TARGET))
                {
                    with (TARGET)
                    {
                        scrBK_ConnectToPath(_qfx, _qfy);
                        image_angle = 90 + scrBK_pathAngle();
                        path_position = path_get_nearest_pos(objBKpath.mypath, x, y);
                        pOsition = path_position;
                        SetStep = 0;
                    }
                    x = TARGET.x;
                    y = TARGET.y;
                    ANGLE = _force_ground ? 0 : TARGET.image_angle;
                }
                else
                {
                    x = _qfx;
                    y = _qfy;
                    ANGLE = _base_ang;
                }
                if (_force_ground)
                {
                    YBACKUP = y;
                }
                oldX = x;
                oldY = y;
                targX = x;
                targY = y;
                targAng = ANGLE;
                oldAng = ANGLE;
                M = 2;
                PROG = 0;
            }
        }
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

function scrCoopApplyBlafknoftDeathLighting()
{
    if (!instance_exists(objLightNshader) || !instance_exists(objBlafknoft))
    {
        return 0;
    }
    var _dead_ms = 0;
    var _first_frame = false;
    with (objBlafknoft)
    {
        if (!variable_instance_exists(id, "coop_bk_dead_start_ms") || coop_bk_dead_start_ms <= 0)
        {
            coop_bk_dead_start_ms = current_time;
            _first_frame = true;
        }
        _dead_ms = max(0, current_time - coop_bk_dead_start_ms);
    }
    var _decay_t = clamp((_dead_ms - 2000) / 1400, 0, 1);
    var _tr = lerp(0.55, 0.08, _decay_t);
    var _tg = lerp(0.64, 0.10, _decay_t);
    var _tb = lerp(0.74, 0.14, _decay_t);
    with (objLightNshader)
    {
        if (_first_frame)
        {
            RGB_r = max(RGB_r, 0.36);
            RGB_g = max(RGB_g, 0.42);
            RGB_b = max(RGB_b, 0.48);
        }
        RGB_r2 = _tr;
        RGB_g2 = _tg;
        RGB_b2 = _tb;
        if (_decay_t > 0 && RGB_r > RGB_r2)
        {
            RGB_r += (0.025 * (RGB_r2 - RGB_r));
            RGB_g += (0.025 * (RGB_g2 - RGB_g));
            RGB_b += (0.025 * (RGB_b2 - RGB_b));
        }
    }
    return 1;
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

function scrCoopWakeUpMurkBoss(arg0, arg1)
{
    var want_hp1 = arg0;
    var want_hp2 = arg1;
    if (!instance_exists(objMurk))
    {
        return 0;
    }
    var mk_inst = instance_find(objMurk, 0);
    if (mk_inst.DEAD)
    {
        return 0;
    }
    var need_intro = (!variable_instance_exists(mk_inst, "coop_murk_intro_done") || !mk_inst.coop_murk_intro_done);

    if (need_intro)
    {
        scrCancelAllDialoguesAndChoices();
        scrCloseAllWindows();
        scrShakeScreen(3);
        scrMusicEvent(907);
        scrSoundSpec(419);
    }

    with (mk_inst)
    {
        coop_murk_intro_done = true;
        LIVE = true;
        DEAD = false;
        alarmSet(11, -1);
        if (M == -1)
        {
            M = -0.1;
            stretchmouthPlus = 3;
            stretchmouth = max(stretchmouth, 10);
            atk = -1;
            warmup = false;
        }
        if (need_intro)
        {
            scrSound(0);
            repeat (5)
            {
                scrDirtSplash((x + 42) - random(84), (y - 5) + random(10), random(10) - 5, random(-10) + 5, 0.25 + random(0.75), 4748938, 1, 100 + random(50));
            }
        }
        if (!instance_exists(objMurkMask))
        {
            var _saved_fsp_mw = (variable_global_exists("coop_force_spawning_boss") && global.coop_force_spawning_boss);
            global.coop_force_spawning_boss = true;
            mask = instance_create(x, y, objMurkMask);
            global.coop_force_spawning_boss = _saved_fsp_mw;
        }
    }

    if (instance_exists(objDorstStore))
    {
        with (objDorstStore)
        {
            if (!RandomMovement)
            {
                alarmSet(9, 1);
                scrNPCemotion(1);
                dir = 1;
                RandomMovement = true;
                MOVE = -1;
            }
        }
    }

    if (instance_exists(objWum1))
    {
        with (objWum1)
        {
            if (object_index == objWum1 && (NoMotion || !RandomMovement))
            {
                NoMotion = false;
                RandomMovement = true;
                scrNPCemotion(1);
                MOVE = -1;
            }
        }
    }

    if (instance_exists(objMurkMask))
    {
        var _mm = instance_find(objMurkMask, 0);
        var _base_mk = (variable_instance_exists(_mm, "coop_base_hp2") && _mm.coop_base_hp2 > 0) ? _mm.coop_base_hp2 : _mm.Hp[2];
        var _m_hp2 = (want_hp2 > 0) ? want_hp2 : max(1, round(_base_mk * max(1.0, scrCoopGetBossHpMultiplier())));
        var _m_hp1 = (want_hp1 > 0) ? want_hp1 : _m_hp2;
        scrCoopEnsureBossHPForInstance(_mm, _m_hp1, _m_hp2, "murk_wake");
    }

    if (need_intro && instance_exists(objBobo) && (!variable_global_exists("coop_downed") || !global.coop_downed))
    {
        if (instance_exists(objDSparalyzeBoboAlarm))
        {
            with (objDSparalyzeBoboAlarm) { instance_destroy(); }
        }
        objBobo.PARALYZED = 0;
    }
    return 1;
}

function scrCoopWakeUpKnevisArena()
{
    if (instance_exists(objKnevisCreator))
    {
        with (objKnevisCreator)
        {
            instance_destroy();
        }
    }
    if (instance_exists(objBlock1TEMP))
    {
        with (objBlock1TEMP)
        {
            x = xstart;
        }
    }
    if (instance_exists(objPnakje))
    {
        with (objPnakje)
        {
            if (CheckAlarm(2) <= 0)
            {
                alarmSet(2, 50 + random(100));
            }
        }
    }
    if (!instance_exists(objBossCameraV2) && instance_exists(objCamera))
    {
        scrBossCameraCreate();
    }
    return 1;
}

function scrCoopSyncKnevisLimbs(arg0, arg1)
{
    var want_len = clamp(round(arg0), 2, 26);
    var snap_chain = arg1;
    if (object_index != objKnevis)
    {
        return 0;
    }
    var kn_id = id;
    var kn_x = x;
    var kn_y = y;
    var kn_back_dir = headDir + 180;

    if (instance_exists(objKnevisLimb))
    {
        with (objKnevisLimb)
        {
            if (number >= want_len)
            {
                instance_destroy();
            }
        }
    }

    var max_num = 0;
    var tail_id = kn_id;
    for (var _ni = 1; _ni < want_len; _ni += 1)
    {
        var found_i = noone;
        if (instance_exists(objKnevisLimb))
        {
            var _ln = instance_number(objKnevisLimb);
            for (var _li = 0; _li < _ln; _li += 1)
            {
                var _linst = instance_find(objKnevisLimb, _li);
                if (_linst.number == _ni)
                {
                    found_i = _linst;
                    break;
                }
            }
        }
        if (found_i == noone)
        {
            var _spawn_lx = kn_x + (_ni * lengthdir_x(72, kn_back_dir));
            var _spawn_ly = kn_y + (_ni * lengthdir_y(72, kn_back_dir));
            found_i = instance_create(_spawn_lx, _spawn_ly, objKnevisLimb);
            found_i.len = (_ni == 1) ? 0 : 72;
            if (_ni == 1)
            {
                found_i.sprite_index = sprKnevisBody;
            }
            found_i.barf_ani = (want_len / 360) * (_ni * 32);
            found_i.number = _ni;
        }
        found_i.to = tail_id;
        if (_ni < (want_len - 1) && STAGE != 2.1)
        {
            found_i.len = (_ni == 1) ? 0 : 72;
        }
        if (snap_chain)
        {
            found_i.x = kn_x + (_ni * lengthdir_x(72, kn_back_dir));
            found_i.y = kn_y + (_ni * lengthdir_y(72, kn_back_dir));
            found_i.xprevious = found_i.x;
            found_i.yprevious = found_i.y;
        }
        tail_id = found_i;
        max_num = _ni;
    }
    length = want_len;
    return 1;
}

function scrCoopKnevisSuckinMouthTick(arg0)
{
    var not_in_solid = arg0;
    if (!instance_exists(objKnevis) || scrCoopIsBossPuppet())
    {
        return 0;
    }
    if (objKnevis.STAGE != 1)
    {
        return 0;
    }
    if (!not_in_solid)
    {
        objKnevis.OpenMouth = false;
        return 1;
    }

    var hit_any = false;
    var best_d = 999999;
    var my_rm = scrCoopGetActualRoom();

    var plist = scrCoopCollectRoomLivingPlayers(true, false, false);
    var pcnt = plist[0];
    for (var _pi = 1; _pi <= pcnt; _pi += 1)
    {
        var p_inst = plist[_pi];
        if (place_meeting(x, y, p_inst))
        {
            hit_any = true;
            best_d = min(best_d, point_distance(x, y, p_inst.x, p_inst.y));
        }
    }

    if (hit_any)
    {
        if (best_d < 180)
        {
            objKnevis.OpenMouth = false;
            objKnevis.ReadyToClose = true;
            objKnevis.ReadyToOpen = false;
        }
        else
        {
            objKnevis.ReadyToOpen = true;
            objKnevis.OpenMouth = true;
            objKnevis.ReadyToClose = false;
            with (objKnevis)
            {
                alarmSet(0, objKnevis.TimeToClose);
            }
        }
    }
    else
    {
        objKnevis.OpenMouth = false;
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
function scrCoopSnapBlafknoftMode(arg0)
{
    var _m = arg0;
    if (abs(_m - 0) < 0.03) { return 0; }
    if (abs(_m - 1) < 0.03) { return 1; }
    if (abs(_m - 4) < 0.03) { return 4; }
    if (abs(_m - 4.1) < 0.03) { return 4.1; }
    if (abs(_m - 5) < 0.03) { return 5; }
    if (abs(_m - 5.1) < 0.03) { return 5.1; }
    if (abs(_m - 7) < 0.03) { return 7; }
    if (abs(_m - 7.1) < 0.03) { return 7.1; }
    if (abs(_m - 7.2) < 0.03) { return 7.2; }
    if (abs(_m - 7.3) < 0.03) { return 7.3; }
    if (abs(_m - 8) < 0.03) { return 8; }
    if (abs(_m - 9.1) < 0.03) { return 9.1; }
    if (abs(_m - 9.2) < 0.03) { return 9.2; }
    return -999;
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
