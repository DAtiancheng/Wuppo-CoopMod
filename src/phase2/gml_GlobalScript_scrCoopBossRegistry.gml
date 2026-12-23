// Boss 统一注册表与状态发现模块：集中维护 Boss 房间坐标/传送元数据、同步类型映射、存活判定、前置条件白名单与血条注册

function scrCoopParseAnyRoomXY(arg0)
{
    var rm_id = arg0;
    var res;
    res[0] = false;
    res[1] = 0;
    res[2] = 0;
    if (rm_id < 0 || !room_exists(rm_id))
    {
        return res;
    }
    var rname = room_get_name(rm_id);
    if (string_pos("rm_", rname) != 1)
    {
        return res;
    }
    var rest = string_delete(rname, 1, 3);
    var upos = string_pos("_", rest);
    if (upos <= 1 || upos >= string_length(rest))
    {
        return res;
    }
    var sx = string_copy(rest, 1, upos - 1);
    var sy = string_copy(rest, upos + 1, string_length(rest) - upos);
    if (string_pos("_", sy) > 0)
    {
        return res;
    }
    var neg_x = false;
    var c1x = string_char_at(sx, 1);
    if (c1x == "m" || c1x == "-")
    {
        neg_x = true;
        sx = string_delete(sx, 1, 1);
    }
    var neg_y = false;
    var c1y = string_char_at(sy, 1);
    if (c1y == "m" || c1y == "-")
    {
        neg_y = true;
        sy = string_delete(sy, 1, 1);
    }
    if (string_length(sx) <= 0 || string_digits(sx) != sx || string_length(sy) <= 0 || string_digits(sy) != sy)
    {
        return res;
    }
    var rx = round(real(sx)) * (neg_x ? -1 : 1);
    var ry = round(real(sy)) * (neg_y ? -1 : 1);
    if (abs(rx) > 5000 || abs(ry) > 5000 || (rx == 111 && ry == 111))
    {
        return res;
    }
    res[0] = true;
    res[1] = rx;
    res[2] = ry;
    return res;
}

function scrCoopGetBossWarpEntry(arg0)
{
    var idx = arg0;
    var rname = "rm_9_13";
    var label = "#4 Blafknoft(巨岩怪)";
    var rx = 9;
    var ry = 13;
    var wx = 1250;
    var wy = 762;
    switch (idx)
    {
        case 0: rname = "rm_9_13"; label = "#4 Blafknoft(巨岩怪)"; rx = 9; ry = 13; wx = 1250; wy = 762; break;
        case 1: rname = "rm_15_12"; label = "#1 Fishyboss(沼跃鱼)"; rx = 15; ry = 12; wx = 380; wy = 229; break;
        case 2: rname = "rm_18_9"; label = "#2 SpierBlione(花狮王)"; rx = 18; ry = 9; wx = 259; wy = 301; break;
        case 3: rname = "rm_19_12"; label = "#3 Blendbjick(巨灵板)"; rx = 19; ry = 12; wx = 225; wy = 301; break;
        case 4: rname = "rm_13_12"; label = "#5 KingCone(甜筒怪)"; rx = 13; ry = 12; wx = 174; wy = 290; break;
        case 5: rname = "rm_11_8"; label = "#6 Dustboss(污妖王)"; rx = 11; ry = 8; wx = 431; wy = 269; break;
        case 6: rname = "rm_2_12"; label = "#7 Stoplight(红绿灯)"; rx = 2; ry = 12; wx = 334; wy = 269; break;
        case 7: rname = "rm_8_205"; label = "#8 Murk(大锅怪)"; rx = 8; ry = 205; wx = 176; wy = 192; break;
        case 8: rname = "rm_24_399"; label = "#9 Vermin(虫灾)"; rx = 24; ry = 399; wx = 525; wy = 333; break;
        case 9: rname = "rm_18_404"; label = "#10 Breevis(海底布瑞维斯)"; rx = 18; ry = 404; wx = 700; wy = 612; break;
        case 10: rname = "rm_44_395"; label = "#14 FnakFriends(友人团)"; rx = 44; ry = 395; wx = 458; wy = 205; break;
        case 11: rname = "rm_42_402"; label = "#11 BibFnakkers(双煞)"; rx = 42; ry = 402; wx = 324; wy = 221; break;
        case 12: rname = "rm_45_398"; label = "#12 ChurchFnak(教堂)"; rx = 45; ry = 398; wx = 195; wy = 317; break;
        case 13: rname = "rm_43_394"; label = "#13 Chefnaquer(大厨)"; rx = 43; ry = 394; wx = 275; wy = 341; break;
        case 14: rname = "rm_39_402"; label = "#15 Bankkrent1(班克伦特1)"; rx = 39; ry = 402; wx = 510; wy = 317; break;
        case 15: rname = "rm_1002_8"; label = "#16 Bankkrent2(班克伦特2)"; rx = 1002; ry = 8; wx = 992; wy = 910; break;
    }
    var entry;
    entry[0] = rname;
    entry[1] = label;
    entry[2] = rx;
    entry[3] = ry;
    entry[4] = wx;
    entry[5] = wy;
    return entry;
}

