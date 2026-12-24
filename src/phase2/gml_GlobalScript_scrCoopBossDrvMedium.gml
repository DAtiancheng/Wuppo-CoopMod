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
                if (((variable_instance_exists(inst, "DYING") && inst.DYING) || (variable_instance_exists(inst, "Hp") && inst.Hp[1] <= 0)) && global.coop_kboss_phase == 2)
                {
                    scrCoopBossKernelSetPhase(scrCoopGetActualRoom(), 2, 3);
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
                if (DYING && point_distance(x, y, 350, 200) < 14)
                {
                    scrCoopTriggerBlendbjickDeath(350, 200);
                    return 1;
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
                if (VISIBLE && instance_exists(objMiniBlendbjick))
                {
                    with (objMiniBlendbjick)
                    {
                        instance_destroy();
                    }
                }
            }
            return inst;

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
                if (!instance_exists(objBossHP))
                {
                    scrCoopEnsureBossHPForInstance(id, 0, max(1, Hp[2]), "f3_instakill_bb");
                }
                instance_destroy();
            }
            return "objBlendbjick(巨灵板)";

        default:
            break;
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
                with (wum) { instance_destroy(); }
            }
            instance_destroy();
        }
    }
    if (instance_exists(objWum1))
    {
        with (objWum1)
        {
            if (variable_instance_exists(id, "curItem") && curItem == 61)
            {
                if (scrAmITalking() && is_message())
                {
                    scrCancelAllDialoguesAndChoices();
                }
                instance_destroy();
                _cleaned_intro = true;
            }
        }
    }
    if (_cleaned_intro)
    {
        if (is_message())
        {
            scrCancelAllDialoguesAndChoices();
        }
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
            if (is_message())
            {
                scrCancelAllDialoguesAndChoices();
            }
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
function scrCoopShouldSkipSpierBlioneFightToMercy()
{
    if (object_index != objSpierBlione || room != rm_18_9 || !instance_exists(objCoopManager))
    {
        return false;
    }
    if (objCoopManager.pending_boss_rm == room && objCoopManager.pending_boss_obj == objSpierBlione && objCoopManager.pending_boss_hp1 <= 0 && (current_time - objCoopManager.pending_boss_ms) < 30000)
    {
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
        return 0;
    }
    var _not_post = ((!variable_instance_exists(id, "INTRO") || INTRO < 2) || (variable_instance_exists(id, "angry") && angry) || instance_exists(objBossHP));
    if (!_not_post)
    {
        coop_spier_postfight = true;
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
    if (instance_exists(objBlione1))
    {
        with (objBlione1)
        {
            angry = false;
            MOVE = 0;
            move = 0;
        }
    }
    global.coop_handling_remote_bosskill = _prev_rbk;
    return 1;
}

function scrCoopTickSpierBlionePostFight()
{
    if (object_index != objSpierBlione || room != rm_18_9)
    {
        return false;
    }
    if (!variable_instance_exists(id, "coop_destroy_after_talk") || !coop_destroy_after_talk)
    {
        return false;
    }
    angry = false;
    if (is_message() || CheckAlarm(1) > 0 || CheckAlarm(11) > 0)
    {
        return false;
    }
    if (instance_exists(objBobo) && (!variable_global_exists("coop_downed") || !global.coop_downed))
    {
        objBobo.PARALYZED = false;
    }
    if (instance_exists(objSpierBlioneHuis1))
    {
        if (!variable_instance_exists(id, "fix_stuckendsceneboss_check") || !fix_stuckendsceneboss_check)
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
        if (fix_stuckendsceneboss_check <= 180)
        {
            return false;
        }
        with (objSpierBlioneHuis1)
        {
            fleeback = 0;
            M = 0;
            UD = 0;
        }
    }
    var _prev_rbk = (variable_global_exists("coop_handling_remote_bosskill") && global.coop_handling_remote_bosskill);
    global.coop_handling_remote_bosskill = true;
    instance_destroy();
    global.coop_handling_remote_bosskill = _prev_rbk;
    return true;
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
                if ((variable_instance_exists(id, "coop_spier_postfight") && coop_spier_postfight) || (variable_instance_exists(id, "INTRO") && INTRO >= 2))
                {
                    _sb_dormant = true;
                }
                else if (((!variable_instance_exists(id, "angry") || angry != 1) && !instance_exists(objBossHP)) || scrAmITalking())
                {
                    _sb_dormant = true;
                }
            }
            if (_sb_dormant)
            {
                return -2;
            }
            return sb;

        case 3:
            if (inst == noone || !instance_exists(inst))
            {
                return 0;
            }
            with (inst)
            {
                if (!variable_instance_exists(id, "coop_sb_ani_ovr") || !coop_sb_ani_ovr)
                {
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
                if (variable_instance_exists(id, "angry") && angry)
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
            if ((inst == noone || !instance_exists(inst)) && room == rm_18_9 && instance_exists(objSpierBlione))
            {
                var _sb_find = instance_find(objSpierBlione, 0);
                if (instance_exists(_sb_find) && _sb_find.object_index == objSpierBlione)
                {
                    inst = _sb_find;
                }
            }
            if (inst == noone || !instance_exists(inst))
            {
                return noone;
            }
            var r_hp1 = global.coop_kboss_io_hp1;
            var r_hp2 = global.coop_kboss_io_hp2;
            var fflags = global.coop_kboss_io_flags;
            if (r_hp1 <= 0)
            {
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
                    if (sb_want_angry && r_hp1 > 0 && !instance_exists(objBossHP) && !scrAmITalking())
                    {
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
                    angry = sb_want_angry;
                    free = (fflags & 2) ? 1 : 0;
                    RUN = (fflags & 4) ? true : false;
                    got_stick = (fflags & 8) ? true : false;
                    coop_sb_ani_ovr = ((fflags & 16) != 0);
                    img = round(global.coop_kboss_io_sub);
                    dir = (global.coop_kboss_io_dir < 0) ? -1 : 1;
                    wspeed = global.coop_kboss_io_vx;
                    vsp = global.coop_kboss_io_vy;
                    move = global.coop_kboss_io_bp1;
                    head = round(global.coop_kboss_io_bp2);
                    weapon = round(global.coop_kboss_io_bp3);
                    FULL_ANGLE = global.coop_kboss_io_bp4;
                    DJUMP_ANGLE = global.coop_kboss_io_bp5;
                    if (coop_sb_ani_ovr)
                    {
                        ang_arm1 = global.coop_kboss_io_bp6;
                        ang_arm2 = (global.coop_kboss_io_bp6 < -20) ? global.coop_kboss_io_bp6 : (180 + (8 * vsp));
                    }
                }
            }
            return inst;

        case 7:
            if (instance_exists(objCoopManager) && objCoopManager.pending_boss_rm == room && objCoopManager.pending_boss_obj == objSpierBlione && objCoopManager.pending_boss_hp1 <= 0 && (current_time - objCoopManager.pending_boss_ms) < 30000)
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
            if (room != rm_18_9 || !instance_exists(objSpierBlione))
            {
                return 0;
            }
            var _sb_trig = instance_find(objSpierBlione, 0);
            with (_sb_trig)
            {
                if (object_index == objSpierBlione)
                {
                    angry = 1;
                }
            }
            if (instance_exists(objBlione1))
            {
                with (objBlione1) { angry = true; }
            }
            scrCoopScaleSpierBlioneGuards(scrCoopGetBossHpMultiplier());
            scrCoopEnsureBossHPForInstance(_sb_trig, global.coop_kboss_io_hp1, global.coop_kboss_io_hp2, "pkt35_spierblione");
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
            if (instance_exists(objBlione1))
            {
                with (objBlione1)
                {
                    angry = false;
                    MOVE = 0;
                    move = 0;
                }
            }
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
            if (instance_exists(objSpierBlione))
            {
                if (!is_message())
                {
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
                            move = 0;
                            wspeed = 0;
                        }
                    }
                }
            }
            if (instance_exists(objBobo) && (!variable_global_exists("coop_downed") || !global.coop_downed))
            {
                objBobo.PARALYZED = false;
            }
            return 4;

        case 11:
            var _sb_hp = (inst != noone && instance_exists(inst)) ? inst : ((room == rm_18_9 && instance_exists(objSpierBlione)) ? instance_find(objSpierBlione, 0) : noone);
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
                    with (_sb_hp)
                    {
                        angry = 1;
                    }
                    if (instance_exists(objBlione1))
                    {
                        with (objBlione1) { angry = true; }
                    }
                    scrCoopScaleSpierBlioneGuards(scrCoopGetBossHpMultiplier());
                    scrCoopEnsureBossHPForInstance(_sb_hp, global.coop_kboss_io_hp1, global.coop_kboss_io_hp2, "pkt22_spierblione");
                }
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
            with (objSpierBlione)
            {
                if (object_index == objSpierBlione)
                {
                    angry = 1;
                    Hp[1] = 0;
                    scrEnemyDie();
                }
            }
            scrCoopBossKernelSendSnapshot(true, 0, 7);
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
