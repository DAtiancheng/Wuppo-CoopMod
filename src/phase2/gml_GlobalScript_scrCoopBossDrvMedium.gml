// ============================================================================
// Wuppo: Definitive Edition Co-op Mod — Boss V2 Phase 2A Medium Entity Drivers
// Covers bkind = { 2 (Blendbjick), 4 (KingCone), 7 (SpierBlione) }
// GMS 2.3 / UTMT v0.9.2.0 Strict Rules:
// - Zero bare top-level statements outside function bodies
// - Zero nested anonymous struct method closures
// - Never name any local variable `pi`
// ============================================================================

// ----------------------------------------------------------------------------
// bkind = 2: Blendbjick (rm_19_12, objBlendbjick, boss_id = 3)
// ----------------------------------------------------------------------------
function scrCoopTriggerBlendbjickDeath(arg0, arg1)
{
    var _bx = (arg0 > 0) ? clamp(arg0, 260, 440) : 350;
    var _by = (arg1 > 0) ? clamp(arg1, 160, 260) : 200;
    if (instance_exists(objBlendbjick))
    {
        if (point_distance(objBlendbjick.x, objBlendbjick.y, 350, 200) < 60)
        {
            _bx = objBlendbjick.x;
            _by = objBlendbjick.y;
        }
        else
        {
            _bx = 350;
            _by = 200;
        }
    }
    if (instance_exists(objMiniBlendbjick))
    {
        with (objMiniBlendbjick)
        {
            instance_destroy();
        }
    }
    if (instance_exists(objBlendbjickBliksem))
    {
        with (objBlendbjickBliksem)
        {
            instance_destroy();
        }
    }
    var _created_now = false;
    if (!instance_exists(objBlendbjickDeath))
    {
        instance_create(_bx, _by, objBlendbjickDeath);
        _created_now = true;
    }
    if (instance_exists(objBlendbjick))
    {
        with (objBlendbjick)
        {
            visible = false;
            VISIBLE = false;
            instance_destroy();
        }
    }
    if (_created_now && instance_exists(objBlendbjickDeath))
    {
        with (objBlendbjickDeath)
        {
            if (!visible)
            {
                alarmSet(1, 1);
            }
        }
    }
    else if (!instance_exists(objBlendbjickDeath) && room == rm_19_12)
    {
        if (instance_exists(objWarpMask))
        {
            with (objWarpMask)
            {
                visible = true;
                M = 9.1;
            }
        }
        global.Time = 0;
        scrLightDayNightChanges();
    }
    if (instance_exists(objBossHP))
    {
        with (objBossHP)
        {
            vspeed = -10;
        }
    }
    return 1;
}

function scrCoopOnBlendbjickDestroyed()
{
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0)
    {
        return 0;
    }
    if ((variable_global_exists("coop_silent_boss_cleanup") && global.coop_silent_boss_cleanup) || (variable_global_exists("coop_handling_remote_bosskill") && global.coop_handling_remote_bosskill) || scrCoopIsWipeFrozen())
    {
        return 0;
    }
    if (variable_instance_exists(id, "coop_bb_kill_tx_sent") && coop_bb_kill_tx_sent)
    {
        return 0;
    }
    var _bb_dead = ((variable_instance_exists(id, "DYING") && DYING) || (variable_instance_exists(id, "Hp") && Hp[1] <= 0));
    if (_bb_dead && (!instance_exists(objBossHP) || !variable_instance_exists(id, "MASK") || MASK == -1))
    {
        if (variable_global_exists("boss"))
        {
            global.boss[3] = 1;
        }
        scrCoopOnLocalBossKilled(objBlendbjick, 3);
        coop_bb_kill_tx_sent = true;
        return 1;
    }
    return 0;
}