function scrCoopIsRemoteDestroyableBossObj(arg0)
{
    switch (arg0)
    {
        case objBlendbjick:
        case objDustboss:
        case objTLWF:
        case objChefnaquer:
        case objVerminCreator:
        case objKnevis:
        case objSlabFnakkerBoss:
        case objAllFnakkersAreAMiniBossController:
        case objBramFight:
            return true;
        default:
            return false;
    }
}

function scrCoopBossGetSyncKind(arg0)
{
    var inst = arg0;
    if (inst == noone || inst <= 0 || !instance_exists(inst))
    {
        return 0;
    }
    var bkind = 0;
    with (inst)
    {
        switch (object_index)
        {
            case objFishyboss:
                bkind = 1;
                break;

            case objBlendbjick:
                bkind = 2;
                break;

            case objDustboss:
                bkind = 3;
                break;

            case objKingCone:
                bkind = 4;
                break;

            case objTLWF:
                if ((variable_instance_exists(id, "ANGRY") && ANGRY) || instance_exists(objBossHP))
                {
                    bkind = 5;
                }
                break;

            case objChefnaquer:
                if (instance_exists(objBossHP) && !scrAmITalking())
                {
                    bkind = 6;
                }
                break;

            case objSpierBlione:
                if (room == rm_18_9 && (!variable_instance_exists(id, "INTRO") || INTRO < 2) && (!variable_instance_exists(id, "coop_spier_postfight") || !coop_spier_postfight) && ((variable_instance_exists(id, "angry") && angry == 1) || instance_exists(objBossHP)) && !scrAmITalking())
                {
                    bkind = 7;
                }
                break;

            case objHarft:
                if ((!variable_instance_exists(id, "TALKING") || !TALKING) && (!variable_instance_exists(id, "coop_harft_dying") || !coop_harft_dying))
                {
                    bkind = 8;
                }
                break;

            case objBlafknoft:
                bkind = 9;
                break;

            case objMurk:
                bkind = 10;
                break;

            case objKnevis:
                bkind = 11;
                break;

            case objBankkrentDefinitiveController:
                if (variable_instance_exists(id, "ACTIVE") && ACTIVE && (!variable_instance_exists(id, "final_cutscene") || !final_cutscene))
                {
                    bkind = 12;
                }
                break;

            case objBankkrentDefinitivePhase1Controller:
                if (variable_instance_exists(id, "Hp") && Hp[1] > 0)
                {
                    bkind = 13;
                }
                break;

            case objBankkrentBossController:
                if (room == rm_39_402 && variable_instance_exists(id, "BOSS_FASE") && BOSS_FASE == 1 && variable_instance_exists(id, "Hitable") && Hitable && (!variable_instance_exists(id, "Crying") || !Crying) && !instance_exists(objBankkrentDefinitivePhase1Controller) && variable_instance_exists(id, "Hp") && Hp[1] > 0)
                {
                    bkind = 13;
                }
                break;

            case objBramFight:
                bkind = 14;
                break;

            default:
                bkind = 0;
                break;
        }
    }
    return bkind;
}

