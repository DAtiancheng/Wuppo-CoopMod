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
function scrCoopSyncBlafknoftRockPose()
{
    if (!instance_exists(objBlafknoft) || !instance_exists(objBKrock)) { return 0; }
    var _bk = instance_find(objBlafknoft, 0);
    if (!instance_exists(_bk)) { return 0; }
    var _xl = lengthdir_x(_bk.dir * -113, _bk.ANGLE) + lengthdir_x(52, _bk.ANGLE + 90);
    var _yl = lengthdir_y(_bk.dir * -113, _bk.ANGLE) + lengthdir_y(52, _bk.ANGLE + 90);
    with (objBKrock)
    {
        var _ashk = variable_instance_exists(id, "AngShake") ? AngShake : 0;
        x = _bk.x + _xl;
        y = _bk.y + _yl;
        image_angle = (_bk.dir * _bk.mouthAng1) + _bk.ANGLE + _ashk;
        ANG = image_angle;
        image_xscale = _bk.dir;
    }
    return 1;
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

function scrCoopCanPlayBlafknoftSfx(arg0, arg1)
{
    var _snd = clamp(round(arg0), 0, 20);
    var _cd_ms = max(0, arg1);
    var _now = current_time;
    if (!variable_instance_exists(id, "coop_bk_sfx_ms"))
    {
        for (var _si = 0; _si <= 20; _si += 1)
        {
            coop_bk_sfx_ms[_si] = -99999;
        }
    }
    if (_cd_ms > 0 && (_now - coop_bk_sfx_ms[_snd]) >= 0 && (_now - coop_bk_sfx_ms[_snd]) < _cd_ms)
    {
        return false;
    }
    coop_bk_sfx_ms[_snd] = _now;
    return true;
}

function scrCoopAllowWaveWallSfx14()
{
    var _now = current_time;
    if (variable_global_exists("coop_bk_wave_s14_ms") && (_now - global.coop_bk_wave_s14_ms) >= 0 && (_now - global.coop_bk_wave_s14_ms) < 180)
    {
        return false;
    }
    global.coop_bk_wave_s14_ms = _now;
    return true;
}

function scrCoopHasBlafknoftRightDoor()
{
    if (!instance_exists(objBKrockdoor))
    {
        return false;
    }
    var _has_rd = false;
    with (objBKrockdoor)
    {
        if (x > 1000)
        {
            _has_rd = true;
        }
    }
    return _has_rd;
}

function scrCoopEnsureBlafknoftBattleBgm(arg0)
{
    var _bk_inst = arg0;
    if (room != rm_9_13 || _bk_inst == noone || !instance_exists(_bk_inst))
    {
        return 0;
    }
    with (_bk_inst)
    {
        if (INTRODUCTION && !DEAD && (!variable_instance_exists(id, "coop_bk_imploded") || !coop_bk_imploded) && (!variable_instance_exists(id, "coop_bk_finishing_sink") || !coop_bk_finishing_sink) && instance_exists(objBossHP) && (!instance_exists(objBKrock) || objBKrock.Hp[1] > 0))
        {
            if (!variable_instance_exists(id, "coop_bk_intro_ms"))
            {
                coop_bk_intro_ms = current_time;
            }
            if (variable_instance_exists(id, "coop_bk_bgm_cd") && coop_bk_bgm_cd > 0)
            {
                coop_bk_bgm_cd -= 1;
            }
            var _el_intro = current_time - coop_bk_intro_ms;
            var _ready_main_762 = false;
            if (!scrCoopIsBossPuppet())
            {
                _ready_main_762 = (scrCoopHasBlafknoftRightDoor() || _el_intro >= 6800);
            }
            else
            {
                var _played_764 = (variable_instance_exists(id, "coop_bk_intro_played") && coop_bk_intro_played);
                if (_played_764)
                {
                    var _intro_alive = audio_is_playing(764) || (variable_instance_exists(id, "coop_bk_intro_snd") && coop_bk_intro_snd != -1 && audio_is_playing(coop_bk_intro_snd));
                    _ready_main_762 = (_el_intro >= 5950 || (_el_intro >= 1200 && !_intro_alive));
                }
                else
                {
                    _ready_main_762 = true;
                }
            }
            if (_ready_main_762)
            {
                var _m762_ok = (global.music_event == 1 && global.music_event_song_playing == 762 && global.music_event_id != -1 && audio_is_playing(global.music_event_id));
                if (!_m762_ok)
                {
                    if (!variable_instance_exists(id, "coop_bk_bgm_cd") || coop_bk_bgm_cd <= 0)
                    {
                        coop_bk_bgm_cd = 30;
                        if (audio_is_playing(764))
                        {
                            audio_stop_sound(764);
                        }
                        if (variable_instance_exists(id, "coop_bk_intro_snd") && coop_bk_intro_snd != -1 && audio_is_playing(coop_bk_intro_snd))
                        {
                            audio_stop_sound(coop_bk_intro_snd);
                        }
                        scrMusicEvent(762);
                    }
                }
            }
        }
    }
    return 1;
}

function scrCoopTriggerBlafknoftImplodeLoot()
{
    if (audio_is_playing(764))
    {
        audio_stop_sound(764);
    }
    if (global.music_event_song_playing != 763)
    {
        var _bk_tpos = (global.music_event == 1 && global.music_event_id != -1 && audio_is_playing(global.music_event_id)) ? audio_sound_get_track_position(global.music_event_id) : 0;
        scrMusicEvent(763);
        if (global.music_event_id != -1 && _bk_tpos > 0)
        {
            audio_sound_set_track_position(global.music_event_id, _bk_tpos);
        }
    }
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
        if (instance_exists(objBKrock))
        {
            with (instance_find(objBKrock, 0))
            {
                scrSound(6);
                scrSound(16);
            }
        }
        else if (instance_exists(objBlafknoft))
        {
            with (instance_find(objBlafknoft, 0))
            {
                scrSound(6);
                scrSound(16);
            }
        }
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
    if (audio_is_playing(764))
    {
        audio_stop_sound(764);
    }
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
    if (!trigger_local_bosskill)
    {
        scrMusicEvent(-1);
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
    if (!_bk_inst.INTRODUCTION && _bk_inst.M == 7.2)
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
            if (global.coop_kboss_room == rm_9_13 && global.coop_kboss_phase == 4)
            {
                return -2;
            }
            if (!instance_exists(objBlafknoft))
            {
                return noone;
            }
            var bk = instance_find(objBlafknoft, 0);
            if (!instance_exists(bk))
            {
                return noone;
            }
            if (bk.INTRODUCTION || bk.STARTED || bk.DEAD || bk.M != 7.2 || instance_exists(objBossHP) || scrCoopHasBlafknoftRightDoor() || (global.coop_kboss_room == rm_9_13 && global.coop_kboss_phase >= 2))
            {
                return bk;
            }
            return -2;

        case 2:
            if (inst == noone || !instance_exists(inst))
            {
                return 0;
            }
            scrCoopEnsureBlafknoftBattleBgm(inst);
            var _need_dead_timeout = false;
            with (inst)
            {
                if ((M == 7 || M == 7.1 || M == 7.2 || M == 7.3 || M == 8) && y < 680)
                {
                    ANGLE = 0;
                    image_angle = 0;
                    y = max(700, 944 - UPPP);
                }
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
                    else if (M == 1)
                    {
                        TURN_AMMO = 0;
                        if (y > 860 && ((dir == 1 && x > 860) || (dir == -1 && x < 620)))
                        {
                            M = 0;
                            alarmSet(4, 20);
                        }
                        else if (y <= 520 || x <= 660 || x >= 860)
                        {
                            startupPROG = 1;
                            RAGE_STAGE = max(RAGE_STAGE, 1);
                            AVOID_BOOST = max(AVOID_BOOST, 45);
                        }
                    }
                    if ((current_time - coop_bk_dead_watch_ms) > 38000)
                    {
                        _need_dead_timeout = true;
                    }
                }
                else
                {
                    if (instance_exists(objBKrock) && objBKrock.Hp[1] <= 0 && instance_number(objBlafknoftSharkATK) == 0 && (M < 7 || M >= 9))
                    {
                        if (SPITOUTBOBO || (instance_exists(objBobo) && !objBobo.visible && (!variable_global_exists("coop_downed") || !global.coop_downed)))
                        {
                            SPITOUTBOBO = false;
                            if (instance_exists(objBobo))
                            {
                                objBobo.visible = true;
                                if (!variable_global_exists("coop_downed") || !global.coop_downed)
                                {
                                    objBobo.PARALYZED = 0;
                                }
                            }
                        }
                        with (objBKrock)
                        {
                            scrBKhpDown();
                        }
                    }
                    if (!DEAD)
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
                            var _need_bk_foot_snap = false;
                            if (_fcnt == 4)
                            {
                                if (_any_stepping)
                                {
                                    _need_bk_foot_snap = ((_max_fy - _min_fy) > 540 || _max_fdist > 500);
                                }
                                else
                                {
                                    _need_bk_foot_snap = ((_max_fy - _min_fy) > 400 || _max_fdist > 370 || _min_arc > 0.34);
                                }
                            }
                            if (_need_bk_foot_snap)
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
                        else if (M == 4 || M == 4.1)
                        {
                            var _j_foff;
                            _j_foff[1] = 100;
                            _j_foff[2] = 36;
                            _j_foff[3] = -36;
                            _j_foff[4] = -100;
                            for (var _jfi = 1; _jfi <= 4; _jfi += 1)
                            {
                                if (instance_exists(foot[_jfi]))
                                {
                                    var _jf = foot[_jfi];
                                    if (_jf.M == 1 || point_distance(x, y, _jf.x, _jf.y) > 240)
                                    {
                                        var _j_ang = ((ANGLE mod 360) + 360) mod 360;
                                        var _j_tx = x + lengthdir_x(_j_foff[_jfi], _j_ang) + lengthdir_x(54, _j_ang - 90);
                                        var _j_ty = y + lengthdir_y(_j_foff[_jfi], _j_ang) + lengthdir_y(54, _j_ang - 90);
                                        if (instance_exists(objBKpath))
                                        {
                                            var _j_pp = path_get_nearest_pos(objBKpath.mypath, _j_tx, _j_ty);
                                            var _j_px = path_get_x(objBKpath.mypath, _j_pp);
                                            var _j_py = path_get_y(objBKpath.mypath, _j_pp);
                                            if (point_distance(x, y, _j_px, _j_py) <= 235)
                                            {
                                                _j_tx = _j_px;
                                                _j_ty = _j_py;
                                            }
                                        }
                                        with (_jf)
                                        {
                                            if (instance_exists(TARGET) && instance_exists(objBKpath))
                                            {
                                                with (TARGET)
                                                {
                                                    scrBK_ConnectToPath(_j_tx, _j_ty);
                                                    image_angle = 90 + scrBK_pathAngle();
                                                    path_position = path_get_nearest_pos(objBKpath.mypath, x, y);
                                                    pOsition = path_position;
                                                    SetStep = 0;
                                                }
                                                if (point_distance(other.x, other.y, TARGET.x, TARGET.y) <= 235)
                                                {
                                                    x = TARGET.x;
                                                    y = TARGET.y;
                                                    ANGLE = TARGET.image_angle;
                                                }
                                                else
                                                {
                                                    x = _j_tx;
                                                    y = _j_ty;
                                                    ANGLE = _j_ang;
                                                }
                                            }
                                            else
                                            {
                                                x = _j_tx;
                                                y = _j_ty;
                                                ANGLE = _j_ang;
                                            }
                                            oldX = x;
                                            oldY = y;
                                            targX = x;
                                            targY = y;
                                            oldAng = ANGLE;
                                            targAng = ANGLE;
                                            M = 2;
                                            PROG = 0;
                                        }
                                    }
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
            scrCoopEnsureBlafknoftBattleBgm(inst);
            var _finish_sink_done = false;
            with (inst)
            {
                d_hspeed = 0;
                d_vspeed = 0;
                d_gravity = 0;
                if (variable_instance_exists(id, "coop_bk_net_dir")) { dir = coop_bk_net_dir; }
                if (!DEAD && alarm[0] <= 0)
                {
                    alarmSet(0, (prepBlaf > 0) ? 6 : 8);
                }

                if (variable_instance_exists(id, "coop_bk_finishing_sink") && coop_bk_finishing_sink)
                {
                    coop_kboss_lock_pos = true;
                    DEAD = true;
                    M = 7;
                    coop_bk_net_ang = 0;
                    ANGLE = 0;
                    image_angle = 0;
                    mouthAng1 = 16 + lengthdir_x(9, y * 3);
                    mouthAng2 = -10 + lengthdir_x(-9, y * 3);
                    UPPP -= (7.5 * global.DELTA);
                    if (UPPP < -20)
                    {
                        feetGoUnder = max(0, feetGoUnder) + (1.5 * global.DELTA);
                    }
                    else
                    {
                        feetGoUnder = 0;
                    }
                    x = coop_sink_x;
                    y = coop_sink_foot_y - UPPP;
                    coop_kboss_net_x = x;
                    coop_kboss_net_y = y;
                    coop_kboss_net_vx = 0;
                    coop_kboss_net_vy = 0;
                    coop_bk_sink_ticks += global.DELTA;
                    repeat (3)
                    {
                        scrParticle((x - (0.5 * sprite_width)) + random(sprite_width), coop_sink_foot_y - random(36), 26, 1);
                        scrParticle((x - (0.5 * sprite_width)) + random(sprite_width), coop_sink_foot_y - random(48), 27, 1);
                    }
                    for (var _sfi2 = 1; _sfi2 <= 4; _sfi2 += 1)
                    {
                        if (instance_exists(foot[_sfi2]))
                        {
                            var _sft2 = foot[_sfi2];
                            if (dir == 1)
                            {
                                _sft2.depth = (_sfi2 <= 2) ? (depth + 1) : (depth - 1);
                            }
                            else
                            {
                                _sft2.depth = (_sfi2 <= 2) ? (depth - 1) : (depth + 1);
                            }
                            _sft2.x = coop_sink_fx[_sfi2];
                            _sft2.y = coop_sink_foot_y + clamp(feetGoUnder, 0, 72);
                            _sft2.ANGLE = 0;
                            _sft2.image_angle = 0;
                            _sft2.M = 2;
                            _sft2.PROG = 0;
                        }
                    }
                    if (UPPP <= -185 || coop_bk_sink_ticks >= 120)
                    {
                        _finish_sink_done = true;
                    }
                }
                else
                {
                    if (!variable_instance_exists(id, "coop_bk_pose_inited") || !coop_bk_pose_inited)
                    {
                        scrCoopSyncBlafknoftRockPose();
                        return 1;
                    }
                    coop_bk_interp_t = clamp(coop_bk_interp_t + (global.DELTA * 0.45), 0, 1);
                    var _it = coop_bk_interp_t;
                    if (variable_instance_exists(id, "coop_bk_net_dir")) { dir = coop_bk_net_dir; }
                    x = lerp(coop_bk_from_x, coop_bk_to_x, _it);
                    y = lerp(coop_bk_from_y, coop_bk_to_y, _it);
                    UPPP = lerp(coop_bk_from_uppp, coop_bk_to_uppp, _it);
                    var _ad = angle_difference(coop_bk_to_ang, coop_bk_from_ang);
                    ANGLE = (abs(_ad) > 130) ? coop_bk_to_ang : (coop_bk_from_ang + (_ad * _it));
                    if (M == 7.2 || M == 7.3 || M == 8)
                    {
                        ANGLE = 0;
                    }
                    if (M != 5 && M != 5.1)
                    {
                        ANGLE = ((ANGLE mod 360) + 360) mod 360;
                    }
                    image_angle = ANGLE;
                    if ((M == 7 || M == 7.1 || M == 7.2 || M == 7.3 || M == 8) && y < 680)
                    {
                        ANGLE = 0;
                        image_angle = 0;
                        y = max(700, 944 - UPPP);
                    }
                    mouthAng1 = lerp(coop_bk_from_ma1, coop_bk_to_ma1, _it);
                    mouthAng2 = lerp(coop_bk_from_ma2, coop_bk_to_ma2, _it);

                    if (DEAD && ((M == 7 && UPPP < 45) || (M == 7.1 && UPPP > -110)))
                    {
                        var _dirt_gy = max(940, min(y + max(0, UPPP), 952));
                        repeat (2)
                        {
                            scrParticle((x - (0.5 * sprite_width)) + random(sprite_width), _dirt_gy - random(36), 26, 1);
                            scrParticle((x - (0.5 * sprite_width)) + random(sprite_width), _dirt_gy - random(48), 27, 1);
                        }
                    }

                    var _can_step_m = (M == 0 || M == 1 || M == 2);
                    var _step_fid_cur = (_can_step_m && variable_instance_exists(id, "coop_net_step_fid")) ? coop_net_step_fid : 0;
                    for (var _fi = 1; _fi <= 4; _fi += 1)
                    {
                        if (instance_exists(foot[_fi]))
                        {
                            var _ft = foot[_fi];
                            _ft.depth = ((dir == 1) == (_fi <= 2)) ? (depth + 1) : (depth - 1);
                            _ft.x = lerp(coop_bk_from_fx[_fi], coop_bk_to_fx[_fi], _it);
                            _ft.y = lerp(coop_bk_from_fy[_fi], coop_bk_to_fy[_fi], _it);
                            var _fad = angle_difference(coop_bk_to_fang[_fi], coop_bk_from_fang[_fi]);
                            _ft.ANGLE = (abs(_fad) > 130) ? coop_bk_to_fang[_fi] : (coop_bk_from_fang[_fi] + (_fad * _it));
                            _ft.image_angle = 0;
                            var _is_step_ft3 = (_fi == _step_fid_cur && _can_step_m);
                            var _max_body_d3 = _is_step_ft3 ? 420 : 320;
                            var _clamp_body_d3 = _is_step_ft3 ? 360 : 240;
                            var _f_body_d = point_distance(x, y, _ft.x, _ft.y);
                            if (_f_body_d > _max_body_d3)
                            {
                                var _f_bdir = point_direction(x, y, _ft.x, _ft.y);
                                _ft.x = x + lengthdir_x(_clamp_body_d3, _f_bdir);
                                _ft.y = y + lengthdir_y(_clamp_body_d3, _f_bdir);
                            }
                            if (_fi == _step_fid_cur && _can_step_m)
                            {
                                _ft.M = 1;
                                _ft.PROG = variable_instance_exists(id, "coop_net_step_prog") ? coop_net_step_prog : 0.5;
                            }
                            else
                            {
                                _ft.M = 2;
                                _ft.PROG = 0;
                            }
                            _ft.oldX = _ft.x;
                            _ft.oldY = _ft.y;
                            _ft.targX = _ft.x;
                            _ft.targY = _ft.y;
                            _ft.oldAng = _ft.ANGLE;
                            _ft.targAng = _ft.ANGLE;
                            if (_ft.y > 860 && M <= 2)
                            {
                                _ft.YBACKUP = _ft.y;
                            }
                        }
                    }

                    var _prev_sfid = variable_instance_exists(id, "coop_prev_step_fid") ? coop_prev_step_fid : 0;
                    coop_prev_step_fid = _step_fid_cur;
                    if (_prev_sfid >= 1 && _prev_sfid <= 4 && _prev_sfid != _step_fid_cur && _can_step_m && !DEAD && instance_exists(foot[_prev_sfid]))
                    {
                        var _bk_rock_alive = (!instance_exists(objBKrock) || objBKrock.Hp[1] > 0);
                        var _bk_hp_ratio = instance_exists(objBKrock) ? clamp(objBKrock.Hp[1] / max(1, objBKrock.Hp[2]), 0, 1) : 0.5;
                        if (_bk_rock_alive)
                        {
                            with (foot[_prev_sfid])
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
                coop_kboss_net_x = x;
                coop_kboss_net_y = y;
                coop_kboss_net_vx = 0;
                coop_kboss_net_vy = 0;
                coop_bk_render_x = x;
                coop_bk_render_y = y;
                coop_bk_has_render_xy = true;
                scrCoopSyncBlafknoftRockPose();
            }
            if (_finish_sink_done)
            {
                if (instance_exists(inst))
                {
                    with (inst)
                    {
                        var _fin_gy = variable_instance_exists(id, "coop_sink_foot_y") ? coop_sink_foot_y : 944;
                        repeat (50)
                        {
                            scrParticle((x - (0.5 * sprite_width)) + random(sprite_width), _fin_gy - random(36), 26, 1);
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
                if (!DEAD && INTRODUCTION && !scrCoopHasBlafknoftRightDoor() && CheckAlarm(3) <= 0)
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
                    if ((M == 8 || M == 9.1 || M == 9.2) && y > 700)
                    {
                        scrCoopSnapBlafknoftFeetCohesive(true);
                    }
                    else
                    {
                        for (var _tfi = 1; _tfi <= 4; _tfi += 1)
                        {
                            if (instance_exists(foot[_tfi]))
                            {
                                with (foot[_tfi])
                                {
                                    if (instance_exists(TARGET))
                                    {
                                        with (TARGET)
                                        {
                                            scrBK_ConnectToPath(other.x, other.y);
                                            image_angle = 90 + scrBK_pathAngle();
                                            path_position = path_get_nearest_pos(objBKpath.mypath, x, y);
                                            pOsition = path_position;
                                            SetStep = 0;
                                        }
                                        x = TARGET.x;
                                        y = TARGET.y;
                                        ANGLE = TARGET.image_angle;
                                    }
                                    oldX = x;
                                    oldY = y;
                                    targX = x;
                                    targY = y;
                                    oldAng = ANGLE;
                                    targAng = ANGLE;
                                    M = 2;
                                    PROG = 0;
                                }
                            }
                        }
                    }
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
            scrCoopEnsureBlafknoftBattleBgm(inst);
            return 1;

        case 5:
            if (inst == noone || !instance_exists(inst))
            {
                return -1;
            }
            with (inst)
            {
                var _bk_dead = (variable_instance_exists(id, "DEAD") && DEAD);
                var _cur_m = variable_instance_exists(id, "M") ? M : 7.2;
                var _bk_ft = variable_instance_exists(id, "FootTurn") ? clamp(round(FootTurn), 1, 4) : 1;
                var _rock_img = 0;
                if (instance_exists(objBKrock))
                {
                    global.coop_kboss_io_hp1 = objBKrock.Hp[1];
                    global.coop_kboss_io_hp2 = objBKrock.Hp[2];
                    _rock_img = clamp(round(objBKrock.image_index), 0, 4);
                }
                else if (_bk_dead)
                {
                    global.coop_kboss_io_hp1 = 0;
                    global.coop_kboss_io_hp2 = 150;
                    _rock_img = 4;
                }

                var _step_fid = 0;
                var _step_prog = 0;
                if (_cur_m == 0 || _cur_m == 1 || _cur_m == 2)
                {
                    if (instance_exists(foot[_bk_ft]) && foot[_bk_ft].M == 1)
                    {
                        _step_fid = _bk_ft;
                        _step_prog = clamp(foot[_bk_ft].PROG, 0, 1);
                    }
                    else
                    {
                        for (var _sfi = 1; _sfi <= 4; _sfi += 1)
                        {
                            if (instance_exists(foot[_sfi]) && foot[_sfi].M == 1)
                            {
                                _step_fid = _sfi;
                                _step_prog = clamp(foot[_sfi].PROG, 0, 1);
                                break;
                            }
                        }
                    }
                }

                var _ff = global.coop_kboss_io_flags;
                if (variable_instance_exists(id, "INTRODUCTION") && INTRODUCTION) { _ff = _ff | 1; }
                if (variable_instance_exists(id, "STARTED") && STARTED) { _ff = _ff | 2; }
                if (_bk_dead) { _ff = _ff | 4; }
                if (variable_instance_exists(id, "readyforEND") && readyforEND) { _ff = _ff | 8; }
                if (variable_instance_exists(id, "ANGRY") && ANGRY) { _ff = _ff | 16; }
                if (scrCoopHasBlafknoftRightDoor()) { _ff = _ff | 32; }
                if (variable_instance_exists(id, "prepBlaf") && prepBlaf > 0) { _ff = _ff | 64; }
                _ff = _ff | ((_rock_img & 7) << 8);
                _ff = _ff | ((_step_fid & 7) << 11);
                global.coop_kboss_io_flags = _ff;

                var _ma1_v = variable_instance_exists(id, "mouthAng1") ? mouthAng1 : 0;
                var _ma2_v = variable_instance_exists(id, "mouthAng2") ? mouthAng2 : 0;
                if (_cur_m == 9.2 && _ma1_v >= 34.5 && _ma1_v <= 37.5)
                {
                    _ma1_v = 36.0;
                }
                var _ma1_q = clamp(round((_ma1_v + 60) * 50), 0, 6000);
                var _ma2_q = clamp(round((_ma2_v + 60) * 20), 0, 2400);
                global.coop_kboss_io_img = (_ma1_q * 2500) + _ma2_q;

                var _im1_v = variable_instance_exists(id, "img") ? clamp(round(img[1]), 0, 3) : 0;
                var _im2_v = variable_instance_exists(id, "img") ? clamp(round(img[2]), 0, 4) : 0;
                global.coop_kboss_io_sub = _im1_v + (_im2_v * 8) + (clamp(_bk_ft - 1, 0, 3) * 64) + (round(clamp(_step_prog, 0, 1) * 1000) * 256);

                if (_cur_m == 7.1 || _cur_m == 7.2 || _cur_m == 7.3 || _cur_m == 8)
                {
                    global.coop_kboss_io_ang = 0;
                }
                else
                {
                    global.coop_kboss_io_ang = variable_instance_exists(id, "ANGLE") ? ANGLE : 0;
                }
                global.coop_kboss_io_dir = (variable_instance_exists(id, "dir") && dir < 0) ? -1 : 1;
                global.coop_kboss_io_bp1 = _cur_m;
                global.coop_kboss_io_bp2 = variable_instance_exists(id, "UPPP") ? UPPP : 0;

                var _fxy_pack;
                var _fang_q;
                var _foff5;
                _foff5[1] = 100;
                _foff5[2] = 36;
                _foff5[3] = -36;
                _foff5[4] = -100;
                for (var _pfi = 1; _pfi <= 4; _pfi += 1)
                {
                    var _fx_raw = x + _foff5[_pfi];
                    var _fy_raw = y + 54;
                    var _fa_raw = 0;
                    if (instance_exists(foot[_pfi]))
                    {
                        _fx_raw = foot[_pfi].x;
                        _fy_raw = foot[_pfi].y;
                        _fa_raw = foot[_pfi].ANGLE;
                    }
                    var _fx_q = clamp(round((_fx_raw + 256) * 2), 0, 4095);
                    var _fy_q = clamp(round((_fy_raw + 256) * 2), 0, 4095);
                    _fxy_pack[_pfi] = _fx_q + (_fy_q * 4096);
                    _fang_q[_pfi] = clamp(round((((_fa_raw mod 360) + 360) mod 360) * 10), 0, 3599);
                }
                global.coop_kboss_io_bp3 = _fxy_pack[1];
                global.coop_kboss_io_bp4 = _fxy_pack[2];
                global.coop_kboss_io_bp5 = _fxy_pack[3];
                global.coop_kboss_io_bp6 = _fxy_pack[4];
                global.coop_kboss_io_vx = _fang_q[1] + (_fang_q[2] * 3600);
                global.coop_kboss_io_vy = _fang_q[3] + (_fang_q[4] * 3600);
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
                with (inst)
                {
                    if (variable_instance_exists(id, "coop_bk_has_render_xy") && coop_bk_has_render_xy)
                    {
                        x = coop_bk_render_x;
                        y = coop_bk_render_y;
                    }
                    coop_kboss_has_net = true;
                    coop_kboss_net_x = x;
                    coop_kboss_net_y = y;
                    coop_kboss_net_vx = 0;
                    coop_kboss_net_vy = 0;
                    coop_kboss_pkt_fresh = false;
                    coop_kboss_extrap_f = 0;
                }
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
                var r_rock_img = clamp((form_flags >> 8) & 7, 0, 4);
                var _rx_step_fid = (form_flags >> 11) & 7;
                coop_net_step_fid = (_rx_step_fid >= 1 && _rx_step_fid <= 4) ? _rx_step_fid : 0;

                var prev_m = M;
                var was_dead = DEAD;
                var was_prep = (prepBlaf > 0);
                var _rx_x = global.coop_kboss_io_x;
                var _rx_y = global.coop_kboss_io_y;
                var _rx_bkm = scrCoopSnapBlafknoftMode(global.coop_kboss_io_bp1);
                M = (_rx_bkm == -999) ? 1 : _rx_bkm;
                var _rx_uppp = global.coop_kboss_io_bp2;
                var _rx_dir = (r_dir < 0) ? -1 : 1;
                coop_bk_net_dir = _rx_dir;
                coop_bk_net_ang = r_ang;

                var _packed_ma = clamp(round(r_img_idx), 0, 15002499);
                var _rx_ma1 = ((_packed_ma div 2500) * 0.02) - 60;
                var _rx_ma2 = ((_packed_ma mod 2500) * 0.05) - 60;

                var _packed_sub = max(0, round(r_sub_img));
                img[1] = clamp(_packed_sub mod 8, 0, 3);
                img[2] = clamp((_packed_sub div 8) mod 8, 0, 4);
                var bk_fturn = ((_packed_sub div 64) mod 4) + 1;
                coop_net_step_prog = clamp(((_packed_sub div 256) mod 1024) / 1000.0, 0, 1);

                var _bp_arr;
                _bp_arr[1] = global.coop_kboss_io_bp3;
                _bp_arr[2] = global.coop_kboss_io_bp4;
                _bp_arr[3] = global.coop_kboss_io_bp5;
                _bp_arr[4] = global.coop_kboss_io_bp6;
                for (var _ufi = 1; _ufi <= 4; _ufi += 1)
                {
                    var _p_xy = clamp(round(_bp_arr[_ufi]), 0, 16777215);
                    coop_bk_to_fx[_ufi] = ((_p_xy mod 4096) * 0.5) - 256;
                    coop_bk_to_fy[_ufi] = ((_p_xy div 4096) * 0.5) - 256;
                }
                var _v12 = clamp(round(global.coop_kboss_io_vx), 0, 12959999);
                var _v34 = clamp(round(global.coop_kboss_io_vy), 0, 12959999);
                coop_bk_to_fang[1] = (_v12 mod 3600) * 0.1;
                coop_bk_to_fang[2] = (_v12 div 3600) * 0.1;
                coop_bk_to_fang[3] = (_v34 mod 3600) * 0.1;
                coop_bk_to_fang[4] = (_v34 div 3600) * 0.1;

                if (!first_pkt && variable_instance_exists(id, "coop_bk_has_render_xy") && coop_bk_has_render_xy)
                {
                    x = coop_bk_render_x;
                    y = coop_bk_render_y;
                }

                var _can_step_m6 = (M == 0 || M == 1 || M == 2);
                var _step_fid_cur6 = (_can_step_m6 && coop_net_step_fid >= 1 && coop_net_step_fid <= 4) ? coop_net_step_fid : 0;
                var _mode_jump_snap = (((prev_m == 5 || prev_m == 5.1 || prev_m == 8 || prev_m == 7.3) && M >= 9) || ((M == 5 || M == 5.1) && prev_m < 4));
                var _snap_all = (first_pkt || !variable_instance_exists(id, "coop_bk_pose_inited") || !coop_bk_pose_inited || point_distance(x, y, _rx_x, _rx_y) > 520 || _mode_jump_snap);
                if (_snap_all)
                {
                    x = _rx_x;
                    y = _rx_y;
                    dir = _rx_dir;
                    ANGLE = r_ang;
                    image_angle = r_ang;
                    UPPP = _rx_uppp;
                    mouthAng1 = _rx_ma1;
                    mouthAng2 = _rx_ma2;
                    coop_bk_from_x = _rx_x;
                    coop_bk_from_y = _rx_y;
                    coop_bk_from_ang = r_ang;
                    coop_bk_from_uppp = _rx_uppp;
                    coop_bk_from_ma1 = _rx_ma1;
                    coop_bk_from_ma2 = _rx_ma2;
                    coop_bk_to_x = _rx_x;
                    coop_bk_to_y = _rx_y;
                    coop_bk_to_ang = r_ang;
                    coop_bk_to_uppp = _rx_uppp;
                    coop_bk_to_ma1 = _rx_ma1;
                    coop_bk_to_ma2 = _rx_ma2;
                    for (var _sfi = 1; _sfi <= 4; _sfi += 1)
                    {
                        var _s_is_step6 = (_sfi == _step_fid_cur6 && _can_step_m6);
                        var _s_max_d6 = _s_is_step6 ? 420 : 320;
                        var _s_clamp_d6 = _s_is_step6 ? 360 : 240;
                        if (point_distance(_rx_x, _rx_y, coop_bk_to_fx[_sfi], coop_bk_to_fy[_sfi]) > _s_max_d6)
                        {
                            var _s_cdir6 = point_direction(_rx_x, _rx_y, coop_bk_to_fx[_sfi], coop_bk_to_fy[_sfi]);
                            coop_bk_to_fx[_sfi] = _rx_x + lengthdir_x(_s_clamp_d6, _s_cdir6);
                            coop_bk_to_fy[_sfi] = _rx_y + lengthdir_y(_s_clamp_d6, _s_cdir6);
                        }
                        coop_bk_from_fx[_sfi] = coop_bk_to_fx[_sfi];
                        coop_bk_from_fy[_sfi] = coop_bk_to_fy[_sfi];
                        coop_bk_from_fang[_sfi] = coop_bk_to_fang[_sfi];
                        if (instance_exists(foot[_sfi]))
                        {
                            var _ft_s = foot[_sfi];
                            _ft_s.depth = ((dir == 1) == (_sfi <= 2)) ? (depth + 1) : (depth - 1);
                            _ft_s.x = coop_bk_to_fx[_sfi];
                            _ft_s.y = coop_bk_to_fy[_sfi];
                            _ft_s.ANGLE = coop_bk_to_fang[_sfi];
                            _ft_s.image_angle = 0;
                            _ft_s.oldX = _ft_s.x;
                            _ft_s.oldY = _ft_s.y;
                            _ft_s.targX = _ft_s.x;
                            _ft_s.targY = _ft_s.y;
                            _ft_s.oldAng = _ft_s.ANGLE;
                            _ft_s.targAng = _ft_s.ANGLE;
                            _ft_s.M = (_sfi == coop_net_step_fid && (M == 0 || M == 1 || M == 2)) ? 1 : 2;
                            _ft_s.PROG = (_ft_s.M == 1) ? coop_net_step_prog : 0;
                        }
                    }
                    coop_bk_interp_t = 1.0;
                    coop_bk_pose_inited = true;
                }
                else
                {
                    coop_bk_from_x = x;
                    coop_bk_from_y = y;
                    coop_bk_from_ang = ANGLE;
                    coop_bk_from_uppp = UPPP;
                    coop_bk_from_ma1 = mouthAng1;
                    coop_bk_from_ma2 = mouthAng2;
                    for (var _ffi = 1; _ffi <= 4; _ffi += 1)
                    {
                        var _f_is_step6 = (_ffi == _step_fid_cur6 && _can_step_m6);
                        var _f_max_d6 = _f_is_step6 ? 420 : 320;
                        var _f_clamp_d6 = _f_is_step6 ? 360 : 240;
                        if (instance_exists(foot[_ffi]))
                        {
                            var _f_step_d = point_distance(foot[_ffi].x, foot[_ffi].y, coop_bk_to_fx[_ffi], coop_bk_to_fy[_ffi]);
                            var _f_t_body_d = point_distance(_rx_x, _rx_y, coop_bk_to_fx[_ffi], coop_bk_to_fy[_ffi]);
                            if (_f_step_d > 340 || _f_t_body_d > _f_max_d6)
                            {
                                if (_f_t_body_d > _f_max_d6)
                                {
                                    var _f_cdir6 = point_direction(_rx_x, _rx_y, coop_bk_to_fx[_ffi], coop_bk_to_fy[_ffi]);
                                    coop_bk_to_fx[_ffi] = _rx_x + lengthdir_x(_f_clamp_d6, _f_cdir6);
                                    coop_bk_to_fy[_ffi] = _rx_y + lengthdir_y(_f_clamp_d6, _f_cdir6);
                                }
                                coop_bk_from_fx[_ffi] = coop_bk_to_fx[_ffi];
                                coop_bk_from_fy[_ffi] = coop_bk_to_fy[_ffi];
                                coop_bk_from_fang[_ffi] = coop_bk_to_fang[_ffi];
                                foot[_ffi].x = coop_bk_to_fx[_ffi];
                                foot[_ffi].y = coop_bk_to_fy[_ffi];
                                foot[_ffi].ANGLE = coop_bk_to_fang[_ffi];
                            }
                            else
                            {
                                coop_bk_from_fx[_ffi] = foot[_ffi].x;
                                coop_bk_from_fy[_ffi] = foot[_ffi].y;
                                coop_bk_from_fang[_ffi] = foot[_ffi].ANGLE;
                            }
                        }
                        else
                        {
                            coop_bk_from_fx[_ffi] = coop_bk_to_fx[_ffi];
                            coop_bk_from_fy[_ffi] = coop_bk_to_fy[_ffi];
                            coop_bk_from_fang[_ffi] = coop_bk_to_fang[_ffi];
                        }
                    }
                    coop_bk_to_x = _rx_x;
                    coop_bk_to_y = _rx_y;
                    coop_bk_to_ang = r_ang;
                    coop_bk_to_uppp = _rx_uppp;
                    coop_bk_to_ma1 = _rx_ma1;
                    coop_bk_to_ma2 = _rx_ma2;
                    coop_bk_interp_t = 0;
                }

                STARTED = bk_started;
                readyforEND = bk_ready_end;
                ANGRY = bk_angry ? 1 : 0;
                prepBlaf = bk_prep ? max(prepBlaf, 2) : 0;
                if (!was_prep && bk_prep && !bk_dead)
                {
                    if (!scrSoundIsPlaying(5) && scrCoopCanPlayBlafknoftSfx(5, 300))
                    {
                        scrSound(5);
                    }
                }
                if (bk_fturn >= 1 && bk_fturn <= 4)
                {
                    FootTurn = bk_fturn;
                }
                d_hspeed = 0;
                d_vspeed = 0;
                d_gravity = 0;

                var _rock_just_spawned6 = false;
                if (!bk_dead && !instance_exists(objBKrock))
                {
                    instance_create(x, y, objBKrock);
                    _rock_just_spawned6 = true;
                }
                if (instance_exists(objBKrock))
                {
                    with (objBKrock)
                    {
                        var _prev_rimg = clamp(round(image_index), 0, 4);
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
                            image_index = r_rock_img;
                            if (!_rock_just_spawned6 && Hp[1] > 0 && image_index > _prev_rimg)
                            {
                                if (scrCoopCanPlayBlafknoftSfx(6, 200))
                                {
                                    scrSound(6);
                                }
                                AngShake2 = max(AngShake2, 2);
                            }
                        }
                    }
                }
                HPdown01 = (r_hp2 > 0) ? clamp(1 - (max(0, r_hp1) / r_hp2), 0, 1) : 0;

                if (bk_intro && !bk_dead)
                {
                    if (!INTRODUCTION)
                    {
                        INTRODUCTION = true;
                        if (bk_door || scrCoopHasBlafknoftRightDoor())
                        {
                            coop_bk_intro_played = false;
                            coop_bk_intro_ms = current_time - 7000;
                        }
                        else if (!variable_instance_exists(id, "coop_bk_intro_played") || !coop_bk_intro_played)
                        {
                            coop_bk_intro_played = true;
                            coop_bk_intro_ms = current_time;
                            if (!audio_is_playing(764) && (global.music_event != 1 || global.music_event_song_playing != 762))
                            {
                                coop_bk_intro_snd = scrMusic(764, false);
                            }
                        }
                    }
                    scrCoopEnsureBlafknoftBossHP(r_hp1, r_hp2);
                    scrCoopEnsureBlafknoftBattleBgm(id);
                    if (!instance_exists(objBossCameraV2) && instance_exists(objCamera))
                    {
                        scrBossCameraCreate();
                    }
                    if (instance_exists(objBKpath) && M != 5 && M != 5.1 && M != 7.1 && M != 7.2 && M != 7.3 && M != 8)
                    {
                        var _init_pp = path_get_nearest_pos(objBKpath.mypath, _rx_x, _rx_y);
                        objBKpath.x = path_get_x(objBKpath.mypath, _init_pp);
                        objBKpath.y = path_get_y(objBKpath.mypath, _init_pp);
                        for (var _fpi = 1; _fpi <= 4; _fpi += 1)
                        {
                            var _ft_t = foot[_fpi];
                            if (instance_exists(_ft_t) && variable_instance_exists(_ft_t, "TARGET") && instance_exists(_ft_t.TARGET))
                            {
                                var _t_pp = path_get_nearest_pos(objBKpath.mypath, coop_bk_to_fx[_fpi], coop_bk_to_fy[_fpi]);
                                _ft_t.TARGET.path_position = _t_pp;
                                _ft_t.TARGET.pOsition = _t_pp;
                                _ft_t.TARGET.x = coop_bk_to_fx[_fpi];
                                _ft_t.TARGET.y = coop_bk_to_fy[_fpi];
                                _ft_t.TARGET.SetStep = 0;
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

                if (bk_door && !bk_dead && !scrCoopHasBlafknoftRightDoor())
                {
                    instance_create(1360, 544, objBKrockdoor);
                    if (scrCoopCanPlayBlafknoftSfx(14, 500))
                    {
                        scrSound(14);
                    }
                    scrShakeScreen(3);
                }

                if ((prev_m == 7.2 || prev_m == 7.3) && M == 8 && !bk_dead)
                {
                    if (scrCoopCanPlayBlafknoftSfx(4, 450))
                    {
                        scrSound(4);
                    }
                }
                if (prev_m == 5 && M == 5.1 && !bk_dead)
                {
                    if (scrCoopCanPlayBlafknoftSfx(9, 300))
                    {
                        scrSound(9);
                    }
                    repeat (26)
                    {
                        scrParticle((_rx_x - (0.5 * sprite_width)) + random(sprite_width), _rx_y + 334 + random(40), 26, 1);
                    }
                    repeat (22)
                    {
                        scrParticle((_rx_x - (0.5 * sprite_width)) + random(sprite_width), (_rx_y + 314) - random(50), 27, 1);
                    }
                    scrShakeScreen(5);
                }
                if (prev_m != 7 && prev_m != 7.1 && prev_m != 7.2 && prev_m != 7.3 && M == 7)
                {
                    if (scrCoopCanPlayBlafknoftSfx(3, 500))
                    {
                        scrSound(3);
                    }
                }

                if (prev_m >= 5 && prev_m < 6 && M >= 9 && !bk_dead)
                {
                    var _slam_it = instance_create(_rx_x, _rx_y + 60, objBKhurtfoot);
                    _slam_it.image_xscale = 50;
                    _slam_it.image_yscale = 20;
                    if (scrCoopCanPlayBlafknoftSfx(1, 350))
                    {
                        scrSound(1);
                    }
                    scrShakeScreen(4);
                }
                else if (prev_m < 9 && !(prev_m >= 5 && prev_m < 6) && M >= 9 && !bk_dead)
                {
                    if (scrCoopCanPlayBlafknoftSfx(1, 350))
                    {
                        scrSound(1);
                    }
                    scrShakeScreen(3);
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
                coop_kboss_has_net = true;
                coop_kboss_net_x = x;
                coop_kboss_net_y = y;
                coop_kboss_net_vx = 0;
                coop_kboss_net_vy = 0;
                coop_kboss_pkt_fresh = false;
                coop_kboss_extrap_f = 0;
                coop_bk_render_x = x;
                coop_bk_render_y = y;
                coop_bk_has_render_xy = true;
                scrCoopSyncBlafknoftRockPose();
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
                    var was_intro = INTRODUCTION;
                    var was_m72 = (M == 7.2);
                    if (!INTRODUCTION)
                    {
                        INTRODUCTION = true;
                        if (scrCoopHasBlafknoftRightDoor())
                        {
                            coop_bk_intro_played = false;
                            coop_bk_intro_ms = current_time - 7000;
                        }
                        else if (!variable_instance_exists(id, "coop_bk_intro_played") || !coop_bk_intro_played)
                        {
                            coop_bk_intro_played = true;
                            coop_bk_intro_ms = current_time;
                            if (!audio_is_playing(764) && (global.music_event != 1 || global.music_event_song_playing != 762))
                            {
                                coop_bk_intro_snd = scrMusic(764, false);
                            }
                        }
                    }
                    if (M == 7.2)
                    {
                        M = 8;
                        UPPPspd = 20;
                    }
                    if (!DEAD && ((was_m72 && M == 8) || (!was_intro && INTRODUCTION)))
                    {
                        if (scrCoopCanPlayBlafknoftSfx(4, 450))
                        {
                            scrSound(4);
                        }
                    }
                    if (!instance_exists(objBKrock))
                    {
                        instance_create(x, y, objBKrock);
                    }
                }
                scrCoopEnsureBlafknoftBossHP(tr_hp1, tr_hp2);
                scrCoopEnsureBlafknoftBattleBgm(instance_find(objBlafknoft, 0));
                if (!instance_exists(objBossCameraV2) && instance_exists(objCamera))
                {
                    scrBossCameraCreate();
                }
            }
            return 1;

        case 9:
            if (audio_is_playing(764))
            {
                audio_stop_sound(764);
            }
            global.boss[4] = 1;
            global.RVAR[4] = true;
            scrCoopBossKernelSlideOutBossHP();
            if (instance_exists(objBlafknoft))
            {
                var _bk_rx9 = instance_find(objBlafknoft, 0);
                scrCoopTriggerBlafknoftImplodeLoot();
                if (instance_exists(_bk_rx9) && (_bk_rx9.y < 1060 || !(_bk_rx9.M == 7.1 && _bk_rx9.UPPP <= -185)))
                {
                    with (_bk_rx9)
                    {
                        DEAD = true;
                        if (!variable_instance_exists(id, "coop_bk_finishing_sink") || !coop_bk_finishing_sink)
                        {
                            coop_bk_finishing_sink = true;
                            coop_kboss_lock_pos = true;
                            coop_bk_sink_ticks = 0;
                            coop_sink_x = x;
                            var _sum_fy = 0;
                            var _cnt_fy = 0;
                            for (var _sfi9 = 1; _sfi9 <= 4; _sfi9 += 1)
                            {
                                if (instance_exists(foot[_sfi9]))
                                {
                                    coop_sink_fx[_sfi9] = foot[_sfi9].x;
                                    if (foot[_sfi9].y > 860)
                                    {
                                        _sum_fy += foot[_sfi9].y;
                                        _cnt_fy += 1;
                                    }
                                }
                                else
                                {
                                    coop_sink_fx[_sfi9] = x + ((_sfi9 == 1) ? 100 : ((_sfi9 == 2) ? 36 : ((_sfi9 == 3) ? -36 : -100)));
                                }
                            }
                            if (_cnt_fy > 0)
                            {
                                coop_sink_foot_y = max(_sum_fy / _cnt_fy, 940);
                            }
                            else
                            {
                                coop_sink_foot_y = max(y + 56, 940);
                            }
                            UPPP = clamp(coop_sink_foot_y - y, -184, 66);
                            M = 7;
                            ANGLE = 0;
                            image_angle = 0;
                            coop_bk_net_ang = 0;
                            if (feetGoUnder < 0)
                            {
                                feetGoUnder = 0;
                            }
                            coop_kboss_net_x = coop_sink_x;
                            coop_kboss_net_y = coop_sink_foot_y - UPPP;
                            coop_kboss_net_vx = 0;
                            coop_kboss_net_vy = 0;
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
                        var _prev_rimg = clamp(round(image_index), 0, 4);
                        Hp[1] = max(1, pup_target_hp1);
                        image_index = clamp(round((1 - (Hp[1] / max(1, Hp[2]))) * 4), 0, 4);
                        if (image_index > _prev_rimg)
                        {
                            if (scrCoopCanPlayBlafknoftSfx(6, 200))
                            {
                                scrSound(6);
                            }
                            AngShake2 = max(AngShake2, 2);
                        }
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
            var _rock_just_spawned11 = false;
            if (!instance_exists(objBKrock) && instance_exists(objBlafknoft) && !_bk11_dead && auth_hp1 > 0)
            {
                with (objBlafknoft)
                {
                    instance_create(x, y, objBKrock);
                }
                _rock_just_spawned11 = true;
            }
            if (instance_exists(objBKrock))
            {
                var bkr_hp = instance_find(objBKrock, 0);
                var eff_hp2 = (auth_hp2 > 0) ? auth_hp2 : max(1, bkr_hp.Hp[2]);
                var safe_hp1 = _bk11_dead ? 0 : max(1, auth_hp1);
                global.coop_kboss_io_hp1 = safe_hp1;
                with (objBKrock)
                {
                    var _prev_rimg = clamp(round(image_index), 0, 4);
                    image_index = clamp(round((1 - (max(0, auth_hp1) / eff_hp2)) * 4), 0, 4);
                    if (!_rock_just_spawned11 && !_bk11_dead && auth_hp1 > 0 && image_index > _prev_rimg)
                    {
                        if (scrCoopCanPlayBlafknoftSfx(6, 200))
                        {
                            scrSound(6);
                        }
                        AngShake2 = max(AngShake2, 2);
                    }
                }
                if (!instance_exists(objBossHP) && auth_hp1 > 0 && instance_exists(objBlafknoft) && objBlafknoft.INTRODUCTION && !_bk11_dead)
                {
                    scrCoopEnsureBlafknoftBossHP(safe_hp1, auth_hp2);
                }
                return bkr_hp;
            }
            return noone;

        case 12:
            if (audio_is_playing(764))
            {
                audio_stop_sound(764);
            }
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
            if (!instance_exists(mk))
            {
                return noone;
            }
            if (mk.DEAD)
            {
                return -2;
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
                    stretchmouthPlus = 0;
                    pot_y = 0;
                    pot_vsp = 0;
                    wiggle_a = 0;
                    wiggle_w = 0;
                    wiggle = 0;
                    headang = 0;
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
                var _kn_buik = variable_instance_exists(id, "ballen_in_mijn_buik") ? clamp(round(ballen_in_mijn_buik), 0, 63) : 0;
                _ff = _ff | ((_kn_buik & 63) << 8);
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
                var _rx_buik = (form_flags >> 8) & 63;
                ballen_in_mijn_buik = _rx_buik;
                if (STAGE != 1 || ballen_in_mijn_buik_prev > _rx_buik)
                {
                    ballen_in_mijn_buik_prev = _rx_buik;
                }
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

// ----------------------------------------------------------------------------
// Shared Helpers for Final Boss Bankkrent Phase 1 (bkind=13) & Phase 2 (bkind=12)
// ----------------------------------------------------------------------------
function scrCoopFilterBankkrentEyeAtk(arg0)
{
    var atk = arg0;
    if (atk <= 0 || !instance_exists(atk))
    {
        return false;
    }
    if (atk.object_index == obj_coop_atk_dummy || (variable_instance_exists(atk, "coop_is_dummy") && atk.coop_is_dummy))
    {
        atk.x = -99999;
        atk.y = -99999;
        return false;
    }
    if (variable_instance_exists(atk, "coop_is_remote") && atk.coop_is_remote)
    {
        with (atk)
        {
            plop = 1;
            instance_destroy();
        }
        return false;
    }
    return true;
}

function scrCoopIsBankkrent2Puppet()
{
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0 || scrCoopIsInTitleScreen())
    {
        return false;
    }
    var my_rm = scrCoopGetActualRoom();
    if (my_rm < 0 || scrCoopSameRoomCount() <= 0)
    {
        return false;
    }
    return !scrCoopAmIBossAuthority(my_rm);
}

function scrCoopShouldSuppressBankkrentP1Ai()
{
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0 || scrCoopIsInTitleScreen())
    {
        return false;
    }
    var my_rm = scrCoopGetActualRoom();
    if (my_rm != rm_39_402 || scrCoopSameRoomCount() <= 0 || scrCoopAmIBossAuthority(my_rm))
    {
        return false;
    }
    if (instance_exists(objBankkrentBossController) && (objBankkrentBossController.Crying || objBankkrentBossController.Dissapear || objBankkrentBossController.FadeOut))
    {
        return false;
    }
    return true;
}

function scrCoopShouldSuppressBankkrentBlink()
{
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0 || scrCoopIsInTitleScreen())
    {
        return false;
    }
    var my_rm = scrCoopGetActualRoom();
    if (my_rm < 0 || scrCoopSameRoomCount() <= 0 || scrCoopAmIBossAuthority(my_rm))
    {
        return false;
    }
    if ((my_rm == rm_1002_8 || my_rm == rm_1002_8_undefinitive) && instance_exists(objBankkrentDefinitiveController))
    {
        var _bk2 = instance_find(objBankkrentDefinitiveController, 0);
        return (_bk2.ACTIVE && !_bk2.final_cutscene);
    }
    if (my_rm == rm_39_402)
    {
        if (instance_exists(objBankkrentDefinitivePhase1Controller) && objBankkrentDefinitivePhase1Controller.Hp[1] > 0)
        {
            return true;
        }
        if (instance_exists(objBankkrentBossController))
        {
            var _bk1 = instance_find(objBankkrentBossController, 0);
            return (_bk1.BOSS_FASE == 1 && _bk1.Hitable && !_bk1.Crying && !_bk1.Dissapear);
        }
    }
    return false;
}

function scrCoopCanOverrideBankkrentLookTarget(arg0)
{
    var bk_body = arg0;
    if (bk_body == noone || bk_body <= 0 || !instance_exists(bk_body) || instance_exists(objDSendgameController))
    {
        return false;
    }
    var cur_lt = variable_instance_exists(bk_body, "LookTarget") ? bk_body.LookTarget : -1;
    if (cur_lt > 0 && instance_exists(cur_lt))
    {
        var lt_obj = cur_lt.object_index;
        if (lt_obj == objLastMudBall || lt_obj == objBlank || lt_obj == objBankkrentLightblockmud || lt_obj == objDSendgameController)
        {
            return false;
        }
    }
    var my_rm = scrCoopGetActualRoom();
    if ((my_rm == rm_1002_8 || my_rm == rm_1002_8_undefinitive) && instance_exists(objBankkrentDefinitiveController))
    {
        var _bk2 = instance_find(objBankkrentDefinitiveController, 0);
        return (_bk2.ACTIVE && !_bk2.final_cutscene);
    }
    if (my_rm == rm_39_402)
    {
        if (instance_exists(objBankkrentBossController))
        {
            var _bkc = instance_find(objBankkrentBossController, 0);
            if (_bkc.Crying || _bkc.Dissapear || _bkc.FadeOut)
            {
                return false;
            }
        }
        if (instance_exists(objBankkrentDefinitivePhase1Controller))
        {
            var _bkp1 = instance_find(objBankkrentDefinitivePhase1Controller, 0);
            return (_bkp1.Hp[1] > 0 && _bkp1.state >= 4);
        }
        if (instance_exists(objBankkrentBossController))
        {
            var _bk1 = instance_find(objBankkrentBossController, 0);
            return (_bk1.BOSS_FASE == 1 && _bk1.STAGE >= 1 && _bk1.Hitable);
        }
    }
    return false;
}

function scrCoopPackBankkrentBodyToIo()
{
    global.coop_kboss_io_spr = 0;
    var _auth_tgt = scrCoopAnyLivingTargetInst();
    var _tpid = scrCoopIsTargetPlayerAlive(_auth_tgt) ? scrCoopGetPlayerInstPid(_auth_tgt) : 0;
    global.coop_kboss_io_flags = global.coop_kboss_io_flags | ((_tpid & 7) << 10);
    if (!instance_exists(objBankkrent))
    {
        return 0;
    }
    var bk_body = instance_find(objBankkrent, 0);
    if (_auth_tgt != noone && instance_exists(_auth_tgt) && scrCoopCanOverrideBankkrentLookTarget(bk_body))
    {
        if (bk_body.LookTarget != _auth_tgt)
        {
            bk_body.LookTarget = _auth_tgt;
        }
    }
    var _bvx = bk_body.hsp;
    var _bvy = bk_body.vsp;
    if (abs(_bvx) < 0.001)
    {
        _bvx = bk_body.x - bk_body.xprevious;
    }
    if (abs(_bvy) < 0.001)
    {
        _bvy = bk_body.y - bk_body.yprevious;
    }
    global.coop_kboss_io_x = bk_body.x;
    global.coop_kboss_io_y = bk_body.y;
    global.coop_kboss_io_vx = _bvx;
    global.coop_kboss_io_vy = _bvy;
    global.coop_kboss_io_img = bk_body.SCALE;
    global.coop_kboss_io_sub = bk_body.slokopsize;
    global.coop_kboss_io_xs = bk_body.AniBlink;
    global.coop_kboss_io_ys = bk_body.mouth_img;
    global.coop_kboss_io_ang = bk_body.brow_img;
    global.coop_kboss_io_blend = clamp(round(bk_body.mouthBack_img), 0, 31);
    global.coop_kboss_io_alpha = bk_body.image_alpha;
    global.coop_kboss_io_dir = (bk_body.head_dir < 0) ? -1 : 1;
    var _bk_var = (bk_body.head == 623) ? 1 : ((bk_body.head == 621) ? 2 : 0);
    global.coop_kboss_io_flags = global.coop_kboss_io_flags | ((_bk_var & 3) << 5);
    return 1;
}

function scrCoopApplyBankkrentBodySnapFromIo(arg0)
{
    if (!instance_exists(objBankkrent))
    {
        return 0;
    }
    var _bk_warping = arg0;
    var form_flags = global.coop_kboss_io_flags;
    var rx = global.coop_kboss_io_x;
    var ry = global.coop_kboss_io_y;
    var rvx = global.coop_kboss_io_vx;
    var rvy = global.coop_kboss_io_vy;
    var r_img_idx = global.coop_kboss_io_img;
    var r_sub_img = global.coop_kboss_io_sub;
    var r_xs = global.coop_kboss_io_xs;
    var r_ys = global.coop_kboss_io_ys;
    var r_ang = global.coop_kboss_io_ang;
    var r_blend = global.coop_kboss_io_blend;
    var r_alpha = global.coop_kboss_io_alpha;
    var r_dir = global.coop_kboss_io_dir;
    var _want_bk_var = (form_flags >> 5) & 3;
    var _want_tpid = (form_flags >> 10) & 7;
    var _look_inst = (_want_tpid >= 1 && _want_tpid <= 4) ? scrCoopResolveLivingPlayerByPid(_want_tpid) : noone;
    if (_look_inst == noone)
    {
        _look_inst = scrCoopPickDeterministicLivingPlayer(0);
    }

    with (objBankkrent)
    {
        coop_bk_net_tpid = _want_tpid;
        if (_look_inst != noone && instance_exists(_look_inst) && scrCoopCanOverrideBankkrentLookTarget(id))
        {
            LookTarget = _look_inst;
        }
        var _cur_bk_var = (head == 623) ? 1 : ((head == 621) ? 2 : 0);
        if (_want_bk_var != _cur_bk_var && _want_bk_var <= 2)
        {
            var _base_skin = make_color_rgb(176, 117, 71);
            if (_want_bk_var == 1)
            {
                head = 623;
                nose = 630;
                mouth = 624;
                skin_colour = merge_colour(_base_skin, c_yellow, 0.2);
            }
            else if (_want_bk_var == 2)
            {
                head = 621;
                nose = 629;
                mouth = 625;
                skin_colour = merge_colour(_base_skin, c_red, 0.15);
            }
            else
            {
                head = 620;
                nose = 629;
                mouth = 624;
                skin_colour = _base_skin;
            }
            colorOut = skin_colour;
            scrBankkrentAppearence();
            LEFT_EYE_X = myX - (SCALE * eyeLWide);
            RIGHT_EYE_X = myX + (SCALE * eyeRWide);
            LEFT_EYE_Y = myY + eyeLDown;
            RIGHT_EYE_Y = myY + eyeRDown;
        }
        var _bk_first = (!variable_instance_exists(id, "coop_bk_has_net") || !coop_bk_has_net);
        coop_bk_has_net = true;
        coop_bk_pkt_fresh = true;
        coop_bk_extrap_f = 0;
        coop_bk_net_x = rx;
        coop_bk_net_y = ry;
        coop_bk_net_vx = rvx;
        coop_bk_net_vy = rvy;
        coop_bk_net_scale = (r_img_idx > 0) ? r_img_idx : 1;
        coop_bk_net_slokop = r_sub_img;
        coop_bk_net_blink = round(r_xs);
        coop_bk_net_mouth = round(r_ys);
        coop_bk_net_brow = round(r_ang);
        coop_bk_net_mback = clamp(round(r_blend), 0, 31);
        coop_bk_net_alpha = r_alpha;
        coop_bk_net_dir = (r_dir < 0) ? -1 : 1;
        coop_bk_net_warping = _bk_warping;
        if (_bk_first || _bk_warping || point_distance(x, y, rx, ry) > 140)
        {
            var _sdx = rx - x;
            var _sdy = ry - y;
            x = rx;
            y = ry;
            xprevious = rx;
            yprevious = ry;
            myX = rx;
            myY = ry;
            LEFT_EYE_X += _sdx;
            RIGHT_EYE_X += _sdx;
            LEFT_EYE_Y += _sdy;
            RIGHT_EYE_Y += _sdy;
        }
    }
    return 1;
}

function scrCoopTickBankkrentPuppetBody()
{
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0 || scrCoopIsInTitleScreen())
    {
        return 0;
    }
    var my_rm = scrCoopGetActualRoom();
    if (my_rm < 0 || scrCoopSameRoomCount() <= 0 || scrCoopAmIBossAuthority(my_rm))
    {
        return 0;
    }
    if (!instance_exists(objBankkrent) || instance_exists(objDSendgameController))
    {
        return 0;
    }
    var _sync_active = false;
    if ((my_rm == rm_1002_8 || my_rm == rm_1002_8_undefinitive) && instance_exists(objBankkrentDefinitiveController))
    {
        var _bk2_s = instance_find(objBankkrentDefinitiveController, 0);
        _sync_active = (_bk2_s.ACTIVE && !_bk2_s.final_cutscene);
    }
    else if (my_rm == rm_39_402)
    {
        var _p1_crying = (instance_exists(objBankkrentBossController) && (objBankkrentBossController.Crying || objBankkrentBossController.Dissapear || objBankkrentBossController.FadeOut));
        if (!_p1_crying)
        {
            if (instance_exists(objBankkrentDefinitivePhase1Controller) && objBankkrentDefinitivePhase1Controller.Hp[1] > 0)
            {
                _sync_active = true;
            }
            else if (instance_exists(objBankkrentBossController))
            {
                var _bk1_s = instance_find(objBankkrentBossController, 0);
                _sync_active = (_bk1_s.BOSS_FASE == 1 && _bk1_s.Hitable);
            }
        }
    }
    if (!_sync_active)
    {
        return 0;
    }
    with (objBankkrent)
    {
        if (!variable_instance_exists(id, "coop_bk_has_net") || !coop_bk_has_net)
        {
            return 0;
        }
        var _dt_bk = clamp(global.DELTA, 0.25, 2.5);
        if (!variable_instance_exists(id, "coop_bk_extrap_f"))
        {
            coop_bk_extrap_f = 0;
        }
        if (variable_instance_exists(id, "coop_bk_pkt_fresh") && coop_bk_pkt_fresh)
        {
            coop_bk_pkt_fresh = false;
        }
        else if (!coop_bk_net_warping && coop_bk_extrap_f < 3.0 && (abs(coop_bk_net_vx) > 0.01 || abs(coop_bk_net_vy) > 0.01))
        {
            var _step_bk = min(_dt_bk, 3.0 - coop_bk_extrap_f);
            var _damp_bk = clamp(1.0 - (0.22 * coop_bk_extrap_f), 0.30, 1.0);
            coop_bk_net_x += (coop_bk_net_vx * _step_bk * _damp_bk);
            coop_bk_net_y += (coop_bk_net_vy * _step_bk * _damp_bk);
            coop_bk_extrap_f += _step_bk;
        }
        var _eff_lead = 0.35 * clamp(1.0 - (coop_bk_extrap_f / 3.0), 0.0, 1.0);
        var _old_x = x;
        var _old_y = y;
        var _pred_x = coop_bk_net_x + (coop_bk_net_vx * _eff_lead);
        var _pred_y = coop_bk_net_y + (coop_bk_net_vy * _eff_lead);
        var _dist = point_distance(x, y, _pred_x, _pred_y);
        if (coop_bk_net_warping || _dist > 140)
        {
            x = coop_bk_net_x;
            y = coop_bk_net_y;
        }
        else if (_dist > 0.25)
        {
            var _bt = clamp(0.45 * _dt_bk, 0.22, 0.88);
            x = lerp(x, _pred_x, _bt);
            y = lerp(y, _pred_y, _bt);
        }
        else
        {
            x = _pred_x;
            y = _pred_y;
        }
        var _dx = x - _old_x;
        var _dy = y - _old_y;
        hsp = coop_bk_net_vx;
        vsp = coop_bk_net_vy;
        myX = x;
        myY = y;
        SCALE = coop_bk_net_scale;
        slokopsize = coop_bk_net_slokop;
        AniBlink = coop_bk_net_blink;
        mouth_img = coop_bk_net_mouth;
        brow_img = coop_bk_net_brow;
        mouthBack_img = coop_bk_net_mback;
        image_alpha = coop_bk_net_alpha;
        head_dir = coop_bk_net_dir;
        LEFT_EYE_X += _dx;
        RIGHT_EYE_X += _dx;
        LEFT_EYE_Y += _dy;
        RIGHT_EYE_Y += _dy;
        if (scrCoopCanOverrideBankkrentLookTarget(id) && !scrCoopIsTargetPlayerAlive(LookTarget))
        {
            var _rt_pid = variable_instance_exists(id, "coop_bk_net_tpid") ? coop_bk_net_tpid : 0;
            var _rt_inst = (_rt_pid >= 1 && _rt_pid <= 4) ? scrCoopResolveLivingPlayerByPid(_rt_pid) : noone;
            if (_rt_inst == noone)
            {
                _rt_inst = scrCoopPickDeterministicLivingPlayer(0);
            }
            if (_rt_inst != noone && instance_exists(_rt_inst))
            {
                LookTarget = _rt_inst;
            }
        }
    }
    return 1;
}

function scrCoopSyncRemoteBankkrentBody()
{
    return scrCoopTickBankkrentPuppetBody();
}

function scrCoopMarkBankkrentHealTierCrossed(arg0, arg1, arg2, arg3)
{
    var inst = arg0;
    var prev_hp1 = arg1;
    var cur_hp1 = arg2;
    var max_hp2 = max(1, arg3);
    if (inst == noone || !instance_exists(inst))
    {
        return 0;
    }
    if (!variable_instance_exists(inst, "coop_heal_tier_mask"))
    {
        inst.coop_heal_tier_mask = 0;
    }
    if (cur_hp1 >= (0.95 * max_hp2))
    {
        inst.coop_heal_tier_mask = 0;
        return 0;
    }
    var crossed = 0;
    if (cur_hp1 > 0)
    {
        if (prev_hp1 > (0.8 * max_hp2) && cur_hp1 <= (0.8 * max_hp2)) { crossed = crossed | 1; }
        if (prev_hp1 > (0.6 * max_hp2) && cur_hp1 <= (0.6 * max_hp2)) { crossed = crossed | 2; }
        if (prev_hp1 > (0.4 * max_hp2) && cur_hp1 <= (0.4 * max_hp2)) { crossed = crossed | 4; }
        if (prev_hp1 > (0.2 * max_hp2) && cur_hp1 <= (0.2 * max_hp2)) { crossed = crossed | 8; }
    }
    var newly_crossed = crossed & (~inst.coop_heal_tier_mask);
    inst.coop_heal_tier_mask = inst.coop_heal_tier_mask | crossed;
    return (newly_crossed != 0) ? 1 : 0;
}

function scrCoopTriggerBankkrentHealBurst(arg0, arg1)
{
    var inst = arg0;
    var is_p2 = arg1;
    if (inst == noone || !instance_exists(inst))
    {
        return 0;
    }
    with (inst)
    {
        var _orb_cnt = variable_instance_exists(id, "HEAL_bonus_bar") ? HEAL_bonus_bar : (is_p2 ? 25 : 16);
        repeat (_orb_cnt)
        {
            instance_create(x, y, objHp1);
        }
        scrSoundSpec(378);
        scrWaterUps(20, 8388736);
        scrShakeScreen(15);
        if (is_p2)
        {
            knockback_animation = 50;
        }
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
    return 1;
}

function scrCoopPlayBankkrentEyeHitFx(arg0)
{
    var hx = arg0;
    if (!instance_exists(objBankkrent))
    {
        return 0;
    }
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
    return 1;
}

function scrCoopEnsureBankkrentP1BorderBlocks()
{
    if (room != rm_39_402)
    {
        return 0;
    }
    var ty = 0;
    var at = 0;
    repeat (12)
    {
        if (!collision_rectangle(4, ty, 32, ty + 32, objBankkrentBlock, false, true))
        {
            var c_left = instance_create(16, ty, objBankkrentBlock);
            with (c_left)
            {
                move_snap(16, 16);
                image_index = 0;
                alarm[0] = -1;
                alarmSet(1, alarm[1] + at);
            }
        }
        at += 2;
        if (!collision_rectangle(672, ty, 700, ty + 32, objBankkrentBlock, false, true))
        {
            var c_right = instance_create(684, ty, objBankkrentBlock);
            with (c_right)
            {
                move_snap(16, 16);
                image_index = 0;
                alarm[0] = -1;
                alarmSet(1, alarm[1] + at);
            }
        }
        ty += 48;
        at += 2;
    }
    return 1;
}

function scrCoopRestoreBankkrentP1Sky()
{
    var _bg10 = layer_get_id("BG_10");
    if (_bg10 != -1)
    {
        layer_set_visible(_bg10, true);
    }
    with (objBlockJT)
    {
        if (object_index == objBlockJT)
        {
            y = ystart;
        }
    }
    with (objBackgroundMudstream)
    {
        layer_background_xscale(mud_bg1, 1);
        layer_background_yscale(mud_bg1, 1);
        layer_background_xscale(mud_bg2, 1);
        layer_background_yscale(mud_bg2, 1);
        var _m1 = layer_get_id("mudbg1");
        var _m2 = layer_get_id("mudbg2");
        if (_m1 != -1) { layer_vspeed(_m1, original_background_vspeed[2]); }
        if (_m2 != -1) { layer_vspeed(_m2, original_background_vspeed[3]); }
    }
    with (objBezierRopeWFlags)
    {
        visible = true;
    }
    return 1;
}

function scrCoopWakeUpBankkrentPhase1(arg0, arg1)
{
    var want_hp1 = arg0;
    var want_hp2 = arg1;
    if (!instance_exists(objBankkrentBossController))
    {
        return 0;
    }
    scrCancelAllDialoguesAndChoices();
    if (!instance_exists(objInventory) && instance_exists(parMenu))
    {
        with (parMenu) { instance_destroy(); }
    }
    if (instance_exists(objBobo) && (!variable_global_exists("coop_downed") || !global.coop_downed))
    {
        objBobo.PARALYZED = 0;
    }
    if (instance_exists(objBankkrent))
    {
        with (objBankkrent)
        {
            alarm[1] = -1;
            LookTarget = instance_exists(objBobo) ? objBobo.id : -1;
        }
    }
    var _bkc = instance_find(objBankkrentBossController, 0);
    var _had_bhp = instance_exists(objBossHP);
    with (_bkc)
    {
        if (!variable_instance_exists(id, "Hp"))
        {
            scrEnemyHP();
        }
        if (STAGE < 1)
        {
            Hitable = true;
            STAGE = 1;
            Walls = true;
            WallStrategy = 0;
            WallAmmo = 20;
            ShootAmmo = 10;
            alarm[11] = -1;
            if (CheckAlarm(3) <= 0)
            {
                alarmSet(3, 350);
            }
            if (!instance_exists(objDSBliekenJumpin))
            {
                instance_create(x, y, objDSBliekenJumpin);
            }
            if (instance_exists(objBliek1))
            {
                with (objBliek1) { face_img = choose(4, 5); }
            }
        }
    }
    if (!_had_bhp)
    {
        scrMusicEvent(849);
    }
    var _final_hp2 = (want_hp2 > 0) ? want_hp2 : _bkc.Hp[2];
    var _final_hp1 = clamp(want_hp1, 1, max(1, _final_hp2));
    scrCoopEnsureBossHPForInstance(_bkc, _final_hp1, _final_hp2, "wake_bankkrent_p1");
    return 1;
}

function scrCoopFinalizeBankkrentPhase1()
{
    var force_definitive = (argument_count > 0) ? argument[0] : false;
    scrCancelAllDialoguesAndChoices();
    if (!instance_exists(objInventory) && instance_exists(parMenu))
    {
        with (parMenu) { instance_destroy(); }
    }
    if (instance_exists(objBankkrent))
    {
        with (objBankkrent)
        {
            alarm[1] = -1;
        }
    }
    if (instance_exists(objBobo) && (!variable_global_exists("coop_downed") || !global.coop_downed))
    {
        objBobo.PARALYZED = 0;
    }

    if (!instance_exists(objBankkrentDefinitivePhase1Controller) && force_definitive)
    {
        var _sp_x = instance_exists(objBankkrent) ? objBankkrent.x : 352;
        var _sp_y = instance_exists(objBankkrent) ? objBankkrent.y : 240;
        global.coop_force_spawning_boss = true;
        var _np1 = instance_create(_sp_x, _sp_y, objBankkrentDefinitivePhase1Controller);
        if (instance_exists(_np1))
        {
            _np1.INITIALYZED = true;
            _np1.state = 4;
        }
        global.coop_force_spawning_boss = false;
    }

    if (instance_exists(objBankkrentDefinitivePhase1Controller))
    {
        with (objBankkrentDefinitivePhase1Controller)
        {
            if (variable_instance_exists(id, "coop_p1_finalized") && coop_p1_finalized)
            {
                return 0;
            }
            coop_p1_finalized = true;
            INITIALYZED = true;
            state = 4;
            Hp[1] = 0;
            if (instance_exists(objBossHP))
            {
                scrBossHPupdate();
            }
            scrScreenFlash(16777215, 1, 0.01);
            scrCoopRestoreBankkrentP1Sky();
            scrBosskill();
            scrParalyzeBoboAlarm(120);
            scrDropFullHP();
            scrSoundSpec(378);
            scrWaterUps(20, 8388736);
            scrShakeScreen(15);
            with (objBankkrentBossController)
            {
                scrBankkrentMove(7);
                Dissapear = false;
                alarmSet(0, 60);
                Crying = true;
                alarmSet(1, -1);
                alarmSet(2, -1);
                alarmSet(3, -1);
                alarmSet(4, -1);
                Puke = false;
                Shoot = false;
                Warp = false;
                Suck = false;
                Hitable = false;
                with (objBankkrent)
                {
                    var XxXx = choose(bbox_left, bbox_right, random(sprite_width));
                    var YyYy;
                    if (XxXx == bbox_left || XxXx == bbox_right)
                    {
                        YyYy = random(sprite_height);
                    }
                    else
                    {
                        YyYy = choose(bbox_top, bbox_bottom);
                    }
                    repeat (22)
                    {
                        scrDirtSplash(XxXx, YyYy, 5 - random(10), -random(10), 0.5 + random(0.25), 1722229, 1, 1);
                    }
                    mouth_img = 4;
                    AniBlink = 5;
                    brow_img = 4;
                    alarmSet(11, -1);
                    LookTarget = id;
                    alarmSet(10, 60);
                    FlashWhite = 2;
                    FlashRed = 1;
                }
                STAGE = 1;
                alarmSet(9, 120);
                if (instance_number(objBankkrentBlock))
                {
                    with (objBankkrentBlock)
                    {
                        if (x > 50 && x < (room_width - 50))
                        {
                            alarmSet(0, 1);
                        }
                        else
                        {
                            alarmSet(0, 1000 + irandom(400));
                        }
                    }
                }
            }
        }
        return 1;
    }

    if (instance_exists(objBankkrentBossController))
    {
        if (!variable_instance_exists(objBankkrentBossController, "Hp") || objBankkrentBossController.STAGE < 1)
        {
            scrCoopWakeUpBankkrentPhase1(1, 450);
        }
        if (instance_exists(objBankkrent))
        {
            with (objBankkrent)
            {
                alarm[1] = -1;
                AniBlink = 0;
            }
        }
        with (objBankkrentBossController)
        {
            Hp[1] = 0;
            if (instance_exists(objBossHP))
            {
                scrBossHPupdate();
            }
            if (!variable_global_exists("coop_handling_remote_bosskill") || !global.coop_handling_remote_bosskill)
            {
                scrEnemyDie();
            }
            if (!Crying && BOSS_FASE == 1)
            {
                Hitable = true;
                STAGE = 1;
                scrDayOne2_objBankkrentBossController_Step_3();
            }
        }
        return 1;
    }
    return 0;
}

function scrCoopClearBankkrentPrePhase2Cutscene(arg0)
{
    var grant_phase0_items = arg0;
    scrCancelAllDialoguesAndChoices();
    if (instance_exists(objBankkrentCutscenePrePhase2))
    {
        with (objBankkrentCutscenePrePhase2)
        {
            if (phase == 2 || phase == 3)
            {
                var _prev_it = PREV_ITEM;
                var _prev_col = PREV_COL;
                if (instance_exists(objBobo) && _prev_it > 0)
                {
                    with (objBobo) { scrWEAPTO(_prev_it, _prev_col); }
                }
            }
            else if (grant_phase0_items && phase == 0 && instance_exists(objBobo))
            {
                with (objBobo)
                {
                    if (!scrCheckWehaQ(75)) { scrAddItemToInventory(75); }
                    if (!scrCheckWehaQ(76)) { scrAddItemToInventory(76); }
                }
            }
            phase = 4;
            instance_destroy();
        }
    }
    if (instance_exists(objDSparalyzeBoboAlarm))
    {
        with (objDSparalyzeBoboAlarm) { instance_destroy(); }
    }
    if (!instance_exists(objInventory) && instance_exists(parMenu))
    {
        with (parMenu) { instance_destroy(); }
    }
    if (instance_exists(objBankkrent2introController))
    {
        with (objBankkrent2introController) { M = 2; }
    }
    return 1;
}

function scrCoopWakeUpBankkrentPhase2(arg0, arg1)
{
    var want_hp1 = arg0;
    var want_hp2 = arg1;
    if (!instance_exists(objBankkrentDefinitiveController))
    {
        return 0;
    }
    scrCoopClearBankkrentPrePhase2Cutscene(true);
    if (instance_exists(objBKSolidWall))
    {
        with (objBKSolidWall) { AppearM = 1; }
    }
    if (instance_exists(objBobo))
    {
        with (objBobo)
        {
            if (x < 1016)
            {
                x = 1024;
                if (y < 760 || y > 960 || place_meeting(x, y, parSolid))
                {
                    y = 910;
                }
                xprevious = x;
                yprevious = y;
            }
            if (!variable_global_exists("coop_downed") || !global.coop_downed)
            {
                PARALYZED = 0;
            }
        }
    }
    var _bk2 = instance_find(objBankkrentDefinitiveController, 0);
    with (_bk2)
    {
        if (!ACTIVE && !final_cutscene)
        {
            if (want_hp2 > 0)
            {
                var _eff_m2 = max(1.0, scrCoopGetBossHpMultiplier());
                coop_base_hp2 = (variable_instance_exists(id, "coop_orig_single_hp2") && coop_orig_single_hp2 > 0) ? coop_orig_single_hp2 : max(1, round(want_hp2 / _eff_m2));
                coop_applied_mult = _eff_m2;
                Hp[2] = want_hp2;
                Hp[1] = clamp((want_hp1 > 0) ? want_hp1 : want_hp2, 1, want_hp2);
            }
            coop_remote_init_wake = true;
            INIT = true;
        }
    }
    return 1;
}

function scrCoopFinalizeBankkrentPhase2()
{
    scrCoopClearBankkrentPrePhase2Cutscene(false);
    var _done = 0;
    if (instance_exists(objBankkrentDefinitiveController))
    {
        with (objBankkrentDefinitiveController)
        {
            INIT = false;
            ACTIVE = true;
            LightHP = 0;
            coop_auth_light_hp = 0;
            LightHP_percentage = 0;
            final_cutscene_buildup = 0;
            if (!instance_number(objDSendgameController))
            {
                instance_create(1264, 812, objDSendgameController);
            }
            final_cutscene = true;
        }
        _done = 1;
    }
    if (global.coop_kboss_room == rm_1002_8)
    {
        scrCoopBossKernelSetPhase(rm_1002_8, 12, 3);
    }
    global.coop_kboss_owner_pid = 0;
    global.coop_kboss_takeover_pending = false;
    if (variable_global_exists("coop_downed") && global.coop_downed)
    {
        scrCoopReviveLocalPlayer(0.5, true);
    }
    return _done;
}

// ----------------------------------------------------------------------------
// bkind = 13: Bankkrent Phase 1 (rm_39_402, Definitive + Classic P1, boss_id = 15)
// ----------------------------------------------------------------------------
function scrCoopBossDrv_BankkrentP1(arg0, arg1, arg2)
{
    var op = arg0;
    var inst = arg1;
    var extra = arg2;

    switch (op)
    {
        case 1:
            if (instance_exists(objBankkrentDefinitivePhase1Controller))
            {
                var p1d = instance_find(objBankkrentDefinitivePhase1Controller, 0);
                if (instance_exists(p1d))
                {
                    if ((variable_instance_exists(p1d, "coop_p1_finalized") && p1d.coop_p1_finalized) || p1d.Hp[1] <= 0)
                    {
                        return -2;
                    }
                    return p1d;
                }
            }
            if (room == rm_39_402 && instance_exists(objBankkrentBossController))
            {
                var p1c = instance_find(objBankkrentBossController, 0);
                if (instance_exists(p1c) && variable_instance_exists(p1c, "BOSS_FASE") && p1c.BOSS_FASE == 1)
                {
                    if ((variable_instance_exists(p1c, "Crying") && p1c.Crying) || (variable_instance_exists(p1c, "Dissapear") && p1c.Dissapear) || (variable_instance_exists(p1c, "FadeOut") && p1c.FadeOut))
                    {
                        return -2;
                    }
                    if ((variable_instance_exists(p1c, "Hitable") && p1c.Hitable && variable_instance_exists(p1c, "Hp") && p1c.Hp[1] > 0) || instance_exists(objBossHP) || (global.coop_kboss_room == rm_39_402 && global.coop_kboss_phase == 2))
                    {
                        return p1c;
                    }
                    return -2;
                }
            }
            return noone;

        case 2:
            if (inst == noone || !instance_exists(inst))
            {
                return 0;
            }
            return 1;

        case 3:
            scrCoopTickBankkrentPuppetBody();
            if (inst != noone && instance_exists(inst) && variable_instance_exists(inst, "Hp") && global.coop_kboss_phase < 3)
            {
                if (inst.Hp[1] < 1)
                {
                    inst.Hp[1] = 1;
                }
            }
            return 1;

        case 4:
            if (inst == noone || !instance_exists(inst))
            {
                return 0;
            }
            if (instance_exists(objBankkrent))
            {
                objBankkrent.coop_bk_net_warping = false;
                if (objBankkrent.SCALE <= 0) { objBankkrent.SCALE = 1; }
                if (objBankkrent.slokopsize <= 0) { objBankkrent.slokopsize = 2; }
                if (instance_exists(objBobo)) { objBankkrent.LookTarget = objBobo.id; }
            }
            if (inst.object_index == objBankkrentDefinitivePhase1Controller)
            {
                inst.INITIALYZED = true;
                if (inst.state < 3)
                {
                    inst.state = 4;
                    inst.prog = 0;
                }
                scrCoopEnsureBankkrentP1BorderBlocks();
                if (instance_exists(objBankkrentBossController))
                {
                    with (objBankkrentBossController)
                    {
                        Warp = 0;
                        if (!Crying && STAGE < 1)
                        {
                            STAGE = 1;
                            Hitable = true;
                        }
                    }
                }
            }
            else if (inst.object_index == objBankkrentBossController)
            {
                with (inst)
                {
                    Warp = 0;
                    if (!Crying && STAGE < 1)
                    {
                        STAGE = 1;
                        Hitable = true;
                    }
                }
            }
            return 1;

        case 5:
            if (inst == noone || !instance_exists(inst))
            {
                return -1;
            }
            scrCoopPackBankkrentBodyToIo();
            with (inst)
            {
                var _ff = global.coop_kboss_io_flags;
                if (object_index == objBankkrentDefinitivePhase1Controller)
                {
                    if (INITIALYZED) { _ff = _ff | 1; }
                    var _p1_mov = 0;
                    if (instance_exists(objBankkrentBossController))
                    {
                        with (objBankkrentBossController)
                        {
                            if (Crying) { _ff = _ff | 2; }
                            if (Warp != 0) { _ff = _ff | 4; }
                            _p1_mov = Suck ? 1 : (Shoot ? 2 : (Walls ? 3 : (PrePuke ? 4 : 0)));
                        }
                    }
                    global.coop_kboss_io_flags = _ff;
                    global.coop_kboss_io_bp1 = state;
                    global.coop_kboss_io_bp2 = prog;
                    global.coop_kboss_io_bp3 = _p1_mov;
                }
                else
                {
                    if (Hitable) { _ff = _ff | 1; }
                    if (Crying) { _ff = _ff | 2; }
                    if (Warp != 0) { _ff = _ff | 4; }
                    global.coop_kboss_io_flags = _ff;
                    global.coop_kboss_io_bp1 = STAGE;
                    global.coop_kboss_io_bp2 = VAR1;
                    global.coop_kboss_io_bp3 = Suck ? 1 : (Shoot ? 2 : (Walls ? 3 : (PrePuke ? 4 : 0)));
                }
            }
            return 1;

        case 6:
            var can_spawn = (extra != 0);
            var form_flags = global.coop_kboss_io_flags;
            var r_obj = global.coop_kboss_io_obj;
            var rx = global.coop_kboss_io_x;
            var ry = global.coop_kboss_io_y;
            var r_hp1 = global.coop_kboss_io_hp1;
            var r_hp2 = global.coop_kboss_io_hp2;

            var _p1_already_done = ((instance_exists(objBankkrentDefinitivePhase1Controller) && variable_instance_exists(objBankkrentDefinitivePhase1Controller, "coop_p1_finalized") && objBankkrentDefinitivePhase1Controller.coop_p1_finalized) ||
                (instance_exists(objBankkrentBossController) && (objBankkrentBossController.Crying || objBankkrentBossController.Dissapear || objBankkrentBossController.FadeOut)));
            if (_p1_already_done)
            {
                return (inst != noone && instance_exists(inst)) ? inst : noone;
            }

            if (r_obj == objBankkrentDefinitivePhase1Controller)
            {
                if (can_spawn && !instance_exists(objBankkrentDefinitivePhase1Controller) && r_hp1 > 0)
                {
                    scrCancelAllDialoguesAndChoices();
                    if (instance_exists(objBankkrent)) { with (objBankkrent) { alarm[1] = -1; } }
                    if (instance_exists(objBobo) && (!variable_global_exists("coop_downed") || !global.coop_downed)) { objBobo.PARALYZED = 0; }
                    global.coop_force_spawning_boss = true;
                    inst = instance_create(rx, ry, objBankkrentDefinitivePhase1Controller);
                    global.coop_force_spawning_boss = false;
                }
                if (instance_exists(objBankkrentDefinitivePhase1Controller))
                {
                    inst = instance_find(objBankkrentDefinitivePhase1Controller, 0);
                }
            }
            else if (r_obj == objBankkrentBossController && instance_exists(objBankkrentBossController) && r_hp1 > 0)
            {
                var _bk1_pre = instance_find(objBankkrentBossController, 0);
                if (!variable_instance_exists(_bk1_pre, "Hp") || _bk1_pre.STAGE < 1)
                {
                    scrCoopWakeUpBankkrentPhase1(r_hp1, r_hp2);
                }
                inst = _bk1_pre;
            }

            if (inst == noone || !instance_exists(inst))
            {
                return noone;
            }

            with (inst)
            {
                coop_net_tgt_pid = (form_flags >> 10) & 7;
                scrCoopBossTgtInst();
                if (variable_instance_exists(id, "Hp"))
                {
                    if (r_hp2 > 0)
                    {
                        Hp[2] = r_hp2;
                    }
                    if (r_hp1 > 0)
                    {
                        Hp[1] = max(1, r_hp1);
                    }
                }
                if (((form_flags & 16384) != 0) && r_hp1 > 0 && !instance_exists(objBossHP))
                {
                    scrCoopEnsureBossHPForInstance(id, max(1, r_hp1), r_hp2, "pkt33_bankkrent_p1");
                }
                else if (instance_exists(objBossHP))
                {
                    scrBossHPupdate();
                }
            }

            scrCoopApplyBankkrentBodySnapFromIo((form_flags & 4) != 0);
            scrCoopTickBankkrentPuppetBody();

            with (inst)
            {
                if (object_index == objBankkrentDefinitivePhase1Controller)
                {
                    var _p1_state = round(global.coop_kboss_io_bp1);
                    var _p1_prog = global.coop_kboss_io_bp2;
                    if (((form_flags & 1) != 0) && !INITIALYZED)
                    {
                        INITIALYZED = true;
                        scrMusicEvent(849);
                        if (!instance_exists(objDSBliekenJumpin))
                        {
                            instance_create(x, y, objDSBliekenJumpin);
                        }
                        if (instance_exists(objBliek1))
                        {
                            with (objBliek1) { face_img = choose(4, 5); }
                        }
                        scrCoopEnsureBankkrentP1BorderBlocks();
                    }
                    else if (INITIALYZED)
                    {
                        scrCoopEnsureBankkrentP1BorderBlocks();
                    }
                    if (_p1_state >= 4 && state < 4)
                    {
                        state = _p1_state;
                        prog = _p1_prog;
                    }
                    else if (_p1_state == 3 && state == 3 && _p1_prog > (prog + 15))
                    {
                        prog = _p1_prog;
                    }
                    if ((state >= 4 || (state == 3 && prog >= 70) || (_p1_state == 3 && _p1_prog >= 70)) && (!variable_instance_exists(id, "coop_p1_sky_cleared") || !coop_p1_sky_cleared))
                    {
                        coop_p1_sky_cleared = true;
                        global.Time = 0;
                        global.skytimeNight = 0;
                        scrLightDayNightChanges();
                        if (layer_exists("BG_10"))
                        {
                            layer_set_visible(layer_get_id("BG_10"), false);
                        }
                        with (objBlockJT)
                        {
                            if (object_index == objBlockJT && y < (ystart + 500))
                            {
                                y = ystart + 1000;
                            }
                        }
                        with (objBackgroundMudstream)
                        {
                            alarmSet(0, 1);
                            __background_set_colour(merge_colour(colday, colnight, global.skytimeNight));
                            layer_background_xscale(mud_bg1, 0.85);
                            layer_background_yscale(mud_bg1, 0.85);
                            layer_background_xscale(mud_bg2, 0.85);
                            layer_background_yscale(mud_bg2, 0.85);
                            var _p1_m1 = layer_get_id("mudbg1");
                            var _p1_m2 = layer_get_id("mudbg2");
                            if (_p1_m1 != -1) { layer_vspeed(_p1_m1, 3); }
                            if (_p1_m2 != -1) { layer_vspeed(_p1_m2, 2); }
                        }
                        with (objBezierRopeWFlags)
                        {
                            visible = false;
                        }
                    }
                    var _p1_sub_mov = round(global.coop_kboss_io_bp3);
                    if (_p1_sub_mov > 0 && instance_exists(objBankkrentBossController))
                    {
                        with (objBankkrentBossController)
                        {
                            if (BOSS_FASE == 1 && !Crying)
                            {
                                var _cmov = Suck ? 1 : (Shoot ? 2 : (Walls ? 3 : (PrePuke ? 4 : 0)));
                                if (_p1_sub_mov != _cmov)
                                {
                                    scrBankkrentMove(_p1_sub_mov);
                                }
                            }
                        }
                    }
                }
                else if (object_index == objBankkrentBossController && BOSS_FASE == 1 && !Crying)
                {
                    var _want_mov = round(global.coop_kboss_io_bp3);
                    var _cur_mov = Suck ? 1 : (Shoot ? 2 : (Walls ? 3 : (PrePuke ? 4 : 0)));
                    if (_want_mov > 0 && _want_mov != _cur_mov)
                    {
                        scrBankkrentMove(_want_mov);
                    }
                }
            }
            return instance_exists(inst) ? inst : noone;

        case 7:
            return 1;

        case 8:
            var tr_obj = global.coop_kboss_io_obj;
            var tr_hp1 = global.coop_kboss_io_hp1;
            var tr_hp2 = global.coop_kboss_io_hp2;
            if (tr_hp1 <= 0)
            {
                return 0;
            }
            if (tr_obj == objBankkrentBossController && !instance_exists(objBankkrentDefinitivePhase1Controller))
            {
                scrCoopWakeUpBankkrentPhase1(tr_hp1, tr_hp2);
                return 1;
            }
            scrCancelAllDialoguesAndChoices();
            if (instance_exists(objBankkrent))
            {
                with (objBankkrent) { alarm[1] = -1; }
            }
            if (instance_exists(objBobo) && (!variable_global_exists("coop_downed") || !global.coop_downed))
            {
                objBobo.PARALYZED = 0;
            }
            if (!instance_exists(objBankkrentDefinitivePhase1Controller))
            {
                global.coop_force_spawning_boss = true;
                instance_create(global.coop_kboss_io_x, global.coop_kboss_io_y, objBankkrentDefinitivePhase1Controller);
                global.coop_force_spawning_boss = false;
            }
            if (instance_exists(objBankkrentDefinitivePhase1Controller))
            {
                var _bkp1_inst = instance_find(objBankkrentDefinitivePhase1Controller, 0);
                var _bkp1_hp2 = (tr_hp2 > 0) ? tr_hp2 : _bkp1_inst.Hp[2];
                scrCoopEnsureBankkrentP1BorderBlocks();
                scrCoopEnsureBossHPForInstance(_bkp1_inst, clamp(tr_hp1, 1, max(1, _bkp1_hp2)), _bkp1_hp2, "pkt35_bankkrent_def_p1");
            }
            return 1;

        case 9:
            var _force_def_p1 = (global.coop_kboss_io_obj == objBankkrentDefinitivePhase1Controller || instance_exists(objBankkrentDefinitivePhase1Controller));
            scrCoopFinalizeBankkrentPhase1(_force_def_p1);
            return 4;

        case 10:
            var rm_id = global.coop_kboss_io_rm;
            var sender_pid = global.coop_kboss_io_sender;
            var dmg_val = global.coop_kboss_io_dmg;
            var post_hp1 = global.coop_kboss_io_hp1;
            var post_hp2 = global.coop_kboss_io_hp2;
            var hx = global.coop_kboss_io_hx;
            var hy = global.coop_kboss_io_hy;
            var hcol = global.coop_kboss_io_hcol;

            var hit_p1 = inst;
            if (hit_p1 == noone || !instance_exists(hit_p1))
            {
                if (instance_exists(objBankkrentDefinitivePhase1Controller))
                {
                    hit_p1 = instance_find(objBankkrentDefinitivePhase1Controller, 0);
                }
                else if (instance_exists(objBankkrentBossController))
                {
                    hit_p1 = instance_find(objBankkrentBossController, 0);
                }
            }
            if (hit_p1 == noone || !instance_exists(hit_p1))
            {
                return 1;
            }
            if (hit_p1.object_index == objBankkrentBossController && (!variable_instance_exists(hit_p1, "Hp") || hit_p1.STAGE < 1) && post_hp2 > 0)
            {
                scrCoopWakeUpBankkrentPhase1(max(1, post_hp1 + dmg_val), post_hp2);
            }
            if (!variable_instance_exists(hit_p1, "Hp"))
            {
                return 1;
            }

            var _pre_p1_hp1 = hit_p1.Hp[1];
            var dummy_p1 = scrCoopEnsureAtkDummy();
            if (dummy_p1 != noone && instance_exists(dummy_p1))
            {
                dummy_p1.coop_is_remote = true;
                dummy_p1.coop_is_dummy = true;
                dummy_p1.x = hx;
                dummy_p1.y = hy;
                dummy_p1.image_blend = hcol;
                dummy_p1.dmg = dmg_val;
                dummy_p1.hspeed = (hit_p1.x >= hx) ? 2 : -2;

                if (scrCoopAmIBossAuthority(rm_id))
                {
                    with (hit_p1)
                    {
                        if (post_hp2 > Hp[2]) { Hp[2] = post_hp2; }
                        scrEnemyGotHit(id, dummy_p1, 1, hx, hy, dmg_val, true);
                    }
                    scrCoopParkAtkDummy();
                    scrCoopPlayBankkrentEyeHitFx(hx);
                    if (instance_exists(hit_p1))
                    {
                        if (hit_p1.Hp[1] <= 0)
                        {
                            scrCoopBossKernelSendHpSync(13);
                            scrCoopFinalizeBankkrentPhase1(hit_p1.object_index == objBankkrentDefinitivePhase1Controller);
                            return 1;
                        }
                        if (hit_p1.object_index == objBankkrentDefinitivePhase1Controller && scrCoopMarkBankkrentHealTierCrossed(hit_p1, _pre_p1_hp1, hit_p1.Hp[1], hit_p1.Hp[2]))
                        {
                            scrCoopTriggerBankkrentHealBurst(hit_p1, false);
                        }
                        if (instance_exists(objBossHP))
                        {
                            with (hit_p1) { scrBossHPupdate(); }
                        }
                        scrCoopBossKernelSendHpSync(13);
                    }
                }
                else
                {
                    var _auth_p1 = scrCoopBossKernelTryGetAuthorityPid(rm_id);
                    var _pup_p1_hp1 = (sender_pid == _auth_p1) ? max(1, post_hp1) : max(1, _pre_p1_hp1 - max(0, dmg_val));
                    with (hit_p1)
                    {
                        if (sender_pid == _auth_p1 && post_hp2 > 0) { Hp[2] = post_hp2; }
                        Hp[1] = max(Hp[1], max(1, dmg_val) + 1);
                        scrEnemyGotHit(id, dummy_p1, 1, hx, hy, dmg_val, true);
                        if (instance_exists(id))
                        {
                            Hp[1] = max(1, _pup_p1_hp1);
                        }
                    }
                    scrCoopParkAtkDummy();
                    scrCoopPlayBankkrentEyeHitFx(hx);
                    if (instance_exists(hit_p1))
                    {
                        if (hit_p1.object_index == objBankkrentDefinitivePhase1Controller && post_hp1 > 0 && scrCoopMarkBankkrentHealTierCrossed(hit_p1, _pre_p1_hp1, post_hp1, hit_p1.Hp[2]))
                        {
                            scrCoopTriggerBankkrentHealBurst(hit_p1, false);
                        }
                        if (instance_exists(objBossHP))
                        {
                            with (hit_p1) { scrBossHPupdate(); }
                        }
                    }
                }
            }
            return 1;

        case 11:
            var auth_hp1 = global.coop_kboss_io_hp1;
            var auth_hp2 = global.coop_kboss_io_hp2;
            if (instance_exists(objBankkrentDefinitivePhase1Controller))
            {
                var p1d_hp = instance_find(objBankkrentDefinitivePhase1Controller, 0);
                if (!instance_exists(objBossHP) && auth_hp1 > 0 && p1d_hp.Hp[1] > 0)
                {
                    scrCoopEnsureBossHPForInstance(p1d_hp, auth_hp1, auth_hp2, "pkt22_bankkrent_p1");
                }
                return p1d_hp;
            }
            if (room == rm_39_402 && instance_exists(objBankkrentBossController))
            {
                var p1c_hp = instance_find(objBankkrentBossController, 0);
                if (auth_hp1 > 0 && (!variable_instance_exists(p1c_hp, "Hp") || p1c_hp.STAGE < 1))
                {
                    scrCoopWakeUpBankkrentPhase1(auth_hp1, auth_hp2);
                }
                if (!instance_exists(objBossHP) && auth_hp1 > 0)
                {
                    scrCoopEnsureBossHPForInstance(p1c_hp, auth_hp1, auth_hp2, "pkt22_bankkrent_p1_classic");
                }
                return p1c_hp;
            }
            return noone;

        case 12:
            scrCoopRestoreBankkrentP1Sky();
            if (instance_exists(objBankkrentDefinitivePhase1Controller)) { with (objBankkrentDefinitivePhase1Controller) { instance_destroy(); } }
            if (instance_exists(objBankkrentHyperCrack)) { with (objBankkrentHyperCrack) { instance_destroy(); } }
            if (instance_exists(objBankkrentTetrisBlock)) { with (objBankkrentTetrisBlock) { instance_destroy(); } }
            if (instance_exists(objBankkrentBullet)) { with (objBankkrentBullet) { instance_destroy(); } }
            if (instance_exists(objMiniBankkrentBullet)) { with (objMiniBankkrentBullet) { instance_destroy(); } }
            return 1;

        case 13:
            if (instance_exists(objBankkrentDefinitivePhase1Controller))
            {
                scrCoopFinalizeBankkrentPhase1(true);
                return "BankkrentPhase1(班克伦特P1)";
            }
            if (room == rm_39_402 && instance_exists(objBankkrentBossController))
            {
                scrCoopFinalizeBankkrentPhase1(false);
                return "objBankkrentBossController(班克伦特P1)";
            }
            return "";

        case 14:
            global.coop_kboss_io_bossid = 15;
            return 1;

        default:
            return 0;
    }
}

// ----------------------------------------------------------------------------
// bkind = 12: Bankkrent Phase 2 (rm_1002_8, objBankkrentDefinitiveController, boss_id = 16)
// ----------------------------------------------------------------------------
function scrCoopBossDrv_BankkrentP2(arg0, arg1, arg2)
{
    var op = arg0;
    var inst = arg1;
    var extra = arg2;

    switch (op)
    {
        case 1:
            if (instance_exists(objBankkrentDefinitiveController))
            {
                var p2d = instance_find(objBankkrentDefinitiveController, 0);
                if (instance_exists(p2d))
                {
                    if (p2d.final_cutscene || instance_exists(objDSendgameController))
                    {
                        return -2;
                    }
                    if (p2d.ACTIVE || p2d.INIT || instance_exists(objBossHP) || (global.coop_kboss_room == rm_1002_8 && global.coop_kboss_phase == 2))
                    {
                        return p2d;
                    }
                    return -2;
                }
            }
            if ((room == rm_1002_8 || room == rm_1002_8_undefinitive) && instance_exists(objBankkrentBossController))
            {
                var p2c = instance_find(objBankkrentBossController, 0);
                if (instance_exists(p2c))
                {
                    if (p2c.STAGE >= 5 || instance_exists(objDSendgameController))
                    {
                        return -2;
                    }
                    if ((variable_instance_exists(p2c, "Hitable") && p2c.Hitable) || p2c.STAGE >= 1 || instance_exists(objBossHP))
                    {
                        return p2c;
                    }
                    return -2;
                }
            }
            return noone;

        case 2:
            if (inst == noone || !instance_exists(inst))
            {
                return 0;
            }
            if (inst.object_index == objBankkrentDefinitiveController)
            {
                inst.coop_auth_light_hp = inst.LightHP;
                if (inst.Hp[1] >= (0.95 * max(1, inst.Hp[2])))
                {
                    inst.coop_heal_tier_mask = 0;
                }
            }
            return 1;

        case 3:
            scrCoopTickBankkrentPuppetBody();
            if (inst != noone && instance_exists(inst) && inst.object_index == objBankkrentDefinitiveController)
            {
                if (variable_instance_exists(inst, "coop_auth_light_hp"))
                {
                    inst.LightHP = inst.coop_auth_light_hp;
                    inst.LightHP_percentage = inst.LightHP / max(1, inst.LightHP_max);
                }
                if (inst.Hp[1] >= (0.95 * max(1, inst.Hp[2])))
                {
                    inst.coop_heal_tier_mask = 0;
                }
                if (inst.state != 12 && inst.Hp[1] < 1)
                {
                    inst.Hp[1] = 1;
                }
                if (instance_exists(objBossHP))
                {
                    objBossHP.HpMax = max(1, inst.Hp[2]);
                    objBossHP.HpCur = clamp(inst.Hp[1], 0, objBossHP.HpMax);
                    var _cur_lhp = round(inst.LightHP);
                    with (objBossHP)
                    {
                        HpCur2 = _cur_lhp;
                    }
                    with (inst)
                    {
                        scrBossHPupdate();
                    }
                }
            }
            return 1;

        case 4:
            if (inst == noone || !instance_exists(inst))
            {
                return 0;
            }
            if (instance_exists(objBankkrent))
            {
                objBankkrent.coop_bk_net_warping = false;
                if (objBankkrent.SCALE <= 0) { objBankkrent.SCALE = 1; }
                if (objBankkrent.slokopsize <= 0) { objBankkrent.slokopsize = 2; }
            }
            if (inst.object_index == objBankkrentDefinitiveController)
            {
                if (!inst.ACTIVE && !inst.INIT && !inst.final_cutscene)
                {
                    scrCoopWakeUpBankkrentPhase2(max(1, global.coop_kboss_hp1), max(1, global.coop_kboss_hp2));
                }
                with (inst)
                {
                    if (variable_instance_exists(id, "coop_orig_single_hp2") && coop_orig_single_hp2 > 0)
                    {
                        coop_base_hp2 = coop_orig_single_hp2;
                    }
                    if (variable_instance_exists(id, "coop_auth_light_hp"))
                    {
                        LightHP = max(0, coop_auth_light_hp);
                        LightHP_percentage = LightHP / max(1, LightHP_max);
                    }
                    Warp = 0;
                    Warp_busy = false;
                    if (state == 3 && (!variable_instance_exists(id, "coop_s3_pairs") || coop_s3_pairs < 2))
                    {
                        var _live_mk_cnt = instance_number(objMinikrentBash);
                        if (_live_mk_cnt > 0)
                        {
                            var _tdif_t4 = global.bankkrent_definitive_difficulty;
                            var _tprog_t4 = 1 - (clamp(LightHP, 1, max(1, LightHP_max)) / max(1, LightHP_max));
                            var _waves_t4 = max(1, min(10, 3 + _tdif_t4 + (_tprog_t4 * 4)));
                            coop_s3_pairs = clamp(round(_live_mk_cnt / _waves_t4), 2, 5);
                        }
                        else
                        {
                            coop_s3_pairs = scrCoopCalcBankkrentMinikrentPairs();
                        }
                    }
                    if (state == 5 && progstate >= 15 && progstate <= 18 && (bomb_id == -1 || !instance_exists(bomb_id)))
                    {
                        progstate = 20;
                        prog = 0;
                    }
                    else if (state > 0 && state != 12 && progstate <= 0)
                    {
                        progstate = 20;
                        prog = 0;
                    }
                }
            }
            return 1;

        case 5:
            if (inst == noone || !instance_exists(inst))
            {
                return -1;
            }
            scrCoopPackBankkrentBodyToIo();
            with (inst)
            {
                var _ff = global.coop_kboss_io_flags;
                if (object_index == objBankkrentDefinitiveController)
                {
                    if (ACTIVE) { _ff = _ff | 1; }
                    if (Water_is_up) { _ff = _ff | 2; }
                    if (Warp_busy || Warp != 0) { _ff = _ff | 4; }
                    if (MUSIC_CHANGED) { _ff = _ff | 8; }
                    if (final_cutscene) { _ff = _ff | 16; }
                    if (attacked_times > 0) { _ff = _ff | 256; }
                    if (attacked_times >= 2) { _ff = _ff | 512; }
                    var _bside_code = (bomb_side < 0) ? 1 : ((bomb_side > 0) ? 2 : 0);
                    var _mwave_code = clamp(round(missile_wave_at), 0, 31);
                    var _s3_pairs_cur = (variable_instance_exists(id, "coop_s3_pairs") && coop_s3_pairs >= 2) ? clamp(round(coop_s3_pairs), 2, 5) : scrCoopCalcBankkrentMinikrentPairs();
                    global.coop_kboss_io_spr = (_bside_code & 3) | ((_mwave_code & 31) << 2) | ((_s3_pairs_cur & 7) << 7);
                    global.coop_kboss_io_flags = _ff;
                    global.coop_kboss_io_bp1 = LightHP;
                    global.coop_kboss_io_bp2 = LightHP_max;
                    global.coop_kboss_io_bp3 = state;
                    global.coop_kboss_io_bp4 = progstate;
                    global.coop_kboss_io_bp5 = phase;
                    global.coop_kboss_io_bp6 = prog;
                }
                else
                {
                    if (Hitable) { _ff = _ff | 1; }
                    if (Warp != 0) { _ff = _ff | 4; }
                    global.coop_kboss_io_flags = _ff;
                    global.coop_kboss_io_bp1 = STAGE;
                    global.coop_kboss_io_bp2 = VAR1;
                }
            }
            return 1;

        case 6:
            var form_flags = global.coop_kboss_io_flags;
            var r_hp1 = global.coop_kboss_io_hp1;
            var r_hp2 = global.coop_kboss_io_hp2;
            var r_bp1 = global.coop_kboss_io_bp1;
            var r_bp2 = global.coop_kboss_io_bp2;
            var r_bp3 = global.coop_kboss_io_bp3;
            var r_bp4 = global.coop_kboss_io_bp4;
            var r_bp5 = global.coop_kboss_io_bp5;
            var r_bp6 = global.coop_kboss_io_bp6;
            var r_spr = round(global.coop_kboss_io_spr);
            var _raw_bside = r_spr & 3;
            var _net_bside = (_raw_bside == 1) ? -1 : ((_raw_bside == 2) ? 1 : 0);
            var _net_mwave = (r_spr >> 2) & 31;
            var _net_s3_pairs = (r_spr >> 7) & 7;
            if (_net_s3_pairs < 2 || _net_s3_pairs > 5)
            {
                _net_s3_pairs = scrCoopCalcBankkrentMinikrentPairs();
            }

            if (instance_exists(objDSendgameController))
            {
                return (inst != noone && instance_exists(inst)) ? inst : noone;
            }
            if (instance_exists(objBankkrentDefinitiveController))
            {
                var _bk2_pre = instance_find(objBankkrentDefinitiveController, 0);
                if (_bk2_pre.final_cutscene)
                {
                    return _bk2_pre;
                }
                if (((form_flags & 1) != 0) && !_bk2_pre.ACTIVE && !_bk2_pre.INIT)
                {
                    scrCoopWakeUpBankkrentPhase2(r_hp1, r_hp2);
                }
                inst = _bk2_pre;
            }
            if (inst == noone || !instance_exists(inst))
            {
                return noone;
            }

            with (inst)
            {
                coop_net_tgt_pid = (form_flags >> 10) & 7;
                scrCoopBossTgtInst();
                if (variable_instance_exists(id, "Hp"))
                {
                    if (object_index == objBankkrentDefinitiveController)
                    {
                        if (!ACTIVE && !INIT)
                        {
                            coop_remote_init_wake = true;
                        }
                        if (variable_instance_exists(id, "coop_orig_single_hp2") && coop_orig_single_hp2 > 0)
                        {
                            coop_base_hp2 = coop_orig_single_hp2;
                        }
                    }
                    if (r_hp2 > 0)
                    {
                        Hp[2] = r_hp2;
                    }
                    Hp[1] = max(0, r_hp1);
                    if (Hp[1] >= (0.95 * max(1, Hp[2])))
                    {
                        coop_heal_tier_mask = 0;
                    }
                }
                var _bk2_waiting_init = (object_index == objBankkrentDefinitiveController && INIT && !ACTIVE);
                if (!_bk2_waiting_init && ((form_flags & 16384) != 0) && r_hp1 > 0 && !instance_exists(objBossHP))
                {
                    scrCoopEnsureBossHPForInstance(id, r_hp1, r_hp2, "pkt33_bankkrent_p2");
                }
                else if (instance_exists(objBossHP))
                {
                    if (variable_instance_exists(id, "Hp"))
                    {
                        objBossHP.HpMax = max(1, Hp[2]);
                        objBossHP.HpCur = clamp(Hp[1], 0, objBossHP.HpMax);
                    }
                    scrBossHPupdate();
                }
            }

            scrCoopApplyBankkrentBodySnapFromIo((form_flags & 4) != 0);
            scrCoopTickBankkrentPuppetBody();

            with (inst)
            {
                if (object_index == objBankkrentDefinitiveController)
                {
                    if (r_bp2 > 0)
                    {
                        LightHP_max = r_bp2;
                    }
                    coop_auth_light_hp = r_bp1;
                    LightHP = r_bp1;
                    LightHP_percentage = LightHP / max(1, LightHP_max);
                    if (instance_exists(objBossHP))
                    {
                        if (variable_instance_exists(id, "Hp"))
                        {
                            objBossHP.HpMax = max(1, Hp[2]);
                            objBossHP.HpCur = clamp(Hp[1], 0, objBossHP.HpMax);
                        }
                        var _lhp_snap = round(LightHP);
                        with (objBossHP)
                        {
                            HpCur2 = _lhp_snap;
                        }
                        scrBossHPupdate();
                    }

                    var _new_phase = max(0, round(r_bp5));
                    if (_new_phase != phase)
                    {
                        phase = _new_phase;
                        attacked_times = 0;
                    }
                    if ((form_flags & 512) != 0)
                    {
                        attacked_times = max(attacked_times, 2);
                    }
                    else if ((form_flags & 256) != 0)
                    {
                        attacked_times = max(attacked_times, 1);
                    }
                    else
                    {
                        attacked_times = 0;
                    }

                    if ((((form_flags & 8) != 0) || phase >= 3) && MUSIC_CHANGED < 1 && ACTIVE && !final_cutscene)
                    {
                        MUSIC_CHANGED = true;
                        var _mpos = (global.music_event_id != -1) ? audio_sound_get_track_position(global.music_event_id) : 0;
                        scrMusicEvent(935);
                        if (global.music_event_id != -1 && _mpos > 0)
                        {
                            audio_sound_set_track_position(global.music_event_id, _mpos);
                        }
                    }

                    var _want_water = ((form_flags & 2) != 0);
                    var _r_state = round(r_bp3);
                    var _r_pstate = round(r_bp4);

                    if (_want_water != Water_is_up)
                    {
                        Water_is_up = _want_water;
                        if (Water_is_up)
                        {
                            with (objWaterBlock)
                            {
                                x = 640;
                                image_xscale = 80;
                                image_yscale = 40;
                                draw_loop = floor(sprite_width * 0.015625);
                                if (_r_state != 10 && y > 900)
                                {
                                    y = 900;
                                    image_alpha = min(image_alpha, 0.75);
                                    col2 = image_blend;
                                    ALPHA2 = image_alpha;
                                }
                            }
                        }
                        else if (_r_state != 11)
                        {
                            with (objWaterBlock)
                            {
                                y = ystart;
                                x = xstart;
                                image_xscale = 24;
                                image_yscale = 4;
                                draw_loop = floor(sprite_width * 0.015625);
                            }
                        }
                    }

                    if (_r_state != state)
                    {
                        coop_s3_pairs = _net_s3_pairs;
                        if (_r_state == 12)
                        {
                            state = 12;
                            progstate = 13;
                            prog = 0;
                            progloop = 0;
                            Warp = 0;
                            Warp_busy = false;
                            with (objMinikrentBash) { instance_destroy(); }
                            with (parEnemyProjectile) { instance_destroy(); }
                        }
                        else if (_r_state <= 0)
                        {
                            state = 0;
                            progstate = 0;
                            prog = 0;
                            Warp = 0;
                            Warp_busy = false;
                        }
                        else
                        {
                            state = _r_state;
                            last_attack = _r_state;
                            Warp = 0;
                            Warp_busy = false;
                            progloop = 0;
                            missile_wave_at = 0;
                            bbstomp_at = 0;
                            triple_at = 0;
                            if (_r_pstate > 0 && _r_pstate != 20)
                            {
                                progstate = _r_pstate;
                                prog = r_bp6;
                            }
                            else
                            {
                                progstate = 20;
                                prog = 0;
                            }
                        }
                    }
                    else
                    {
                        if (state == 3)
                        {
                            coop_s3_pairs = _net_s3_pairs;
                        }
                        if (state == 12)
                        {
                            if (_r_pstate > 0 && progstate != _r_pstate)
                            {
                                progstate = _r_pstate;
                                prog = r_bp6;
                                progloop = 0;
                            }
                            else if (_r_pstate == 15)
                            {
                                prog = r_bp6;
                            }
                        }
                        else if ((state == 1 || state == 2 || state == 3 || state == 4 || state == 5 || state == 6 || state == 8 || state == 10 || state == 11) && _r_pstate > 0 && progstate != _r_pstate && !(_r_pstate == 20 && progstate >= 13 && progstate != 20))
                        {
                            progstate = _r_pstate;
                            prog = r_bp6;
                            progloop = 0;
                            Warp = 0;
                            Warp_busy = false;
                        }
                    }

                    if (state == 5)
                    {
                        if (progstate >= 15 && progstate <= 17 && (bomb_id == -1 || !instance_exists(bomb_id)))
                        {
                            bomb_id = instance_create(x, y, objBankkrentSpiritBomb);
                            if (instance_exists(bomb_id))
                            {
                                bomb_id.SCALE = 0;
                                bomb_id.dmg = dmg_bulga;
                                bomb_id.quick = false;
                                bomb_id.time = 0;
                            }
                            bomb_side = 0;
                        }
                        if (_net_bside != 0)
                        {
                            bomb_side = _net_bside;
                        }
                        if (progstate == 17 && bomb_id != -1 && instance_exists(bomb_id) && bomb_id.launch < 1)
                        {
                            bomb_id.launch = 1;
                        }
                        else if (progstate == 18 && bomb_id != -1 && instance_exists(bomb_id) && bomb_id.launch < 2)
                        {
                            bomb_id.Hp[1] = 100;
                            bomb_id.launch = 2;
                            bomb_id.aniprog = 0;
                            bomb_id.direction = point_direction(bomb_id.x, bomb_id.y, scrCoopBossTgtX(), scrCoopBossTgtY());
                        }
                        else if (progstate == 21 && bomb_id != -1 && instance_exists(bomb_id))
                        {
                            with (bomb_id)
                            {
                                if (sound_id != -1 && audio_is_playing(sound_id))
                                {
                                    scrSoundStop(sound_id);
                                    sound_id = -1;
                                }
                                instance_destroy();
                            }
                            bomb_id = -1;
                            scrSoundSpec(378);
                        }
                    }
                    else if (state == 3 && progstate == 15)
                    {
                        coop_s3_pairs = _net_s3_pairs;
                        if (!instance_exists(objMinikrentBash) && missile_wave_at == 0)
                        {
                            var _tdif_s3 = global.bankkrent_definitive_difficulty;
                            var _tprog_s3 = 1 - (clamp(LightHP, 1, max(1, LightHP_max)) / max(1, LightHP_max));
                            var _waves_s3 = min(10, 3 + _tdif_s3 + (_tprog_s3 * 4));
                            var _rep_s3 = coop_s3_pairs * _waves_s3;
                            var _ang_s3 = 0;
                            var _angp_s3 = 360 / max(1, _rep_s3);
                            var _oid_s3 = 0;
                            repeat (_rep_s3)
                            {
                                with (instance_create_layer(x + lengthdir_x(120, _ang_s3), y + lengthdir_y(120, _ang_s3), layer, objMinikrentBash))
                                {
                                    order_id = _oid_s3;
                                    scrEnemyDMG();
                                    dmg = other.dmg_minikrent;
                                }
                                _oid_s3 += 1;
                                _ang_s3 += _angp_s3;
                            }
                        }
                        if (_net_mwave > missile_wave_at)
                        {
                            missile_wave_at = _net_mwave;
                            var _max_ord_s3 = coop_s3_pairs * _net_mwave;
                            with (objMinikrentBash)
                            {
                                if (order_id < _max_ord_s3 && launched == 0)
                                {
                                    var _mk_net = scrCoopPickDeterministicLivingPlayer(order_id);
                                    direction = point_direction(x, y, _mk_net.x, _mk_net.y);
                                    launched = 1;
                                }
                            }
                        }
                    }

                    if (((form_flags & 16) != 0) && !final_cutscene)
                    {
                        scrCoopFinalizeBankkrentPhase2();
                    }
                }
            }
            return instance_exists(inst) ? inst : noone;

        case 7:
            if (inst != noone && instance_exists(inst) && variable_instance_exists(inst, "coop_remote_init_wake") && inst.coop_remote_init_wake)
            {
                inst.coop_remote_init_wake = false;
                return -1;
            }
            return 1;

        case 8:
            scrCoopWakeUpBankkrentPhase2(global.coop_kboss_io_hp1, global.coop_kboss_io_hp2);
            return 1;

        case 9:
            scrCoopFinalizeBankkrentPhase2();
            return 5;

        case 10:
            var rm_id = global.coop_kboss_io_rm;
            var sender_pid = global.coop_kboss_io_sender;
            var dmg_val = global.coop_kboss_io_dmg;
            var post_hp1 = global.coop_kboss_io_hp1;
            var post_hp2 = global.coop_kboss_io_hp2;
            var hx = global.coop_kboss_io_hx;
            var hy = global.coop_kboss_io_hy;
            var hcol = global.coop_kboss_io_hcol;

            var hit_p2 = inst;
            if ((hit_p2 == noone || !instance_exists(hit_p2)) && instance_exists(objBankkrentDefinitiveController))
            {
                hit_p2 = instance_find(objBankkrentDefinitiveController, 0);
            }
            if (hit_p2 == noone || !instance_exists(hit_p2) || hit_p2.object_index != objBankkrentDefinitiveController)
            {
                return 1;
            }
            if (!hit_p2.ACTIVE && !hit_p2.final_cutscene && post_hp2 > 0)
            {
                scrCoopWakeUpBankkrentPhase2(max(1, post_hp1 + dmg_val), post_hp2);
            }
            if (hit_p2.final_cutscene || !variable_instance_exists(hit_p2, "Hp"))
            {
                return 1;
            }

            var _pre_p2_hp1 = hit_p2.Hp[1];
            var dummy_p2 = scrCoopEnsureAtkDummy();
            if (dummy_p2 != noone && instance_exists(dummy_p2))
            {
                dummy_p2.coop_is_remote = true;
                dummy_p2.coop_is_dummy = true;
                dummy_p2.x = hx;
                dummy_p2.y = hy;
                dummy_p2.image_blend = hcol;
                dummy_p2.dmg = dmg_val;
                dummy_p2.hspeed = (hit_p2.x >= hx) ? 2 : -2;

                if (scrCoopAmIBossAuthority(rm_id))
                {
                    with (hit_p2)
                    {
                        if (post_hp2 > Hp[2]) { Hp[2] = post_hp2; }
                        scrEnemyGotHit(id, dummy_p2, 1, hx, hy, dmg_val, true);
                    }
                    scrCoopParkAtkDummy();
                    scrCoopPlayBankkrentEyeHitFx(hx);
                    if (instance_exists(hit_p2))
                    {
                        if (hit_p2.Hp[1] <= 0)
                        {
                            if (hit_p2.state != 10 && hit_p2.state != 11 && hit_p2.state != 12)
                            {
                                with (hit_p2)
                                {
                                    prog = 0;
                                    progstate = 13;
                                    state = 12;
                                    Hp[1] = 1;
                                    with (objMinikrentBash) { instance_destroy(); }
                                    with (parEnemyProjectile) { instance_destroy(); }
                                    if (instance_exists(objBossHP)) { scrBossHPupdate(); }
                                }
                                scrCoopBossKernelSendSnapshot(true, 0, 12);
                                scrCoopBossKernelSendHpSync(12);
                            }
                            else
                            {
                                hit_p2.Hp[1] = max(1, hit_p2.Hp[1]);
                                if (instance_exists(objBossHP))
                                {
                                    with (hit_p2) { scrBossHPupdate(); }
                                }
                                scrCoopBossKernelSendHpSync(12);
                            }
                        }
                        else
                        {
                            if (scrCoopMarkBankkrentHealTierCrossed(hit_p2, _pre_p2_hp1, hit_p2.Hp[1], hit_p2.Hp[2]))
                            {
                                scrCoopTriggerBankkrentHealBurst(hit_p2, true);
                            }
                            if (instance_exists(objBossHP))
                            {
                                with (hit_p2) { scrBossHPupdate(); }
                            }
                            scrCoopBossKernelSendHpSync(12);
                        }
                    }
                }
                else
                {
                    var _auth_p2 = scrCoopBossKernelTryGetAuthorityPid(rm_id);
                    if (hit_p2.state == 12)
                    {
                        scrCoopParkAtkDummy();
                        scrCoopPlayBankkrentEyeHitFx(hx);
                        if (instance_exists(objBossHP) && instance_exists(hit_p2))
                        {
                            with (hit_p2) { scrBossHPupdate(); }
                        }
                    }
                    else
                    {
                        var _pup_p2_hp1 = (sender_pid == _auth_p2) ? max(1, post_hp1) : max(1, _pre_p2_hp1 - max(0, dmg_val));
                        with (hit_p2)
                        {
                            if (sender_pid == _auth_p2 && post_hp2 > 0) { Hp[2] = post_hp2; }
                            Hp[1] = max(Hp[1], max(1, dmg_val) + 1);
                            scrEnemyGotHit(id, dummy_p2, 1, hx, hy, dmg_val, true);
                            if (instance_exists(id))
                            {
                                Hp[1] = max(1, _pup_p2_hp1);
                            }
                        }
                        scrCoopParkAtkDummy();
                        scrCoopPlayBankkrentEyeHitFx(hx);
                        if (instance_exists(hit_p2))
                        {
                            if (post_hp1 > 0 && scrCoopMarkBankkrentHealTierCrossed(hit_p2, _pre_p2_hp1, post_hp1, hit_p2.Hp[2]))
                            {
                                scrCoopTriggerBankkrentHealBurst(hit_p2, true);
                            }
                            if (instance_exists(objBossHP))
                            {
                                with (hit_p2) { scrBossHPupdate(); }
                            }
                        }
                    }
                }
            }
            return 1;

        case 11:
            var auth_hp1 = global.coop_kboss_io_hp1;
            var auth_hp2 = global.coop_kboss_io_hp2;
            if (instance_exists(objBankkrentDefinitiveController))
            {
                var p2_hp = instance_find(objBankkrentDefinitiveController, 0);
                if (auth_hp1 > 0 && !p2_hp.ACTIVE && !p2_hp.INIT && !p2_hp.final_cutscene)
                {
                    scrCoopWakeUpBankkrentPhase2(auth_hp1, auth_hp2);
                }
                if (p2_hp.INIT && !p2_hp.ACTIVE)
                {
                    p2_hp.coop_remote_init_wake = true;
                    if (variable_instance_exists(p2_hp, "coop_orig_single_hp2") && p2_hp.coop_orig_single_hp2 > 0)
                    {
                        p2_hp.coop_base_hp2 = p2_hp.coop_orig_single_hp2;
                    }
                    if (auth_hp2 > 0) { p2_hp.Hp[2] = auth_hp2; }
                    p2_hp.Hp[1] = max(1, auth_hp1);
                    return noone;
                }
                if (!instance_exists(objBossHP) && auth_hp1 > 0 && p2_hp.ACTIVE && !p2_hp.final_cutscene)
                {
                    scrCoopEnsureBossHPForInstance(p2_hp, auth_hp1, auth_hp2, "pkt22_bankkrent_p2");
                }
                if (auth_hp1 >= (0.95 * max(1, (auth_hp2 > 0) ? auth_hp2 : p2_hp.Hp[2])))
                {
                    p2_hp.coop_heal_tier_mask = 0;
                }
                return p2_hp;
            }
            return noone;

        case 12:
            if (scrSoundIsPlaying(315))
            {
                scrSoundStop(315);
            }
            if (instance_exists(objBankkrentDefinitiveController))
            {
                with (objBankkrentDefinitiveController)
                {
                    INIT = false;
                    ACTIVE = false;
                    state = 0;
                    progstate = 0;
                    prog = 0;
                    Warp = 0;
                    Warp_busy = false;
                    if (Water_is_up && instance_exists(objWaterBlock))
                    {
                        Water_is_up = false;
                        with (objWaterBlock)
                        {
                            y = ystart;
                            x = xstart;
                            image_xscale = 24;
                            image_yscale = 4;
                            draw_loop = floor(sprite_width * 0.015625);
                        }
                    }
                }
            }
            if (instance_exists(objMinikrentBash)) { with (objMinikrentBash) { instance_destroy(); } }
            if (instance_exists(objBankkrentSpiritBomb)) { with (objBankkrentSpiritBomb) { instance_destroy(); } }
            if (instance_exists(objBankkrentFredrick)) { with (objBankkrentFredrick) { instance_destroy(); } }
            if (instance_exists(objBankkrentBullet)) { with (objBankkrentBullet) { instance_destroy(); } }
            if (instance_exists(objBankkrentPuke)) { with (objBankkrentPuke) { instance_destroy(); } }
            if (instance_exists(objBKrockfall)) { with (objBKrockfall) { instance_destroy(); } }
            if (instance_exists(objHeathCloud)) { with (objHeathCloud) { instance_destroy(); } }
            if (instance_exists(objBankkrentHyperCrack)) { with (objBankkrentHyperCrack) { instance_destroy(); } }
            if (instance_exists(objBankkrentTetrisBlock)) { with (objBankkrentTetrisBlock) { instance_destroy(); } }
            if (instance_exists(objRedavBringsLight)) { with (objRedavBringsLight) { instance_destroy(); } }
            if (instance_exists(objRedavLightFriend)) { with (objRedavLightFriend) { instance_destroy(); } }
            if (instance_exists(objDSspoderangHealEffect)) { with (objDSspoderangHealEffect) { instance_destroy(); } }
            return 1;

        case 13:
            if (instance_exists(objBankkrentDefinitiveController))
            {
                scrCoopFinalizeBankkrentPhase2();
                return "BankkrentPhase2(班克伦特P2)";
            }
            return "";

        case 14:
            if (global.coop_kboss_io_obj == objBankkrentBossController && instance_exists(objBankkrentDefinitiveController))
            {
                return -1;
            }
            global.coop_kboss_io_bossid = 16;
            return 1;

        default:
            return 0;
    }
}