function scrCoopBossDrv_Blendbjick(arg0, arg1, arg2)
{
    var op = arg0;
    var inst = arg1;
    var extra = arg2;

    switch (op)
    {
        case 1:
            return instance_exists(objBlendbjick) ? instance_find(objBlendbjick, 0) : noone;

        case 2:
            if (inst != noone && instance_exists(inst))
            {
                if ((variable_instance_exists(inst, "DYING") && inst.DYING) || (variable_instance_exists(inst, "Hp") && inst.Hp[1] <= 0))
                {
                    if (global.coop_kboss_phase == 2)
                    {
                        scrCoopBossKernelSetPhase(scrCoopGetActualRoom(), 2, 3);
                    }
                    if (!variable_instance_exists(inst, "coop_bb_dying_synced") || !inst.coop_bb_dying_synced)
                    {
                        inst.coop_bb_dying_synced = true;
                        scrCoopBossKernelSendSnapshot(true, 0, 2);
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
                HSP = 0;
                VSP = 0;
                if (DYING)
                {
                    if (!variable_instance_exists(id, "coop_bb_dying_ticks"))
                    {
                        coop_bb_dying_ticks = 0;
                    }
                    coop_bb_dying_ticks += global.DELTA;
                    if (point_distance(x, y, 350, 200) < 24 || coop_bb_dying_ticks >= 150)
                    {
                        var _prev_rbk_bb = (variable_global_exists("coop_handling_remote_bosskill") && global.coop_handling_remote_bosskill);
                        global.coop_handling_remote_bosskill = true;
                        scrCoopTriggerBlendbjickDeath(350, 200);
                        global.coop_handling_remote_bosskill = _prev_rbk_bb;
                        return 1;
                    }
                }
                else
                {
                    coop_bb_dying_ticks = 0;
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
                    HSP = coop_kboss_net_vx;
                    VSP = coop_kboss_net_vy;
                }
                if (CheckAlarm(0) <= 0)
                {
                    alarmSet(0, 6);
                }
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
                    if (CheckAlarm(10) > 0)
                    {
                        alarmSet(10, -1);
                    }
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
                    if (CheckAlarm(1) <= 0)
                    {
                        alarmSet(1, 180);
                    }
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
            return 1;

        case 5:
            if (inst == noone || !instance_exists(inst))
            {
                return -1;
            }
            with (inst)
            {
                if (!variable_instance_exists(id, "VISIBLE") || VISIBLE)
                {
                    global.coop_kboss_io_flags = global.coop_kboss_io_flags | 1;
                }
                if (variable_instance_exists(id, "BLIKSEM") && BLIKSEM)
                {
                    global.coop_kboss_io_flags = global.coop_kboss_io_flags | 2;
                }
                if (variable_instance_exists(id, "DYING") && DYING)
                {
                    global.coop_kboss_io_flags = global.coop_kboss_io_flags | 4;
                }
                global.coop_kboss_io_vx = variable_instance_exists(id, "HSP") ? HSP : 0;
                global.coop_kboss_io_vy = variable_instance_exists(id, "VSP") ? VSP : 0;
                global.coop_kboss_io_sub = variable_instance_exists(id, "img") ? img : 0;
                global.coop_kboss_io_dir = (variable_instance_exists(id, "dir") && dir < 0) ? -1 : 1;
                global.coop_kboss_io_bp1 = variable_instance_exists(id, "XSCALE") ? XSCALE : 1;
                global.coop_kboss_io_bp2 = variable_instance_exists(id, "YSCALE") ? YSCALE : 1;
                global.coop_kboss_io_bp3 = variable_instance_exists(id, "FLOAT") ? FLOAT : 1;
                global.coop_kboss_io_bp4 = variable_instance_exists(id, "M") ? M : 0;
                global.coop_kboss_io_bp5 = variable_instance_exists(id, "SHAKE") ? SHAKE : 0;
                global.coop_kboss_io_bp6 = variable_instance_exists(id, "ani") ? ani : 0;
            }
            return 1;

        case 6:
            var r_hp1 = global.coop_kboss_io_hp1;
            var fflags = global.coop_kboss_io_flags;
            if ((inst == noone || !instance_exists(inst)) && extra != 0 && r_hp1 > 0 && !instance_exists(objBlendbjick) && !instance_exists(objBlendbjickDeath))
            {
                global.coop_force_spawning_boss = true;
                inst = instance_create(global.coop_kboss_io_x, global.coop_kboss_io_y, objBlendbjick);
                global.coop_force_spawning_boss = false;
            }
            if ((inst == noone || !instance_exists(inst)) && instance_exists(objBlendbjick))
            {
                inst = instance_find(objBlendbjick, 0);
            }
            if (inst == noone || !instance_exists(inst))
            {
                return noone;
            }
            scrCoopBossKernelApplyCommonSnapVisualHp(inst, true);
            with (inst)
            {
                var _prev_blik = (variable_instance_exists(id, "BLIKSEM") && BLIKSEM);
                VISIBLE = (fflags & 1) ? true : false;
                visible = VISIBLE;
                BLIKSEM = (fflags & 2) ? true : false;
                DYING = (fflags & 4) ? true : false;
                img = round(global.coop_kboss_io_sub);
                dir = (global.coop_kboss_io_dir < 0) ? -1 : 1;
                XSCALE = global.coop_kboss_io_bp1;
                YSCALE = global.coop_kboss_io_bp2;
                FLOAT = global.coop_kboss_io_bp3;
                M = global.coop_kboss_io_bp4;
                SHAKE = global.coop_kboss_io_bp5;
                ani = global.coop_kboss_io_bp6;
                HSP = 0;
                VSP = 0;
                if (variable_instance_exists(id, "MASK") && instance_exists(MASK))
                {
                    MASK.BLIKSEM = BLIKSEM;
                    MASK.FLOAT = FLOAT;
                }
                if (!_prev_blik && BLIKSEM)
                {
                    instance_create(x, y, objDSshakescreen);
                    scrSound(8);
                }
                if (!DYING && !instance_exists(objBlendbjickDeath) && global.Time != 240)
                {
                    global.Time = 240;
                    scrLightDayNightChanges();
                }
                if (!DYING && r_hp1 > 0 && !instance_exists(objBlendbjickDeath))
                {
                    scrCoopEnsureBlendbjickBattleBgm();
                }
                if (VISIBLE && instance_exists(objMiniBlendbjick))
                {
                    with (objMiniBlendbjick)
                    {
                        instance_destroy();
                    }
                }
            }
            return inst;

        case 8:
            if (global.coop_kboss_io_hp1 > 0 && !instance_exists(objBlendbjickDeath))
            {
                scrCoopEnsureBlendbjickBattleBgm();
            }
            return 1;

        case 9:
            scrCoopTriggerBlendbjickDeath(350, 200);
            return 4;

        case 10:
            if (global.coop_kboss_io_obj == objMiniBlendbjick)
            {
                if (instance_exists(objMiniBlendbjick))
                {
                    var _tx = global.coop_kboss_io_x;
                    var _ty = global.coop_kboss_io_y;
                    var _best_mbb = noone;
                    var _best_md = 280;
                    var _mn = instance_number(objMiniBlendbjick);
                    for (var _mi = 0; _mi < _mn; _mi += 1)
                    {
                        var _cand = instance_find(objMiniBlendbjick, _mi);
                        if (instance_exists(_cand))
                        {
                            var _cd = point_distance(_cand.x, _cand.y, _tx, _ty);
                            if (_cd <= _best_md)
                            {
                                _best_md = _cd;
                                _best_mbb = _cand;
                            }
                        }
                    }
                    if (_best_mbb != noone && instance_exists(_best_mbb) && variable_instance_exists(_best_mbb, "Hp"))
                    {
                        var _hx = global.coop_kboss_io_hx;
                        var _hy = global.coop_kboss_io_hy;
                        var _dmg = global.coop_kboss_io_dmg;
                        var _dummy = scrCoopEnsureAtkDummy();
                        if (_dummy != noone && instance_exists(_dummy))
                        {
                            _dummy.coop_is_remote = true;
                            _dummy.coop_is_dummy = true;
                            _dummy.x = _hx;
                            _dummy.y = _hy;
                            _dummy.image_blend = global.coop_kboss_io_hcol;
                            _dummy.dmg = _dmg;
                            _dummy.hspeed = (_tx >= _hx) ? 2 : -2;
                            with (_best_mbb)
                            {
                                scrEnemyGotHit(id, _dummy, 1, _hx, _hy, _dmg, true);
                            }
                            scrCoopParkAtkDummy();
                        }
                        if (scrCoopAmIBossAuthority(global.coop_kboss_io_rm) && instance_exists(objBlendbjick))
                        {
                            var _bb_auth = instance_find(objBlendbjick, 0);
                            if (instance_exists(_bb_auth) && instance_exists(objBossHP))
                            {
                                with (_bb_auth)
                                {
                                    scrBossHPupdate();
                                }
                            }
                            scrCoopBossKernelSendHpSync(2);
                        }
                    }
                }
                return 1;
            }
            return 0;

        case 11:
            if (global.coop_kboss_io_hp1 > 0 && !instance_exists(objBlendbjickDeath))
            {
                scrCoopEnsureBlendbjickBattleBgm();
            }
            return instance_exists(objBlendbjick) ? instance_find(objBlendbjick, 0) : noone;

        case 12:
            if (instance_exists(objBlendbjickDeath))
            {
                with (objBlendbjickDeath)
                {
                    MONEY = 0;
                    instance_destroy();
                }
            }
            if (instance_exists(objBlendbjick))
            {
                with (objBlendbjick) { instance_destroy(); }
            }
            if (instance_exists(objMiniBlendbjick))
            {
                with (objMiniBlendbjick) { instance_destroy(); }
            }
            if (instance_exists(objBlendbjickBliksem))
            {
                with (objBlendbjickBliksem) { instance_destroy(); }
            }
            if (instance_exists(objBlendbjickShockwave))
            {
                with (objBlendbjickShockwave) { instance_destroy(); }
            }
            return 1;

        case 13:
            if (!instance_exists(objBlendbjick))
            {
                return "";
            }
            if (instance_exists(objMiniBlendbjick))
            {
                with (objMiniBlendbjick) { instance_destroy(); }
            }
            with (objBlendbjick)
            {
                VISIBLE = true;
                visible = true;
                FLOAT = 0;
                M = 0;
                Hp[1] = 0;
                DYING = true;
                if (!instance_exists(objBossHP))
                {
                    scrCoopEnsureBossHPForInstance(id, 0, max(1, Hp[2]), "f3_instakill_bb");
                }
            }
            scrCoopTriggerBlendbjickDeath(350, 200);
            return "objBlendbjick(巨灵板)";

        case 14:
            if (inst != noone && instance_exists(inst))
            {
                if (variable_instance_exists(inst, "coop_bb_kill_tx_sent") && inst.coop_bb_kill_tx_sent)
                {
                    return -1;
                }
                inst.coop_bb_kill_tx_sent = true;
            }
            return 1;

        default:
            break;
    }
    return 0;
}

function scrCoopEnsureBlendbjickBattleBgm()
{
    if (room != rm_19_12 || instance_exists(objBlendbjickDeath))
    {
        return 0;
    }
    if (global.music_event != 1 || global.music_event_song_playing != 326 || global.music_event_id == -1 || !audio_is_playing(global.music_event_id))
    {
        scrMusicEvent(326);
        return 1;
    }
    return 0;
}

// ----------------------------------------------------------------------------
// bkind = 4: KingCone (rm_13_12, objKingCone, boss_id = 5)
// ----------------------------------------------------------------------------
function scrCoopEnsureKingConeDrawVars(arg0)
{
    var kc = arg0;
    if (kc == noone || !instance_exists(kc))
    {
        return 0;
    }
    with (kc)
    {
        if (!variable_instance_exists(id, "sit")) { sit = 0; }
        if (!variable_instance_exists(id, "dir")) { dir = 1; }
        if (!variable_instance_exists(id, "bodyA")) { bodyA = 0; }
        if (!variable_instance_exists(id, "fla")) { fla = sit * dir * 90; }
        if (!variable_instance_exists(id, "fra")) { fra = sit * dir * 90; }
        if (!variable_instance_exists(id, "flx")) { flx = x + lengthdir_x(-dir * -40, bodyA); }
        if (!variable_instance_exists(id, "fly")) { fly = y + lengthdir_y(-dir * -40, bodyA); }
        if (!variable_instance_exists(id, "frx")) { frx = x + lengthdir_x(-dir * 40, bodyA); }
        if (!variable_instance_exists(id, "fry")) { fry = y + lengthdir_y(-dir * 40, bodyA); }
    }
    return 1;
}

function scrCoopCleanupKingConeIntroAndDoor()
{
    if (room != rm_13_12)
    {
        return 0;
    }
    var _cleaned_intro = false;
    var _has_cook = false;
    if (instance_exists(objWum1))
    {
        with (objWum1)
        {
            if (variable_instance_exists(id, "curItem") && curItem == 61)
            {
                _has_cook = true;
                MOVE = -1;
                RandomMovement = false;
            }
        }
    }
    if (instance_exists(objDSKCintro))
    {
        _cleaned_intro = true;
        with (objDSKCintro)
        {
            if (variable_instance_exists(id, "PARALYZE") && PARALYZE != -1 && instance_exists(PARALYZE))
            {
                with (PARALYZE) { instance_destroy(); }
            }
            if (variable_instance_exists(id, "wum") && wum != -1 && instance_exists(wum))
            {
                wum.MOVE = -1;
                wum.RandomMovement = false;
                _has_cook = true;
            }
            instance_destroy();
        }
    }
    if (!_has_cook && !global.boss[5] && !instance_exists(objKingConeRemains) && instance_exists(objKingCone))
    {
        var _kc_c = instance_find(objKingCone, 0);
        if (instance_exists(_kc_c) && (!variable_instance_exists(_kc_c, "coop_kc_cook_spawned") || !_kc_c.coop_kc_cook_spawned))
        {
            _kc_c.coop_kc_cook_spawned = true;
            _kc_c.face = 531;
            _kc_c.face_ind = 2;
            var _cwum = instance_create(_kc_c.x, _kc_c.y - 170, objWum1);
            if (instance_exists(_cwum))
            {
                _cwum.curItem = 61;
                _cwum.MOVE = -1;
                _cwum.RandomMovement = false;
                _cwum.coop_kc_escape_ticks = 0;
                with (_cwum)
                {
                    scrWumHurt(-1, 8);
                    scrCreateDialogueBGsmall("Cook", "kingcone", id, "dialogue");
                }
            }
        }
    }
    if (_cleaned_intro)
    {
        if (instance_exists(objDSboboMoveToX))
        {
            with (objDSboboMoveToX) { instance_destroy(); }
        }
        if (instance_exists(objDSparalyzeBoboAlarm))
        {
            with (objDSparalyzeBoboAlarm) { instance_destroy(); }
        }
        if (instance_exists(objBobo) && (!variable_global_exists("coop_downed") || !global.coop_downed))
        {
            objBobo.PARALYZED = 0;
        }
    }
    if (!global.boss[5] && !instance_exists(objKingConeRemains))
    {
        if (instance_exists(objNPCmoveRight))
        {
            with (objNPCmoveRight) { y = -1000; }
        }
        if (instance_exists(objHoteldoor))
        {
            var _door_inner_x = 0;
            with (objHoteldoor)
            {
                open = false;
                if (x < 220)
                {
                    var _this_inner = x + 16;
                    if (variable_instance_exists(id, "mask") && mask != -1 && instance_exists(mask))
                    {
                        _this_inner = max(_this_inner, mask.bbox_right);
                    }
                    if (_this_inner > _door_inner_x)
                    {
                        _door_inner_x = _this_inner;
                    }
                }
            }
            if (_door_inner_x > 0 && instance_exists(objBobo) && objBobo.DEAD == 0 && (!variable_global_exists("coop_downed") || !global.coop_downed))
            {
                with (objBobo)
                {
                    if (x < (_door_inner_x + 4))
                    {
                        var _safe_kcx = _door_inner_x + 20;
                        if (!place_meeting(_safe_kcx, y, parSolid))
                        {
                            x = _safe_kcx;
                            xprevious = _safe_kcx;
                        }
                    }
                }
            }
        }
    }
    return 1;
}

function scrCoopTickKingConeIntroAndCook()
{
    if (room != rm_13_12)
    {
        return 0;
    }
    var _door_closed_left = false;
    if (instance_exists(objHoteldoor))
    {
        with (objHoteldoor)
        {
            if (!open && x < 220)
            {
                _door_closed_left = true;
            }
        }
    }
    if (instance_exists(objWum1))
    {
        var _saw_cook = false;
        with (objWum1)
        {
            if (variable_instance_exists(id, "curItem") && curItem == 61)
            {
                _saw_cook = true;
                MOVE = -1;
                RandomMovement = false;
                if (!variable_instance_exists(id, "coop_kc_escape_ticks"))
                {
                    coop_kc_escape_ticks = 0;
                }
                coop_kc_escape_ticks += global.DELTA;
                if (_door_closed_left && x < 165 && x > 64)
                {
                    x -= (2.6 * global.DELTA);
                    xprevious = x;
                }
                if (x < 24 || coop_kc_escape_ticks >= 240)
                {
                    image_alpha -= (0.06 * global.DELTA);
                    if (image_alpha <= 0.05)
                    {
                        instance_destroy();
                    }
                }
            }
        }
        if (_saw_cook && object_index == objKingCone)
        {
            coop_kc_cook_spawned = true;
        }
    }
    if (object_index == objKingCone && !instance_exists(objDSKCintro) && !scrCoopIsLocalInDialogueOrCutscene())
    {
        if (instance_exists(objCoopManager) && objCoopManager.pending_boss_rm == room && (current_time - objCoopManager.pending_boss_ms) < 180000)
        {
            var _pb_hp1 = objCoopManager.pending_boss_hp1;
            var _pb_hp2 = objCoopManager.pending_boss_hp2;
            objCoopManager.pending_boss_rm = -1;
            objCoopManager.pending_boss_obj = -1;
            if (_pb_hp1 <= 0)
            {
                var _kc_px = x;
                var _prev_rbk_p = (variable_global_exists("coop_handling_remote_bosskill") && global.coop_handling_remote_bosskill);
                global.coop_handling_remote_bosskill = true;
                scrCoopSpitOutKingConeBobo(false);
                TALK_AFTER = true;
                Hp[1] = 0;
                scrEnemyDie();
                scrCoopFinalizeKingConeVictory(_kc_px);
                global.coop_handling_remote_bosskill = _prev_rbk_p;
            }
            else
            {
                scrCoopCleanupKingConeIntroAndDoor();
                scrMusicEvent(710);
                scrCoopEnsureBossHPForInstance(id, _pb_hp1, (_pb_hp2 > 0) ? _pb_hp2 : Hp[2], "pending_kingcone");
                if (ATK < 0 && CheckAlarm(5) <= 0)
                {
                    alarmSet(5, 30);
                }
                if (global.coop_kboss_room == room && global.coop_kboss_phase < 2)
                {
                    scrCoopBossKernelSetPhase(room, 4, 2);
                }
                scrCoopSendReqRoomSync(room);
            }
        }
    }
    return 1;
}

function scrCoopFinalizeKingConeVictory(arg0)
{
    if (room != rm_13_12)
    {
        return 0;
    }
    var rem_x = arg0;
    if (rem_x <= 0)
    {
        rem_x = instance_exists(objKingCone) ? objKingCone.x : 368;
    }
    global.boss[5] = 1;
    if (!instance_exists(objKingConeRemains))
    {
        if (!instance_exists(objKingConeExplosion))
        {
            instance_create(rem_x, 340, objKingConeExplosion);
        }
        var _kcrem = instance_create(rem_x, 394, objKingConeRemains);
        if (!global.bossmode_active && instance_exists(_kcrem))
        {
            with (_kcrem)
            {
                if (!instance_exists(objWehaPickup) && scrCheckWehaQ(21) <= 0)
                {
                    scrGiftItem(21, 16777215, 10);
                }
                repeat (global.bossdrop_money[5])
                {
                    instance_create((x - 48) + random(96), y - 24 - random(60), objMoneh1);
                }
                repeat (global.bossdrop_splenk[6])
                {
                    instance_create((x - 48) + random(96), y - 24 - random(60), objSplenkhakkerCoin1);
                }
            }
        }
    }
    if (instance_exists(objNPCmoveRight))
    {
        with (objNPCmoveRight)
        {
            y = ystart;
            x = 0;
            image_xscale = 5;
        }
    }
    if (instance_exists(objHotelFG4))
    {
        with (objHotelFG4)
        {
            if (alarm[0] <= 0)
            {
                alarmSet(0, 80);
            }
        }
    }
    if (instance_exists(objHoteldoor))
    {
        with (objHoteldoor)
        {
            open = true;
        }
    }
    if (!instance_exists(objWumCook))
    {
        instance_create(0, 405, objWumCook);
        instance_create(-16, 405, objWumCook);
        instance_create(16, 405, objWumCook);
        with (objWumCook)
        {
            MOVE = 1;
            RandomMovement = true;
        }
    }
    return 1;
}

function scrCoopSpitOutKingConeBobo(arg0)
{
    var do_hurt = arg0;
    if (!variable_instance_exists(id, "eatingBobo") || !eatingBobo)
    {
        coop_kc_eat_ticks = 0;
        return 0;
    }
    eatingBobo = false;
    coop_kc_eat_ticks = 0;
    scrSound(choose(5, 6));
    face = 531;
    face_ind = 2;
    if (!instance_exists(objBobo) || (variable_global_exists("coop_downed") && global.coop_downed) || objBobo.DEAD != 0)
    {
        return 0;
    }
    objBobo.visible = true;
    objBobo.x = x + lengthdir_x(170, bodyA2 + 90);
    objBobo.y = y + lengthdir_y(170, bodyA2 + 90);
    objBobo.xprevious = objBobo.x;
    objBobo.yprevious = objBobo.y;
    objBobo.PARALYZED = false;
    objBobo.hitable = 1;
    if (do_hurt)
    {
        with (objBobo)
        {
            scrBoboHurt(other.dir, 8, invincible_base);
        }
    }
    else
    {
        with (objBobo)
        {
            alarmSet(5, 30);
            move = 1.1;
            ang[2] = 720;
            vsp = -5;
            img[2] = 8;
        }
    }
    return 1;
}

function scrCoopTickKingConeSwallow()
{
    if (object_index != objKingCone)
    {
        return 0;
    }
    if (!variable_instance_exists(id, "eatingBobo") || !eatingBobo)
    {
        coop_kc_eat_ticks = 0;
        return 0;
    }
    if (!instance_exists(objBobo) || (variable_global_exists("coop_downed") && global.coop_downed) || objBobo.DEAD != 0)
    {
        eatingBobo = false;
        coop_kc_eat_ticks = 0;
        return 0;
    }
    if (!variable_instance_exists(id, "coop_kc_eat_ticks"))
    {
        coop_kc_eat_ticks = 0;
    }
    coop_kc_eat_ticks += global.DELTA;

    objBobo.x = x + lengthdir_x(165 * size, bodyA2 + 90);
    objBobo.y = y + lengthdir_y(165 * size, bodyA2 + 90);
    objBobo.xprevious = objBobo.x;
    objBobo.yprevious = objBobo.y;
    objBobo.vsp = 0;
    objBobo.wspeed = 0;
    objBobo.fhsp = 0;
    objBobo.fvsp = 0;
    objBobo.d_vspeed = 0;
    objBobo.visible = false;
    objBobo.PARALYZED = true;
    objBobo.hitable = 0;
    with (objBobo)
    {
        if (alarm[5] < 8)
        {
            alarmSet(5, 8);
        }
    }

    if (coop_kc_eat_ticks >= 102)
    {
        if (scrCoopIsBossPuppet())
        {
            scrCoopSpitOutKingConeBobo(true);
        }
        else if (CheckAlarm(5) <= 0 || coop_kc_eat_ticks >= 115)
        {
            scrCoopSpitOutKingConeBobo(true);
            ATK = 3;
            alarmSet(5, 100);
        }
    }
    return 1;
}

function scrCoopBossDrv_KingCone(arg0, arg1, arg2)
{
    var op = arg0;
    var inst = arg1;
    var extra = arg2;

    switch (op)
    {
        case 1:
            if (!instance_exists(objKingCone))
            {
                return noone;
            }
            var kc = instance_find(objKingCone, 0);
            if (!instance_exists(kc))
            {
                return noone;
            }
            scrCoopEnsureKingConeDrawVars(kc);
            if ((global.coop_kboss_room == rm_13_12 && global.coop_kboss_phase == 4) || (!instance_exists(objBossHP) && scrCoopIsLocalInDialogueOrCutscene()))
            {
                return -2;
            }
            var _kc_active = (instance_exists(objBossHP) || (variable_instance_exists(kc, "ATK") && kc.ATK >= 0) || kc.alarm[5] > 0 || (global.coop_kboss_room == room && global.coop_kboss_phase >= 2));
            return _kc_active ? kc : -2;

        case 2:
            if (inst != noone && instance_exists(inst))
            {
                with (inst)
                {
                    scrCoopTickKingConeSwallow();
                }
            }
            return 1;

        case 3:
            if (inst == noone || !instance_exists(inst))
            {
                return 0;
            }
            scrCoopEnsureKingConeDrawVars(inst);
            with (inst)
            {
                var _kvx = variable_instance_exists(id, "coop_kboss_net_vx") ? coop_kboss_net_vx : 0;
                var _kspd = clamp(abs(_kvx) * 0.4, 0, 1);
                if (_kspd > 0.08)
                {
                    ani += (global.DELTA * 4 * _kspd);
                    fra = lengthdir_x(30 * _kspd, ani + 90);
                    fla = lengthdir_x(30 * _kspd, ani + 270);
                }
                else
                {
                    ani += (global.DELTA * 2);
                    fra = lengthdir_x(3, ani + 270);
                    fla = lengthdir_x(3, ani + 90);
                }
                var _ksit = clamp((y - ystart) / 40, 0, 1);
                sit = _ksit;
                fra += (_ksit * dir * 90);
                fla += (_ksit * dir * 90);
                frx = x + lengthdir_x(-dir * 40, bodyA);
                fry = y + lengthdir_y(-dir * 40, bodyA);
                flx = x + lengthdir_x(-dir * -40, bodyA);
                fly = y + lengthdir_y(-dir * -40, bodyA);
                var _kxplus = -10 + irandom(20);
                scrMiniFlameStepWider(x + (dir * 4), y - 16, _kxplus, -(0.4 * _kxplus));
                scrCoopTickKingConeSwallow();
            }
            return 1;

        case 4:
            if (inst == noone || !instance_exists(inst))
            {
                return 0;
            }
            with (inst)
            {
                if (CheckAlarm(0) <= 0)
                {
                    alarmSet(0, 10);
                }
                if (ATK == 4 && ultra_aanval_ammo <= 0)
                {
                    ATK = -1;
                    ATKreadyIn = 0;
                }
                if ((eatingBobo || ATK == -1) && CheckAlarm(5) <= 0)
                {
                    alarmSet(5, 35);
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
                if (variable_instance_exists(id, "got_ultra") && got_ultra)
                {
                    global.coop_kboss_io_flags = global.coop_kboss_io_flags | 1;
                }
                global.coop_kboss_io_sub = variable_instance_exists(id, "ind") ? ind : 0;
                global.coop_kboss_io_dir = (variable_instance_exists(id, "dir") && dir < 0) ? -1 : 1;
                global.coop_kboss_io_bp1 = variable_instance_exists(id, "size") ? size : 1;
                global.coop_kboss_io_bp2 = variable_instance_exists(id, "bodyA") ? bodyA : 0;
                global.coop_kboss_io_bp3 = variable_instance_exists(id, "bodyA2") ? bodyA2 : 0;
                var _kface = variable_instance_exists(id, "face") ? face : 529;
                var _kfind = variable_instance_exists(id, "face_ind") ? face_ind : 0;
                var _kdoor = variable_instance_exists(id, "door_ind") ? door_ind : 0;
                var _kheat = variable_instance_exists(id, "HEAT") ? HEAT : 0.5;
                global.coop_kboss_io_bp4 = _kface + (clamp(_kfind, 0, 9) * 0.1);
                global.coop_kboss_io_bp5 = clamp(round(_kdoor), 0, 99) + (clamp(round(_kheat * 10), 0, 999) * 100);
                global.coop_kboss_io_bp6 = variable_instance_exists(id, "armlA") ? armlA : 0;
            }
            return 1;

        case 6:
            var r_hp1 = global.coop_kboss_io_hp1;
            var fflags = global.coop_kboss_io_flags;
            if (inst == noone || !instance_exists(inst))
            {
                if (!instance_exists(objKingCone) && extra != 0 && r_hp1 > 0 && !instance_exists(objKingConeRemains))
                {
                    global.coop_force_spawning_boss = true;
                    inst = instance_create(global.coop_kboss_io_x, global.coop_kboss_io_y, objKingCone);
                    global.coop_force_spawning_boss = false;
                }
                else if (instance_exists(objKingCone))
                {
                    inst = instance_find(objKingCone, 0);
                }
            }
            if (inst == noone || !instance_exists(inst))
            {
                return noone;
            }
            scrCoopEnsureKingConeDrawVars(inst);
            var prev_hp1 = scrCoopBossKernelApplyCommonSnapVisualHp(inst, true);
            with (inst)
            {
                if (r_hp1 > 0)
                {
                    scrCoopCleanupKingConeIntroAndDoor();
                }
                got_ultra = (fflags & 1) ? true : false;
                ind = round(global.coop_kboss_io_sub);
                dir = (global.coop_kboss_io_dir < 0) ? -1 : 1;
                size = global.coop_kboss_io_bp1;
                bodyA = global.coop_kboss_io_bp2;
                bodyA2 = global.coop_kboss_io_bp3;
                face = floor(global.coop_kboss_io_bp4);
                face_ind = round((global.coop_kboss_io_bp4 - face) * 10);
                var packed_kc = round(global.coop_kboss_io_bp5);
                door_ind = packed_kc mod 100;
                HEAT = (packed_kc div 100) * 0.1;
                armlA = global.coop_kboss_io_bp6;
                armrA = -global.coop_kboss_io_bp6;
                frx = x + lengthdir_x(-dir * 40, bodyA);
                fry = y + lengthdir_y(-dir * 40, bodyA);
                flx = x + lengthdir_x(-dir * -40, bodyA);
                fly = y + lengthdir_y(-dir * -40, bodyA);
                walk = false;
                spd = 0;
                if (r_hp1 <= 0 && prev_hp1 > 0)
                {
                    var _kc_rem_x = x;
                    var _prev_rbk_kc = (variable_global_exists("coop_handling_remote_bosskill") && global.coop_handling_remote_bosskill);
                    global.coop_handling_remote_bosskill = true;
                    scrCoopSpitOutKingConeBobo(false);
                    TALK_AFTER = true;
                    Hp[1] = 0;
                    scrEnemyDie();
                    scrCoopFinalizeKingConeVictory(_kc_rem_x);
                    global.coop_handling_remote_bosskill = _prev_rbk_kc;
                }
            }
            return inst;

        case 8:
            if (!instance_exists(objKingCone))
            {
                return 0;
            }
            var _kc_trig = instance_find(objKingCone, 0);
            scrCoopEnsureKingConeDrawVars(_kc_trig);
            scrCoopCleanupKingConeIntroAndDoor();
            scrMusicEvent(710);
            if (instance_exists(objBobo) && (!variable_global_exists("coop_downed") || !global.coop_downed))
            {
                objBobo.PARALYZED = 0;
            }
            scrCoopEnsureBossHPForInstance(_kc_trig, global.coop_kboss_io_hp1, global.coop_kboss_io_hp2, "pkt35_kingcone");
            with (_kc_trig)
            {
                if (ATK < 0 && CheckAlarm(5) <= 0)
                {
                    alarmSet(5, 30);
                }
            }
            if (scrCoopAmIBossAuthority(global.coop_kboss_io_rm))
            {
                scrCoopBossKernelSendSnapshot(true, 1, 4);
            }
            return 1;

        case 9:
            var _kc_rx = instance_exists(objKingCone) ? objKingCone.x : 368;
            if (instance_exists(objKingCone))
            {
                with (objKingCone)
                {
                    scrCoopSpitOutKingConeBobo(false);
                    TALK_AFTER = true;
                    Hp[1] = 0;
                    scrEnemyDie();
                }
            }
            scrCoopFinalizeKingConeVictory(_kc_rx);
            return 4;

        case 11:
            var _kc_hp = (inst != noone && instance_exists(inst)) ? inst : (instance_exists(objKingCone) ? instance_find(objKingCone, 0) : noone);
            if (_kc_hp == noone || !instance_exists(_kc_hp))
            {
                return noone;
            }
            scrCoopEnsureKingConeDrawVars(_kc_hp);
            if (global.coop_kboss_io_hp1 > 0)
            {
                scrCoopCleanupKingConeIntroAndDoor();
                if (!instance_exists(objBossHP))
                {
                    scrCoopEnsureBossHPForInstance(_kc_hp, global.coop_kboss_io_hp1, global.coop_kboss_io_hp2, "pkt22_kingcone");
                }
            }
            else
            {
                with (_kc_hp)
                {
                    scrCoopSpitOutKingConeBobo(false);
                    TALK_AFTER = true;
                }
            }
            return _kc_hp;

        case 12:
            if (instance_exists(objKingCone))
            {
                with (objKingCone)
                {
                    scrCoopSpitOutKingConeBobo(false);
                    instance_destroy();
                }
            }
            if (instance_exists(objKC_tongue))
            {
                with (objKC_tongue) { instance_destroy(); }
            }
            if (instance_exists(objKCSpitIce))
            {
                with (objKCSpitIce) { instance_destroy(); }
            }
            return 1;

        case 13:
            if (!instance_exists(objKingCone))
            {
                return "";
            }
            var _kc_f3 = instance_find(objKingCone, 0);
            scrCoopEnsureBossHPForInstance(_kc_f3, _kc_f3.Hp[1], _kc_f3.Hp[2], "f3_instakill_kc");
            with (_kc_f3)
            {
                scrCoopSpitOutKingConeBobo(false);
                Hp[1] = 0;
                HEAT = max(HEAT, 1);
                event_perform(ev_alarm, 0);
            }
            return "objKingCone(甜筒怪)";

        default:
            break;
    }
    return 0;
}

// ----------------------------------------------------------------------------
// bkind = 7: SpierBlione (rm_18_9, objSpierBlione, boss_id = 2)
// ----------------------------------------------------------------------------
function scrCoopGuardDialogueFollowupTarget()
{
    if (variable_instance_exists(id, "followupconvo") && followupconvo == true)
    {
        var _bad_who = (!variable_instance_exists(id, "whostalking") || whostalking < 0 || !instance_exists(whostalking));
        var _bad_next = false;
        if (variable_instance_exists(id, "nextwhostalking"))
        {
            if (nextwhostalking >= 0 && !instance_exists(nextwhostalking))
            {
                _bad_next = true;
            }
            else if (variable_instance_exists(id, "redirectCHARACTER") && redirectCHARACTER != "-1" && (nextwhostalking < 0 || !instance_exists(nextwhostalking)))
            {
                _bad_next = true;
            }
        }
        if (_bad_who || _bad_next)
        {
            followupconvo = false;
            visible = false;
            if (is_message())
            {
                message_clear_everything();
            }
            alarmSet(3, 1);
            return true;
        }
    }
    return false;
}

function scrCoopCancelDialogueForInstance(arg0)
{
    var _target_inst = arg0;
    if (!instance_exists(objDialogueAll))
    {
        return 0;
    }
    var _t_obj = (_target_inst != noone && instance_exists(_target_inst)) ? _target_inst.object_index : objSpierBlione;
    if (objDialogueAll.whostalking == _target_inst || objDialogueAll.whostalking == _t_obj || objDialogueAll.nextwhostalking == _target_inst || objDialogueAll.nextwhostalking == _t_obj)
    {
        scrCancelAllDialoguesAndChoices();
        return 1;
    }
    return 0;
}

function scrCoopHideSpierBlioneLeafPlatforms()
{
    if (instance_exists(objLeafplatform))
    {
        with (objLeafplatform)
        {
            if (visible)
            {
                visible = false;
                mask_index = sprNothing;
                X = x;
                Y = y;
                life = 0;
                M = 0;
                x -= 1000;
                y = -1000;
            }
        }
    }
    return 1;
}

function scrCoopEnsureSpierBlioneOutOfHouse()
{
    if (room != rm_18_9)
    {
        return noone;
    }
    if (variable_global_exists("coop_mode") && global.coop_mode != 0 && !scrCoopAmIBossAuthority(rm_18_9))
    {
        global.RVAR[3] = 0;
        global.RVAR[4] = 0;
        if (global.RVAR[1] <= 0)
        {
            global.RVAR[1] = 1;
        }
    }
    if (instance_exists(objSpierBlioneCreator))
    {
        with (objSpierBlioneCreator)
        {
            instance_destroy();
        }
    }
    var _hx = 410;
    var _hy = 400;
    if (instance_exists(objSpierBlioneHuis1))
    {
        var _huis = instance_find(objSpierBlioneHuis1, 0);
        if (instance_exists(_huis))
        {
            _hx = _huis.x;
            _hy = _huis.y;
        }
        with (objSpierBlioneHuis1)
        {
            alarm[0] = -1;
            alarm[1] = -1;
            alarm[2] = -1;
            M = 0;
            UD = 0;
            UDSPD = 0;
            fleeback = 0;
        }
    }
    var _sb_out = noone;
    if (instance_exists(objSpierBlione))
    {
        var _cand_sb = instance_find(objSpierBlione, 0);
        if (instance_exists(_cand_sb) && _cand_sb.object_index == objSpierBlione)
        {
            _sb_out = _cand_sb;
        }
    }
    if (_sb_out == noone || !instance_exists(_sb_out))
    {
        global.coop_force_spawning_boss = true;
        _sb_out = instance_create(_hx + 32, _hy - 52, objSpierBlione);
        global.coop_force_spawning_boss = false;
    }
    if (_sb_out != noone && instance_exists(_sb_out))
    {
        with (_sb_out)
        {
            if ((!variable_instance_exists(id, "coop_spier_postfight") || !coop_spier_postfight) && (!variable_instance_exists(id, "INTRO") || INTRO < 2))
            {
                depth = 2;
                INTRO = 1;
                angry = 1;
                alarmSet(11, -1);
                alarm[11] = -1;
                alarmSet(1, -1);
                alarm[1] = -1;
            }
        }
    }
    if (instance_exists(objBlione1))
    {
        with (objBlione1)
        {
            depth = 3;
            angry = true;
        }
    }
    scrCoopHideSpierBlioneLeafPlatforms();
    if (instance_exists(objBobo) && (!variable_global_exists("coop_downed") || !global.coop_downed) && objBobo.DEAD == 0 && !is_message())
    {
        objBobo.PARALYZED = false;
    }
    return _sb_out;
}

function scrCoopIsSpierBlionePostFightPeace()
{
    if (room != rm_18_9)
    {
        return false;
    }
    var _has_active_sb = false;
    if (instance_exists(objSpierBlione))
    {
        var _sb_peace = false;
        with (objSpierBlione)
        {
            if (object_index == objSpierBlione)
            {
                if ((variable_instance_exists(id, "coop_spier_postfight") && coop_spier_postfight) || (variable_instance_exists(id, "INTRO") && INTRO >= 2))
                {
                    _sb_peace = true;
                }
                else if (variable_instance_exists(id, "angry") && angry == 1 && (!variable_instance_exists(id, "Hp") || Hp[1] > 0))
                {
                    _has_active_sb = true;
                }
            }
        }
        if (_sb_peace)
        {
            return true;
        }
    }
    if (instance_exists(objBossHP) || (global.coop_kboss_room == rm_18_9 && global.coop_kboss_phase == 2) || _has_active_sb)
    {
        return false;
    }
    if ((variable_global_exists("boss") && global.boss[2] == 1) || (variable_global_exists("RVAR") && global.RVAR[4] == 1))
    {
        return true;
    }
    return false;
}

function scrCoopShouldIgnoreRm18_9SlashHit(arg0)
{
    var _sl = arg0;
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0)
    {
        return false;
    }
    if ((!instance_exists(objBossHP) || scrCoopIsSpierBlionePostFightPeace()) && scrCoopIsLocalInDialogueOrCutscene())
    {
        return true;
    }
    if (room == rm_18_9)
    {
        if (scrCoopIsSpierBlionePostFightPeace())
        {
            if (instance_exists(objSpierBlione))
            {
                var _has_real_sb = false;
                with (objSpierBlione)
                {
                    if (object_index == objSpierBlione)
                    {
                        _has_real_sb = true;
                    }
                }
                if (_has_real_sb)
                {
                    return true;
                }
            }
            return false;
        }
        if (!instance_exists(objBossHP))
        {
            if (_sl != noone && instance_exists(_sl) && ((variable_instance_exists(_sl, "coop_is_remote") && _sl.coop_is_remote) || (variable_instance_exists(_sl, "coop_from_spier_boss") && _sl.coop_from_spier_boss)))
            {
                return true;
            }
        }
    }
    return false;
}

function scrCoopPacifySpierBlioneGuards()
{
    if (room != rm_18_9)
    {
        return 0;
    }
    if (instance_exists(objBlione1))
    {
        with (objBlione1)
        {
            angry = false;
            MOVE = 0;
            wspeed = 0;
            if (move == 3)
            {
                move = 0;
            }
            alarm[2] = -1;
            if (head == 381)
            {
                head = 379;
            }
        }
    }
    if (instance_exists(objSpierBlioneThrowStick))
    {
        with (objSpierBlioneThrowStick)
        {
            instance_destroy();
        }
    }
    if (instance_exists(objBlioneSlash))
    {
        with (objBlioneSlash)
        {
            instance_destroy();
        }
    }
    if (instance_exists(objDefinitiveSpierBlioneBossBattle))
    {
        with (objDefinitiveSpierBlioneBossBattle)
        {
            instance_destroy();
        }
    }
    return 1;
}

function scrCoopOnLocalSpierBlioneMercy()
{
    coop_spier_postfight = true;
    if (room != rm_18_9 || !variable_global_exists("coop_mode") || global.coop_mode == 0)
    {
        return 0;
    }
    if ((variable_global_exists("coop_handling_remote_bosskill") && global.coop_handling_remote_bosskill) || (variable_global_exists("coop_silent_boss_cleanup") && global.coop_silent_boss_cleanup) || scrCoopIsWipeFrozen())
    {
        return 0;
    }
    Hp[1] = 0;
    if (instance_exists(objBossHP))
    {
        scrBossHPupdate();
    }
    var _act_rm = scrCoopGetActualRoom();
    if (scrCoopAmIBossAuthority(_act_rm))
    {
        coop_spier_mercy_tx = true;
        scrCoopBossKernelSendSnapshot(true, 0, 7);
        scrCoopBossKernelSendHpSync(7);
        coop_spier_mercy_tx = false;
    }
    scrCoopPacifySpierBlioneGuards();
    scrCoopBossKernelSlideOutBossHP();
    scrCoopBossKernelSetPhase(_act_rm, 7, 3);
    return 1;
}

function scrCoopOnLocalSpierBlioneFledHome()
{
    if (room != rm_18_9)
    {
        return 0;
    }
    var _sb_flee = noone;
    if (instance_exists(objSpierBlione))
    {
        var _cand_f = instance_find(objSpierBlione, 0);
        if (instance_exists(_cand_f) && _cand_f.object_index == objSpierBlione)
        {
            _sb_flee = _cand_f;
        }
    }
    if (_sb_flee != noone && instance_exists(_sb_flee))
    {
        scrCoopCancelDialogueForInstance(_sb_flee);
    }
    var _was_postfight = true;
    if (_sb_flee != noone && instance_exists(_sb_flee))
    {
        var _is_pf = ((variable_instance_exists(_sb_flee, "coop_spier_postfight") && _sb_flee.coop_spier_postfight) || (variable_instance_exists(_sb_flee, "INTRO") && _sb_flee.INTRO >= 2) || (variable_instance_exists(_sb_flee, "Hp") && _sb_flee.Hp[1] <= 0) || global.RVAR[4] == 1);
        if (!_is_pf && global.RVAR[1] == 0 && !instance_exists(objBossHP))
        {
            _was_postfight = false;
        }
    }
    if (!_was_postfight)
    {
        return 0;
    }
    global.RVAR[3] = 0;
    global.RVAR[4] = 1;
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0)
    {
        return 0;
    }
    if ((variable_global_exists("coop_handling_remote_bosskill") && global.coop_handling_remote_bosskill) || (variable_global_exists("coop_silent_boss_cleanup") && global.coop_silent_boss_cleanup) || scrCoopIsWipeFrozen())
    {
        return 0;
    }
    if (_sb_flee != noone && instance_exists(_sb_flee))
    {
        if ((variable_instance_exists(_sb_flee, "coop_spier_fled_tx_sent") && _sb_flee.coop_spier_fled_tx_sent) || (variable_instance_exists(_sb_flee, "coop_destroy_after_talk") && _sb_flee.coop_destroy_after_talk))
        {
            return 0;
        }
        _sb_flee.coop_spier_fled_tx_sent = true;
        with (_sb_flee)
        {
            scrCoopOnLocalBossKilled(objSpierBlione, 2);
        }
    }
    else
    {
        scrCoopOnLocalBossKilled(objSpierBlione, 2);
    }
    return 1;
}

function scrCoopShouldSkipSpierBlioneFightToMercy()
{
    if (object_index != objSpierBlione || room != rm_18_9 || !instance_exists(objCoopManager))
    {
        return false;
    }
    if (objCoopManager.pending_boss_rm == room && (objCoopManager.pending_boss_obj == objSpierBlione || objCoopManager.pending_boss_obj == objSpierBlioneCreator) && objCoopManager.pending_boss_hp1 <= 0 && (current_time - objCoopManager.pending_boss_ms) < 180000)
    {
        objCoopManager.pending_boss_rm = -1;
        objCoopManager.pending_boss_obj = -1;
        scrCoopTriggerRemoteSpierBlioneMercy();
        return true;
    }
    return false;
}

function scrCoopTriggerRemoteSpierBlioneMercy()
{
    if (object_index != objSpierBlione || room != rm_18_9)
    {
        return 0;
    }
    if (variable_instance_exists(id, "coop_spier_postfight") && coop_spier_postfight)
    {
        scrCoopPacifySpierBlioneGuards();
        scrCoopBossKernelSlideOutBossHP();
        return 0;
    }
    var _not_post = ((!variable_instance_exists(id, "INTRO") || INTRO < 2) || (variable_instance_exists(id, "angry") && angry) || instance_exists(objBossHP));
    if (!_not_post)
    {
        coop_spier_postfight = true;
        scrCoopPacifySpierBlioneGuards();
        scrCoopBossKernelSlideOutBossHP();
        return 0;
    }

    var _prev_rbk = (variable_global_exists("coop_handling_remote_bosskill") && global.coop_handling_remote_bosskill);
    global.coop_handling_remote_bosskill = true;
    Hp[1] = 0;
    if (instance_exists(objBossHP))
    {
        scrBossHPupdate();
    }
    if (!is_message())
    {
        scrEnemyDie();
    }
    else
    {
        angry = false;
        INTRO = 2;
        alarmSet(11, 15);
    }
    coop_spier_postfight = true;
    angry = false;
    MOVE = 0;
    move = 0;
    wspeed = 0;
    scrCoopPacifySpierBlioneGuards();
    scrCoopBossKernelSlideOutBossHP();
    scrMusicEvent(-1);
    if (instance_exists(objLeafplatform))
    {
        with (objLeafplatform)
        {
            if (!visible)
            {
                alarmSet(0, 5);
                alarmSet(1, 25);
            }
        }
    }
    scrCoopBossKernelSetPhase(scrCoopGetActualRoom(), 7, 3);
    global.coop_handling_remote_bosskill = _prev_rbk;
    return 1;
}

function scrCoopOnSpierBlioneHuisSpawnGuard(arg0)
{
    var _g_inst = arg0;
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0 || _g_inst == noone || !instance_exists(_g_inst))
    {
        return 0;
    }
    _g_inst.angry = true;
    if (instance_exists(objCoopManager))
    {
        var _cur_neid = variable_instance_exists(objCoopManager, "room_next_eid") ? objCoopManager.room_next_eid : 100;
        var _neid = max(100, _cur_neid + 1);
        objCoopManager.room_next_eid = _neid;
        scrCoopInitEnemySyncFields(_g_inst, _neid);
    }
    scrCoopScaleSpierBlioneGuards(scrCoopGetBossHpMultiplier());
    return 1;
}

function scrCoopIsSpierBlionePostTalkBusy()
{
    if (is_message() || instance_exists(objDialogueChoice))
    {
        return true;
    }
    if (instance_exists(objDialogueAll) && ((variable_instance_exists(objDialogueAll, "followupconvo") && objDialogueAll.followupconvo && objDialogueAll.alarm[1] > 0) || objDialogueAll.alarm[2] > 0 || objDialogueAll.alarm[3] > 0))
    {
        return true;
    }
    var _sb_inst = noone;
    if (object_index == objSpierBlione)
    {
        _sb_inst = id;
    }
    else if (instance_exists(objSpierBlione))
    {
        var _cand_sb = instance_find(objSpierBlione, 0);
        if (instance_exists(_cand_sb) && _cand_sb.object_index == objSpierBlione)
        {
            _sb_inst = _cand_sb;
        }
    }
    if (_sb_inst != noone && instance_exists(_sb_inst))
    {
        var _inst_busy = false;
        with (_sb_inst)
        {
            if (scrAmITalking() || CheckAlarm(1) >= 0 || CheckAlarm(11) >= 0)
            {
                _inst_busy = true;
            }
            else
            {
                var _money_id = (variable_global_exists("specialitem_id")) ? global.specialitem_id[1] : 200;
                var _bobo_pay_hold = false;
                if (instance_exists(objBobo))
                {
                    if (objBobo.curItem == _money_id || objBobo.WEAPTO == _money_id || (variable_instance_exists(objBobo, "CarryMoney") && objBobo.CarryMoney > 0 && variable_instance_exists(objBobo, "GiveToID") && objBobo.GiveToID == id) || objBobo.alarm[6] > 0 || (variable_instance_exists(objBobo, "throwItemTarget") && objBobo.throwItemTarget == id))
                    {
                        _bobo_pay_hold = true;
                    }
                }
                if (room == rm_18_9 && ((variable_instance_exists(id, "INTRO") && INTRO == 100) || (variable_global_exists("RVAR") && global.RVAR[3] == 1 && (_bobo_pay_hold || (variable_instance_exists(id, "bobo_is_paying") && bobo_is_paying) || instance_number(objThrowItem) > 0)) || instance_number(objThrowItem) > 0))
                {
                    _inst_busy = true;
                }
            }
        }
        if (_inst_busy)
        {
            return true;
        }
    }
    return false;
}

function scrCoopTickSpierBlionePostFight()
{
    if (object_index != objSpierBlione || room != rm_18_9)
    {
        return false;
    }
    if ((!variable_instance_exists(id, "coop_spier_postfight") || !coop_spier_postfight) && (!variable_instance_exists(id, "INTRO") || INTRO < 2) && !instance_exists(objBossHP) && !scrCoopIsLocalInDialogueOrCutscene() && !is_message() && !instance_exists(objDialogueChoice) && !scrAmITalking() && CheckAlarm(1) < 0)
    {
        if (instance_exists(objCoopManager) && objCoopManager.pending_boss_rm == room && (objCoopManager.pending_boss_obj == objSpierBlione || objCoopManager.pending_boss_obj == objSpierBlioneCreator) && (current_time - objCoopManager.pending_boss_ms) < 180000)
        {
            var _pb_hp1 = objCoopManager.pending_boss_hp1;
            var _pb_hp2 = objCoopManager.pending_boss_hp2;
            objCoopManager.pending_boss_rm = -1;
            objCoopManager.pending_boss_obj = -1;
            if (_pb_hp1 <= 0)
            {
                scrCoopTriggerRemoteSpierBlioneMercy();
                return false;
            }
            else
            {
                scrCoopEnsureSpierBlioneOutOfHouse();
                scrCoopScaleSpierBlioneGuards(scrCoopGetBossHpMultiplier());
                scrCoopEnsureBossHPForInstance(id, _pb_hp1, (_pb_hp2 > 0) ? _pb_hp2 : Hp[2], "pending_spierblione");
                if (global.coop_kboss_room == room && global.coop_kboss_phase < 2)
                {
                    scrCoopBossKernelSetPhase(room, 7, 2);
                }
                scrCoopSendReqRoomSync(room);
            }
        }
    }
    if ((variable_instance_exists(id, "coop_spier_postfight") && coop_spier_postfight) || (variable_instance_exists(id, "INTRO") && INTRO >= 2))
    {
        angry = false;
        scrCoopPacifySpierBlioneGuards();
    }
    var _has_destroy_after = (variable_instance_exists(id, "coop_destroy_after_talk") && coop_destroy_after_talk);
    var _has_flee_walk = (variable_instance_exists(id, "fix_stuckendsceneboss_check") && fix_stuckendsceneboss_check > 0);
    if (!_has_destroy_after && !_has_flee_walk)
    {
        return false;
    }
    angry = false;
    if (scrCoopIsSpierBlionePostTalkBusy())
    {
        return false;
    }
    if (variable_global_exists("coop_mode") && global.coop_mode != 0 && instance_exists(objBobo) && (!variable_global_exists("coop_downed") || !global.coop_downed))
    {
        objBobo.PARALYZED = false;
    }
    if (variable_instance_exists(id, "fix_stuckendcutsceneboss") && fix_stuckendcutsceneboss && _has_flee_walk)
    {
        fix_stuckendsceneboss_check += 1;
    }
    if (instance_exists(objSpierBlioneHuis1))
    {
        if (!_has_flee_walk)
        {
            move = 1.2;
            MOVE = (objSpierBlioneHuis1.x > x) ? 1 : -1;
            fix_stuckendsceneboss_check = 1;
            with (objSpierBlioneHuis1)
            {
                if (fleeback == 0)
                {
                    fleeback = 1;
                }
            }
            return false;
        }
        else
        {
            if (move != 1.2)
            {
                move = 1.2;
            }
            MOVE = (objSpierBlioneHuis1.x > x) ? 1 : -1;
            with (objSpierBlioneHuis1)
            {
                if (fleeback == 0 && CheckAlarm(5) < 0)
                {
                    fleeback = 1;
                }
            }
        }
        var _near_huis = (point_distance(x, y, 410, 400) < 28);
        if (fix_stuckendsceneboss_check <= 180 || (!_near_huis && fix_stuckendsceneboss_check <= 240))
        {
            return false;
        }
        with (objSpierBlioneHuis1)
        {
            fleeback = 0;
            M = 0;
            UD = 0;
            alarm[0] = -1;
            alarm[1] = -1;
            alarm[5] = -1;
        }
    }
    if (!_has_destroy_after)
    {
        scrCoopOnLocalSpierBlioneFledHome();
    }
    global.RVAR[3] = 0;
    global.RVAR[4] = 1;
    scrCoopCancelDialogueForInstance(id);
    var _prev_rbk = (variable_global_exists("coop_handling_remote_bosskill") && global.coop_handling_remote_bosskill);
    global.coop_handling_remote_bosskill = true;
    instance_destroy();
    global.coop_handling_remote_bosskill = _prev_rbk;
    return true;
}

function scrCoopEnsureSpierBlioneBattleBgm()
{
    if (room != rm_18_9 || scrCoopIsSpierBlionePostFightPeace())
    {
        return 0;
    }
    if (global.music_event != 1 || global.music_event_song_playing != 751 || global.music_event_id == -1 || !audio_is_playing(global.music_event_id))
    {
        scrMusicEvent(751);
        return 1;
    }
    return 0;
}

function scrCoopBossDrv_SpierBlione(arg0, arg1, arg2)
{
    var op = arg0;
    var inst = arg1;
    var extra = arg2;

    switch (op)
    {
        case 1:
            if (room != rm_18_9 || !instance_exists(objSpierBlione))
            {
                return noone;
            }
            var sb = instance_find(objSpierBlione, 0);
            if (!instance_exists(sb) || sb.object_index != objSpierBlione)
            {
                return noone;
            }
            var _sb_dormant = false;
            with (sb)
            {
                if (variable_instance_exists(id, "coop_spier_mercy_tx") && coop_spier_mercy_tx)
                {
                    _sb_dormant = false;
                }
                else if ((variable_instance_exists(id, "coop_spier_postfight") && coop_spier_postfight) || (variable_instance_exists(id, "INTRO") && INTRO >= 2))
                {
                    _sb_dormant = true;
                }
                else if (!instance_exists(objBossHP) && ((!variable_instance_exists(id, "angry") || angry != 1) || scrAmITalking()))
                {
                    _sb_dormant = true;
                }
            }
            if (_sb_dormant)
            {
                return -2;
            }
            return sb;

        case 2:
            if (inst != noone && instance_exists(inst))
            {
                if (variable_instance_exists(inst, "Hp") && inst.Hp[1] <= 0 && (!variable_instance_exists(inst, "INTRO") || inst.INTRO < 2) && (!variable_instance_exists(inst, "coop_spier_postfight") || !inst.coop_spier_postfight) && !is_message())
                {
                    with (inst)
                    {
                        scrEnemyDie();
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
                if (!variable_instance_exists(id, "coop_sb_ani_ovr") || !coop_sb_ani_ovr)
                {
                    if (move == 3 && variable_instance_exists(id, "coop_sb_atk_al2") && coop_sb_atk_al2 > 0)
                    {
                        coop_sb_atk_al2 = max(1, coop_sb_atk_al2 - global.DELTA);
                        alarm[2] = round(coop_sb_atk_al2);
                    }
                    scrBlioneAnimations();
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
                if (CheckAlarm(0) <= 0)
                {
                    alarmSet(0, 10);
                }
                if (move == 3 && CheckAlarm(2) <= 0)
                {
                    alarmSet(2, 15);
                }
                if (room == rm_18_9 && global.definitive_edition && Hp[1] > 0 && (!variable_instance_exists(id, "INTRO") || INTRO < 2) && (!variable_instance_exists(id, "coop_spier_postfight") || !coop_spier_postfight) && !instance_exists(objDefinitiveSpierBlioneBossBattle))
                {
                    instance_create(x, y, objDefinitiveSpierBlioneBossBattle);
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
                var _sb_combat_on = (((variable_instance_exists(id, "angry") && angry) || instance_exists(objBossHP) || instance_exists(objDefinitiveSpierBlioneBossBattle)) && (!variable_instance_exists(id, "coop_spier_postfight") || !coop_spier_postfight) && (!variable_instance_exists(id, "INTRO") || INTRO < 2));
                if (_sb_combat_on)
                {
                    global.coop_kboss_io_flags = global.coop_kboss_io_flags | 1;
                }
                if (variable_instance_exists(id, "free") && free)
                {
                    global.coop_kboss_io_flags = global.coop_kboss_io_flags | 2;
                }
                if (variable_instance_exists(id, "RUN") && RUN)
                {
                    global.coop_kboss_io_flags = global.coop_kboss_io_flags | 4;
                }
                if (variable_instance_exists(id, "got_stick") && got_stick)
                {
                    global.coop_kboss_io_flags = global.coop_kboss_io_flags | 8;
                }
                var _sb_ani_ovr = false;
                if (instance_exists(objDefinitiveSpierBlioneBossBattle))
                {
                    with (objDefinitiveSpierBlioneBossBattle)
                    {
                        if (ani_override)
                        {
                            _sb_ani_ovr = true;
                        }
                    }
                }
                if (_sb_ani_ovr)
                {
                    global.coop_kboss_io_flags = global.coop_kboss_io_flags | 16;
                }
                global.coop_kboss_io_vx = variable_instance_exists(id, "wspeed") ? wspeed : 0;
                global.coop_kboss_io_vy = variable_instance_exists(id, "vsp") ? vsp : 0;
                global.coop_kboss_io_sub = variable_instance_exists(id, "img") ? img : 0;
                global.coop_kboss_io_dir = (variable_instance_exists(id, "dir") && dir < 0) ? -1 : 1;
                global.coop_kboss_io_bp1 = variable_instance_exists(id, "move") ? move : 0;
                global.coop_kboss_io_bp2 = variable_instance_exists(id, "head") ? head : 0;
                global.coop_kboss_io_bp3 = variable_instance_exists(id, "weapon") ? weapon : 0;
                global.coop_kboss_io_bp4 = variable_instance_exists(id, "FULL_ANGLE") ? FULL_ANGLE : 0;
                global.coop_kboss_io_bp5 = variable_instance_exists(id, "DJUMP_ANGLE") ? DJUMP_ANGLE : 0;
                global.coop_kboss_io_bp6 = variable_instance_exists(id, "ang_arm1") ? ang_arm1 : 0;
            }
            return 1;

        case 6:
            var r_hp1 = global.coop_kboss_io_hp1;
            var r_hp2 = global.coop_kboss_io_hp2;
            var fflags = global.coop_kboss_io_flags;
            if ((inst == noone || !instance_exists(inst)) && room == rm_18_9)
            {
                if (instance_exists(objSpierBlione))
                {
                    var _sb_find = instance_find(objSpierBlione, 0);
                    if (instance_exists(_sb_find) && _sb_find.object_index == objSpierBlione)
                    {
                        inst = _sb_find;
                    }
                }
                else if (r_hp1 > 0 && (fflags & 1) != 0)
                {
                    inst = scrCoopEnsureSpierBlioneOutOfHouse();
                }
            }
            if (inst == noone || !instance_exists(inst))
            {
                return noone;
            }
            if (r_hp1 <= 0)
            {
                if ((!variable_instance_exists(inst, "coop_spier_postfight") || !inst.coop_spier_postfight || !variable_instance_exists(inst, "coop_spier_mercy_pos_synced") || !inst.coop_spier_mercy_pos_synced) && (!variable_instance_exists(inst, "fix_stuckendsceneboss_check") || !inst.fix_stuckendsceneboss_check) && global.coop_kboss_io_x > 0)
                {
                    inst.x = global.coop_kboss_io_x;
                    inst.y = global.coop_kboss_io_y;
                    inst.xprevious = inst.x;
                    inst.yprevious = inst.y;
                    inst.dir = (global.coop_kboss_io_dir < 0) ? -1 : 1;
                    inst.coop_spier_mercy_pos_synced = true;
                }
                with (inst)
                {
                    scrCoopTriggerRemoteSpierBlioneMercy();
                }
                return inst;
            }
            scrCoopBossKernelApplyCommonSnapVisualHp(inst, false);
            with (inst)
            {
                if ((!variable_instance_exists(id, "coop_spier_postfight") || !coop_spier_postfight) && (!variable_instance_exists(id, "INTRO") || INTRO < 2))
                {
                    var sb_want_angry = (fflags & 1) ? 1 : 0;
                    if (sb_want_angry && r_hp1 > 0 && variable_global_exists("coop_mode") && global.coop_mode != 0 && !scrCoopAmIBossAuthority(rm_18_9))
                    {
                        global.RVAR[3] = 0;
                        global.RVAR[4] = 0;
                        if (global.RVAR[1] <= 0)
                        {
                            global.RVAR[1] = 1;
                        }
                    }
                    if (sb_want_angry && r_hp1 > 0 && !instance_exists(objBossHP) && !scrAmITalking())
                    {
                        scrCoopEnsureSpierBlioneOutOfHouse();
                        scrCoopEnsureBossHPForInstance(id, r_hp1, (r_hp2 > 0) ? r_hp2 : Hp[2], "pkt33_spierblione");
                        scrCoopScaleSpierBlioneGuards(scrCoopGetBossHpMultiplier());
                        if (scrCoopAmIRoomAuthority(global.coop_kboss_io_rm))
                        {
                            scrCoopSendEnemySnapshotFullTcpNow();
                        }
                    }
                    else if (instance_exists(objBossHP))
                    {
                        scrBossHPupdate();
                    }
                    if (sb_want_angry && r_hp1 > 0 && !scrAmITalking())
                    {
                        scrCoopEnsureSpierBlioneBattleBgm();
                    }
                    angry = sb_want_angry;
                    free = (fflags & 2) ? 1 : 0;
                    RUN = (fflags & 4) ? true : false;
                    got_stick = (fflags & 8) ? true : false;
                    coop_sb_ani_ovr = ((fflags & 16) != 0);
                    img = round(global.coop_kboss_io_sub);
                    dir = (global.coop_kboss_io_dir < 0) ? -1 : 1;
                    wspeed = global.coop_kboss_io_vx;
                    vsp = global.coop_kboss_io_vy;
                    var _prev_sb_mv = variable_instance_exists(id, "coop_last_net_sbmv") ? coop_last_net_sbmv : -999;
                    var _next_sb_mv = global.coop_kboss_io_bp1;
                    move = _next_sb_mv;
                    head = round(global.coop_kboss_io_bp2);
                    weapon = round(global.coop_kboss_io_bp3);
                    FULL_ANGLE = global.coop_kboss_io_bp4;
                    DJUMP_ANGLE = global.coop_kboss_io_bp5;
                    if (_next_sb_mv != _prev_sb_mv)
                    {
                        coop_last_net_sbmv = _next_sb_mv;
                        if (!coop_sb_ani_ovr)
                        {
                            if (_next_sb_mv == 3)
                            {
                                alarmSet(2, 30);
                                coop_sb_atk_al2 = 30;
                            }
                            else if (_next_sb_mv == 3.1)
                            {
                                coop_sb_atk_al2 = -1;
                                ang_head = dir * 40;
                                ang_arm1 = 0;
                                ang_arm2 = 0;
                                ang_leg1 = 50;
                                ang_leg2 = 50;
                                ud_body = 4;
                            }
                        }
                    }
                    if (coop_sb_ani_ovr)
                    {
                        ang_arm1 = global.coop_kboss_io_bp6;
                        ang_arm2 = (global.coop_kboss_io_bp6 < -20) ? global.coop_kboss_io_bp6 : (180 + (8 * vsp));
                    }
                }
            }
            return inst;

        case 7:
            if (instance_exists(objCoopManager) && objCoopManager.pending_boss_rm == room && (objCoopManager.pending_boss_obj == objSpierBlione || objCoopManager.pending_boss_obj == objSpierBlioneCreator) && objCoopManager.pending_boss_hp1 <= 0 && (current_time - objCoopManager.pending_boss_ms) < 180000)
            {
                if (inst != noone && instance_exists(inst))
                {
                    with (inst)
                    {
                        scrCoopTriggerRemoteSpierBlioneMercy();
                    }
                }
                return -1;
            }
            if (inst != noone && instance_exists(inst) && variable_instance_exists(inst, "Hp"))
            {
                with (inst)
                {
                    HPdisp = clamp(10 - round(10 * (Hp[1] / max(1, Hp[2]))), 0, 10);
                }
            }
            if (scrCoopAmIRoomAuthority(scrCoopGetActualRoom()))
            {
                scrCoopSendEnemySnapshotFullTcpNow();
            }
            return 1;

        case 8:
            if (room != rm_18_9)
            {
                return 0;
            }
            var _sb_trig = scrCoopEnsureSpierBlioneOutOfHouse();
            if (_sb_trig == noone || !instance_exists(_sb_trig))
            {
                return 0;
            }
            scrCoopScaleSpierBlioneGuards(scrCoopGetBossHpMultiplier());
            scrCoopEnsureBossHPForInstance(_sb_trig, global.coop_kboss_io_hp1, global.coop_kboss_io_hp2, "pkt35_spierblione");
            if (global.coop_kboss_io_hp1 > 0)
            {
                scrCoopEnsureSpierBlioneBattleBgm();
            }
            if (scrCoopAmIBossAuthority(global.coop_kboss_io_rm))
            {
                scrCoopBossKernelSendSnapshot(true, 1, 7);
            }
            if (scrCoopAmIRoomAuthority(global.coop_kboss_io_rm))
            {
                scrCoopSendEnemySnapshotFullTcpNow();
            }
            return 1;

        case 9:
            global.boss[2] = 1;
            global.RVAR[4] = 1;
            if (instance_exists(objSpierBlioneCreator))
            {
                with (objSpierBlioneCreator) { instance_destroy(); }
            }
            scrCoopPacifySpierBlioneGuards();
            if (instance_exists(objLeafplatform))
            {
                with (objLeafplatform)
                {
                    if (!visible)
                    {
                        alarmSet(0, 1);
                        alarmSet(1, 35);
                    }
                }
            }
            scrCoopCachePendingBossState(global.coop_kboss_io_rm, objSpierBlione, 0, 0, 0, 0, false);
            var _sb_rx_busy = false;
            if (instance_exists(objSpierBlione))
            {
                with (objSpierBlione)
                {
                    if (object_index == objSpierBlione)
                    {
                        if ((!variable_instance_exists(id, "coop_spier_postfight") || !coop_spier_postfight) && (!variable_instance_exists(id, "INTRO") || INTRO < 2))
                        {
                            scrCoopTriggerRemoteSpierBlioneMercy();
                        }
                    }
                }
                _sb_rx_busy = scrCoopIsSpierBlionePostTalkBusy();
                if (!_sb_rx_busy)
                {
                    global.RVAR[3] = 0;
                    if (instance_exists(objSpierBlioneHuis1))
                    {
                        with (objSpierBlioneHuis1)
                        {
                            fleeback = 0;
                            M = 0;
                            UD = 0;
                            alarm[0] = -1;
                            alarm[1] = -1;
                        }
                    }
                    with (objSpierBlione)
                    {
                        if (object_index == objSpierBlione)
                        {
                            scrCoopCancelDialogueForInstance(id);
                            instance_destroy();
                        }
                    }
                }
                else
                {
                    with (objSpierBlione)
                    {
                        if (object_index == objSpierBlione)
                        {
                            coop_spier_postfight = true;
                            coop_destroy_after_talk = true;
                            angry = false;
                            MOVE = 0;
                            wspeed = 0;
                        }
                    }
                }
            }
            else
            {
                global.RVAR[3] = 0;
            }
            if (!_sb_rx_busy && instance_exists(objBobo) && (!variable_global_exists("coop_downed") || !global.coop_downed))
            {
                objBobo.PARALYZED = false;
            }
            return 4;

        case 11:
            if (room != rm_18_9)
            {
                return noone;
            }
            var _sb_hp = (inst != noone && instance_exists(inst)) ? inst : (instance_exists(objSpierBlione) ? instance_find(objSpierBlione, 0) : noone);
            if ((_sb_hp == noone || !instance_exists(_sb_hp) || _sb_hp.object_index != objSpierBlione) && global.coop_kboss_io_hp1 > 0)
            {
                _sb_hp = scrCoopEnsureSpierBlioneOutOfHouse();
            }
            if (_sb_hp == noone || !instance_exists(_sb_hp) || _sb_hp.object_index != objSpierBlione)
            {
                return noone;
            }
            if (global.coop_kboss_io_hp1 <= 0)
            {
                with (_sb_hp)
                {
                    scrCoopTriggerRemoteSpierBlioneMercy();
                }
            }
            else if (!instance_exists(objBossHP))
            {
                var _sb_talk = false;
                with (_sb_hp)
                {
                    _sb_talk = scrAmITalking();
                }
                if (!_sb_talk)
                {
                    scrCoopEnsureSpierBlioneOutOfHouse();
                    scrCoopScaleSpierBlioneGuards(scrCoopGetBossHpMultiplier());
                    scrCoopEnsureBossHPForInstance(_sb_hp, global.coop_kboss_io_hp1, global.coop_kboss_io_hp2, "pkt22_spierblione");
                    scrCoopEnsureSpierBlioneBattleBgm();
                }
            }
            else if (global.coop_kboss_io_hp1 > 0)
            {
                scrCoopEnsureSpierBlioneBattleBgm();
            }
            return _sb_hp;

        case 12:
            if (room == rm_18_9 && instance_exists(objSpierBlione))
            {
                with (objSpierBlione)
                {
                    if (object_index == objSpierBlione)
                    {
                        angry = 0;
                        move = 0;
                        wspeed = 0;
                        alarm[1] = -1;
                        alarm[2] = -1;
                        alarm[11] = -1;
                    }
                }
            }
            if (instance_exists(objSpierBlioneThrowStick))
            {
                with (objSpierBlioneThrowStick) { instance_destroy(); }
            }
            if (instance_exists(objBlioneSlash))
            {
                with (objBlioneSlash) { instance_destroy(); }
            }
            if (instance_exists(objDefinitiveSpierBlioneBossBattle))
            {
                with (objDefinitiveSpierBlioneBossBattle) { instance_destroy(); }
            }
            return 1;

        case 13:
            if (room != rm_18_9 || !instance_exists(objSpierBlione))
            {
                return "";
            }
            if (is_message())
            {
                scrCancelAllDialoguesAndChoices();
            }
            with (objSpierBlione)
            {
                if (object_index == objSpierBlione)
                {
                    angry = 1;
                    Hp[1] = 0;
                    scrEnemyDie();
                }
            }
            return "objSpierBlione(花狮王)";

        case 14:
            if (inst != noone && instance_exists(inst) && variable_instance_exists(inst, "coop_destroy_after_talk") && inst.coop_destroy_after_talk)
            {
                return -1;
            }
            return 1;

        default:
            break;
    }
    return 0;
}