function scrCoopIsLocalInDialogueOrCutscene()
{
    if (scrCoopIsInTitleScreen())
    {
        return false;
    }
    if (is_message())
    {
        return true;
    }
    if (instance_exists(objDSrotateFallingBoboIntro))
    {
        return true;
    }
    if (instance_exists(objChefnaquerIntroController) && !instance_exists(objBossHP))
    {
        var ch_intro = instance_find(objChefnaquerIntroController, 0);
        if (instance_exists(ch_intro) && variable_instance_exists(ch_intro, "STAGE") && ch_intro.STAGE < 2)
        {
            return true;
        }
    }
    if (room != rm_9_13 && instance_exists(objSpierBlione))
    {
        var sb_chk = instance_find(objSpierBlione, 0);
        if (instance_exists(sb_chk) && sb_chk.object_index == objSpierBlione)
        {
            var sb_busy = false;
            with (sb_chk)
            {
                if (scrAmITalking())
                {
                    sb_busy = true;
                }
                else if ((variable_instance_exists(id, "fix_stuckendsceneboss_check") && fix_stuckendsceneboss_check) || (variable_instance_exists(id, "fix_stuckendcutsceneboss") && fix_stuckendcutsceneboss))
                {
                    sb_busy = true;
                }
                else if (room == rm_18_9 && !instance_exists(objBossHP) && variable_instance_exists(id, "angry") && angry == 0 && variable_instance_exists(id, "INTRO") && INTRO <= 1)
                {
                    sb_busy = true;
                }
            }
            if (sb_busy)
            {
                return true;
            }
        }
    }
    if (instance_exists(objHarft))
    {
        var hf_chk = instance_find(objHarft, 0);
        if (instance_exists(hf_chk) && variable_instance_exists(hf_chk, "TALKING") && hf_chk.TALKING)
        {
            return true;
        }
    }
    return false;
}

function scrCoopIsBossPuppet()
{
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0)
    {
        return false;
    }
    if (scrCoopIsInTitleScreen())
    {
        return false;
    }
    if (!instance_exists(objBossHP) && scrCoopIsLocalInDialogueOrCutscene())
    {
        return false;
    }
    var my_rm = scrCoopGetActualRoom();
    if (my_rm < 0 || !scrCoopIsLocalBossPrereqMet(my_rm, object_index) || scrCoopAmIBossAuthority(my_rm))
    {
        return false;
    }
    return (scrCoopBossGetSyncKind(id) > 0);
}

function scrCoopFindActiveSyncBoss()
{
    if (instance_exists(objFishyboss)) { return instance_find(objFishyboss, 0); }
    if (instance_exists(objBlendbjick)) { return instance_find(objBlendbjick, 0); }
    if (instance_exists(objBlafknoft)) { return instance_find(objBlafknoft, 0); }
    if (instance_exists(objMurk)) { return instance_find(objMurk, 0); }
    if (instance_exists(objKnevis)) { return instance_find(objKnevis, 0); }
    if (instance_exists(objDustboss)) { return instance_find(objDustboss, 0); }
    if (instance_exists(objKingCone)) { return instance_find(objKingCone, 0); }
    if (instance_exists(objTLWF))
    {
        var tl = instance_find(objTLWF, 0);
        if (scrCoopBossGetSyncKind(tl) > 0) { return tl; }
    }
    if (instance_exists(objChefnaquer))
    {
        var ch = instance_find(objChefnaquer, 0);
        if (scrCoopBossGetSyncKind(ch) > 0) { return ch; }
    }
    if (instance_exists(objSpierBlione))
    {
        var sb = instance_find(objSpierBlione, 0);
        if (scrCoopBossGetSyncKind(sb) > 0) { return sb; }
    }
    if (instance_exists(objHarft))
    {
        var hf = instance_find(objHarft, 0);
        if (scrCoopBossGetSyncKind(hf) > 0) { return hf; }
    }
    if (instance_exists(objBramFight))
    {
        return instance_find(objBramFight, 0);
    }
    if (instance_exists(objBankkrentDefinitiveController))
    {
        var bkd2 = instance_find(objBankkrentDefinitiveController, 0);
        if (scrCoopBossGetSyncKind(bkd2) > 0) { return bkd2; }
    }
    if (instance_exists(objBankkrentDefinitivePhase1Controller))
    {
        var bkd1 = instance_find(objBankkrentDefinitivePhase1Controller, 0);
        if (scrCoopBossGetSyncKind(bkd1) > 0) { return bkd1; }
    }
    if (room == rm_39_402 && instance_exists(objBankkrentBossController))
    {
        var bkc1 = instance_find(objBankkrentBossController, 0);
        if (scrCoopBossGetSyncKind(bkc1) > 0) { return bkc1; }
    }
    return noone;
}

