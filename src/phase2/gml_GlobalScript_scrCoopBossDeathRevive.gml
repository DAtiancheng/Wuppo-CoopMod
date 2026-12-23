function scrCoopIsWipeFrozen()
{
    if (instance_exists(objDSreturntocheckpoint))
    {
        return true;
    }
    if (instance_exists(objCoopManager) && objCoopManager.wipe_freeze_timer > 0)
    {
        return true;
    }
    return false;
}
function scrCoopSilentClearBossForWipe()
{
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
    if (instance_exists(objDSblafknoftImplode))
    {
        with (objDSblafknoftImplode) { instance_destroy(); }
    }
    if (instance_exists(objBlafknoftSharkATK))
    {
        with (objBlafknoftSharkATK) { instance_destroy(); }
    }
    if (instance_exists(objBKbigRock))
    {
        with (objBKbigRock) { instance_destroy(); }
    }
    if (instance_exists(objBlafknoftWave))
    {
        with (objBlafknoftWave) { instance_destroy(); }
    }
    if (instance_exists(objBKrockfall))
    {
        with (objBKrockfall) { instance_destroy(); }
    }
    if (instance_exists(objBKrock))
    {
        with (objBKrock) { instance_destroy(); }
    }
    if (instance_exists(objBlafknoft))
    {
        with (objBlafknoft) { instance_destroy(); }
    }
    if (instance_exists(objBKpath))
    {
        with (objBKpath) { instance_destroy(); }
    }
    if (instance_exists(objLightMaskBlafknoft))
    {
        with (objLightMaskBlafknoft) { instance_destroy(); }
    }
    global.game_speed = 1;
    if (instance_exists(objFishyboss))
    {
        with (objFishyboss) { instance_destroy(); }
    }
    if (instance_exists(objFishyBossBlop))
    {
        with (objFishyBossBlop) { instance_destroy(); }
    }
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
    if (instance_exists(objDustboss))
    {
        with (objDustboss) { instance_destroy(); }
    }
    if (instance_exists(objKingCone))
    {
        with (objKingCone) { instance_destroy(); }
    }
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
    if (instance_exists(objMurkMask))
    {
        with (objMurkMask) { instance_destroy(); }
    }
    if (instance_exists(objMurk))
    {
        with (objMurk) { LIVE = false; M = -1; alarmSet(5, -1); }
    }
    if (instance_exists(objKnevis))
    {
        with (objKnevis) { instance_destroy(); }
    }
    if (instance_exists(objSlabFnakkerBoss))
    {
        with (objSlabFnakkerBoss) { instance_destroy(); }
    }
    if (instance_exists(objAllFnakkersAreAMiniBossController))
    {
        with (objAllFnakkersAreAMiniBossController) { instance_destroy(); }
    }
    if (instance_exists(objTLWF))
    {
        with (objTLWF) { ANGRY = false; }
    }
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
    if (instance_exists(objEnemyGumball))
    {
        with (objEnemyGumball) { instance_destroy(); }
    }
    if (instance_exists(objBramFight))
    {
        with (objBramFight) { instance_destroy(); }
    }
    if (instance_exists(objBankkrentDefinitiveController))
    {
        with (objBankkrentDefinitiveController)
        {
            INIT = false;
            ACTIVE = false;
        }
    }
    if (instance_exists(objBankkrentDefinitivePhase1Controller))
    {
        with (objBankkrentDefinitivePhase1Controller) { instance_destroy(); }
    }
    if (instance_exists(objMinikrentBash))
    {
        with (objMinikrentBash) { instance_destroy(); }
    }
    if (instance_exists(objBankkrentSpiritBomb))
    {
        with (objBankkrentSpiritBomb) { instance_destroy(); }
    }
    if (instance_exists(objBankkrentFredrick))
    {
        with (objBankkrentFredrick) { instance_destroy(); }
    }
    if (instance_exists(objBankkrentBullet))
    {
        with (objBankkrentBullet) { instance_destroy(); }
    }
    global.coop_silent_boss_cleanup = false;
}
function scrCoopHasSurvivingTeammate()
{
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0 || !instance_exists(objCoopManager))
    {
        return false;
    }
    var my_rm = scrCoopGetActualRoom();
    if (my_rm < 0)
    {
        return false;
    }
    var check_boss_phase = scrCoopIsLocalInActiveBossFight();
    with (objCoopManager)
    {
        for (var i = 1; i <= 4; i += 1)
        {
            if (slot_active[i] && i != global.coop_local_pid && slot_room[i] == my_rm && !slot_dead[i])
            {
                if (!check_boss_phase || slot_in_boss[i] || slot_boss_ready[i])
                {
                    return true;
                }
            }
        }
    }
    return false;
}
function scrCoopSendPlayerDownedState(arg0)
{
    var is_down = arg0;
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0)
    {
        return 0;
    }
    var my_rm = scrCoopGetActualRoom();
    var bx = instance_exists(objBobo) ? objBobo.x : 0;
    var by = instance_exists(objBobo) ? objBobo.y : 0;

    with (objCoopManager)
    {
        if (global.coop_local_pid >= 1 && global.coop_local_pid <= 4)
        {
            slot_dead[global.coop_local_pid] = is_down ? true : false;
        }
        buffer_seek(tx_buf, buffer_seek_start, 0);
        buffer_write(tx_buf, buffer_u16, 22352);
        buffer_write(tx_buf, buffer_u8, 36);
        buffer_write(tx_buf, buffer_u8, global.coop_local_pid);
        buffer_write(tx_buf, buffer_s16, my_rm);
        buffer_write(tx_buf, buffer_u8, is_down ? 1 : 0);
        buffer_write(tx_buf, buffer_f32, bx);
        buffer_write(tx_buf, buffer_f32, by);
        var sz = buffer_tell(tx_buf);

        if (global.coop_mode == 1)
        {
            for (var c = 2; c <= 4; c += 1)
            {
                if (slot_active[c] && slot_tcp_sock[c] >= 0)
                {
                    network_send_packet(slot_tcp_sock[c], tx_buf, sz);
                }
            }
        }
        else if (global.coop_mode == 2 && client_tcp_connected && tcp_client >= 0)
        {
            network_send_packet(tcp_client, tx_buf, sz);
        }
    }
    return 1;
}
function scrCoopSendPartyWipe(arg0)
{
    var rm_id = arg0;
    with (objCoopManager)
    {
        buffer_seek(tx_buf, buffer_seek_start, 0);
        buffer_write(tx_buf, buffer_u16, 22352);
        buffer_write(tx_buf, buffer_u8, 38);
        buffer_write(tx_buf, buffer_u8, global.coop_local_pid);
        buffer_write(tx_buf, buffer_s16, rm_id);
        var sz = buffer_tell(tx_buf);

        if (global.coop_mode == 1)
        {
            for (var c = 2; c <= 4; c += 1)
            {
                if (slot_active[c] && slot_tcp_sock[c] >= 0 && slot_room[c] == rm_id)
                {
                    network_send_packet(slot_tcp_sock[c], tx_buf, sz);
                }
            }
        }
        else if (global.coop_mode == 2 && client_tcp_connected && tcp_client >= 0)
        {
            network_send_packet(tcp_client, tx_buf, sz);
        }
    }
}
function scrCoopInterceptBoboDead()
{
    var _mode = variable_global_exists("coop_mode") ? global.coop_mode : 0;
    var _online = (_mode != 0) ? scrCoopOnlineCount() : 0;
    var _same_rm = (_mode != 0) ? scrCoopSameRoomCount() : 0;
    var _has_bhp = instance_exists(objBossHP);
    var _locked = scrCoopIsBossArenaLocked();
    var _act_boss = scrCoopIsLocalInActiveBossFight();
    var _live_b = scrCoopFindAnyLiveBoss();
    var _live_b_str = (_live_b != noone && instance_exists(_live_b)) ? scrCoopDescribeObject(_live_b.object_index) : "none";
    var _wiping = (variable_global_exists("coop_wiping") && global.coop_wiping);
    var _downed = (variable_global_exists("coop_downed") && global.coop_downed);

    if (_mode == 0)
    {
        return false;
    }
    if (_online <= 1)
    {
        scrCoopLog("[DEATH_INTERCEPT] RESULT=BYPASS_TO_SOLO_RELOAD | reason=ONLINE_COUNT_LE_1 | online=" + string(_online));
        return false;
    }
    if (curItem == 80)
    {
        scrCoopLog("[DEATH_INTERCEPT] RESULT=BYPASS_TO_VANILLA_ITEM80 | reason=HOLDING_REVIVE_ITEM_80");
        return false;
    }
    if (_wiping)
    {
        scrCoopLog("[DEATH_INTERCEPT] RESULT=PARTY_WIPE_EXEC | reason=COOP_WIPING_FLAG_SET");
        global.coop_wiping = false;
        global.coop_downed = false;
        return false;
    }
    if (_downed)
    {
        return true;
    }

    var in_boss = (_has_bhp || _locked || _act_boss);
    if (!in_boss)
    {
        scrCoopLog("[DEATH_INTERCEPT] RESULT=BYPASS_TO_SOLO_RELOAD | reason=NOT_IN_BOSS_FIGHT | has_BossHP=" + string(_has_bhp) + " arena_locked=" + string(_locked) + " active_boss=" + string(_act_boss) + " live_boss=" + _live_b_str + " same_rm=" + string(_same_rm));
        return false;
    }

    var my_rm = scrCoopGetActualRoom();
    if (_same_rm <= 0)
    {
        scrCoopLog("[DEATH_INTERCEPT] RESULT=BYPASS_TO_SOLO_RELOAD | reason=NO_SAME_ROOM_PEERS | online=" + string(_online) + " same_rm=0 live_boss=" + _live_b_str);
        return false;
    }

    var _has_surv = scrCoopHasSurvivingTeammate();
    if (_has_surv)
    {
        scrCoopLog("[DEATH_INTERCEPT] RESULT=INTERCEPT_TO_SPECTATE | has_BossHP=" + string(_has_bhp) + " arena_locked=" + string(_locked) + " live_boss=" + _live_b_str + " same_rm=" + string(_same_rm) + " was_boss_auth=" + string(scrCoopAmIBossAuthority(my_rm)));
        // 原控怪方进入 KO 前先通过 TCP 发送最后一帧权威 Boss 快照，随即移交控怪权给存活队友
        if (scrCoopAmIBossAuthority(my_rm))
        {
            scrCoopSendBossSnapshotNow(true, 0);
        }
        // Boss 房且同房仍有存活队友：播放 100% 原版消失特效并隐藏自身，静默观战队友
        global.coop_downed = true;
        with (objCoopManager)
        {
            downed_timer = 0;
            downed_in_boss = true;
            revive_hold_timer = 0;
            revive_target_pid = 0;
        }
        global.game_speed = 1;
        scrCloseAllWindows();
        if (instance_exists(parBoboCarry))
        {
            with (parBoboCarry) { instance_destroy(); }
        }
        coop_saved_glow_item = 0;
        coop_saved_glow_alarm = 0;
        if (instance_exists(objDSfoodeffectMain))
        {
            with (objDSfoodeffectMain)
            {
                if (BOBO == other.id && (ITEM == 105 || ITEM == 83) && ALARM > 0)
                {
                    other.coop_saved_glow_item = ITEM;
                    other.coop_saved_glow_alarm = ALARM;
                }
            }
        }
        with (parBoboLight)
        {
            instance_destroy();
        }
        repeat (12)
        {
            var pc = instance_create(x, y, objBoboPiece2);
            pc.vspeed += vsp;
            pc.hspeed += fhsp + wspeed;
            if (pc.speed > 3) { pc.speed = 3; }
            pc.image_blend = col[1];
        }
        with (objCamera)
        {
            PTC_smkXPL1 = part_type_create();
            part_type_sprite(PTC_smkXPL1, 1342, false, 0, false);
            part_type_size(PTC_smkXPL1, 0.3, 1, -0.02, 0);
            part_type_scale(PTC_smkXPL1, 1, 1);
            part_type_color1(PTC_smkXPL1, 16777215);
            part_type_alpha2(PTC_smkXPL1, 1, 0);
            part_type_speed(PTC_smkXPL1, 1, 6, -0.1, 0.2);
            part_type_gravity(PTC_smkXPL1, 0.05, 90);
            part_type_direction(PTC_smkXPL1, 0, 360, 0, 0);
            part_type_orientation(PTC_smkXPL1, 0, 360, 0, 1, 1);
            part_type_life(PTC_smkXPL1, 30, 120);
        }
        scrParticle(x, y, 10, 4);
        scrSound(9);
        var fe = scrFnuistDeathEffect();
        fe.style = 2;
        if (instance_exists(HPdisp))
        {
            with (HPdisp) { alarmSet(1, 1); }
        }
        coop_saved_mask = mask_index;
        mask_index = sprNothing;
        Hp[1] = 0;
        DEAD = 1;
        hitable = 0;
        PARALYZED = 1;
        wspeed = 0;
        vsp = 0;
        fhsp = 0;
        fvsp = 0;
        visible = false;
        scrCoopSendPlayerDownedState(true);
        return true;
    }

    // Boss 房全员阵亡（团灭）：立即静默清理残血 Boss 与血条、冻结快照收发，并广播全房一起读档
    scrCoopLog("[DEATH_INTERCEPT] RESULT=PARTY_WIPE_RELOAD | reason=ALL_SAME_ROOM_PLAYERS_DOWN | live_boss=" + _live_b_str + " same_rm=" + string(_same_rm));
    objCoopManager.wipe_freeze_timer = 240;
    scrCoopSendPlayerDownedState(true);
    scrCoopSendPartyWipe(my_rm);
    scrCoopSilentClearBossForWipe();
    global.coop_downed = false;
    return false;
}
function scrCoopReviveLocalPlayer(arg0, arg1)
{
    var hp_ratio = clamp(arg0, 0.2, 1.0);
    var snap_to_mate = arg1;
    if (!instance_exists(objBobo))
    {
        return 0;
    }
    global.coop_downed = false;
    with (objCoopManager)
    {
        downed_timer = 0;
        downed_in_boss = false;
        ko_victory_watchdog = 0;
        if (global.coop_local_pid >= 1 && global.coop_local_pid <= 4)
        {
            slot_dead[global.coop_local_pid] = false;
        }
    }

    var mate = scrCoopGetSpectateTarget();
    with (objBobo)
    {
        var rev_x = x;
        var rev_y = y;
        if (snap_to_mate && mate != noone && instance_exists(mate))
        {
            var side_off = ((global.coop_local_pid mod 2) == 0) ? 14 : -14;
            rev_x = mate.x + side_off;
            rev_y = mate.y;
        }

        // 对复活 X 坐标做场地中间安全区 clamp，防止复活在边缘反复触发小鸟推人剧情或落入深水
        if (room == rm_15_12)
        {
            var raw_rx = rev_x;
            rev_x = clamp(rev_x, 280, 440);
            if (raw_rx < 260 || raw_rx > 470 || rev_y > 356)
            {
                rev_y = 342;
            }
        }
        else if (room == rm_22_12)
        {
            var raw_rx2 = rev_x;
            rev_x = clamp(rev_x, 276, 428);
            if (raw_rx2 < 256 || raw_rx2 > 448 || rev_y > 412)
            {
                rev_y = 398;
            }
        }
        else if (room == rm_9_13)
        {
            rev_x = clamp(rev_x, 160, 1240);
            rev_y = clamp(rev_y, 240, 860);
            mask_index = sprBoboMask;
            if (place_meeting(rev_x, rev_y, parSolid))
            {
                if (mate != noone && instance_exists(mate) && !place_meeting(clamp(mate.x, 160, 1240), mate.y, parSolid))
                {
                    rev_x = clamp(mate.x, 160, 1240);
                    rev_y = mate.y;
                }
                else
                {
                    rev_x = 1120;
                    rev_y = 762;
                }
            }
        }
        else if (room_width > 200)
        {
            var safe_margin = clamp(round(room_width * 0.16), 72, 120);
            var clamped_rx = clamp(rev_x, safe_margin, max(safe_margin, room_width - safe_margin));
            mask_index = sprBoboMask;
            if (!place_meeting(clamped_rx, rev_y, parSolid))
            {
                rev_x = clamped_rx;
            }
            else if (mate != noone && instance_exists(mate) && !place_meeting(clamp(mate.x, 64, max(64, room_width - 64)), mate.y, parSolid))
            {
                rev_x = clamp(mate.x, 64, max(64, room_width - 64));
                rev_y = mate.y;
            }
        }

        x = rev_x;
        y = rev_y;
        xprevious = x;
        yprevious = y;
        Hp[1] = max(12, round(Hp[2] * hp_ratio));
        DEAD = 0;
        PARALYZED = 0;
        visible = true;
        if (variable_instance_exists(id, "coop_saved_mask") && coop_saved_mask != sprNothing && coop_saved_mask >= 0)
        {
            mask_index = coop_saved_mask;
        }
        else
        {
            mask_index = sprBoboMask;
        }
        wspeed = 0;
        vsp = -2;
        fhsp = 0;
        if (wepAdObj != -1 && !instance_exists(wepAdObj))
        {
            scrWepAdObj();
        }
        if (variable_instance_exists(id, "coop_saved_glow_item") && coop_saved_glow_item > 0 && coop_saved_glow_alarm > 0)
        {
            var _has_rev_glow = false;
            if (instance_exists(objDSfoodeffectMain))
            {
                with (objDSfoodeffectMain)
                {
                    if (BOBO == other.id && ITEM == other.coop_saved_glow_item)
                    {
                        ALARM = max(ALARM, other.coop_saved_glow_alarm);
                        _has_rev_glow = true;
                    }
                }
            }
            if (!_has_rev_glow)
            {
                var _rfe = instance_create(x, y, objDSfoodeffectMain);
                if (instance_exists(_rfe))
                {
                    _rfe.BOBO = id;
                    _rfe.ITEM = coop_saved_glow_item;
                    _rfe.ALARM = coop_saved_glow_alarm;
                }
            }
            coop_saved_glow_item = 0;
            coop_saved_glow_alarm = 0;
        }
        fvsp = 0;
        hitable = 0;
        alarmSet(5, 90);
        image_alpha = 0.85;
        scrParticle(x, y, 48, 8);
        scrSound(25);
        if (instance_exists(HPdisp))
        {
            with (HPdisp)
            {
                scrShowHPdisp(false);
            }
        }
    }
    scrCoopLog("[PLAYER_REVIVE] Local player revived at (" + string(round(objBobo.x)) + "," + string(round(objBobo.y)) + ") hp=" + string(objBobo.Hp[1]) + "/" + string(objBobo.Hp[2]));
    scrCoopSendPlayerDownedState(false);
    return 1;
}
function scrCoopGetSpectateTarget()
{
    var my_rm = scrCoopGetActualRoom();
    if (my_rm < 0)
    {
        return noone;
    }
    var best = noone;
    with (obj_remote_wum)
    {
        if (remote_active && remote_room == my_rm && DEAD == 0)
        {
            if (remote_pid >= 1 && remote_pid <= 4 && !objCoopManager.slot_dead[remote_pid])
            {
                best = id;
                break;
            }
        }
    }
    return best;
}
function scrCoopUpdateDownedAndRevive()
{
    if (wipe_freeze_timer > 0)
    {
        wipe_freeze_timer -= 1;
    }
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0)
    {
        if (variable_global_exists("coop_downed") && global.coop_downed)
        {
            scrCoopReviveLocalPlayer(0.5, false);
        }
        return 0;
    }
    if (scrCoopIsInTitleScreen() || scrCoopIsGameFrozenByPause() || !instance_exists(objBobo))
    {
        return 0;
    }
    if (instance_exists(objDSreturntocheckpoint))
    {
        ko_victory_watchdog = 0;
        stuck_bosshp_watchdog = 0;
        return 0;
    }

    var actual_local_dead = (objBobo.DEAD != 0 || (variable_global_exists("coop_downed") && global.coop_downed));
    if (global.coop_local_pid >= 1 && global.coop_local_pid <= 4 && slot_dead[global.coop_local_pid] != actual_local_dead)
    {
        slot_dead[global.coop_local_pid] = actual_local_dead;
        scrCoopSendPlayerDownedState(actual_local_dead);
    }

    var boss_dead_or_gone = scrCoopIsRoomBossDeadOrGone();
    if (wipe_freeze_timer <= 0 && instance_exists(objBossHP) && boss_dead_or_gone)
    {
        stuck_bosshp_watchdog += 1;
        if (stuck_bosshp_watchdog >= 60)
        {
            stuck_bosshp_watchdog = 0;
            scrCoopLog("[BOSS_HP_CLEANUP] Watchdog cleared orphaned objBossHP after 60 frames of boss_dead_or_gone=true");
            scrCoopCleanupDefeatedBossRemnants();
        }
    }
    else
    {
        stuck_bosshp_watchdog = 0;
    }

    var in_boss = (instance_exists(objBossHP) || scrCoopIsBossArenaLocked());
    if (variable_global_exists("coop_downed") && global.coop_downed)
    {
        with (objBobo)
        {
            DEAD = 1;
            Hp[1] = 0;
            hitable = 0;
            PARALYZED = 1;
            wspeed = 0;
            vsp = 0;
            fhsp = 0;
            fvsp = 0;
            mask_index = sprNothing;
            visible = false;
        }

        if (wipe_freeze_timer <= 0 && boss_dead_or_gone)
        {
            ko_victory_watchdog += 1;
        }
        else
        {
            ko_victory_watchdog = 0;
        }

        // 双保险复活（1. in_boss 结束立即复活；2. 本地检测到 Boss 血量 <= 0 / 已死亡或消失持续满 1 秒 = 60 帧兜底强制清理血条并复活）
        if (wipe_freeze_timer <= 0 && ((downed_in_boss && !in_boss) || ko_victory_watchdog >= 60))
        {
            ko_victory_watchdog = 0;
            scrCoopCleanupDefeatedBossRemnants();
            scrCoopReviveLocalPlayer(0.45, true);
            return 1;
        }

        // 若同房存活队友全部断线/死亡，触发本地团灭读档
        if (in_boss && !scrCoopHasSurvivingTeammate())
        {
            wipe_freeze_timer = 240;
            global.coop_downed = false;
            scrCoopSilentClearBossForWipe();
            scrMusicEvent(0);
            if (!instance_exists(objDSreturntocheckpoint))
            {
                var rtc = instance_create(objBobo.x, objBobo.y, objDSreturntocheckpoint);
                with (rtc) { alarmSet(0, 95); }
                rtc.dont_load_playtime = true;
            }
            return 1;
        }
    }
    return 1;
}
function scrCoopHandlePlayerDownedPacket(arg0, arg1)
{
    var buf = arg0;
    var bsize = arg1;
    var s_pid = buffer_read(buf, buffer_u8);
    var rm_id = buffer_read(buf, buffer_s16);
    var is_down = buffer_read(buf, buffer_u8);
    var px = buffer_read(buf, buffer_f32);
    var py = buffer_read(buf, buffer_f32);

    if (s_pid <= 0 || s_pid > 4 || s_pid == global.coop_local_pid)
    {
        return 0;
    }
    if (global.coop_mode == 1)
    {
        for (var c = 2; c <= 4; c += 1)
        {
            if (c != s_pid && slot_active[c] && slot_tcp_sock[c] >= 0)
            {
                network_send_packet(slot_tcp_sock[c], buf, bsize);
            }
        }
    }

    objCoopManager.slot_dead[s_pid] = (is_down != 0);
    var av = scrCoopEnsureAvatar(s_pid);
    if (av != noone && av > 0 && instance_exists(av))
    {
        var was_dead = (av.DEAD == 1);
        av.DEAD = (is_down != 0) ? 1 : 0;
        if (is_down != 0 && !was_dead && rm_id == scrCoopGetActualRoom() && !scrCoopIsInTitleScreen())
        {
            repeat (10)
            {
                var rpc = instance_create(px, py, objBoboPiece2);
                if (rpc.speed > 3) { rpc.speed = 3; }
                rpc.image_blend = av.col[1];
            }
            scrParticle(px, py, 10, 4);
            scrSound(9);
        }
    }
    if (is_down != 0 && rm_id == scrCoopGetActualRoom() && (scrCoopAmIRoomAuthority(rm_id) || scrCoopAmIBossAuthority(rm_id)))
    {
        scrCoopPushFullRoomStateNow();
    }
    return 1;
}
function scrCoopHandlePlayerRevivePacket(arg0, arg1)
{
    var buf = arg0;
    var bsize = arg1;
    var rescuer_pid = buffer_read(buf, buffer_u8);
    var target_pid = buffer_read(buf, buffer_u8);
    var rm_id = buffer_read(buf, buffer_s16);

    if (global.coop_mode == 1)
    {
        for (var c = 2; c <= 4; c += 1)
        {
            if (c != rescuer_pid && slot_active[c] && slot_tcp_sock[c] >= 0)
            {
                network_send_packet(slot_tcp_sock[c], buf, bsize);
            }
        }
    }

    if (target_pid >= 1 && target_pid <= 4)
    {
        objCoopManager.slot_dead[target_pid] = false;
    }
    if (target_pid == global.coop_local_pid)
    {
        if (variable_global_exists("coop_downed") && global.coop_downed)
        {
            scrCoopReviveLocalPlayer(0.5, false);
        }
    }
    else if (target_pid >= 1 && target_pid <= 4)
    {
        var av = objCoopManager.slot_avatar[target_pid];
        if (av != noone && av > 0 && instance_exists(av))
        {
            av.DEAD = 0;
        }
    }
    return 1;
}
function scrCoopHandlePartyWipePacket(arg0, arg1)
{
    var buf = arg0;
    var bsize = arg1;
    var s_pid = buffer_read(buf, buffer_u8);
    var rm_id = buffer_read(buf, buffer_s16);

    if (s_pid <= 0 || s_pid > 4 || s_pid == global.coop_local_pid)
    {
        return 0;
    }
    if (global.coop_mode == 1)
    {
        scrCoopRelayPacketToRoomPeers(s_pid, rm_id, buf, bsize);
    }

    if (!scrCoopIsInTitleScreen() && scrCoopGetActualRoom() == rm_id && (scrCoopIsLocalInActiveBossFight() || scrCoopIsLocalBossPrereqMet(rm_id, 0)))
    {
        objCoopManager.wipe_freeze_timer = 240;
        scrCoopSilentClearBossForWipe();
        if (instance_exists(objBobo))
        {
            if (variable_global_exists("coop_downed") && global.coop_downed)
            {
                global.coop_downed = false;
                scrMusicEvent(0);
                if (!instance_exists(objDSreturntocheckpoint))
                {
                    var rtc2 = instance_create(objBobo.x, objBobo.y, objDSreturntocheckpoint);
                    with (rtc2) { alarmSet(0, 95); }
                    rtc2.dont_load_playtime = true;
                }
            }
            else if (objBobo.DEAD == 0)
            {
                global.coop_wiping = true;
                with (objBobo)
                {
                    visible = true;
                    scrBoboDead();
                }
            }
        }
    }
    return 1;
}
