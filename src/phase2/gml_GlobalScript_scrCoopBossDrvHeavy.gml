// ============================================================================
// Wuppo: Definitive Edition Co-op Mod — Boss V2 Phase 2B Compound Entity Drivers
// Covers bkind = { 9 (Blafknoft), 10 (Murk), 11 (Knevis) }
// GMS 2.3 / UTMT v0.9.2.0 Strict Rules:
// - Zero bare top-level statements outside function bodies
// - Zero nested anonymous struct method closures
// - Never name any local variable `pi` (preserves built-in math constant pi)
// ============================================================================

// ----------------------------------------------------------------------------
// bkind = 9: Blafknoft (rm_9_13, main_obj = objBlafknoft, hp_obj = objBKrock, boss_id = 4)
// ----------------------------------------------------------------------------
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

function scrCoopSnapBlafknoftFeetCohesive(arg0)
{
    var _force_ground = (arg0 != 0);
    var _foff;
    _foff[1] = 100;
    _foff[2] = 36;
    _foff[3] = -36;
    _foff[4] = -100;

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

function scrCoopEnsureBlafknoftBossHP(arg0, arg1)
{
    var cur_hp1 = arg0;
    var max_hp2 = arg1;
    if (room == rm_9_13 && (global.CurrentWorld == 98 || global.CurrentWorld == 99))
    {
        global.CurrentWorld = 3;
    }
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

function scrCoopBurstBlafknoftRockBeforeCleanup()
{
    if (!instance_exists(objDSblafknoftImplode) || !instance_exists(objBKrock))
    {
        return 0;
    }
    var _imp = instance_find(objDSblafknoftImplode, 0);
    if (!instance_exists(_imp) || (variable_instance_exists(_imp, "dead") && _imp.dead >= 2))
    {
        return 0;
    }
    var _b_ang = objBKrock.image_angle;
    var _rc_x = objBKrock.x;
    var _rc_y = objBKrock.y;
    if (instance_exists(objBlafknoft))
    {
        with (objBlafknoft)
        {
            _rc_x = x + lengthdir_x(37, _b_ang) + lengthdir_x((0.25 * sprite_height) - 320, _b_ang - 90);
            _rc_y = y + lengthdir_y(37, _b_ang) + lengthdir_y((0.25 * sprite_height) - 320, _b_ang - 90);
        }
    }
    repeat (30)
    {
        var _ws = instance_create(_rc_x, _rc_y, objWindstroke2);
        _ws.depth = 0;
        with (_ws)
        {
            x += lengthdir_x(85, dir);
            y += lengthdir_y(85, dir);
        }
    }
    with (objBKrock)
    {
        repeat (10)
        {
            var _rxax = _rc_x + lengthdir_x(-0.5 * sprite_width, _b_ang) + lengthdir_x(random(sprite_width), _b_ang) + lengthdir_x(-0.5 * sprite_height, _b_ang + 90) + lengthdir_x(random(sprite_height), _b_ang + 90);
            var _rxay = _rc_y + lengthdir_y(-0.5 * sprite_width, _b_ang) + lengthdir_y(random(sprite_width), _b_ang) + lengthdir_y(-0.5 * sprite_height, _b_ang + 90) + lengthdir_y(random(sprite_height), _b_ang + 90);
            if (!collision_point(_rxax, _rxay, parSolid, false, true))
            {
                var _rbl = instance_create(_rxax, _rxay, objRolbrokje);
                _rbl.sprite_index = sprPTCblafknoftrock2;
                _rbl.image_xscale = sign(_rbl.image_xscale);
                _rbl.image_yscale = sign(_rbl.image_yscale);
                _rbl.weightmult = 0;
                _rbl.depth = 5;
                _rbl.vsp = random(-10);
                _rbl.hsp = random(10) - 5;
            }
        }
        repeat (4)
        {
            var _lxax = _rc_x + lengthdir_x(-0.5 * sprite_width, _b_ang) + lengthdir_x(random(sprite_width), _b_ang) + lengthdir_x(0.5 * sprite_height, _b_ang + 90);
            var _lxay = _rc_y + lengthdir_y(-0.5 * sprite_width, _b_ang) + lengthdir_y(random(sprite_width), _b_ang) + lengthdir_y(0.5 * sprite_height, _b_ang + 90);
            var _lbl = instance_create(_lxax, _lxay, objParkLeaf);
            _lbl.sprite_index = sprBKroomdec1;
            _lbl.image_index = choose(0, 1, 3);
            _lbl.image_speed = 0;
            _lbl.depth = choose(4, 6);
            _lbl.image_xscale = 0.5 * sign(_lbl.image_xscale);
            _lbl.image_yscale = 0.5 * sign(_lbl.image_yscale);
            with (_lbl)
            {
                alarmSet(0, -1);
            }
        }
        repeat (60)
        {
            var _pxax = _rc_x + lengthdir_x(-0.5 * sprite_width, _b_ang) + lengthdir_x(random(sprite_width), _b_ang) + lengthdir_x(-0.5 * sprite_height, _b_ang + 90) + lengthdir_x(random(sprite_height), _b_ang + 90);
            var _pxay = _rc_y + lengthdir_y(-0.5 * sprite_width, _b_ang) + lengthdir_y(random(sprite_width), _b_ang) + lengthdir_y(-0.5 * sprite_height, _b_ang + 90) + lengthdir_y(random(sprite_height), _b_ang + 90);
            scrParticle(_pxax, _pxay, 39, 12);
            scrParticle(_pxax, _pxay, 27, 3);
            scrParticle(_pxax, _pxay, 48, 3);
        }
        if (!global.bossmode_active)
        {
            repeat (global.bossdrop_money[4])
            {
                var _mx = (x - 116) + lengthdir_x(random(292) - 72, _b_ang) + lengthdir_x(random(300) - 320, _b_ang - 90);
                var _my = y + lengthdir_y(random(292) - 72, _b_ang) + lengthdir_y(random(300) - 320, _b_ang - 90);
                scrParticle(_mx, _my, 40, 1);
                instance_create(_mx, _my - 100, objMoneh1);
            }
            repeat (global.bossdrop_splenk[4])
            {
                var _sx = (x - 116) + lengthdir_x(random(292) - 72, _b_ang) + lengthdir_x(random(300) - 320, _b_ang - 90);
                var _sy = y + lengthdir_y(random(292) - 72, _b_ang) + lengthdir_y(random(300) - 320, _b_ang - 90);
                scrParticle(_sx, _sy, 40, 1);
                instance_create(_sx, _sy - 100, objSplenkhakkerCoin1);
            }
        }
    }
    with (_imp)
    {
        dead = 2;
        if (CheckAlarm(0) <= 0)
        {
            alarmSet(0, 60);
        }
    }
    return 1;
}

function scrCoopClampBlafknoftRockScale()
{
    XSCALE = max(0, XSCALE);
    image_yscale = max(0, image_yscale);
    if (XSCALE < 1)
    {
        var _r_dir = instance_exists(objBlafknoft) ? objBlafknoft.dir : ((image_xscale < 0) ? -1 : 1);
        image_xscale = _r_dir * XSCALE;
    }
    if (XSCALE <= 0.005 || image_yscale <= 0.005)
    {
        XSCALE = 0;
        image_yscale = 0;
        image_xscale = 0;
        visible = false;
    }
    return 1;
}

function scrCoopOnBlafknoftLethalTransition()
{
    if (!instance_exists(objBlafknoft))
    {
        return 0;
    }
    with (objBlafknoft)
    {
        if (!variable_instance_exists(id, "coop_bk_dead_watch_ms") || coop_bk_dead_watch_ms <= 0)
        {
            coop_bk_dead_watch_ms = current_time;
        }
        TURN_AMMO = 0;
        prepBlaf = 0;
        alarmSet(2, -1);
        alarmSet(7, -1);
        if (M >= 9 || M == 4 || M == 4.1)
        {
            M = 0;
            UPPP = 66;
            UPPPspd = 0;
            barfspd = 0;
            d_hspeed = 0;
            d_vspeed = 0;
            d_gravity = 0;
            scrCoopSnapBlafknoftFeetCohesive(1);
            alarmSet(4, 70);
        }
        else if (M == 0 && CheckAlarm(4) <= 0 && CheckAlarm(5) <= 0 && CheckAlarm(6) <= 0)
        {
            alarmSet(4, 70);
        }
    }
    return 1;
}

function scrCoopTickSpierBlionePostBlafknoft()
{
    if (room != rm_9_13 || instance_exists(objBlafknoft))
    {
        return 0;
    }
    global.RVAR[4] = 1;
    angry = 0;
    if (move == 8)
    {
        Hp[1] = Hp[2];
        move = 0;
    }
    if (INTRO == 100 && instance_exists(objBobo))
    {
        var _sb_dx = objBobo.x - x;
        if (abs(_sb_dx) > 220)
        {
            MOVE = (_sb_dx > 0) ? 1 : -1;
            dir = MOVE;
            if (abs(_sb_dx) > 380)
            {
                x += sign(_sb_dx) * min(6, (abs(_sb_dx) - 240) * 0.08) * clamp(global.DELTA, 0.25, 2.5);
            }
        }
        else
        {
            MOVE = 0;
            dir = (_sb_dx >= 0) ? 1 : -1;
            if (alarm[11] <= 0)
            {
                alarmSet(11, 25);
            }
        }
    }
    else
    {
        MOVE = 0;
    }
    return 1;
}

function scrCoopDeferSpierBlionePostBlafknoftTalk()
{
    if (room != rm_9_13 || !instance_exists(objBobo))
    {
        return false;
    }
    var _dx = objBobo.x - x;
    if (abs(_dx) > 260)
    {
        if (!variable_instance_exists(id, "coop_sb_post_walk_f"))
        {
            coop_sb_post_walk_f = 0;
        }
        coop_sb_post_walk_f += 15;
        if (coop_sb_post_walk_f < 90)
        {
            MOVE = (_dx > 0) ? 1 : -1;
            dir = MOVE;
            alarmSet(11, 15);
            return true;
        }
        x = clamp(objBobo.x + ((_dx > 0) ? -190 : 190), 260, 1260);
        if (y < 860 && objBobo.y > 860)
        {
            y = objBobo.y;
        }
    }
    MOVE = 0;
    dir = (objBobo.x >= x) ? 1 : -1;
    return false;
}

function scrCoopTickBlafknoftImplode()
{
    if (!instance_exists(objBKrock) && CheckAlarm(0) <= 0)
    {
        alarmSet(0, 60);
    }
    if (instance_exists(objBKrock))
    {
        with (objBKrock)
        {
            XSCALE = max(0, XSCALE);
            image_yscale = max(0, image_yscale);
        }
    }
    if (variable_global_exists("coop_mode") && global.coop_mode != 0)
    {
        if (!variable_instance_exists(id, "coop_implode_start_ms") || coop_implode_start_ms <= 0)
        {
            coop_implode_start_ms = current_time;
        }
        var _el_ms = max(0, current_time - coop_implode_start_ms);
        if (instance_exists(objBKrock))
        {
            if (_el_ms < 1200)
            {
                with (objBKrock)
                {
                    AngShake2 = max(AngShake2, 2.6);
                    XSCALE = clamp(XSCALE, 0.86, 1.0);
                    image_yscale = clamp(image_yscale, 0.86, 1.0);
                }
            }
            else if (_el_ms < 2500)
            {
                var _col_t = clamp((_el_ms - 1200) / 1250, 0, 1);
                var _rem_sc = max(0, 1.0 - (_col_t * _col_t));
                with (objBKrock)
                {
                    AngShake2 = max(AngShake2, 3.2 * _rem_sc);
                    XSCALE = max(0, min(XSCALE, _rem_sc));
                    image_yscale = max(0, min(image_yscale, _rem_sc));
                    if (XSCALE <= 0.01 || image_yscale <= 0.01)
                    {
                        XSCALE = 0;
                        image_yscale = 0;
                        image_xscale = 0;
                        visible = false;
                    }
                }
            }
            else
            {
                with (objBKrock)
                {
                    XSCALE = 0;
                    image_yscale = 0;
                    image_xscale = 0;
                    visible = false;
                }
            }
        }
        if (_el_ms < 900)
        {
            global.game_speed = 0.18;
        }
        else if (_el_ms < 2600)
        {
            var _rt = clamp((_el_ms - 900) / 1700, 0, 1);
            global.game_speed = lerp(0.18, 1.0, _rt);
        }
        else
        {
            global.game_speed = 1;
            if (_el_ms >= 2800)
            {
                scrCoopBurstBlafknoftRockBeforeCleanup();
                if (instance_exists(objBKrock))
                {
                    with (objBKrock)
                    {
                        XSCALE = 0;
                        image_yscale = 0;
                        image_xscale = 0;
                        visible = false;
                    }
                }
                instance_destroy();
            }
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
    scrCoopBurstBlafknoftRockBeforeCleanup();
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
    if (!instance_exists(objDSblafknoftImplode))
    {
        global.game_speed = 1;
    }
    return 1;
}

function scrCoopOnBlafknoftRockCracked()
{
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0 || !instance_exists(objBlafknoft))
    {
        return 0;
    }
    var _bk_inst = instance_find(objBlafknoft, 0);
    if (!instance_exists(_bk_inst))
    {
        return 0;
    }
    scrCoopBossKernelOnLocalTriggered(9, _bk_inst);
    return 1;
}

function scrCoopBossDrv_Blafknoft(arg0, arg1, arg2)
{
    var op = arg0;
    var inst = arg1;
    var extra = arg2;

    switch (op)
    {
        case 1:
            if (!instance_exists(objBlafknoft))
            {
                return noone;
            }
            var bk = instance_find(objBlafknoft, 0);
            if (!instance_exists(bk))
            {
                return noone;
            }
            if (bk.INTRODUCTION || bk.STARTED || bk.DEAD || bk.M != 7.2 || bk.alarm[1] > 0 || instance_exists(objBossHP) || instance_exists(objBKrockdoor) || (global.coop_kboss_room == rm_9_13 && global.coop_kboss_phase >= 2))
            {
                return bk;
            }
            return -2;

        case 2:
            if (inst == noone || !instance_exists(inst))
            {
                return 0;
            }
            var _need_dead_timeout = false;
            with (inst)
            {
                if (DEAD)
                {
                    if (global.coop_kboss_phase == 2)
                    {
                        scrCoopBossKernelSetPhase(scrCoopGetActualRoom(), 9, 3);
                    }
                    if (!variable_instance_exists(id, "coop_bk_dead_watch_ms") || coop_bk_dead_watch_ms <= 0)
                    {
                        coop_bk_dead_watch_ms = current_time;
                    }
                    if (!variable_instance_exists(id, "coop_bk_dying_synced") || !coop_bk_dying_synced)
                    {
                        coop_bk_dying_synced = true;
                        scrCoopBossKernelSendSnapshot(true, 0, 9);
                    }
                    if (M >= 9 || M == 4 || M == 4.1)
                    {
                        scrCoopOnBlafknoftLethalTransition();
                    }
                    else if (M == 0 && CheckAlarm(4) <= 0 && CheckAlarm(5) <= 0 && CheckAlarm(6) <= 0)
                    {
                        alarmSet(4, 45);
                    }
                    else if (M == 1 && y > 860 && ((dir == 1 && x > 860) || (dir == -1 && x < 620)))
                    {
                        M = 0;
                        alarmSet(4, 20);
                    }
                    if ((current_time - coop_bk_dead_watch_ms) > 14000)
                    {
                        _need_dead_timeout = true;
                    }
                }
                else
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

                if (M == 1)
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
            }
            if (_need_dead_timeout)
            {
                scrCoopFinalizeBlafknoftVictory(true);
            }
            return 1;

        case 3:
            if (inst == noone || !instance_exists(inst))
            {
                return 0;
            }
            var _finish_sink_done = false;
            with (inst)
            {
                d_hspeed = 0;
                d_vspeed = 0;
                d_gravity = 0;
                if (variable_instance_exists(id, "coop_bk_finishing_sink") && coop_bk_finishing_sink)
                {
                    DEAD = true;
                    M = 7.1;
                    coop_bk_net_ang = 0;
                    ANGLE = 0.2 * random(10);
                    UPPP -= (global.DELTA * 4.8);
                    feetGoUnder += (global.DELTA * 1.1);
                    coop_bk_sink_ticks += global.DELTA;
                    repeat (2)
                    {
                        scrParticle((x - (0.5 * sprite_width)) + random(sprite_width), y - (44 + random(44)), 26, 1);
                        scrParticle((x - (0.5 * sprite_width)) + random(sprite_width), y - (44 + random(44)), 27, 1);
                    }
                    if (UPPP <= -185 || coop_bk_sink_ticks >= 42)
                    {
                        _finish_sink_done = true;
                    }
                }
                else if (variable_instance_exists(id, "coop_bk_net_ang"))
                {
                    var _ang_diff = angle_difference(coop_bk_net_ang, ANGLE);
                    if (abs(_ang_diff) > 75)
                    {
                        ANGLE = coop_bk_net_ang;
                    }
                    else
                    {
                        ANGLE += _ang_diff * clamp(0.45 * global.DELTA, 0.2, 0.85);
                    }
                }
                if (M != 5 && M != 5.1)
                {
                    ANGLE = ((ANGLE mod 360) + 360) mod 360;
                }
                image_angle = ANGLE;

                var _foff;
                _foff[1] = 100;
                _foff[2] = 36;
                _foff[3] = -36;
                _foff[4] = -100;
                var _has_path = instance_exists(objBKpath);
                var _base_fx = x - lengthdir_x(UPPP, ANGLE + 90);
                var _base_fy = y - lengthdir_y(UPPP, ANGLE + 90);
                var _is_special_m = (M == 5 || M == 5.1 || M == 7.1 || M == 7.2 || M == 7.3);

                if (_is_special_m)
                {
                    for (var _fi = 1; _fi <= 4; _fi += 1)
                    {
                        if (instance_exists(foot[_fi]))
                        {
                            var _ft_inst = foot[_fi];
                            if (dir == 1)
                            {
                                _ft_inst.depth = (_fi <= 2) ? (depth + 1) : (depth - 1);
                            }
                            else
                            {
                                _ft_inst.depth = (_fi <= 2) ? (depth - 1) : (depth + 1);
                            }
                            var _tx = x + _foff[_fi];
                            var _ty = y + 24;
                            var _tang = ANGLE;
                            if (M == 7.1 || M == 7.2 || M == 7.3)
                            {
                                _tx = x + _foff[_fi];
                                _ty = 936 + clamp(feetGoUnder, 0, 60);
                                _tang = 0;
                            }
                            else
                            {
                                _tx = x + lengthdir_x(_foff[_fi], ANGLE) + lengthdir_x(-54, ANGLE + 90);
                                _ty = y + lengthdir_y(_foff[_fi], ANGLE) + lengthdir_y(-54, ANGLE + 90);
                                _tang = ANGLE;
                            }
                            _ft_inst.coop_plant_valid = false;
                            _ft_inst.coop_stepping = false;
                            _ft_inst.coop_step_prog = 0;
                            if (point_distance(_ft_inst.x, _ft_inst.y, _tx, _ty) > 150)
                            {
                                _ft_inst.x = _tx;
                                _ft_inst.y = _ty;
                            }
                            else
                            {
                                _ft_inst.x = lerp(_ft_inst.x, _tx, clamp(0.48 * global.DELTA, 0.25, 0.9));
                                _ft_inst.y = lerp(_ft_inst.y, _ty, clamp(0.48 * global.DELTA, 0.25, 0.9));
                            }
                            _ft_inst.image_angle = 0;
                            _ft_inst.ANGLE = _tang;
                            _ft_inst.M = 2;
                            _ft_inst.PROG = 0;
                            if (_has_path && variable_instance_exists(_ft_inst, "TARGET") && instance_exists(_ft_inst.TARGET))
                            {
                                var _t_pp;
                                if (variable_instance_exists(_ft_inst, "coop_tpp_valid") && _ft_inst.coop_tpp_valid && point_distance(_ft_inst.x, _ft_inst.y, _ft_inst.coop_tpp_x, _ft_inst.coop_tpp_y) < 1.5)
                                {
                                    _t_pp = _ft_inst.coop_tpp_val;
                                }
                                else
                                {
                                    _t_pp = path_get_nearest_pos(objBKpath.mypath, _ft_inst.x, _ft_inst.y);
                                    _ft_inst.coop_tpp_valid = true;
                                    _ft_inst.coop_tpp_x = _ft_inst.x;
                                    _ft_inst.coop_tpp_y = _ft_inst.y;
                                    _ft_inst.coop_tpp_val = _t_pp;
                                }
                                _ft_inst.TARGET.path_position = _t_pp;
                                _ft_inst.TARGET.pOsition = _t_pp;
                                _ft_inst.TARGET.x = path_get_x(objBKpath.mypath, _t_pp);
                                _ft_inst.TARGET.y = path_get_y(objBKpath.mypath, _t_pp);
                                _ft_inst.TARGET.image_angle = _ft_inst.ANGLE;
                                _ft_inst.TARGET.SetStep = 0;
                            }
                        }
                    }
                }
                else
                {
                    var _tx_arr, _ty_arr, _tang_arr, _pp_arr, _is_air;
                    var _airborne_cnt = 0;
                    var _any_pup_stepping = false;
                    for (var _cfi_s = 1; _cfi_s <= 4; _cfi_s += 1)
                    {
                        _is_air[_cfi_s] = false;
                        if (instance_exists(foot[_cfi_s]) && variable_instance_exists(foot[_cfi_s], "coop_stepping") && foot[_cfi_s].coop_stepping)
                        {
                            _any_pup_stepping = true;
                        }
                    }
                    var _can_reuse_bk_path = (!_any_pup_stepping &&
                        variable_instance_exists(id, "coop_bk_cache_valid") && coop_bk_cache_valid &&
                        coop_bk_cache_has_path == _has_path &&
                        coop_bk_cache_m == M &&
                        point_distance(x, y, coop_bk_cache_bx, coop_bk_cache_by) < 1.5 &&
                        abs(angle_difference(ANGLE, coop_bk_cache_bang)) < 1.0 &&
                        abs(UPPP - coop_bk_cache_uppp) < 1.5);

                    var _base_pp = 0;
                    var _plen = 1;
                    var _pp_sign = 1;
                    var _ux = lengthdir_x(1, ANGLE);
                    var _uy = lengthdir_y(1, ANGLE);

                    if (_can_reuse_bk_path)
                    {
                        _base_pp = coop_bk_cache_base_pp;
                        _plen = coop_bk_cache_plen;
                        _pp_sign = coop_bk_cache_ppsign;
                    }
                    else
                    {
                        if (_has_path)
                        {
                            _base_pp = path_get_nearest_pos(objBKpath.mypath, _base_fx, _base_fy);
                            _plen = max(1, path_get_length(objBKpath.mypath));
                            var _eps_pp = 8.0 / _plen;
                            var _pm_a = (((_base_pp - _eps_pp) mod 1) + 1) mod 1;
                            var _pp_a = (((_base_pp + _eps_pp) mod 1) + 1) mod 1;
                            var _tdx = path_get_x(objBKpath.mypath, _pp_a) - path_get_x(objBKpath.mypath, _pm_a);
                            var _tdy = path_get_y(objBKpath.mypath, _pp_a) - path_get_y(objBKpath.mypath, _pm_a);
                            _pp_sign = (((_tdx * _ux) + (_tdy * _uy)) >= 0) ? 1 : -1;
                        }
                        coop_bk_cache_valid = true;
                        coop_bk_cache_has_path = _has_path;
                        coop_bk_cache_m = M;
                        coop_bk_cache_bx = x;
                        coop_bk_cache_by = y;
                        coop_bk_cache_bang = ANGLE;
                        coop_bk_cache_uppp = UPPP;
                        coop_bk_cache_base_pp = _base_pp;
                        coop_bk_cache_plen = _plen;
                        coop_bk_cache_ppsign = _pp_sign;
                    }

                    for (var _fi = 1; _fi <= 4; _fi += 1)
                    {
                        if (_can_reuse_bk_path)
                        {
                            _tx_arr[_fi] = coop_bk_cache_tx[_fi];
                            _ty_arr[_fi] = coop_bk_cache_ty[_fi];
                            _tang_arr[_fi] = coop_bk_cache_tang[_fi];
                            _pp_arr[_fi] = coop_bk_cache_pp[_fi];
                        }
                        else
                        {
                            _tx_arr[_fi] = _base_fx + (_foff[_fi] * _ux);
                            _ty_arr[_fi] = _base_fy + (_foff[_fi] * _uy);
                            _tang_arr[_fi] = ANGLE;
                            _pp_arr[_fi] = 0;
                            if (_has_path)
                            {
                                var _pp_i = (((_base_pp + ((_foff[_fi] * _pp_sign) / _plen)) mod 1) + 1) mod 1;
                                var _px1 = path_get_x(objBKpath.mypath, _pp_i);
                                var _py1 = path_get_y(objBKpath.mypath, _pp_i);
                                var _pp_or = path_get_nearest_pos(objBKpath.pathOrient, _px1, _py1);
                                var _px2 = path_get_x(objBKpath.pathOrient, _pp_or);
                                var _py2 = path_get_y(objBKpath.pathOrient, _pp_or);
                                _tx_arr[_fi] = _px1;
                                _ty_arr[_fi] = _py1;
                                _tang_arr[_fi] = 90 + point_direction(_px1, _py1, _px2, _py2);
                                _pp_arr[_fi] = _pp_i;
                            }
                            coop_bk_cache_tx[_fi] = _tx_arr[_fi];
                            coop_bk_cache_ty[_fi] = _ty_arr[_fi];
                            coop_bk_cache_tang[_fi] = _tang_arr[_fi];
                            coop_bk_cache_pp[_fi] = _pp_arr[_fi];
                        }

                        if (instance_exists(foot[_fi]))
                        {
                            var _ft_inst = foot[_fi];
                            if (dir == 1)
                            {
                                _ft_inst.depth = (_fi <= 2) ? (depth + 1) : (depth - 1);
                            }
                            else
                            {
                                _ft_inst.depth = (_fi <= 2) ? (depth - 1) : (depth + 1);
                            }

                            if (M != 1)
                            {
                                _ft_inst.coop_stepping = false;
                                _ft_inst.coop_step_prog = 0;
                                var _idle_d = variable_instance_exists(_ft_inst, "coop_plant_valid") && _ft_inst.coop_plant_valid ? point_distance(_ft_inst.coop_plant_x, _ft_inst.coop_plant_y, _tx_arr[_fi], _ty_arr[_fi]) : 9999;
                                var _idle_ad = variable_instance_exists(_ft_inst, "coop_plant_valid") && _ft_inst.coop_plant_valid ? abs(angle_difference(_ft_inst.coop_plant_ang, _tang_arr[_fi])) : 999;
                                if (!variable_instance_exists(_ft_inst, "coop_plant_valid") || !_ft_inst.coop_plant_valid || M == 7 || M == 8 || _idle_d > 170)
                                {
                                    _ft_inst.coop_plant_valid = true;
                                    _ft_inst.coop_plant_x = _tx_arr[_fi];
                                    _ft_inst.coop_plant_y = _ty_arr[_fi];
                                    _ft_inst.coop_plant_ang = _tang_arr[_fi];
                                }
                                else if (_idle_d > 22 || _idle_ad > 25)
                                {
                                    var _settle_k = clamp(0.22 * global.DELTA, 0.08, 0.65);
                                    _ft_inst.coop_plant_x = lerp(_ft_inst.coop_plant_x, _tx_arr[_fi], _settle_k);
                                    _ft_inst.coop_plant_y = lerp(_ft_inst.coop_plant_y, _ty_arr[_fi], _settle_k);
                                    _ft_inst.coop_plant_ang -= angle_difference(_ft_inst.coop_plant_ang, _tang_arr[_fi]) * _settle_k;
                                }
                                _ft_inst.x = _ft_inst.coop_plant_x;
                                _ft_inst.y = _ft_inst.coop_plant_y;
                                _ft_inst.ANGLE = _ft_inst.coop_plant_ang;
                                _ft_inst.image_angle = 0;
                                _ft_inst.M = 2;
                                _ft_inst.PROG = 0;
                            }
                            else if (!variable_instance_exists(_ft_inst, "coop_plant_valid") || !_ft_inst.coop_plant_valid || point_distance(_ft_inst.x, _ft_inst.y, _tx_arr[_fi], _ty_arr[_fi]) > 200)
                            {
                                _ft_inst.coop_plant_valid = true;
                                _ft_inst.coop_plant_x = _tx_arr[_fi];
                                _ft_inst.coop_plant_y = _ty_arr[_fi];
                                _ft_inst.coop_plant_ang = _tang_arr[_fi];
                                _ft_inst.coop_stepping = false;
                                _ft_inst.coop_step_prog = 0;
                                _ft_inst.x = _tx_arr[_fi];
                                _ft_inst.y = _ty_arr[_fi];
                                _ft_inst.ANGLE = _tang_arr[_fi];
                                _ft_inst.image_angle = 0;
                                _ft_inst.M = 2;
                                _ft_inst.PROG = 0;
                            }
                            else if (variable_instance_exists(_ft_inst, "coop_stepping") && _ft_inst.coop_stepping)
                            {
                                _ft_inst.coop_step_prog += global.DELTA * 0.075;
                                var _refresh_lx = _tx_arr[_fi] + lengthdir_x(dir * 34, _tang_arr[_fi]);
                                var _refresh_ly = _ty_arr[_fi] + lengthdir_y(dir * 34, _tang_arr[_fi]);
                                if (_has_path)
                                {
                                    var _rpp = (((_pp_arr[_fi] + ((dir * 34 * _pp_sign) / _plen)) mod 1) + 1) mod 1;
                                    _refresh_lx = path_get_x(objBKpath.mypath, _rpp);
                                    _refresh_ly = path_get_y(objBKpath.mypath, _rpp);
                                }
                                if (point_distance(_ft_inst.coop_to_x, _ft_inst.coop_to_y, _refresh_lx, _refresh_ly) > 56)
                                {
                                    _ft_inst.coop_to_x = _refresh_lx;
                                    _ft_inst.coop_to_y = _refresh_ly;
                                    if (_has_path)
                                    {
                                        var _rpo = path_get_nearest_pos(objBKpath.pathOrient, _refresh_lx, _refresh_ly);
                                        _ft_inst.coop_to_ang = 90 + point_direction(_refresh_lx, _refresh_ly, path_get_x(objBKpath.pathOrient, _rpo), path_get_y(objBKpath.pathOrient, _rpo));
                                    }
                                    else
                                    {
                                        _ft_inst.coop_to_ang = _tang_arr[_fi];
                                    }
                                }

                                if (_ft_inst.coop_step_prog >= 1)
                                {
                                    _ft_inst.coop_stepping = false;
                                    _ft_inst.coop_step_prog = 0;
                                    _ft_inst.coop_plant_x = _ft_inst.coop_to_x;
                                    _ft_inst.coop_plant_y = _ft_inst.coop_to_y;
                                    _ft_inst.coop_plant_ang = _ft_inst.coop_to_ang;
                                    _ft_inst.x = _ft_inst.coop_plant_x;
                                    _ft_inst.y = _ft_inst.coop_plant_y;
                                    _ft_inst.ANGLE = _ft_inst.coop_plant_ang;
                                    _ft_inst.image_angle = 0;
                                    _ft_inst.M = 2;
                                    _ft_inst.PROG = 0;

                                    if (_fi == 1 || _fi == 3)
                                    {
                                        coop_pup_fturn = (dir >= 0) ? 2 : 4;
                                    }
                                    else
                                    {
                                        coop_pup_fturn = (dir >= 0) ? 1 : 3;
                                    }

                                    if (!DEAD)
                                    {
                                        var _bk_rock_alive = (!instance_exists(objBKrock) || objBKrock.Hp[1] > 0);
                                        var _bk_hp_ratio = instance_exists(objBKrock) ? clamp(objBKrock.Hp[1] / max(1, objBKrock.Hp[2]), 0, 1) : 0.5;
                                        if (_bk_rock_alive)
                                        {
                                            with (_ft_inst)
                                            {
                                                scrSound(2);
                                                if (y >= (ystart - 64))
                                                {
                                                    scrParticle(x, y + 64, 26, 1);
                                                }
                                                repeat (4)
                                                {
                                                    scrParticle(x + lengthdir_x(-8 + random(16), ANGLE) + lengthdir_x(12 + random(32), ANGLE - 90), y + lengthdir_y(-8 + random(16), ANGLE) + lengthdir_y(12 + random(32), ANGLE - 90), 27, 1);
                                                }
                                                instance_create(x + lengthdir_x(-8 + random(16), ANGLE) + lengthdir_x(12 + random(32), ANGLE - 90), y + lengthdir_y(-8 + random(16), ANGLE) + lengthdir_y(12 + random(32), ANGLE - 90), objBKhurtfoot);
                                                if (y < 740)
                                                {
                                                    var _rf_cnt = clamp(round(1 + (1 - _bk_hp_ratio)), 1, 2);
                                                    repeat (_rf_cnt)
                                                    {
                                                        instance_create(x, y, objBKrockfallBlafknoft);
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                                else
                                {
                                    _airborne_cnt += 1;
                                    _is_air[_fi] = true;
                                    var _p = clamp(_ft_inst.coop_step_prog, 0, 1);
                                    var _step_dist = point_distance(_ft_inst.coop_from_x, _ft_inst.coop_from_y, _ft_inst.coop_to_x, _ft_inst.coop_to_y);
                                    var _lift_h = clamp(_step_dist * 0.65, 36, 92);
                                    var _cur_ang = _ft_inst.coop_from_ang - (angle_difference(_ft_inst.coop_from_ang, _ft_inst.coop_to_ang) * _p);
                                    var _lift = _lift_h * sin(_p * pi);
                                    _ft_inst.x = lerp(_ft_inst.coop_from_x, _ft_inst.coop_to_x, _p) + lengthdir_x(_lift, _cur_ang + 90);
                                    _ft_inst.y = lerp(_ft_inst.coop_from_y, _ft_inst.coop_to_y, _p) + lengthdir_y(_lift, _cur_ang + 90);
                                    _ft_inst.ANGLE = _cur_ang;
                                    _ft_inst.image_angle = 0;
                                    _ft_inst.M = 1;
                                    _ft_inst.PROG = _p;
                                }
                            }
                        }
                    }

                    if (M == 1)
                    {
                        if (!variable_instance_exists(id, "coop_pup_fturn") || coop_pup_fturn < 1 || coop_pup_fturn > 4)
                        {
                            coop_pup_fturn = clamp(round(FootTurn), 1, 4);
                        }
                        var _prio_ft = (_airborne_cnt == 0 && FootTurn >= 1 && FootTurn <= 4) ? clamp(round(FootTurn), 1, 4) : coop_pup_fturn;
                        var _net_vx_cur = variable_instance_exists(id, "coop_kboss_net_vx") ? coop_kboss_net_vx : 0;
                        var _net_vy_cur = variable_instance_exists(id, "coop_kboss_net_vy") ? coop_kboss_net_vy : 0;
                        var _boss_moving = (abs(_net_vx_cur) > 0.08 || abs(_net_vy_cur) > 0.08);

                        var _diag_order;
                        if (_prio_ft == 1 || _prio_ft == 3)
                        {
                            _diag_order[0] = (dir >= 0) ? 1 : 3;
                            _diag_order[1] = (dir >= 0) ? 3 : 1;
                            _diag_order[2] = (dir >= 0) ? 2 : 4;
                            _diag_order[3] = (dir >= 0) ? 4 : 2;
                        }
                        else
                        {
                            _diag_order[0] = (dir >= 0) ? 2 : 4;
                            _diag_order[1] = (dir >= 0) ? 4 : 2;
                            _diag_order[2] = (dir >= 0) ? 1 : 3;
                            _diag_order[3] = (dir >= 0) ? 3 : 1;
                        }

                        for (var _ord = 0; _ord < 4; _ord += 1)
                        {
                            var _fi = _diag_order[_ord];
                            if (instance_exists(foot[_fi]))
                            {
                                var _ft_inst = foot[_fi];
                                if (!_ft_inst.coop_stepping)
                                {
                                    var _adj_busy = ((_fi > 1 && _is_air[_fi - 1]) || (_fi < 4 && _is_air[_fi + 1]));
                                    var _drift_neutral = point_distance(_ft_inst.coop_plant_x, _ft_inst.coop_plant_y, _tx_arr[_fi], _ty_arr[_fi]);
                                    var _started_step = false;
                                    if (_airborne_cnt < 2 && !_adj_busy && (_boss_moving || _drift_neutral >= 28))
                                    {
                                        var _lx = _tx_arr[_fi] + lengthdir_x(dir * 34, _tang_arr[_fi]);
                                        var _ly = _ty_arr[_fi] + lengthdir_y(dir * 34, _tang_arr[_fi]);
                                        var _lang = _tang_arr[_fi];
                                        if (_has_path)
                                        {
                                            var _lpp = (((_pp_arr[_fi] + ((dir * 34 * _pp_sign) / _plen)) mod 1) + 1) mod 1;
                                            _lx = path_get_x(objBKpath.mypath, _lpp);
                                            _ly = path_get_y(objBKpath.mypath, _lpp);
                                            var _lpo = path_get_nearest_pos(objBKpath.pathOrient, _lx, _ly);
                                            _lang = 90 + point_direction(_lx, _ly, path_get_x(objBKpath.pathOrient, _lpo), path_get_y(objBKpath.pathOrient, _lpo));
                                        }
                                        var _stride_span = point_distance(_ft_inst.coop_plant_x, _ft_inst.coop_plant_y, _lx, _ly);
                                        var _adiff = abs(angle_difference(_ft_inst.coop_plant_ang, _lang));

                                        if (_stride_span >= 54 || _drift_neutral >= 28 || _adiff > 32)
                                        {
                                            _started_step = true;
                                            _ft_inst.coop_stepping = true;
                                            _ft_inst.coop_step_prog = 0.075;
                                            _ft_inst.coop_from_x = _ft_inst.coop_plant_x;
                                            _ft_inst.coop_from_y = _ft_inst.coop_plant_y;
                                            _ft_inst.coop_from_ang = _ft_inst.coop_plant_ang;
                                            _ft_inst.coop_to_x = _lx;
                                            _ft_inst.coop_to_y = _ly;
                                            _ft_inst.coop_to_ang = _lang;
                                            _airborne_cnt += 1;
                                            _is_air[_fi] = true;

                                            var _p0 = 0.075;
                                            var _sdist0 = point_distance(_ft_inst.coop_from_x, _ft_inst.coop_from_y, _ft_inst.coop_to_x, _ft_inst.coop_to_y);
                                            var _lifth0 = clamp(_sdist0 * 0.65, 36, 92);
                                            var _cang0 = _ft_inst.coop_from_ang - (angle_difference(_ft_inst.coop_from_ang, _ft_inst.coop_to_ang) * _p0);
                                            var _lift0 = _lifth0 * sin(_p0 * pi);
                                            _ft_inst.x = lerp(_ft_inst.coop_from_x, _ft_inst.coop_to_x, _p0) + lengthdir_x(_lift0, _cang0 + 90);
                                            _ft_inst.y = lerp(_ft_inst.coop_from_y, _ft_inst.coop_to_y, _p0) + lengthdir_y(_lift0, _cang0 + 90);
                                            _ft_inst.ANGLE = _cang0;
                                            _ft_inst.image_angle = 0;
                                            _ft_inst.M = 1;
                                            _ft_inst.PROG = _p0;
                                        }
                                    }
                                    if (!_started_step)
                                    {
                                        _ft_inst.x = _ft_inst.coop_plant_x;
                                        _ft_inst.y = _ft_inst.coop_plant_y;
                                        _ft_inst.ANGLE = _ft_inst.coop_plant_ang;
                                        _ft_inst.image_angle = 0;
                                        _ft_inst.M = 2;
                                        _ft_inst.PROG = 0;
                                    }
                                }
                            }
                        }
                    }

                    // 硬性防交叉钳制：沿身体切线 ANGLE 严格保证 proj[1] >= proj[2] + 24 >= proj[3] + 48 >= proj[4] + 72
                    if (instance_exists(foot[1]) && instance_exists(foot[2]) && instance_exists(foot[3]) && instance_exists(foot[4]))
                    {
                        var _orig_proj, _proj;
                        for (var _pki = 1; _pki <= 4; _pki += 1)
                        {
                            var _raw_p = ((foot[_pki].x - _base_fx) * _ux) + ((foot[_pki].y - _base_fy) * _uy);
                            _orig_proj[_pki] = _raw_p;
                            _proj[_pki] = clamp(_raw_p, _foff[_pki] - 46, _foff[_pki] + 46);
                        }
                        for (var _sw = 1; _sw <= 3; _sw += 1)
                        {
                            if (_proj[_sw] < (_proj[_sw + 1] + 24))
                            {
                                var _def_p = (_proj[_sw + 1] + 24) - _proj[_sw];
                                _proj[_sw] += (0.5 * _def_p);
                                _proj[_sw + 1] -= (0.5 * _def_p);
                            }
                        }
                        for (var _sw2 = 1; _sw2 <= 3; _sw2 += 1)
                        {
                            if (_proj[_sw2 + 1] > (_proj[_sw2] - 24))
                            {
                                _proj[_sw2 + 1] = _proj[_sw2] - 24;
                            }
                        }
                        for (var _ap = 1; _ap <= 4; _ap += 1)
                        {
                            var _dp = _proj[_ap] - _orig_proj[_ap];
                            if (abs(_dp) > 0.1)
                            {
                                var _f_cl = foot[_ap];
                                if (_has_path && (!_f_cl.coop_stepping))
                                {
                                    var _cpp = (((_base_pp + ((_proj[_ap] * _pp_sign) / _plen)) mod 1) + 1) mod 1;
                                    _f_cl.x = path_get_x(objBKpath.mypath, _cpp);
                                    _f_cl.y = path_get_y(objBKpath.mypath, _cpp);
                                }
                                else
                                {
                                    _f_cl.x += (_dp * _ux);
                                    _f_cl.y += (_dp * _uy);
                                }
                                _f_cl.coop_plant_x = _f_cl.x;
                                _f_cl.coop_plant_y = _f_cl.y;
                            }
                        }
                    }

                    for (var _sfi = 1; _sfi <= 4; _sfi += 1)
                    {
                        if (instance_exists(foot[_sfi]))
                        {
                            var _sft = foot[_sfi];
                            if (_sft.y > 860)
                            {
                                _sft.YBACKUP = _sft.y;
                            }
                            if (_has_path && variable_instance_exists(_sft, "TARGET") && instance_exists(_sft.TARGET))
                            {
                                var _sync_pp;
                                if (variable_instance_exists(_sft, "coop_tpp_valid") && _sft.coop_tpp_valid && point_distance(_sft.x, _sft.y, _sft.coop_tpp_x, _sft.coop_tpp_y) < 1.5)
                                {
                                    _sync_pp = _sft.coop_tpp_val;
                                }
                                else
                                {
                                    _sync_pp = path_get_nearest_pos(objBKpath.mypath, _sft.x, _sft.y);
                                    _sft.coop_tpp_valid = true;
                                    _sft.coop_tpp_x = _sft.x;
                                    _sft.coop_tpp_y = _sft.y;
                                    _sft.coop_tpp_val = _sync_pp;
                                }
                                _sft.TARGET.path_position = _sync_pp;
                                _sft.TARGET.pOsition = _sync_pp;
                                _sft.TARGET.x = path_get_x(objBKpath.mypath, _sync_pp);
                                _sft.TARGET.y = path_get_y(objBKpath.mypath, _sync_pp);
                                _sft.TARGET.image_angle = _sft.ANGLE;
                                _sft.TARGET.SetStep = 0;
                            }
                        }
                    }
                }

                if (M == 7.3 && !DEAD)
                {
                    if (!variable_instance_exists(id, "coop_dive_shark_done") || !coop_dive_shark_done)
                    {
                        coop_dive_shark_done = true;
                        if (!instance_exists(objBlafknoftSharkATK) && instance_exists(objBobo) && objBobo.DEAD == 0 && (!variable_global_exists("coop_downed") || !global.coop_downed))
                        {
                            instance_create(0, 0, objBlafknoftSharkATK);
                        }
                    }
                }
                else
                {
                    coop_dive_shark_done = false;
                }

                if (SPITOUTBOBO && (M >= 9 || M < 7 || DEAD))
                {
                    SPITOUTBOBO = false;
                    if (instance_exists(objBobo) && (!variable_global_exists("coop_downed") || !global.coop_downed))
                    {
                        objBobo.visible = true;
                        objBobo.y = y - 100;
                        objBobo.x = (dir == 1) ? (x + 120) : (x - 120);
                        with (objBobo)
                        {
                            scrBoboHurt(other.dir, 12, invincible_base);
                        }
                    }
                }
            }
            if (_finish_sink_done)
            {
                if (instance_exists(inst))
                {
                    with (inst)
                    {
                        repeat (50)
                        {
                            scrParticle((x - (0.5 * sprite_width)) + random(sprite_width), y - (44 + random(44)), 26, 1);
                        }
                    }
                }
                scrCoopFinalizeBlafknoftVictory(false);
                var _fin_rm_bk = scrCoopGetActualRoom();
                scrCoopBossKernelSetPhase(_fin_rm_bk, 9, 4);
                scrCoopBossKernelCleanupClearedHUD(_fin_rm_bk);
                scrMusicEvent(-1);
                scrMinimapUpdate();
            }
            return 1;

        case 4:
            if (inst == noone || !instance_exists(inst))
            {
                return 0;
            }
            with (inst)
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
                if (!DEAD && INTRODUCTION && !instance_exists(objBKrockdoor) && CheckAlarm(3) <= 0)
                {
                    alarmSet(3, 120);
                }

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
                    TURN_AMMO = 0;
                    if (M == 7.2 || M == 7.3)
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
                        if (instance_exists(foot[FootTurn]))
                        {
                            foot[FootTurn].M = 0;
                        }
                    }
                }
                else if (M == 5 || M == 5.1)
                {
                    d_gravity = 0.5;
                    var _tk_vy = variable_instance_exists(id, "coop_kboss_net_vy") ? coop_kboss_net_vy : 4;
                    if (M == 5)
                    {
                        d_vspeed = max(_tk_vy, 4);
                    }
                    else
                    {
                        d_gravity = 0;
                        d_vspeed = -1;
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
                    else if (M == 7.2 && (INTRODUCTION || (instance_exists(objBKrock) && objBKrock.image_index > 0)) && CheckAlarm(1) <= 0)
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
                        if (instance_exists(foot[FootTurn]))
                        {
                            foot[FootTurn].M = 0;
                        }
                    }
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
                var _bk_dead = (variable_instance_exists(id, "DEAD") && DEAD);
                var _ff = global.coop_kboss_io_flags;
                if (variable_instance_exists(id, "INTRODUCTION") && INTRODUCTION) { _ff = _ff | 1; }
                if (variable_instance_exists(id, "STARTED") && STARTED) { _ff = _ff | 2; }
                if (_bk_dead) { _ff = _ff | 4; }
                if (variable_instance_exists(id, "readyforEND") && readyforEND) { _ff = _ff | 8; }
                if (variable_instance_exists(id, "ANGRY") && ANGRY) { _ff = _ff | 16; }
                if (instance_exists(objBKrockdoor)) { _ff = _ff | 32; }
                if (variable_instance_exists(id, "prepBlaf") && prepBlaf > 0) { _ff = _ff | 64; }
                var _bk_ft = variable_instance_exists(id, "FootTurn") ? FootTurn : 1;
                _ff = _ff | ((clamp(round(_bk_ft), 1, 4) & 7) << 8);
                global.coop_kboss_io_flags = _ff;

                if (instance_exists(objBKrock))
                {
                    global.coop_kboss_io_hp1 = objBKrock.Hp[1];
                    global.coop_kboss_io_hp2 = objBKrock.Hp[2];
                    global.coop_kboss_io_img = objBKrock.image_index;
                }
                else if (_bk_dead)
                {
                    global.coop_kboss_io_hp1 = 0;
                    global.coop_kboss_io_hp2 = 150;
                    global.coop_kboss_io_img = 4;
                }
                var _dhx = variable_instance_exists(id, "d_hspeed") ? d_hspeed : 0;
                var _dvy = variable_instance_exists(id, "d_vspeed") ? d_vspeed : 0;
                global.coop_kboss_io_vx = (_dhx != 0) ? _dhx : (x - xprevious);
                global.coop_kboss_io_vy = (_dvy != 0) ? _dvy : (y - yprevious);
                global.coop_kboss_io_sub = variable_instance_exists(id, "img") ? (clamp(round(img[1]), 0, 9) + (clamp(round(img[2]), 0, 9) * 10)) : 0;
                global.coop_kboss_io_ang = variable_instance_exists(id, "ANGLE") ? ANGLE : 0;
                global.coop_kboss_io_dir = (variable_instance_exists(id, "dir") && dir < 0) ? -1 : 1;
                global.coop_kboss_io_bp1 = variable_instance_exists(id, "M") ? M : 7.2;
                global.coop_kboss_io_bp2 = variable_instance_exists(id, "UPPP") ? UPPP : 0;
                global.coop_kboss_io_bp3 = variable_instance_exists(id, "mouthAng1") ? mouthAng1 : 0;
                global.coop_kboss_io_bp4 = variable_instance_exists(id, "mouthAng2") ? mouthAng2 : 0;
                global.coop_kboss_io_bp5 = variable_instance_exists(id, "UPPPspd") ? UPPPspd : 0;
                global.coop_kboss_io_bp6 = variable_instance_exists(id, "feetGoUnder") ? feetGoUnder : 0;
            }
            return 1;

        case 6:
            var can_spawn = (extra != 0);
            var form_flags = global.coop_kboss_io_flags;
            var r_hp1 = global.coop_kboss_io_hp1;
            var r_hp2 = global.coop_kboss_io_hp2;
            var r_ang = global.coop_kboss_io_ang;
            var r_img_idx = global.coop_kboss_io_img;
            var r_sub_img = global.coop_kboss_io_sub;
            var r_dir = global.coop_kboss_io_dir;
            var bk_dead_pre = ((form_flags & 4) != 0);

            if (can_spawn && !instance_exists(objBlafknoft) && (r_hp1 > 0 || !bk_dead_pre))
            {
                global.coop_force_spawning_boss = true;
                inst = instance_create(759, 912, objBlafknoft);
                global.coop_force_spawning_boss = false;
            }
            if (inst == noone || !instance_exists(inst))
            {
                if (!instance_exists(objBlafknoft))
                {
                    return noone;
                }
                inst = instance_find(objBlafknoft, 0);
            }

            if ((variable_instance_exists(inst, "coop_bk_finishing_sink") && inst.coop_bk_finishing_sink) || (inst.DEAD && !bk_dead_pre))
            {
                return inst;
            }

            with (inst)
            {
                var first_pkt = (!variable_instance_exists(id, "coop_bk_snap_inited") || !coop_bk_snap_inited);
                coop_bk_snap_inited = true;

                if (global.coop_kboss_io_spr >= 0)
                {
                    sprite_index = global.coop_kboss_io_spr;
                }
                image_xscale = global.coop_kboss_io_xs;
                image_yscale = global.coop_kboss_io_ys;
                image_blend = global.coop_kboss_io_blend;
                image_alpha = global.coop_kboss_io_alpha;

                var bk_intro = ((form_flags & 1) != 0);
                var bk_started = ((form_flags & 2) != 0);
                var bk_dead = (((form_flags & 4) != 0) || DEAD);
                var bk_ready_end = ((form_flags & 8) != 0);
                var bk_angry = ((form_flags & 16) != 0);
                var bk_door = ((form_flags & 32) != 0);
                var bk_prep = ((form_flags & 64) != 0);
                var bk_fturn = (form_flags >> 8) & 7;

                var prev_m = M;
                var was_dead = DEAD;
                coop_bk_net_ang = r_ang;
                if (first_pkt || abs(angle_difference(r_ang, ANGLE)) > 75)
                {
                    ANGLE = r_ang;
                    image_angle = r_ang;
                }
                dir = (r_dir < 0) ? -1 : 1;
                var packed_bk_img = round(r_sub_img);
                img[1] = clamp(packed_bk_img mod 10, 0, 3);
                img[2] = clamp(packed_bk_img div 10, 0, 4);
                var _rx_bkm = scrCoopSnapBlafknoftMode(global.coop_kboss_io_bp1);
                M = (_rx_bkm == -999) ? 1 : _rx_bkm;
                UPPP = global.coop_kboss_io_bp2;
                mouthAng1 = global.coop_kboss_io_bp3;
                mouthAng2 = global.coop_kboss_io_bp4;
                UPPPspd = global.coop_kboss_io_bp5;
                feetGoUnder = global.coop_kboss_io_bp6;
                STARTED = bk_started;
                readyforEND = bk_ready_end;
                ANGRY = bk_angry ? 1 : 0;
                prepBlaf = bk_prep ? max(prepBlaf, 2) : 0;
                if (bk_fturn >= 1 && bk_fturn <= 4)
                {
                    FootTurn = bk_fturn;
                }
                d_hspeed = 0;
                d_vspeed = 0;
                d_gravity = 0;

                if (!bk_dead && !instance_exists(objBKrock))
                {
                    instance_create(x, y, objBKrock);
                }
                if (instance_exists(objBKrock))
                {
                    with (objBKrock)
                    {
                        if (r_hp2 > 0)
                        {
                            Hp[2] = r_hp2;
                        }
                        if (bk_dead)
                        {
                            Hp[1] = 0;
                            image_index = 4;
                        }
                        else if (Hp[1] > 0 || r_hp1 <= 0)
                        {
                            Hp[1] = max(0, r_hp1);
                            image_index = clamp(round(r_img_idx), 0, 4);
                        }
                    }
                }
                HPdown01 = (r_hp2 > 0) ? clamp(1 - (max(0, r_hp1) / r_hp2), 0, 1) : 0;

                if (bk_intro && !bk_dead)
                {
                    if (!INTRODUCTION)
                    {
                        INTRODUCTION = true;
                        scrMusic(764, false);
                    }
                    scrCoopEnsureBlafknoftBossHP(r_hp1, r_hp2);
                    if (!instance_exists(objBossCameraV2) && instance_exists(objCamera))
                    {
                        scrBossCameraCreate();
                    }
                    if (first_pkt && instance_exists(objBKpath))
                    {
                        var _init_pp = path_get_nearest_pos(objBKpath.mypath, x, y);
                        objBKpath.x = path_get_x(objBKpath.mypath, _init_pp);
                        objBKpath.y = path_get_y(objBKpath.mypath, _init_pp);
                        for (var _fpi = 1; _fpi <= 4; _fpi += 1)
                        {
                            if (instance_exists(foot[_fpi]) && variable_instance_exists(foot[_fpi], "TARGET") && instance_exists(foot[_fpi].TARGET))
                            {
                                foot[_fpi].TARGET.path_position = _init_pp;
                            }
                        }
                    }
                }
                else if (instance_exists(objBossHP) && instance_exists(objBKrock))
                {
                    with (objBKrock)
                    {
                        if (r_hp2 > 0) { Hp[2] = r_hp2; }
                        Hp[1] = bk_dead ? 0 : max(0, r_hp1);
                        scrBossHPupdate();
                    }
                }

                if (bk_door && !bk_dead && !instance_exists(objBKrockdoor))
                {
                    instance_create(1360, 544, objBKrockdoor);
                }

                if (prev_m >= 5 && prev_m < 6 && M >= 9 && !bk_dead)
                {
                    var _slam_it = instance_create(x, y + 60, objBKhurtfoot);
                    _slam_it.image_xscale = 50;
                    _slam_it.image_yscale = 20;
                    scrSound(1);
                    scrShakeScreen(4);
                }

                if (bk_dead && !was_dead)
                {
                    DEAD = true;
                    INTRODUCTION = true;
                    scrCoopTriggerBlafknoftImplodeLoot();
                }
                else
                {
                    DEAD = bk_dead;
                }
            }
            return instance_exists(inst) ? inst : noone;

        case 8:
            var tr_hp1 = global.coop_kboss_io_hp1;
            var tr_hp2 = global.coop_kboss_io_hp2;
            if (!instance_exists(objBlafknoft) && tr_hp1 > 0)
            {
                global.coop_force_spawning_boss = true;
                instance_create(759, 912, objBlafknoft);
                global.coop_force_spawning_boss = false;
            }
            if (instance_exists(objBlafknoft))
            {
                with (objBlafknoft)
                {
                    if (!INTRODUCTION)
                    {
                        INTRODUCTION = true;
                        scrMusic(764, false);
                    }
                    if (M == 7.2)
                    {
                        M = 8;
                        UPPPspd = 20;
                    }
                    if (!instance_exists(objBKrock))
                    {
                        instance_create(x, y, objBKrock);
                    }
                }
                scrCoopEnsureBlafknoftBossHP(tr_hp1, tr_hp2);
                if (!instance_exists(objBossCameraV2) && instance_exists(objCamera))
                {
                    scrBossCameraCreate();
                }
            }
            return 1;

        case 9:
            global.boss[4] = 1;
            global.RVAR[4] = true;
            scrCoopBossKernelSlideOutBossHP();
            if (instance_exists(objBlafknoft))
            {
                var _bk_rx9 = instance_find(objBlafknoft, 0);
                scrCoopTriggerBlafknoftImplodeLoot();
                if (instance_exists(_bk_rx9) && !(_bk_rx9.M == 7.1 && _bk_rx9.UPPP <= -165))
                {
                    with (_bk_rx9)
                    {
                        DEAD = true;
                        coop_bk_finishing_sink = true;
                        coop_bk_sink_ticks = 0;
                        M = 7.1;
                        ANGLE = 0;
                        UPPP = min(UPPP, -20);
                        UPPPspd = -4.8;
                        if (feetGoUnder < 0)
                        {
                            feetGoUnder = 0;
                        }
                    }
                    return 3;
                }
            }
            scrCoopFinalizeBlafknoftVictory(false);
            return 4;

        case 10:
            var hit_rock = (extra != noone && instance_exists(extra)) ? extra : (instance_exists(objBKrock) ? instance_find(objBKrock, 0) : noone);
            if (hit_rock == noone || !instance_exists(hit_rock))
            {
                return 1;
            }
            if (instance_exists(objBlafknoft) && objBlafknoft.DEAD)
            {
                return 1;
            }
            var rm_id = global.coop_kboss_io_rm;
            var sender_pid = global.coop_kboss_io_sender;
            var dmg_val = global.coop_kboss_io_dmg;
            var post_hp1 = global.coop_kboss_io_hp1;
            var post_hp2 = global.coop_kboss_io_hp2;
            var hx = global.coop_kboss_io_hx;
            var hy = global.coop_kboss_io_hy;
            var hcol = global.coop_kboss_io_hcol;

            var dummy = scrCoopEnsureAtkDummy();
            if (dummy == noone || !instance_exists(dummy))
            {
                scrCoopParkAtkDummy();
                return 1;
            }
            dummy.coop_is_remote = true;
            dummy.coop_is_dummy = true;
            dummy.x = hx;
            dummy.y = hy;
            dummy.image_blend = hcol;
            dummy.dmg = dmg_val;
            dummy.hspeed = (hit_rock.x >= hx) ? 2 : -2;

            scrParticle(hx, hy, 39, 3 + round(random(5)));
            instance_create(hx, hy, objBKrockBreak);

            if (scrCoopAmIBossAuthority(rm_id))
            {
                with (hit_rock)
                {
                    if (post_hp2 > Hp[2])
                    {
                        Hp[2] = post_hp2;
                    }
                    scrEnemyGotHit(id, dummy, 1, hx, hy, dmg_val, true);
                }
                scrCoopParkAtkDummy();
                if (instance_exists(hit_rock))
                {
                    with (hit_rock)
                    {
                        scrBKhpDown();
                        if (instance_exists(objBossHP))
                        {
                            scrBossHPupdate();
                        }
                    }
                    scrCoopBossKernelSendHpSync(9);
                }
            }
            else
            {
                var auth_pid_cur = scrCoopBossKernelTryGetAuthorityPid(rm_id);
                var pup_target_hp1 = (sender_pid == auth_pid_cur) ? max(1, post_hp1) : max(1, hit_rock.Hp[1] - max(0, dmg_val));
                with (hit_rock)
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
                        image_index = clamp(round((1 - (Hp[1] / max(1, Hp[2]))) * 4), 0, 4);
                        AngShake2 = 2;
                        if (instance_exists(objBossHP))
                        {
                            scrBossHPupdate();
                        }
                    }
                }
                scrCoopParkAtkDummy();
            }
            return 1;

        case 11:
            var auth_hp1 = global.coop_kboss_io_hp1;
            var auth_hp2 = global.coop_kboss_io_hp2;
            var _bk11_dead = (instance_exists(objBlafknoft) && objBlafknoft.DEAD);
            if (!instance_exists(objBKrock) && instance_exists(objBlafknoft) && !_bk11_dead && auth_hp1 > 0)
            {
                with (objBlafknoft)
                {
                    instance_create(x, y, objBKrock);
                }
            }
            if (instance_exists(objBKrock))
            {
                var bkr_hp = instance_find(objBKrock, 0);
                var eff_hp2 = (auth_hp2 > 0) ? auth_hp2 : max(1, bkr_hp.Hp[2]);
                var safe_hp1 = _bk11_dead ? 0 : max(1, auth_hp1);
                global.coop_kboss_io_hp1 = safe_hp1;
                bkr_hp.image_index = clamp(round((1 - (max(0, auth_hp1) / eff_hp2)) * 4), 0, 4);
                if (!instance_exists(objBossHP) && auth_hp1 > 0 && instance_exists(objBlafknoft) && objBlafknoft.INTRODUCTION && !_bk11_dead)
                {
                    scrCoopEnsureBlafknoftBossHP(safe_hp1, auth_hp2);
                }
                return bkr_hp;
            }
            return noone;

        case 12:
            if (instance_exists(objDSblafknoftImplode)) { with (objDSblafknoftImplode) { instance_destroy(); } }
            if (instance_exists(objBlafknoftSharkATK)) { with (objBlafknoftSharkATK) { instance_destroy(); } }
            if (instance_exists(objBKbigRock)) { with (objBKbigRock) { instance_destroy(); } }
            if (instance_exists(objBlafknoftWave)) { with (objBlafknoftWave) { instance_destroy(); } }
            if (instance_exists(objBKrockfall)) { with (objBKrockfall) { instance_destroy(); } }
            if (instance_exists(objBKrock)) { with (objBKrock) { instance_destroy(); } }
            if (instance_exists(objBlafknoft)) { with (objBlafknoft) { instance_destroy(); } }
            if (instance_exists(objBKpath)) { with (objBKpath) { instance_destroy(); } }
            if (instance_exists(objLightMaskBlafknoft)) { with (objLightMaskBlafknoft) { instance_destroy(); } }
            return 1;

        case 13:
            if (!instance_exists(objBlafknoft))
            {
                return "";
            }
            if (instance_exists(objBlafknoftSharkATK))
            {
                with (objBlafknoftSharkATK) { instance_destroy(); }
            }
            var _bk_already_dead = false;
            with (objBlafknoft)
            {
                _bk_already_dead = DEAD;
                INTRODUCTION = true;
                if (SPITOUTBOBO && instance_exists(objBobo))
                {
                    SPITOUTBOBO = false;
                    objBobo.visible = true;
                    objBobo.y = min(y - 80, 760);
                }
                if (M >= 7)
                {
                    M = 0;
                    y = min(y, 912);
                    UPPP = 66;
                    UPPPspd = 0;
                    barfspd = 0;
                    scrCoopSnapBlafknoftFeetCohesive(1);
                }
                if (!instance_exists(objBKrock))
                {
                    instance_create(x, y, objBKrock);
                }
            }
            if (!_bk_already_dead && instance_exists(objBKrock))
            {
                with (objBKrock)
                {
                    Hp[1] = 0;
                    scrBKhpDown();
                }
            }
            if (instance_exists(objBlafknoft) && !objBlafknoft.DEAD)
            {
                objBlafknoft.DEAD = true;
                scrCoopTriggerBlafknoftImplodeLoot();
                scrCoopOnBlafknoftLethalTransition();
                scrCoopBossKernelSendSnapshot(true, 0, 9);
            }
            return "objBlafknoft(巨岩怪)";

        default:
            return 0;
    }
}

// ----------------------------------------------------------------------------
// bkind = 10: Murk (rm_8_205, main_obj = objMurk, hp_obj = objMurkMask, boss_id = 8)
// ----------------------------------------------------------------------------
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

    var _is_mk_auth = scrCoopAmIBossAuthority(scrCoopGetActualRoom());
    with (mk_inst)
    {
        coop_murk_intro_done = true;
        LIVE = true;
        DEAD = false;
        alarmSet(11, -1);
        if (M == -1)
        {
            M = -0.1;
            stretchmouthPlus = _is_mk_auth ? 3 : 0;
            stretchmouth = max(stretchmouth, 10);
            atk = -1;
            warmup = false;
        }
        if (!_is_mk_auth)
        {
            stretchmouthPlus = 0;
            pot_vsp = 0;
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

function scrCoopClampDorstStoreInShop()
{
    if (!instance_exists(objDorstStore))
    {
        return 0;
    }
    with (objDorstStore)
    {
        if (move == 6 || y < 300)
        {
            move = 0;
            if (variable_instance_exists(id, "tubespd"))
            {
                tubespd = 0;
            }
            x = xstart;
            y = ystart;
            vsp = 0;
            fhsp = 0;
            fvsp = 0;
            MOVE = 1;
            dir = 1;
        }
        else if (RandomMovement)
        {
            if (x < 228)
            {
                x = 230;
                MOVE = 1;
                dir = 1;
                if (fhsp < 0)
                {
                    fhsp = 0;
                }
            }
            else if (x > 520)
            {
                x = 518;
                MOVE = -1;
                dir = -1;
                if (fhsp > 0)
                {
                    fhsp = 0;
                }
            }
        }
    }
    return 1;
}

function scrCoopResetDorstStorePostFight()
{
    if (!instance_exists(objDorstStore))
    {
        return 0;
    }
    with (objDorstStore)
    {
        RandomMovement = false;
        scrNPCemotion(0);
        if (move == 6 || y < 300 || x < 140 || x > 560)
        {
            if (variable_instance_exists(id, "tubespd"))
            {
                tubespd = 0;
            }
            vsp = 0;
            fhsp = 0;
            fvsp = 0;
            wspeed = 0;
            x = xstart;
            y = ystart;
            move = 0;
            free = 0;
        }
    }
    return 1;
}

function scrCoopLockDeadMurkMotion()
{
    stretchmouthPlus = 0;
    pot_vsp = 0;
    if (variable_instance_exists(id, "hurtforce"))
    {
        hurtforce = 0;
    }
    wiggle_w = 0;
    wiggle = 0;
    headang = 0;
    down = min(maxdown, down);
    if (!LIVE || (down >= maxdown && stretchmouth < 1))
    {
        LIVE = false;
        down = maxdown;
        stretchmouth = 0;
        pot_y = 0;
        heath = 0;
    }
    return 1;
}

function scrCoopTriggerMurkDefeat()
{
    global.boss[8] = 1;
    var _prev_rbk_mk = (variable_global_exists("coop_handling_remote_bosskill") && global.coop_handling_remote_bosskill);
    var _prev_rem_mk = (variable_global_exists("coop_applying_remote_dmg") && global.coop_applying_remote_dmg);
    global.coop_handling_remote_bosskill = true;
    global.coop_applying_remote_dmg = true;
    if (instance_exists(objMurkMask))
    {
        with (objMurkMask)
        {
            Hp[1] = 0;
            scrEnemyDie();
        }
    }
    global.coop_applying_remote_dmg = _prev_rem_mk;
    global.coop_handling_remote_bosskill = _prev_rbk_mk;

    if (instance_exists(objMurk))
    {
        with (objMurk)
        {
            DEAD = true;
            M = 0;
            eyes = 2;
            warmup = false;
            stretchmouthPlus = 0;
            if (variable_instance_exists(id, "hurtforce"))
            {
                hurtforce = 0;
            }
            wiggle_w = 0;
            pot_vsp = 0;
            if (pot_y < 0)
            {
                pot_y = 0;
            }
            alarmSet(5, -1);
            alarmSet(11, -1);
        }
    }
    scrCoopResetDorstStorePostFight();
    if (instance_exists(objHeathCloud))
    {
        with (objHeathCloud)
        {
            quick_die = true;
        }
    }
    return 1;
}

function scrCoopBossDrv_Murk(arg0, arg1, arg2)
{
    var op = arg0;
    var inst = arg1;
    var extra = arg2;

    switch (op)
    {
        case 1:
            if (!instance_exists(objMurk))
            {
                return noone;
            }
            var mk = instance_find(objMurk, 0);
            if (!instance_exists(mk) || mk.DEAD)
            {
                return noone;
            }
            if (!mk.LIVE && (!variable_global_exists("bossmode_active") || !global.bossmode_active) && variable_global_exists("boss") && global.boss[8])
            {
                return -2;
            }
            return mk;

        case 2:
            if (inst != noone && instance_exists(inst))
            {
                if (inst.LIVE && !inst.DEAD)
                {
                    scrCoopClampDorstStoreInShop();
                }
                else if (inst.DEAD)
                {
                    if (!variable_instance_exists(inst, "coop_murk_dorst_reset") || !inst.coop_murk_dorst_reset)
                    {
                        inst.coop_murk_dorst_reset = true;
                        scrCoopResetDorstStorePostFight();
                    }
                    if (global.coop_kboss_phase == 2)
                    {
                        scrCoopBossKernelSetPhase(scrCoopGetActualRoom(), 10, 3);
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
                if (LIVE && !DEAD)
                {
                    scrCoopClampDorstStoreInShop();
                    if (instance_exists(objMurkMask))
                    {
                        var _mm_ext = stretchmouth + (maxdown - down);
                        with (objMurkMask)
                        {
                            x = other.x - 26;
                            y = other.y - _mm_ext;
                            image_yscale = 0.0625 * _mm_ext;
                            image_xscale = 3.5;
                            if (image_yscale <= 0)
                            {
                                mask_index = sprNothing;
                                visible = false;
                            }
                            else
                            {
                                visible = true;
                                mask_index = sprite_index;
                            }
                        }
                    }

                    Xflame = x;
                    Yflame = y + 31;
                    scrMiniFlameStep(x, y + 32);
                    if (warmup && instance_number(objHeathCloud) < 20 && scrUpdate60())
                    {
                        if (!random(max(1, 11 - (10 * heath))))
                        {
                            var _mhc = instance_create((x - 50) + random(100), y, objHeathCloud);
                            with (_mhc) { deltamove_unconvert(); }
                            _mhc.hspeed = -random(3);
                            _mhc.vspeed = random(-2);
                            with (_mhc) { deltamove_convert(); }
                        }
                    }
                    if (instance_exists(objBobo) && objBobo.DEAD == 0 && (!variable_global_exists("coop_downed") || !global.coop_downed))
                    {
                        var _mbdist = point_distance(x, y, objBobo.x, objBobo.y);
                        var _mbscl = max(0, 0.01 * (100 - _mbdist));
                        flame_base_scale = 0.5 + (0.8 * _mbscl);
                        if (warmup && _mbdist < 100)
                        {
                            objBobo.heath = min(1, objBobo.heath + (global.DELTA * heath * 0.01 * (100 - _mbdist)));
                        }
                        if (objBobo.x < 32)
                        {
                            objBobo.wspeed = 2.5;
                            if (objBobo.fhsp < 0)
                            {
                                objBobo.fhsp = 0;
                            }
                            if (instance_exists(objDorstStore))
                            {
                                with (objDorstStore)
                                {
                                    if (!scrAmITalkingSmall())
                                    {
                                        if (!free) { scrNPCemotion(1); }
                                        scrCreateDialogueBGsmall("Dorst", "murk_escape", id);
                                    }
                                }
                            }
                        }
                        if (objBobo.x > (x - 24))
                        {
                            objBobo.heath = min(1, objBobo.heath + (global.DELTA * 0.05));
                            if (objBobo.heath > 0.5 && !irandom(10) && scrUpdate60())
                            {
                                scrCreateExplosionMini(objBobo.x, objBobo.y, 0.4 + random(0.2), choose(255, 65535, 4235519), 0);
                                scrParticle(objBobo.x, objBobo.y, 48, 5);
                                with (objBobo)
                                {
                                    scrBoboHurt();
                                    heath = 1;
                                }
                            }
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
                if (CheckAlarm(0) <= 0) { alarmSet(0, 8); }
                if (CheckAlarm(10) <= 0) { alarmSet(10, 80); }
                if (!LIVE && !DEAD)
                {
                    if (CheckAlarm(11) <= 0)
                    {
                        alarmSet(11, 60);
                    }
                }
                else if (LIVE && !DEAD)
                {
                    if (!instance_exists(objMurkMask))
                    {
                        scrCoopWakeUpMurkBoss(global.coop_kboss_hp1, global.coop_kboss_hp2);
                    }
                    if (instance_exists(objMurkMask))
                    {
                        mask = instance_find(objMurkMask, 0);
                    }
                    if (M == -1)
                    {
                        if (CheckAlarm(5) <= 0)
                        {
                            alarmSet(5, max(45, steamduration));
                        }
                    }
                    else if (M == 0)
                    {
                        if (CheckAlarm(5) <= 0)
                        {
                            alarmSet(5, max(45, idleduration));
                        }
                    }
                    else if (M == 1)
                    {
                        if (bullet_pattern != 0 && bullet_pattern != 1)
                        {
                            bullet_pattern = choose(0, 1);
                            bullet_prog = 0;
                            bullet_prog2 = 0;
                        }
                        if (CheckAlarm(5) <= 0)
                        {
                            alarmSet(5, max(60, round(shootduration * 0.5)));
                        }
                    }
                    else if (M != -0.1 && M != 0.1 && M != 2)
                    {
                        M = -0.1;
                        atk = 1;
                        stretchmouthPlus = 3;
                    }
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
                var _mk_dead = (variable_instance_exists(id, "DEAD") && DEAD);
                var _ff = global.coop_kboss_io_flags;
                if (variable_instance_exists(id, "LIVE") && LIVE) { _ff = _ff | 1; }
                if (_mk_dead) { _ff = _ff | 2; }
                if (variable_instance_exists(id, "warmup") && warmup) { _ff = _ff | 4; }
                global.coop_kboss_io_flags = _ff;

                if (instance_exists(objMurkMask))
                {
                    global.coop_kboss_io_hp1 = objMurkMask.Hp[1];
                    global.coop_kboss_io_hp2 = objMurkMask.Hp[2];
                }
                else if (_mk_dead)
                {
                    global.coop_kboss_io_hp1 = 0;
                    global.coop_kboss_io_hp2 = 60;
                }
                var _mk_vx = (variable_instance_exists(id, "d_hspeed") && d_hspeed != 0) ? d_hspeed : hspeed;
                var _mk_vy = (variable_instance_exists(id, "d_vspeed") && d_vspeed != 0) ? d_vspeed : vspeed;
                global.coop_kboss_io_vx = (_mk_vx != 0) ? _mk_vx : (x - xprevious);
                global.coop_kboss_io_vy = (_mk_vy != 0) ? _mk_vy : (y - yprevious);
                var _mk_img = variable_instance_exists(id, "img") ? img : 0;
                var _mk_eyes = variable_instance_exists(id, "eyes") ? eyes : 0;
                global.coop_kboss_io_sub = clamp(round(_mk_img), 0, 9) + (clamp(round(_mk_eyes), 0, 9) * 10);
                global.coop_kboss_io_bp1 = variable_instance_exists(id, "M") ? M : -1;
                global.coop_kboss_io_bp2 = variable_instance_exists(id, "down") ? down : 53;
                global.coop_kboss_io_bp3 = variable_instance_exists(id, "stretchmouth") ? stretchmouth : 0;
                global.coop_kboss_io_bp4 = variable_instance_exists(id, "pot_y") ? pot_y : 0;
                global.coop_kboss_io_bp5 = variable_instance_exists(id, "heath") ? heath : 0;
                global.coop_kboss_io_bp6 = variable_instance_exists(id, "wiggle_a") ? wiggle_a : 0;
            }
            return 1;

        case 6:
            var can_spawn = (extra != 0);
            var rx = global.coop_kboss_io_x;
            var ry = global.coop_kboss_io_y;
            var r_hp1 = global.coop_kboss_io_hp1;
            var r_hp2 = global.coop_kboss_io_hp2;
            var form_flags = global.coop_kboss_io_flags;

            var mk_dead_flag = ((form_flags & 2) != 0);
            var _story_mk_cleared = ((!variable_global_exists("bossmode_active") || !global.bossmode_active) && variable_global_exists("boss") && global.boss[8]);
            var _local_mk_dead = (_story_mk_cleared ||
                (variable_global_exists("coop_kboss_room") && global.coop_kboss_room == rm_8_205 && variable_global_exists("coop_kboss_phase") && global.coop_kboss_phase >= 3) ||
                (inst != noone && instance_exists(inst) && inst.DEAD));
            if (_local_mk_dead && !mk_dead_flag)
            {
                return (inst != noone && instance_exists(inst)) ? inst : noone;
            }

            if (can_spawn && !instance_exists(objMurk) && r_hp1 > 0 && !_local_mk_dead)
            {
                global.coop_force_spawning_boss = true;
                inst = instance_create(rx, ry, objMurk);
                global.coop_force_spawning_boss = false;
            }
            if (inst == noone || !instance_exists(inst))
            {
                if (!instance_exists(objMurk))
                {
                    return noone;
                }
                inst = instance_find(objMurk, 0);
            }
            if (inst.DEAD)
            {
                return inst;
            }

            with (inst)
            {
                if (global.coop_kboss_io_spr >= 0)
                {
                    sprite_index = global.coop_kboss_io_spr;
                }
                image_xscale = global.coop_kboss_io_xs;
                image_yscale = global.coop_kboss_io_ys;
                image_angle = global.coop_kboss_io_ang;
                image_blend = global.coop_kboss_io_blend;
                image_alpha = global.coop_kboss_io_alpha;

                var mk_live = ((form_flags & 1) != 0);
                var mk_dead = ((form_flags & 2) != 0);
                var mk_warm = ((form_flags & 4) != 0);
                var _need_murk_wake = (!LIVE || !variable_instance_exists(id, "coop_murk_intro_done") || !coop_murk_intro_done || !instance_exists(objMurkMask));
                var packed_mk = round(global.coop_kboss_io_sub);
                img = clamp(packed_mk mod 10, 0, 3);
                eyes = clamp(packed_mk div 10, 0, 3);
                LIVE = mk_live;
                DEAD = mk_dead;
                warmup = mk_warm;
                M = global.coop_kboss_io_bp1;
                down = global.coop_kboss_io_bp2;
                stretchmouth = global.coop_kboss_io_bp3;
                pot_y = global.coop_kboss_io_bp4;
                heath = global.coop_kboss_io_bp5;
                wiggle_a = global.coop_kboss_io_bp6;
                wiggle_w = (M == 1) ? (stretchmouth * 0.1) : 0;
                wiggle = lengthdir_x(wiggle_w, wiggle_a);
                headang = lengthdir_x(stretchmouth * -0.15, wiggle_a);

                if (mk_live && !mk_dead)
                {
                    if (_need_murk_wake)
                    {
                        scrCoopWakeUpMurkBoss(r_hp1, r_hp2);
                    }
                    else if (!instance_exists(objBossHP) && instance_exists(objMurkMask) && r_hp1 > 0)
                    {
                        scrCoopEnsureBossHPForInstance(instance_find(objMurkMask, 0), r_hp1, r_hp2, "murk_snap_hp");
                    }
                    if (instance_exists(objMurkMask))
                    {
                        var _mm_ext_s = stretchmouth + (maxdown - down);
                        with (objMurkMask)
                        {
                            if (r_hp2 > 0) { Hp[2] = r_hp2; }
                            if (r_hp1 > 0 || Hp[1] <= 0) { Hp[1] = max(0, r_hp1); }
                            x = other.x - 26;
                            y = other.y - _mm_ext_s;
                            image_yscale = 0.0625 * _mm_ext_s;
                            image_xscale = 3.5;
                            if (image_yscale <= 0)
                            {
                                mask_index = sprNothing;
                                visible = false;
                            }
                            else
                            {
                                visible = true;
                                mask_index = sprite_index;
                            }
                            if (instance_exists(objBossHP))
                            {
                                scrBossHPupdate();
                            }
                        }
                    }
                }
                else if (mk_dead)
                {
                    scrCoopTriggerMurkDefeat();
                }
            }
            return instance_exists(inst) ? inst : noone;

        case 8:
            var tr_hp1 = global.coop_kboss_io_hp1;
            var tr_hp2 = global.coop_kboss_io_hp2;
            if (!instance_exists(objMurk) && tr_hp1 > 0)
            {
                global.coop_force_spawning_boss = true;
                instance_create(global.coop_kboss_io_x, global.coop_kboss_io_y, objMurk);
                global.coop_force_spawning_boss = false;
            }
            if (tr_hp1 > 0)
            {
                scrCoopWakeUpMurkBoss(tr_hp1, tr_hp2);
            }
            return 1;

        case 9:
            scrCoopTriggerMurkDefeat();
            return 4;

        case 11:
            var auth_hp1 = global.coop_kboss_io_hp1;
            var auth_hp2 = global.coop_kboss_io_hp2;
            if (auth_hp1 > 0 && instance_exists(objMurk) && !instance_exists(objMurkMask))
            {
                scrCoopWakeUpMurkBoss(auth_hp1, auth_hp2);
            }
            if (instance_exists(objMurkMask))
            {
                var mm_hp = instance_find(objMurkMask, 0);
                if (!instance_exists(objBossHP) && auth_hp1 > 0)
                {
                    scrCoopEnsureBossHPForInstance(mm_hp, auth_hp1, auth_hp2, "pkt22_murk");
                }
                return mm_hp;
            }
            return noone;

        case 12:
            if (instance_exists(objMurkShot)) { with (objMurkShot) { instance_destroy(); } }
            if (instance_exists(objHeathCloud)) { with (objHeathCloud) { instance_destroy(); } }
            if (instance_exists(objMurkMask)) { with (objMurkMask) { instance_destroy(); } }
            if (instance_exists(objMurk))
            {
                with (objMurk)
                {
                    LIVE = false;
                    coop_murk_intro_done = false;
                    coop_murk_dorst_reset = false;
                    M = -1;
                    down = maxdown;
                    stretchmouth = 0;
                    warmup = false;
                    heath = 0;
                    alarmSet(5, -1);
                    alarmSet(11, -1);
                }
            }
            scrCoopResetDorstStorePostFight();
            return 1;

        case 13:
            if (!instance_exists(objMurk))
            {
                return "";
            }
            var _mk_alive = false;
            with (objMurk)
            {
                if (!DEAD)
                {
                    _mk_alive = true;
                    LIVE = true;
                    coop_murk_intro_done = true;
                    alarmSet(11, -1);
                    if (M == -1) { M = 0; }
                    if (!instance_exists(objMurkMask))
                    {
                        mask = instance_create(x, y, objMurkMask);
                    }
                }
            }
            if (_mk_alive && instance_exists(objMurkMask))
            {
                with (objMurkMask)
                {
                    Hp[1] = 0;
                    scrEnemyDie();
                }
                return "objMurk(大锅怪)";
            }
            return "";

        default:
            return 0;
    }
}

// ----------------------------------------------------------------------------
// bkind = 11: Knevis / Breevis (rm_18_404, objKnevis + objKnevisCreator, boss_id = 10)
// ----------------------------------------------------------------------------
function scrCoopShouldBlockKnevisCreator()
{
    if (instance_exists(objKnevis))
    {
        KNEVIS = false;
        if (instance_exists(objBlock1TEMP))
        {
            with (objBlock1TEMP) { x = xstart; }
        }
        instance_destroy();
        return true;
    }
    if ((!variable_global_exists("bossmode_active") || !global.bossmode_active) && variable_global_exists("boss") && global.boss[10])
    {
        KNEVIS = false;
        return true;
    }
    if (variable_global_exists("coop_mode") && global.coop_mode != 0)
    {
        if (variable_global_exists("coop_kboss_room") && global.coop_kboss_room == rm_18_404 && global.coop_kboss_phase >= 3)
        {
            KNEVIS = false;
            instance_destroy();
            return true;
        }
        if (!instance_exists(objBossHP) && scrCoopIsLocalInDialogueOrCutscene())
        {
            return true;
        }
    }
    return false;
}

function scrCoopWakeUpKnevisArena()
{
    if (instance_exists(objKnevisCreator))
    {
        with (objKnevisCreator)
        {
            KNEVIS = false;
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

function scrCoopOnKnevisUltraShockTrigger()
{
    if (!scrCoopAmIBossAuthority(scrCoopGetActualRoom()))
    {
        return 0;
    }
    repeat (24)
    {
        var tx = 200 + random(1000);
        var ty = 200 + random(600);
        if (!collision_rectangle(tx - 60, ty - 60, tx + 60, ty + 60, objBigBubble, false, true))
        {
            if (!collision_rectangle(tx - 60, ty - 60, tx + 60, ty + 60, objBobo, false, true))
            {
                var t = instance_create(tx, ty, objBigBubble);
                t.speed = 0.5;
                t.direction = random(360);
                with (t)
                {
                    deltamove_convert();
                }
            }
        }
        if (instance_number(objBigBubble) > 30)
        {
            break;
        }
    }
    if (instance_exists(objKnevis))
    {
        with (objKnevis)
        {
            OpenMouth = false;
            ReadyToClose = true;
            ReadyToOpen = false;
            speed = 10;
        }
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
    var _need_barf_recover = (variable_instance_exists(id, "coop_kn_was_barf") && coop_kn_was_barf && STAGE != 2.1);
    if (!snap_chain && !_need_barf_recover && length == want_len &&
        variable_instance_exists(id, "coop_kn_limbs_valid") && coop_kn_limbs_valid &&
        instance_number(objKnevisLimb) == (want_len - 1))
    {
        if (STAGE == 2.1)
        {
            coop_kn_was_barf = true;
        }
        return 1;
    }

    var kn_id = id;
    var kn_x = x;
    var kn_y = y;
    var kn_back_dir = headDir + 180;

    for (var _ci = 1; _ci <= 26; _ci += 1)
    {
        coop_kn_limb_arr[_ci] = noone;
    }
    if (instance_exists(objKnevisLimb))
    {
        with (objKnevisLimb)
        {
            if (number >= want_len || number < 1 || number > 26)
            {
                instance_destroy();
            }
            else if (instance_exists(other.coop_kn_limb_arr[number]))
            {
                instance_destroy();
            }
            else
            {
                other.coop_kn_limb_arr[number] = id;
            }
        }
    }

    var tail_id = kn_id;
    for (var _ni = 1; _ni < want_len; _ni += 1)
    {
        var found_i = coop_kn_limb_arr[_ni];
        if (found_i == noone || !instance_exists(found_i))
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
            coop_kn_limb_arr[_ni] = found_i;
        }
        found_i.to = tail_id;
        if (STAGE != 2.1)
        {
            found_i.len = (_ni == 1) ? 0 : 72;
            if (_need_barf_recover)
            {
                found_i.image_xscale = 1;
                found_i.image_yscale = 1;
            }
        }
        else if (_ni < (want_len - 1))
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
    }
    coop_kn_limbs_valid = true;
    coop_kn_was_barf = (STAGE == 2.1);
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
    var plist = scrCoopCollectRoomLivingPlayers(true, false, false);
    var pcnt = plist[0];
    for (var _kpi = 1; _kpi <= pcnt; _kpi += 1)
    {
        var p_inst = plist[_kpi];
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

function scrCoopOnKnevisSwallowGumball(arg0)
{
    var gum_inst = arg0;
    if (gum_inst == noone || !instance_exists(gum_inst))
    {
        return 1;
    }
    if (gum_inst.object_index == obj_coop_atk_dummy || (variable_instance_exists(gum_inst, "coop_is_dummy") && gum_inst.coop_is_dummy))
    {
        gum_inst.x = -99999;
        gum_inst.y = -99999;
        return 1;
    }
    var _is_coop = (variable_global_exists("coop_mode") && global.coop_mode != 0);
    if (_is_coop && variable_instance_exists(gum_inst, "coop_is_remote") && gum_inst.coop_is_remote)
    {
        with (gum_inst)
        {
            instance_destroy();
        }
        return 1;
    }

    var baldmg = (variable_instance_exists(gum_inst, "dmg") && gum_inst.dmg > 0) ? max(1, round(gum_inst.dmg)) : 1;
    var gx = gum_inst.x;
    var gy = gum_inst.y;
    with (gum_inst)
    {
        instance_destroy();
    }

    if (!instance_exists(objKnevis))
    {
        return 1;
    }
    var kn_inst = instance_find(objKnevis, 0);
    var my_rm = scrCoopGetActualRoom();
    if (!_is_coop || scrCoopAmIBossAuthority(my_rm))
    {
        kn_inst.ballen_in_mijn_buik += baldmg;
    }
    else
    {
        scrCoopOnLocalEnemyDamaged(kn_inst, noone, baldmg, gx, gy);
    }
    return 1;
}

function scrCoopBossDrv_Knevis(arg0, arg1, arg2)
{
    var op = arg0;
    var inst = arg1;
    var extra = arg2;

    switch (op)
    {
        case 1:
            return instance_exists(objKnevis) ? instance_find(objKnevis, 0) : noone;

        case 2:
            if (inst != noone && instance_exists(inst))
            {
                if (variable_instance_exists(inst, "LAST_KOTS") && inst.LAST_KOTS && global.coop_kboss_phase == 2)
                {
                    scrCoopBossKernelSetPhase(scrCoopGetActualRoom(), 11, 3);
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
                d_hspeed = 0;
                d_vspeed = 0;
                d_speed = 0;
                hspeed = 0;
                vspeed = 0;
                speed = 0;
                yscale_head = (headDir > 90 && headDir < 270) ? -1 : 1;
                angle_head = (yscale_head * headAng) + headDir;
                var _kn_bx = lengthdir_x(lengthdir_x(barf_pwr, barf_ani), headDir + 90);
                var _kn_by = lengthdir_y(lengthdir_y(barf_pwr, barf_ani), headDir + 90);
                X = x + _kn_bx;
                Y = y + _kn_by;
                if (instance_exists(objKnevisMask))
                {
                    with (objKnevisMask)
                    {
                        image_yscale = other.yscale_head;
                        x = other.x;
                        y = other.y;
                        if (image_single == 0)
                        {
                            image_angle = other.angle_head;
                        }
                        else
                        {
                            image_angle = other.angle_head - (other.yscale_head * (other.headAng * 2));
                        }
                    }
                }
                var _prev_kn_stage = variable_instance_exists(id, "coop_kn_prev_stage") ? coop_kn_prev_stage : STAGE;
                coop_kn_prev_stage = STAGE;
                if (STAGE == 2.1)
                {
                    if (!scrSoundIsPlaying(3))
                    {
                        scrSound(3);
                    }
                    if (instance_exists(objKnevisLimb))
                    {
                        with (objKnevisLimb)
                        {
                            if (number == (other.length - 1))
                            {
                                len = max(0, len - (0.1 * other.barf_pwr));
                                image_xscale = max(0, image_xscale - (global.DELTA * (0.0025 * other.barf_pwr)));
                                image_yscale = image_xscale;
                            }
                        }
                    }
                    if (LAST_KOTS && barf_ani > 350)
                    {
                        global.game_speed = lerp(global.game_speed, 0.5, 0.05 * global.DELTA);
                    }
                }
                else
                {
                    if (scrSoundIsPlaying(3))
                    {
                        scrSoundStop(3);
                    }
                    if (_prev_kn_stage == 2.1)
                    {
                        scrSound(0);
                    }
                    if (global.game_speed < 1)
                    {
                        global.game_speed = 1;
                    }
                }
            }
            return 1;

        case 4:
            if (inst == noone || !instance_exists(inst))
            {
                return 0;
            }
            scrCoopWakeUpKnevisArena();
            with (inst)
            {
                d_direction = headDir;
                direction = headDir;
                if (variable_instance_exists(id, "coop_kboss_net_vx") && variable_instance_exists(id, "coop_kboss_net_vy"))
                {
                    d_hspeed = coop_kboss_net_vx;
                    d_vspeed = coop_kboss_net_vy;
                    d_speed = point_distance(0, 0, d_hspeed, d_vspeed);
                }
                if ((!ReadyToOpen || !ReadyToClose) && CheckAlarm(0) <= 0) { alarmSet(0, 30); }
                if (CheckAlarm(1) <= 0) { alarmSet(1, 12); }
                if (CheckAlarm(11) <= 0) { alarmSet(11, 120); }
                if ((STAGE == 1.1 || STAGE == 1.2) && CheckAlarm(2) <= 0) { alarmSet(2, 90); }
                if (STAGE == 2 && CheckAlarm(4) <= 0) { alarmSet(4, 100); }
                if ((STAGE == 1 || STAGE == 2) && CheckAlarm(5) <= 0) { alarmSet(5, 180); }
                if (STAGE == 3 && !instance_exists(objKnevisUltraSuck))
                {
                    instance_create(x, y, objKnevisUltraSuck);
                }
                if (STAGE != 2.1)
                {
                    if (scrSoundIsPlaying(3))
                    {
                        scrSoundStop(3);
                    }
                    if (global.game_speed < 1)
                    {
                        global.game_speed = 1;
                    }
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
                var _ff = global.coop_kboss_io_flags;
                if (variable_instance_exists(id, "OpenMouth") && OpenMouth) { _ff = _ff | 1; }
                if (instance_exists(objBossCameraV2) && objBossCameraV2.ZOOM_OUT) { _ff = _ff | 2; }
                if (instance_exists(objKnevisUltraSuck)) { _ff = _ff | 4; }
                if (variable_instance_exists(id, "LAST_KOTS") && LAST_KOTS) { _ff = _ff | 8; }
                global.coop_kboss_io_flags = _ff;

                var _kn_vx = (variable_instance_exists(id, "d_hspeed") && d_hspeed != 0) ? d_hspeed : hspeed;
                var _kn_vy = (variable_instance_exists(id, "d_vspeed") && d_vspeed != 0) ? d_vspeed : vspeed;
                global.coop_kboss_io_vx = (_kn_vx != 0) ? _kn_vx : (x - xprevious);
                global.coop_kboss_io_vy = (_kn_vy != 0) ? _kn_vy : (y - yprevious);
                global.coop_kboss_io_ang = variable_instance_exists(id, "headDir") ? headDir : image_angle;
                global.coop_kboss_io_img = variable_instance_exists(id, "length") ? length : 12;
                var _kn_hi = variable_instance_exists(id, "headImg") ? headImg : 0;
                var _kn_fi = variable_instance_exists(id, "faceImg") ? faceImg : 0;
                global.coop_kboss_io_sub = clamp(round(_kn_hi), 0, 9) + (clamp(round(_kn_fi), 0, 9) * 10);
                global.coop_kboss_io_dir = (variable_instance_exists(id, "yscale_head") && yscale_head < 0) ? -1 : 1;
                global.coop_kboss_io_bp1 = variable_instance_exists(id, "STAGE") ? STAGE : 1.1;
                global.coop_kboss_io_bp2 = variable_instance_exists(id, "headAng") ? headAng : 0;
                global.coop_kboss_io_bp3 = variable_instance_exists(id, "barf_pwr") ? barf_pwr : 0;
                global.coop_kboss_io_bp4 = variable_instance_exists(id, "barf_ani") ? barf_ani : 0;
                global.coop_kboss_io_bp5 = variable_instance_exists(id, "targx") ? targx : x;
                global.coop_kboss_io_bp6 = variable_instance_exists(id, "targy") ? targy : y;
            }
            return 1;

        case 6:
            var can_spawn = (extra != 0);
            var rx = global.coop_kboss_io_x;
            var ry = global.coop_kboss_io_y;
            var r_hp1 = global.coop_kboss_io_hp1;
            var form_flags = global.coop_kboss_io_flags;
            var want_len = global.coop_kboss_io_img;

            if (can_spawn && !instance_exists(objKnevis) && r_hp1 > 0)
            {
                scrCoopWakeUpKnevisArena();
                global.coop_force_spawning_boss = true;
                inst = instance_create(rx, ry, objKnevis);
                global.coop_force_spawning_boss = false;
            }
            if (inst == noone || !instance_exists(inst))
            {
                if (!instance_exists(objKnevis))
                {
                    return noone;
                }
                inst = instance_find(objKnevis, 0);
            }

            var _kn_first = (!variable_instance_exists(inst, "coop_kn_snap_inited") || !inst.coop_kn_snap_inited);
            var _kn_prev_x = _kn_first ? rx : inst.coop_kn_last_rx;
            var _kn_prev_y = _kn_first ? ry : inst.coop_kn_last_ry;
            var _did_snap = (_kn_first || point_distance(_kn_prev_x, _kn_prev_y, rx, ry) > 240);
            inst.coop_kn_snap_inited = true;
            inst.coop_kn_last_rx = rx;
            inst.coop_kn_last_ry = ry;

            scrCoopBossKernelApplyCommonSnapVisualHp(inst, true);
            with (inst)
            {
                image_index = 0;
                if (_kn_first || instance_exists(objKnevisCreator) || !instance_exists(objBossCameraV2))
                {
                    scrCoopWakeUpKnevisArena();
                }
                var kn_open = ((form_flags & 1) != 0);
                var kn_zoom = ((form_flags & 2) != 0);
                var kn_ultra = ((form_flags & 4) != 0);
                var kn_last = ((form_flags & 8) != 0);
                var packed_kn = round(global.coop_kboss_io_sub);
                headImg = clamp(packed_kn mod 10, 0, 3);
                faceImg = clamp(packed_kn div 10, 0, 7);
                OpenMouth = kn_open;
                LAST_KOTS = kn_last;
                headDir = global.coop_kboss_io_ang;
                direction = headDir;
                d_direction = headDir;
                image_angle = headDir;
                yscale_head = (global.coop_kboss_io_dir < 0) ? -1 : 1;
                STAGE = global.coop_kboss_io_bp1;
                headAng = global.coop_kboss_io_bp2;
                barf_pwr = global.coop_kboss_io_bp3;
                barf_ani = global.coop_kboss_io_bp4;
                targx = global.coop_kboss_io_bp5;
                targy = global.coop_kboss_io_bp6;
                angle_head = (yscale_head * headAng) + headDir;
                d_hspeed = 0;
                d_vspeed = 0;
                d_speed = 0;
                hspeed = 0;
                vspeed = 0;
                speed = 0;
                scrCoopSyncKnevisLimbs(want_len, _did_snap);
                scrBossCameraZoomOut(kn_zoom ? 1 : 0);
                if (kn_ultra && !instance_exists(objKnevisUltraSuck))
                {
                    instance_create(x, y, objKnevisUltraSuck);
                }
                else if (!kn_ultra && instance_exists(objKnevisUltraSuck))
                {
                    with (objKnevisUltraSuck)
                    {
                        instance_destroy();
                    }
                }
            }
            return instance_exists(inst) ? inst : noone;

        case 8:
            var tr_hp1 = global.coop_kboss_io_hp1;
            var tr_hp2 = global.coop_kboss_io_hp2;
            scrCoopWakeUpKnevisArena();
            if (!instance_exists(objKnevis) && tr_hp1 > 0)
            {
                global.coop_force_spawning_boss = true;
                instance_create(global.coop_kboss_io_x, global.coop_kboss_io_y, objKnevis);
                global.coop_force_spawning_boss = false;
            }
            if (instance_exists(objKnevis) && tr_hp1 > 0)
            {
                scrCoopEnsureBossHPForInstance(instance_find(objKnevis, 0), tr_hp1, tr_hp2, "pkt35_knevis");
            }
            return 1;

        case 9:
            global.game_speed = 1;
            if (instance_exists(objKnevisCreator))
            {
                with (objKnevisCreator)
                {
                    KNEVIS = false;
                    instance_destroy();
                }
            }
            if (instance_exists(objKnevisUltraSuck))
            {
                with (objKnevisUltraSuck) { instance_destroy(); }
            }
            if (instance_exists(objKnevisWaste))
            {
                with (objKnevisWaste) { instance_destroy(); }
            }
            if (instance_exists(objKnevis))
            {
                with (objKnevis)
                {
                    if (scrSoundIsPlaying(3)) { scrSoundStop(3); }
                    if (variable_instance_exists(id, "Hp")) { Hp[1] = 0; }
                    instance_destroy();
                }
            }
            return 4;

        case 10:
            if (inst != noone && instance_exists(inst) && scrCoopAmIBossAuthority(global.coop_kboss_io_rm))
            {
                var feed_dmg = max(1, round(global.coop_kboss_io_dmg));
                inst.ballen_in_mijn_buik += feed_dmg;
                if (inst.STAGE == 1 && !inst.OpenMouth && inst.headAng == 0 && inst.ballen_in_mijn_buik <= inst.ballen_in_mijn_buik_max && inst.ballen_in_mijn_buik_prev < inst.ballen_in_mijn_buik)
                {
                    inst.ballen_in_mijn_buik_prev = inst.ballen_in_mijn_buik;
                    with (inst)
                    {
                        scrKnevisStage(2.4);
                        limb_buik = 0;
                    }
                    scrCoopBossKernelSendSnapshot(true, 0, 11);
                }
            }
            return 1;

        case 11:
            if (instance_exists(objKnevis))
            {
                var kn_hp = instance_find(objKnevis, 0);
                if (!instance_exists(objBossHP) && global.coop_kboss_io_hp1 > 0)
                {
                    scrCoopEnsureBossHPForInstance(kn_hp, global.coop_kboss_io_hp1, global.coop_kboss_io_hp2, "pkt22_knevis");
                }
                return kn_hp;
            }
            return noone;

        case 12:
            global.game_speed = 1;
            if (instance_exists(objKnevisCreator))
            {
                with (objKnevisCreator)
                {
                    KNEVIS = false;
                    instance_destroy();
                }
            }
            if (instance_exists(objKnevisUltraSuck)) { with (objKnevisUltraSuck) { instance_destroy(); } }
            if (instance_exists(objKnevisWaste)) { with (objKnevisWaste) { instance_destroy(); } }
            if (instance_exists(objKnevis))
            {
                with (objKnevis)
                {
                    if (scrSoundIsPlaying(3)) { scrSoundStop(3); }
                    instance_destroy();
                }
            }
            return 1;

        case 13:
            if (!instance_exists(objKnevis) && instance_exists(objKnevisCreator))
            {
                scrCoopWakeUpKnevisArena();
                global.coop_force_spawning_boss = true;
                instance_create(700, 500, objKnevis);
                global.coop_force_spawning_boss = false;
            }
            if (instance_exists(objKnevis))
            {
                global.game_speed = 1;
                if (instance_exists(objKnevisUltraSuck)) { with (objKnevisUltraSuck) { instance_destroy(); } }
                if (instance_exists(objKnevisWaste)) { with (objKnevisWaste) { instance_destroy(); } }
                with (objKnevis)
                {
                    if (scrSoundIsPlaying(3)) { scrSoundStop(3); }
                    if (variable_instance_exists(id, "Hp")) { Hp[1] = 0; }
                    instance_destroy();
                }
                return "objKnevis(布瑞维斯)";
            }
            return "";

        default:
            return 0;
    }
}