function scrCoopFindAnyLiveBoss()
{
    if (instance_exists(objFishyboss))
    {
        var fb = instance_find(objFishyboss, 0);
        if (instance_exists(fb) && (!variable_instance_exists(fb, "coop_fishy_dying_ticks") || fb.coop_fishy_dying_ticks < 360))
        {
            return fb;
        }
    }
    if (instance_exists(objBlafknoft))
    {
        var bk = instance_find(objBlafknoft, 0);
        if (instance_exists(bk) && variable_instance_exists(bk, "DEAD"))
        {
            if (!bk.DEAD && (bk.INTRODUCTION || bk.M != 7.2 || bk.alarm[1] > 0 || instance_exists(objBossHP) || instance_exists(objBKrockdoor)))
            {
                return bk;
            }
            if (bk.DEAD && !bk.readyforEND && instance_exists(objBKrock))
            {
                return bk;
            }
        }
    }
    if (instance_exists(objBlendbjick))
    {
        var bb = instance_find(objBlendbjick, 0);
        if (instance_exists(bb) && !bb.DYING && bb.Hp[1] > 0)
        {
            return bb;
        }
    }
    if (instance_exists(objMurk))
    {
        var mk = instance_find(objMurk, 0);
        if (instance_exists(mk) && mk.LIVE && !mk.DEAD && instance_exists(objMurkMask) && objMurkMask.Hp[1] > 0)
        {
            return mk;
        }
    }
    if (instance_exists(objDustboss))
    {
        var db = instance_find(objDustboss, 0);
        if (instance_exists(db) && db.Hp[1] > 0) { return db; }
    }
    if (instance_exists(objKingCone))
    {
        var kc = instance_find(objKingCone, 0);
        if (instance_exists(kc) && variable_instance_exists(kc, "Hp") && kc.Hp[1] > 0 && (instance_exists(objBossHP) || (variable_instance_exists(kc, "ATK") && kc.ATK >= 0) || kc.alarm[5] > 0)) { return kc; }
    }
    if (instance_exists(objTLWF))
    {
        var tl = instance_find(objTLWF, 0);
        if (instance_exists(tl) && tl.ANGRY && tl.Hp[1] > 0) { return tl; }
    }
    if (instance_exists(objChefnaquer))
    {
        var ch = instance_find(objChefnaquer, 0);
        if (instance_exists(ch) && scrCoopBossGetSyncKind(ch) > 0 && ch.Hp[1] > 0) { return ch; }
    }
    if (room != rm_9_13 && instance_exists(objSpierBlione))
    {
        var sb = instance_find(objSpierBlione, 0);
        if (instance_exists(sb) && sb.object_index == objSpierBlione && scrCoopBossGetSyncKind(sb) > 0 && sb.Hp[1] > 0) { return sb; }
    }
    if (instance_exists(objHarft))
    {
        var hf = instance_find(objHarft, 0);
        if (instance_exists(hf) && scrCoopBossGetSyncKind(hf) > 0 && (!variable_instance_exists(hf, "Hp") || hf.Hp[1] > 0)) { return hf; }
    }
    if (instance_exists(objVerminCreator))
    {
        return instance_find(objVerminCreator, 0);
    }
    if (instance_exists(objKnevis))
    {
        var kn = instance_find(objKnevis, 0);
        if (instance_exists(kn) && (!variable_instance_exists(kn, "LAST_KOTS") || !kn.LAST_KOTS || kn.barf_ani <= 1500)) { return kn; }
    }
    if (instance_exists(objSlabFnakkerBoss))
    {
        var sfb = instance_find(objSlabFnakkerBoss, 0);
        if (instance_exists(sfb) && sfb.BOSS_STARTED && (instance_exists(objFnakSlab1) || instance_exists(objFnakSlab2))) { return sfb; }
    }
    if (instance_exists(objAllFnakkersAreAMiniBossController))
    {
        var afc = instance_find(objAllFnakkersAreAMiniBossController, 0);
        if (instance_exists(afc) && afc.Hp[1] > 0) { return afc; }
    }
    if (instance_exists(objBramFight))
    {
        var bf = instance_find(objBramFight, 0);
        if (instance_exists(bf) && bf.Hp[1] > 0) { return bf; }
    }
    if (instance_exists(objBankkrentDefinitivePhase1Controller))
    {
        var bkp1 = instance_find(objBankkrentDefinitivePhase1Controller, 0);
        if (instance_exists(bkp1) && bkp1.Hp[1] > 0) { return bkp1; }
    }
    if (instance_exists(objBankkrentDefinitiveController))
    {
        var bkp2 = instance_find(objBankkrentDefinitiveController, 0);
        if (instance_exists(bkp2) && bkp2.ACTIVE && !bkp2.final_cutscene && bkp2.LightHP > 0) { return bkp2; }
    }
    if (instance_exists(objBankkrentBossController))
    {
        var bkold = instance_find(objBankkrentBossController, 0);
        if (instance_exists(bkold) && bkold.Hitable && bkold.Hp[1] > 0) { return bkold; }
    }
    if (instance_exists(objBossHP))
    {
        if (instance_exists(objBKrock))
        {
            var _bkr = instance_find(objBKrock, 0);
            if (instance_exists(_bkr) && _bkr.Hp[1] > 0) { return _bkr; }
        }
        if (instance_exists(objMurkMask))
        {
            var _mmk = instance_find(objMurkMask, 0);
            if (instance_exists(_mmk) && _mmk.Hp[1] > 0) { return _mmk; }
        }
        if (instance_exists(objMiniBlendbjick))
        {
            var _mbb = instance_find(objMiniBlendbjick, 0);
            if (instance_exists(_mbb) && _mbb.Hp[1] > 0) { return _mbb; }
        }
    }
    return noone;
}

function scrCoopIsLocalInActiveBossFight()
{
    if (scrCoopIsInTitleScreen())
    {
        return false;
    }
    if (instance_exists(objBossHP) || scrCoopIsBossArenaLocked())
    {
        return true;
    }
    var lb = scrCoopFindAnyLiveBoss();
    if (lb != noone && instance_exists(lb))
    {
        return true;
    }
    return false;
}

function scrCoopIsLocalBossPrereqMet(arg0, arg1)
{
    var rm_id = arg0;
    var b_obj = arg1;
    if (scrCoopIsInTitleScreen())
    {
        return false;
    }
    if (variable_global_exists("bossmode_active") && global.bossmode_active)
    {
        return true;
    }
    if (rm_id == rm_15_12 && (b_obj == 0 || b_obj == objFishyboss))
    {
        if (global.Quest[4] == 0 && global.boss[1] == 0 && !instance_exists(objFishyboss) && !instance_exists(objFishyCreator))
        {
            return false;
        }
    }
    if (rm_id == rm_18_9 || (b_obj == objSpierBlione && rm_id != rm_9_13))
    {
        if (instance_exists(objBossHP))
        {
            return true;
        }
        if (instance_exists(objSpierBlione))
        {
            var sb_p = instance_find(objSpierBlione, 0);
            if (instance_exists(sb_p))
            {
                if ((variable_instance_exists(sb_p, "fix_stuckendsceneboss_check") && sb_p.fix_stuckendsceneboss_check) || (variable_instance_exists(sb_p, "fix_stuckendcutsceneboss") && sb_p.fix_stuckendcutsceneboss))
                {
                    return false;
                }
                if (variable_instance_exists(sb_p, "angry") && sb_p.angry == 1)
                {
                    return true;
                }
            }
        }
        if (global.RVAR[1] <= 0 || global.RVAR[3] != 0 || global.RVAR[4] != 0)
        {
            return false;
        }
        if (!instance_exists(objSpierBlione))
        {
            return false;
        }
    }
    if (rm_id == rm_19_12 || b_obj == objBlendbjick)
    {
        if (global.Quest[5] == 0 && global.boss[3] == 0 && !instance_exists(objBlendbjick))
        {
            return false;
        }
    }
    if (rm_id == rm_43_394 || b_obj == objChefnaquer)
    {
        if (instance_exists(objChefnaquerIntroController) && variable_instance_exists(objChefnaquerIntroController, "STAGE") && objChefnaquerIntroController.STAGE < 2 && !instance_exists(objBossHP) && global.RVAR[45] == 0 && global.boss[13] == 0)
        {
            return false;
        }
    }
    if (b_obj == objVerminCreator)
    {
        if (!instance_exists(objVerminCreator) && !instance_exists(objTubias) && global.boss[9] == 0 && !instance_exists(objBossHP))
        {
            return false;
        }
    }
    return true;
}

function scrCoopIsBossArenaLocked()
{
    if (scrCoopIsInTitleScreen() || scrCoopIsGameFrozenByPause())
    {
        return false;
    }
    if (instance_exists(objFishyboss))
    {
        var fb = instance_find(objFishyboss, 0);
        if (instance_exists(fb) && (!variable_instance_exists(fb, "coop_fishy_dying_ticks") || fb.coop_fishy_dying_ticks < 360))
        {
            return true;
        }
    }
    if (instance_exists(objBlafknoft))
    {
        var bk = instance_find(objBlafknoft, 0);
        if (instance_exists(bk) && variable_instance_exists(bk, "DEAD") && !bk.DEAD && (bk.INTRODUCTION || bk.M != 7.2 || bk.alarm[1] > 0 || instance_exists(objBossHP) || instance_exists(objBKrockdoor)))
        {
            return true;
        }
    }
    if (instance_exists(objMurk))
    {
        var mk_l = instance_find(objMurk, 0);
        if (instance_exists(mk_l) && mk_l.LIVE && !mk_l.DEAD && instance_exists(objMurkMask) && objMurkMask.Hp[1] > 0)
        {
            return true;
        }
    }
    if (instance_exists(objHarft))
    {
        var hf_l = instance_find(objHarft, 0);
        if (instance_exists(hf_l) && scrCoopBossGetSyncKind(hf_l) > 0 && (!variable_instance_exists(hf_l, "Hp") || hf_l.Hp[1] > 0))
        {
            return true;
        }
    }
    if (variable_global_exists("coop_mode") && global.coop_mode != 0 && instance_exists(objBossHP))
    {
        var lb = scrCoopFindAnyLiveBoss();
        if (lb != noone && instance_exists(lb))
        {
            return true;
        }
    }
    return false;
}

function scrCoopIsRoomBossDeadOrGone()
{
    if (instance_exists(objFishyboss))
    {
        var _fb_chk = instance_find(objFishyboss, 0);
        if (instance_exists(_fb_chk))
        {
            if (_fb_chk.Hp[1] > 0)
            {
                return false;
            }
            if (((variable_instance_exists(_fb_chk, "coop_boss_loot_done") && _fb_chk.coop_boss_loot_done) || _fb_chk.Hp[1] <= -900) && instance_exists(objBossHP))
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
            if (!variable_instance_exists(_fb_chk, "coop_fishy_dying_ticks"))
            {
                _fb_chk.coop_fishy_dying_ticks = 0;
            }
            _fb_chk.coop_fishy_dying_ticks += 1;
            if (_fb_chk.coop_fishy_dying_ticks < 360)
            {
                return false;
            }
        }
    }
    if (instance_exists(objBlendbjickDeath))
    {
        var _bbd_chk = instance_find(objBlendbjickDeath, 0);
        if (instance_exists(_bbd_chk) && (!variable_instance_exists(_bbd_chk, "DONE") || !_bbd_chk.DONE))
        {
            if (!variable_instance_exists(_bbd_chk, "coop_death_ticks"))
            {
                _bbd_chk.coop_death_ticks = 0;
            }
            _bbd_chk.coop_death_ticks += 1;
            if (_bbd_chk.coop_death_ticks < 420)
            {
                return false;
            }
        }
    }
    if (instance_exists(objBlendbjick))
    {
        var _bb_chk = instance_find(objBlendbjick, 0);
        if (instance_exists(_bb_chk))
        {
            if (_bb_chk.DYING || _bb_chk.Hp[1] <= 0)
            {
                if (!variable_instance_exists(_bb_chk, "coop_dying_ticks"))
                {
                    _bb_chk.coop_dying_ticks = 0;
                }
                _bb_chk.coop_dying_ticks += 1;
                if (_bb_chk.coop_dying_ticks < 300)
                {
                    return false;
                }
            }
            else
            {
                return false;
            }
        }
    }
    if (instance_exists(objBlafknoft))
    {
        var bk_chk = instance_find(objBlafknoft, 0);
        if (instance_exists(bk_chk))
        {
            if (bk_chk.DEAD)
            {
                if (!variable_instance_exists(bk_chk, "coop_dead_ticks"))
                {
                    bk_chk.coop_dead_ticks = 0;
                }
                bk_chk.coop_dead_ticks += 1;
                if ((bk_chk.readyforEND && !instance_exists(objBKrock)) || bk_chk.coop_dead_ticks >= 3600)
                {
                    return true;
                }
                return false;
            }
        }
    }
    var lb = scrCoopFindAnyLiveBoss();
    if (lb != noone && instance_exists(lb))
    {
        return false;
    }
    return true;
}

function scrCoopCleanupDefeatedBossRemnants()
{
    if (instance_exists(objFishyboss))
    {
        with (objFishyboss)
        {
            if (Hp[1] <= 0 || (variable_instance_exists(id, "coop_boss_loot_done") && coop_boss_loot_done))
            {
                if (!variable_instance_exists(id, "coop_boss_loot_done") || !coop_boss_loot_done)
                {
                    Hp[1] = 0;
                    event_perform(ev_alarm, 2);
                }
                global.coop_handling_remote_bosskill = true;
                instance_destroy();
                global.coop_handling_remote_bosskill = false;
            }
        }
    }
    if (instance_exists(objBlendbjick))
    {
        var _bb_dying = false;
        var _bb_x = 350;
        var _bb_y = 200;
        with (objBlendbjick)
        {
            if (DYING || Hp[1] <= 0)
            {
                _bb_dying = true;
                _bb_x = x;
                _bb_y = y;
            }
        }
        if (_bb_dying)
        {
            if (!variable_global_exists("coop_silent_boss_cleanup") || !global.coop_silent_boss_cleanup)
            {
                global.coop_handling_remote_bosskill = true;
                scrCoopTriggerBlendbjickDeath(_bb_x, _bb_y);
                global.coop_handling_remote_bosskill = false;
            }
            else
            {
                global.coop_handling_remote_bosskill = true;
                with (objBlendbjick) { instance_destroy(); }
                global.coop_handling_remote_bosskill = false;
            }
        }
    }
    if (instance_exists(objBlafknoft))
    {
        var _bk_was_dead = false;
        with (objBlafknoft)
        {
            if (DEAD)
            {
                _bk_was_dead = true;
            }
        }
        if (_bk_was_dead)
        {
            var _need_bkill = (!global.boss[4] && scrCoopAmIBossAuthority(scrCoopGetActualRoom()));
            if (!_need_bkill)
            {
                global.coop_handling_remote_bosskill = true;
            }
            scrCoopFinalizeBlafknoftVictory(_need_bkill);
            global.coop_handling_remote_bosskill = false;
        }
    }
    if (instance_exists(objBossCameraV2) && !instance_exists(objBlafknoft) && room == rm_9_13)
    {
        scrBossCameraEnd();
    }
    if (room == rm_13_12 && global.boss[5] >= 1 && !instance_exists(objKingCone) && !instance_exists(objKingConeRemains))
    {
        scrCoopFinalizeKingConeVictory(368);
    }
    if (instance_exists(objBossHP))
    {
        with (objBossHP)
        {
            instance_destroy();
        }
    }
    if (instance_exists(objBossCameraMini))
    {
        with (objBossCameraMini)
        {
            instance_destroy();
        }
    }
}

function scrCoopEnsureBossHPForInstance(arg0, arg1, arg2, arg3)
{
    var t_inst = arg0;
    var cur_hp1 = arg1;
    var max_hp2 = arg2;
    var src_tag = string(arg3);
    if (t_inst == noone || t_inst <= 0 || !instance_exists(t_inst))
    {
        return 0;
    }
    with (t_inst)
    {
        if (object_index == objMiniBlendbjick || object_index == objFishyboss || object_index == objHarft)
        {
            return 0;
        }
        if (variable_instance_exists(id, "Hp"))
        {
            if (max_hp2 > 0)
            {
                Hp[2] = max_hp2;
            }
            if (cur_hp1 >= 0 || Hp[1] > cur_hp1)
            {
                Hp[1] = max(0, cur_hp1);
            }
        }
        if (object_index == objKingCone)
        {
            if (instance_exists(objDSKCintro))
            {
                with (objDSKCintro)
                {
                    if (variable_instance_exists(id, "PARALYZE") && PARALYZE != -1 && instance_exists(PARALYZE))
                    {
                        with (PARALYZE) { instance_destroy(); }
                    }
                    instance_destroy();
                }
                if (instance_exists(objDSboboMoveToX))
                {
                    with (objDSboboMoveToX) { instance_destroy(); }
                }
                if (instance_exists(objDSparalyzeBoboAlarm))
                {
                    with (objDSparalyzeBoboAlarm) { instance_destroy(); }
                }
                if (instance_exists(objBobo) && !global.coop_downed)
                {
                    objBobo.PARALYZED = 0;
                }
            }
            if (instance_exists(objHoteldoor))
            {
                with (objHoteldoor) { open = false; }
            }
        }
        else if (object_index == objChefnaquer)
        {
            if (instance_exists(objChefnaquerIntroController))
            {
                with (objChefnaquerIntroController) { instance_destroy(); }
            }
        }

        if (!instance_exists(objBossHP))
        {
            var _saved_fspawn = (variable_global_exists("coop_force_spawning_boss") && global.coop_force_spawning_boss);
            global.coop_force_spawning_boss = true;
            var _want_hp2 = (max_hp2 > 0) ? max_hp2 : (variable_instance_exists(id, "Hp") ? Hp[2] : 150);
            var _want_hp1 = max(0, cur_hp1);
            if (object_index == objBankkrentDefinitiveController && variable_instance_exists(id, "LightHP"))
            {
                scrBossInitialize(_want_hp2, _want_hp1, LightHP);
            }
            else
            {
                scrBossInitialize(_want_hp2, _want_hp1);
            }
            if (variable_instance_exists(id, "Hp"))
            {
                Hp[2] = _want_hp2;
                Hp[1] = _want_hp1;
            }
            var _ens_mult = max(1.0, scrCoopGetBossHpMultiplier());
            coop_base_hp2 = max(1, round(_want_hp2 / _ens_mult));
            coop_applied_mult = _ens_mult;
            if (object_index == objKnevis && !instance_exists(objBossCameraV2) && instance_exists(objCamera))
            {
                scrBossCameraCreate();
            }
            if (instance_exists(objBossHP))
            {
                HPdisplay = instance_find(objBossHP, 0);
                HPdisplay.HpMax = _want_hp2;
                HPdisplay.HpCur = _want_hp1;
            }
            global.coop_force_spawning_boss = _saved_fspawn;
            scrCoopLog("[BOSS_HP_ENSURE] Created objBossHP via " + src_tag + " for " + scrCoopDescribeObject(object_index) + " hp=" + string(_want_hp1) + "/" + string(_want_hp2));
        }
        if (instance_exists(objBossHP))
        {
            scrBossHPupdate();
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
