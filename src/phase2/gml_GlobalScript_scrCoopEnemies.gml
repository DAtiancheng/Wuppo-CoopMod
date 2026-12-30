function scrCoopIsNamedGangFnakObj(arg0)
{
    return (arg0 == objFnakKnarf1 || arg0 == objFnakPelvin1 || arg0 == objFnakFrank1 || arg0 == objFnakGnurk1);
}

function scrCoopIsRm18_9CombatActive()
{
    return (instance_exists(objBossHP) && !scrCoopIsSpierBlionePostFightPeace());
}

function scrCoopPickFnakkerTarget()
{
    var best_reach = noone;
    var best_reach_d = 999999;
    var best_any = noone;
    var best_any_d = 999999;
    var plist = scrCoopCollectRoomLivingPlayers(true, false, false);
    if (scrCoopIsLocalInActiveBossFight() || (room == rm_18_9 && scrCoopIsRm18_9CombatActive()))
    {
        plist = scrCoopFilterActiveBossTargets(plist);
    }
    var pcnt = plist[0];

    for (var _pi = 1; _pi <= pcnt; _pi += 1)
    {
        var p_inst = plist[_pi];
        var dp = point_distance(x, y, p_inst.x, p_inst.y);
        if (dp < best_any_d)
        {
            best_any_d = dp;
            best_any = p_inst;
        }
        if (abs(p_inst.y - y) <= 96 && dp < best_reach_d)
        {
            best_reach_d = dp;
            best_reach = p_inst;
        }
    }

    if (best_reach != noone && instance_exists(best_reach))
    {
        return best_reach;
    }
    if (best_any != noone && instance_exists(best_any))
    {
        return best_any;
    }
    return noone;
}

function scrCoopPickBlioneTarget()
{
    if (variable_global_exists("coop_mode") && global.coop_mode != 0 && room == rm_18_9 && !instance_exists(objBossHP) && scrCoopIsLocalInDialogueOrCutscene())
    {
        angry = false;
        return noone;
    }
    var best_reach = noone;
    var best_reach_d = 999999;
    var best_any = noone;
    var best_any_d = 999999;
    var plist = scrCoopCollectRoomLivingPlayers(true, false, false);
    var _blione_in_boss = (scrCoopIsLocalInActiveBossFight() || (room == rm_18_9 && scrCoopIsRm18_9CombatActive()));
    if (_blione_in_boss)
    {
        plist = scrCoopFilterActiveBossTargets(plist);
    }
    var pcnt = plist[0];

    for (var _pi = 1; _pi <= pcnt; _pi += 1)
    {
        var p_inst = plist[_pi];
        var dp = point_distance(x, y, p_inst.x, p_inst.y);
        if (dp < best_any_d)
        {
            best_any_d = dp;
            best_any = p_inst;
        }
        if (abs(p_inst.y - y) <= 110 && dp < best_reach_d)
        {
            best_reach_d = dp;
            best_reach = p_inst;
        }
    }

    if (best_reach != noone && instance_exists(best_reach))
    {
        return best_reach;
    }
    if (best_any != noone && instance_exists(best_any))
    {
        return best_any;
    }
    if (_blione_in_boss && pcnt <= 0)
    {
        return noone;
    }
    return instance_nearest(x, y, parPlayer);
}

function scrCoopEnemyGetSyncKind(arg0)
{
    var inst = arg0;
    if (inst == noone || inst <= 0 || !instance_exists(inst))
    {
        return 0;
    }
    var kind = 0;
    with (inst)
    {
        switch (object_index)
        {
            case objFnakker1:
            case objFnakiant1:
            case objFnakled1:
                if ((!variable_instance_exists(id, "FNAKBAL") || !FNAKBAL) && !scrAmITalking())
                {
                    kind = 1;
                }
                break;

            case objFnakKnarf1:
            case objFnakPelvin1:
            case objFnakFrank1:
            case objFnakGnurk1:
                var _in_gang_boss = instance_exists(objAllFnakkersAreAMiniBossController);
                if ((_in_gang_boss || (variable_instance_exists(id, "violent") && violent)) && (!variable_instance_exists(id, "FNAKBAL") || !FNAKBAL) && (_in_gang_boss ? !scrAmITalking(1) : !scrAmITalking()))
                {
                    kind = 1;
                }
                break;

            case objFnakSlab1:
            case objFnakSlab2:
                // 隔离 rm_44_395(友人团战后 STAGE 6..9 过场) 与 rm_38_402 中的非战斗剧情双煞 NPC，允许 rm_42_402 或 rm_38_402 Boss 战激活时同步
                var _slab_rm38_boss = (room == rm_38_402 && (instance_exists(objSlabFnakkerBoss) || instance_exists(objBossHP)));
                if (room != rm_44_395 && (room != rm_38_402 || _slab_rm38_boss) && (room == rm_42_402 || _slab_rm38_boss || (variable_instance_exists(id, "violent") && violent) || (variable_instance_exists(id, "Agressive") && Agressive)) && (!variable_instance_exists(id, "FNAKBAL") || !FNAKBAL) && !scrAmITalking())
                {
                    kind = 1;
                }
                break;

            case objBlione1:
                if (room == rm_18_9)
                {
                    // 花狮王房间的护卫子民在满足前置条件且开战激活 (objBossHP 或 objSpierBlione.angry) 后参与联机小怪同步，战前对话与和平玩家全程隔离保护
                    if (scrCoopIsRm18_9CombatActive() && scrCoopIsLocalBossPrereqMet(rm_18_9, objSpierBlione) && (!variable_instance_exists(id, "CONVERSATION") || CONVERSATION == "") && !scrAmITalking())
                    {
                        kind = 2;
                    }
                }
                else if (room == rm_9_13)
                {
                    // 巨岩怪房间 / 重建花狮镇内的友军与村民花狮不作为敌对小怪同步
                    kind = 0;
                }
                else if ((!variable_instance_exists(id, "CONVERSATION") || CONVERSATION == "") && !scrAmITalking())
                {
                    // 与花狮部族和解后 (RVAR[4] 或已击败巨岩怪 boss[4])，村落和平可对话花狮保持纯本地交互，防止单端鸟头对话激怒后跨端变傀儡或被空快照误删
                    var _blione_peaceful = (global.RVAR[4] || global.boss[4]);
                    if (!_blione_peaceful)
                    {
                        kind = 2;
                    }
                }
                break;

            case objKnijp:
            case objWaterKnijp:
                kind = 3;
                break;

            case objKnef:
            case objKnelf:
            case objKregp:
            case objBulga:
                kind = 4;
                break;

            case objKnefWater:
            case objMuilkruip:
            case objOldTwnKneft1:
            case objWaterKneft:
                kind = 5;
                break;

            case objWorm1:
                kind = 6;
                break;

            case objSpom:
                kind = 7;
                break;

            case objMiniBlendbjick:
                if (scrCoopIsLocalBossPrereqMet(rm_19_12, objBlendbjick))
                {
                    kind = 8;
                }
                break;

            case objBulgaSelfdestruct:
                kind = 9;
                break;

            default:
                kind = 0;
                break;
        }
    }
    return kind;
}

function scrCoopIsEnemyPuppet()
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
    if (my_rm < 0)
    {
        return false;
    }
    if (my_rm == rm_18_9 && (!instance_exists(objBossHP) || scrCoopIsSpierBlionePostFightPeace()))
    {
        return false;
    }
    if (scrCoopAmIRoomAuthority(my_rm))
    {
        return false;
    }
    if (scrCoopEnemyGetSyncKind(id) <= 0)
    {
        return false;
    }
    if (!variable_instance_exists(id, "coop_has_net") || !coop_has_net)
    {
        if (!variable_instance_exists(id, "coop_wait_net_ticks"))
        {
            coop_wait_net_ticks = 0;
        }
        coop_wait_net_ticks += 1;
        if ((coop_wait_net_ticks mod 45) == 15 && scrCoopSameRoomCount() > 0)
        {
            scrCoopSendReqRoomSync(my_rm);
        }
        return false;
    }
    return true;
}

function scrCoopInitEnemySyncFields(arg0, arg1)
{
    var inst = arg0;
    var eid = arg1;
    with (inst)
    {
        coop_eid = eid;
        coop_missing_snaps = 0;
        coop_has_net = false;
        coop_net_x = x;
        coop_net_y = y;
        coop_net_vx = 0;
        coop_net_vy = 0;
        coop_net_dir = 1;
        coop_net_flags = 0;
        coop_net_p1 = 0;
        coop_net_p2 = 0;
    }
}

function scrCoopEnsureRoomEnemyIds()
{
    if (!instance_exists(objCoopManager))
    {
        return 0;
    }
    var my_rm = scrCoopGetActualRoom();
    if (my_rm < 0 || scrCoopIsInTitleScreen())
    {
        return 0;
    }

    var need_init_sort = (objCoopManager.eid_assigned_room != my_rm);
    if (!need_init_sort && (!variable_instance_exists(objCoopManager, "eid_init_count") || objCoopManager.eid_init_count <= 0))
    {
        with (parEnemy)
        {
            var _uchk = scrCoopEnemyGetSyncKind(id);
            if (_uchk > 0 && _uchk != 8 && _uchk != 9 && (!variable_instance_exists(id, "coop_eid") || coop_eid <= 0))
            {
                need_init_sort = true;
                break;
            }
        }
        if (!need_init_sort && instance_exists(objSpom))
        {
            with (objSpom)
            {
                if (scrCoopEnemyGetSyncKind(id) > 0 && (!variable_instance_exists(id, "coop_eid") || coop_eid <= 0))
                {
                    need_init_sort = true;
                    break;
                }
            }
        }
    }

    if (need_init_sort)
    {
        var arr_id;
        var arr_key;
        var n = 0;

        with (parEnemy)
        {
            var _sk1 = scrCoopEnemyGetSyncKind(id);
            if (_sk1 > 0 && _sk1 != 8 && _sk1 != 9)
            {
                var kx = clamp(round(xstart) + 2000, 0, 9999);
                var ky = clamp(round(ystart) + 2000, 0, 9999);
                arr_id[n] = id;
                arr_key[n] = (object_index * 100000000) + (ky * 10000) + kx;
                n += 1;
            }
        }
        with (objSpom)
        {
            if (scrCoopEnemyGetSyncKind(id) > 0)
            {
                var kx2 = clamp(round(xstart) + 2000, 0, 9999);
                var ky2 = clamp(round(ystart) + 2000, 0, 9999);
                arr_id[n] = id;
                arr_key[n] = (object_index * 100000000) + (ky2 * 10000) + kx2;
                n += 1;
            }
        }

        for (var i = 1; i < n; i += 1)
        {
            var tid = arr_id[i];
            var tkey = arr_key[i];
            var j = i - 1;
            while (j >= 0 && arr_key[j] > tkey)
            {
                arr_id[j + 1] = arr_id[j];
                arr_key[j + 1] = arr_key[j];
                j -= 1;
            }
            arr_id[j + 1] = tid;
            arr_key[j + 1] = tkey;
        }

        for (var k = 0; k < n; k += 1)
        {
            if (!variable_instance_exists(arr_id[k], "coop_eid") || arr_id[k].coop_eid <= 0)
            {
                scrCoopInitEnemySyncFields(arr_id[k], k + 1);
            }
        }

        objCoopManager.eid_assigned_room = my_rm;
        objCoopManager.eid_init_count = n;
        objCoopManager.room_next_eid = max(100, n + 10);
    }

    if (scrCoopAmIRoomAuthority(my_rm))
    {
        with (parEnemy)
        {
            if (scrCoopEnemyGetSyncKind(id) > 0)
            {
                if (!variable_instance_exists(id, "coop_eid") || coop_eid <= 0)
                {
                    objCoopManager.room_next_eid += 1;
                    scrCoopInitEnemySyncFields(id, objCoopManager.room_next_eid);
                }
            }
        }
        with (objSpom)
        {
            if (scrCoopEnemyGetSyncKind(id) > 0)
            {
                if (!variable_instance_exists(id, "coop_eid") || coop_eid <= 0)
                {
                    objCoopManager.room_next_eid += 1;
                    scrCoopInitEnemySyncFields(id, objCoopManager.room_next_eid);
                }
            }
        }
    }
    return 1;
}

function scrCoopWriteEnemyRecord(arg0, arg1, arg2)
{
    var b = arg0;
    var inst = arg1;
    var kind = arg2;
    if (inst == noone || inst <= 0 || !instance_exists(inst))
    {
        return 0;
    }

    with (inst)
    {
        var vx = 0;
        var vy = 0;
        var d_s8 = 1;
        var eflags = 0;
        var p1 = 0;
        var p2 = 0;

        if (kind == 1)
        {
            vx = wspeed;
            vy = vsp;
            d_s8 = (dir < 0) ? -1 : 1;
            if (free) { eflags = eflags | 1; }
            if (violent) { eflags = eflags | 2; }
            if (eating) { eflags = eflags | 4; }
            if (duck > 0.3) { eflags = eflags | 8; }
            p1 = move;
            p2 = hat;
        }
        else if (kind == 2)
        {
            vx = wspeed;
            vy = vsp;
            d_s8 = (dir < 0) ? -1 : 1;
            if (free) { eflags = eflags | 1; }
            if (angry) { eflags = eflags | 2; }
            if (RUN) { eflags = eflags | 4; }
            p1 = move;
            p2 = head;
        }
        else if (kind == 3)
        {
            if (object_index == objKnijp)
            {
                vx = wspeed;
                vy = vsp;
                d_s8 = (dir < 0) ? -1 : 1;
                p1 = yscale;
                p2 = angle;
            }
            else
            {
                vx = hspeed;
                vy = vspeed;
                d_s8 = (dir < 0) ? -1 : 1;
                if (sprite_index == sprKnijpSuckRadio) { eflags = eflags | 1; }
                p1 = yscale;
                p2 = angle;
            }
        }
        else if (kind == 4)
        {
            vx = wspeed;
            vy = 0;
            d_s8 = (dir < 0) ? -1 : 1;
            if (object_index == objKregp)
            {
                p1 = img[3];
                p2 = ani;
            }
            else if (object_index == objBulga)
            {
                p1 = shake;
                p2 = move;
            }
            else
            {
                p1 = angle;
                p2 = angle2;
            }
        }
        else if (kind == 5)
        {
            if (object_index == objKnefWater)
            {
                vx = hspeed;
                vy = vspeed;
                d_s8 = (dir < 0) ? -1 : 1;
                p1 = image_angle;
                p2 = ani;
            }
            else if (object_index == objMuilkruip)
            {
                vx = lengthdir_x(spd, dir);
                vy = lengthdir_y(spd, dir);
                d_s8 = 1;
                p1 = angle;
                p2 = ani;
            }
            else if (object_index == objOldTwnKneft1)
            {
                vx = wspeed;
                vy = vsp;
                d_s8 = (dir < 0) ? -1 : 1;
                p1 = myAngle;
                p2 = clamp(round(mouthImg), 0, 9) + (clamp(round(eyeImg), 0, 9) * 10);
            }
            else if (object_index == objWaterKneft)
            {
                vx = hspeed;
                vy = vspeed;
                d_s8 = 1;
                p1 = ang;
                p2 = clamp(round(mouthImg), 0, 9) + (clamp(round(img), 0, 99) * 10);
            }
        }
        else if (kind == 6)
        {
            vx = 0;
            vy = 0;
            d_s8 = (dir < 0) ? -1 : 1;
            if (sprite_index == sprWorm1Atk) { eflags = eflags | 1; }
            p1 = down;
            p2 = face_img;
        }
        else if (kind == 7)
        {
            vx = hspeed;
            vy = vspeed;
            d_s8 = (dir < 0) ? -1 : 1;
            p1 = ani;
            p2 = face_ind;
        }
        else if (kind == 8)
        {
            vx = hsp;
            vy = vsp;
            d_s8 = 1;
            p1 = FLOAT;
            p2 = brkIMG;
        }
        else if (kind == 9)
        {
            vx = 0;
            vy = 0;
            d_s8 = 1;
            eflags = clamp(round(size), 1, 6);
            p1 = fill;
            p2 = col;
        }

        var cur_hp1 = variable_instance_exists(id, "Hp") ? Hp[1] : 1;
        var cur_eid = variable_instance_exists(id, "coop_eid") ? coop_eid : 1;
        buffer_write(b, buffer_u16, clamp(round(cur_eid), 1, 65000));
        buffer_write(b, buffer_u16, object_index);
        buffer_write(b, buffer_f32, x);
        buffer_write(b, buffer_f32, y);
        buffer_write(b, buffer_f32, vx);
        buffer_write(b, buffer_f32, vy);
        buffer_write(b, buffer_s16, clamp(round(cur_hp1), -100, 32000));
        buffer_write(b, buffer_s8, d_s8);
        buffer_write(b, buffer_u8, eflags);
        buffer_write(b, buffer_f32, p1);
        buffer_write(b, buffer_f32, p2);
    }
}

function scrCoopSendUdpOrTcpToPeer(arg0, arg1, arg2)
{
    if (scrCoopIsDebugHotkeysAllowed() && variable_global_exists("coop_autotest_suppress_all_tx") && global.coop_autotest_suppress_all_tx)
    {
        return 0;
    }
    var pid = arg0;
    var buf = arg1;
    var sz = arg2;
    with (objCoopManager)
    {
        if (global.coop_mode == 1)
        {
            if (slot_active[pid] && slot_proto_ok[pid])
            {
                if (udp_sock >= 0 && slot_udp_verified[pid] && slot_udp_port[pid] > 0 && string_length(slot_udp_ip[pid]) > 0)
                {
                    network_send_udp(udp_sock, slot_udp_ip[pid], slot_udp_port[pid], buf, sz);
                }
                else if (slot_tcp_sock[pid] >= 0)
                {
                    network_send_packet(slot_tcp_sock[pid], buf, sz);
                }
            }
        }
        else if (global.coop_mode == 2)
        {
            if (udp_sock >= 0 && client_udp_ready)
            {
                network_send_udp(udp_sock, target_ip, target_port, buf, sz);
            }
            else if (client_tcp_connected && tcp_client >= 0)
            {
                network_send_packet(tcp_client, buf, sz);
            }
        }
    }
}

function scrCoopSendEnemySnapshotFullTcpNow()
{
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0 || scrCoopIsWipeFrozen())
    {
        return 0;
    }
    var my_rm = scrCoopGetActualRoom();
    if (my_rm < 0 || scrCoopIsInTitleScreen() || scrCoopSameRoomCount() <= 0 || !scrCoopAmIRoomAuthority(my_rm))
    {
        return 0;
    }
    if (my_rm == rm_18_9 && (!scrCoopIsRm18_9CombatActive() || !scrCoopIsLocalBossPrereqMet(rm_18_9, objSpierBlione)))
    {
        return 0;
    }
    scrCoopEnsureRoomEnemyIds();

    var list_inst;
    var list_kind;
    var total_cnt = 0;

    with (parEnemy)
    {
        var kd = scrCoopEnemyGetSyncKind(id);
        if (kd > 0 && variable_instance_exists(id, "coop_eid") && coop_eid > 0)
        {
            list_inst[total_cnt] = id;
            list_kind[total_cnt] = kd;
            total_cnt += 1;
        }
    }
    with (objSpom)
    {
        var kd2 = scrCoopEnemyGetSyncKind(id);
        if (kd2 > 0 && variable_instance_exists(id, "coop_eid") && coop_eid > 0)
        {
            list_inst[total_cnt] = id;
            list_kind[total_cnt] = kd2;
            total_cnt += 1;
        }
    }

    with (objCoopManager)
    {
        var max_batch = 28;
        var is_full = (total_cnt <= max_batch) ? 2 : 0;
        var batch_cnt = min(total_cnt, max_batch);
        buffer_seek(tx_buf, buffer_seek_start, 0);
        buffer_write(tx_buf, buffer_u16, 22352);
        buffer_write(tx_buf, buffer_u8, 30);
        buffer_write(tx_buf, buffer_u8, global.coop_local_pid);
        buffer_write(tx_buf, buffer_s16, my_rm);
        buffer_write(tx_buf, buffer_u32, enemy_tx_seq);
        buffer_write(tx_buf, buffer_u8, is_full);
        buffer_write(tx_buf, buffer_u8, batch_cnt);
        enemy_tx_seq += 1;

        for (var m = 0; m < batch_cnt; m += 1)
        {
            scrCoopWriteEnemyRecord(tx_buf, list_inst[m], list_kind[m]);
        }
        scrCoopSendTxBufToRoomPeers(my_rm, false);
    }
    return 1;
}

function scrCoopSendEnemySnapshotTick()
{
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0 || scrCoopIsWipeFrozen())
    {
        return 0;
    }
    if (scrCoopIsInTitleScreen() || scrCoopIsGameFrozenByPause())
    {
        return 0;
    }
    var my_rm = scrCoopGetActualRoom();
    if (my_rm < 0 || scrCoopSameRoomCount() <= 0)
    {
        return 0;
    }
    if (!scrCoopAmIRoomAuthority(my_rm))
    {
        return 0;
    }
    if (my_rm == rm_18_9 && (!scrCoopIsRm18_9CombatActive() || !scrCoopIsLocalBossPrereqMet(rm_18_9, objSpierBlione)))
    {
        return 0;
    }

    scrCoopEnsureRoomEnemyIds();

    var list_inst;
    var list_kind;
    var total_cnt = 0;

    with (parEnemy)
    {
        var kd = scrCoopEnemyGetSyncKind(id);
        if (kd > 0 && variable_instance_exists(id, "coop_eid") && coop_eid > 0)
        {
            list_inst[total_cnt] = id;
            list_kind[total_cnt] = kd;
            total_cnt += 1;
        }
    }
    with (objSpom)
    {
        var kd2 = scrCoopEnemyGetSyncKind(id);
        if (kd2 > 0 && variable_instance_exists(id, "coop_eid") && coop_eid > 0)
        {
            list_inst[total_cnt] = id;
            list_kind[total_cnt] = kd2;
            total_cnt += 1;
        }
    }

    with (objCoopManager)
    {
        if (total_cnt == 0 && (enemy_tx_seq mod 6) != 0)
        {
            enemy_tx_seq += 1;
            return 0;
        }

        var max_batch = 28;
        var is_full = (total_cnt <= max_batch) ? 1 : 0;
        var batch_cnt = min(total_cnt, max_batch);
        var start_idx = 0;
        if (!is_full && total_cnt > 0)
        {
            start_idx = enemy_rr_cursor mod total_cnt;
            enemy_rr_cursor = (start_idx + batch_cnt) mod total_cnt;
        }

        buffer_seek(tx_buf, buffer_seek_start, 0);
        buffer_write(tx_buf, buffer_u16, 22352);
        buffer_write(tx_buf, buffer_u8, 30);
        buffer_write(tx_buf, buffer_u8, global.coop_local_pid);
        buffer_write(tx_buf, buffer_s16, my_rm);
        buffer_write(tx_buf, buffer_u32, enemy_tx_seq);
        buffer_write(tx_buf, buffer_u8, is_full);
        buffer_write(tx_buf, buffer_u8, batch_cnt);
        enemy_tx_seq += 1;

        for (var m = 0; m < batch_cnt; m += 1)
        {
            var idx = (start_idx + m) mod max(1, total_cnt);
            scrCoopWriteEnemyRecord(tx_buf, list_inst[idx], list_kind[idx]);
        }

        var sz = buffer_tell(tx_buf);
        if (global.coop_mode == 1)
        {
            for (var c = 2; c <= 4; c += 1)
            {
                if (slot_active[c] && slot_proto_ok[c] && slot_room[c] == my_rm)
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

function scrCoopFindOrSpawnPuppetEnemy(arg0, arg1, arg2, arg3, arg4)
{
    var eid = arg0;
    var obj_idx = arg1;
    var rx = arg2;
    var ry = arg3;
    var rhp1 = arg4;
    if (obj_idx <= 0 || !object_exists(obj_idx))
    {
        return noone;
    }
    if (obj_idx != objSpom && !object_is_ancestor(obj_idx, parEnemy))
    {
        return noone;
    }

    var found = noone;
    with (obj_idx)
    {
        if (object_index == obj_idx)
        {
            if (variable_instance_exists(id, "coop_eid") && coop_eid == eid)
            {
                found = id;
                break;
            }
        }
    }
    if (found != noone)
    {
        return found;
    }

    var best_unmatched = noone;
    var best_dist = 999999;
    with (obj_idx)
    {
        if (object_index == obj_idx && scrCoopEnemyGetSyncKind(id) > 0)
        {
            var has_net = (variable_instance_exists(id, "coop_has_net") && coop_has_net);
            if (!has_net)
            {
                var d = point_distance(x, y, rx, ry);
                if (d < best_dist)
                {
                    best_dist = d;
                    best_unmatched = id;
                }
            }
        }
    }
    var is_unique_leader = scrCoopIsNamedGangFnakObj(obj_idx);
    var is_singleton_mob = (obj_idx == objBulga || obj_idx == objBulgaSelfdestruct);
    if (best_unmatched != noone && (eid < 100 || best_dist < 96 || is_unique_leader || is_singleton_mob))
    {
        scrCoopInitEnemySyncFields(best_unmatched, eid);
        return best_unmatched;
    }

    if (!is_unique_leader && eid >= 100 && (rhp1 > 0 || obj_idx == objBulgaSelfdestruct))
    {
        var spawned = instance_create(rx, ry, obj_idx);
        if (instance_exists(spawned))
        {
            scrCoopInitEnemySyncFields(spawned, eid);
            return spawned;
        }
    }
    return noone;
}

function scrCoopSilentRemoveClearedEnemy(arg0)
{
    var inst = arg0;
    if (inst != noone && inst > 0 && instance_exists(inst))
    {
        with (inst)
        {
            x = -9999;
            y = -9999;
            Hp[1] = 999;
            instance_destroy();
        }
    }
}

function scrCoopHandleEnemySnapshotPacket(arg0, arg1, arg2)
{
    var n_id = arg0;
    var buf = arg1;
    var bsize = arg2;

    if (bsize < 12)
    {
        return 0;
    }

    var s_pid = buffer_read(buf, buffer_u8);
    var rm_id = buffer_read(buf, buffer_s16);
    var seq = buffer_read(buf, buffer_u32);
    var is_full = buffer_read(buf, buffer_u8);
    var batch_cnt = buffer_read(buf, buffer_u8);

    if (batch_cnt > 28 || bsize != (12 + (batch_cnt * 32)))
    {
        return 0;
    }
    if (rm_id < 0 || !room_exists(rm_id) || !scrCoopVerifyPeerPacketOrigin(n_id, s_pid))
    {
        return 0;
    }
    if (global.coop_mode == 1 && instance_exists(objCoopManager) && objCoopManager.slot_room[s_pid] != rm_id)
    {
        return 0;
    }

    if (global.coop_mode == 1 && instance_exists(objCoopManager))
    {
        var _force_tcp_e30 = (is_full >= 2 || n_id != objCoopManager.udp_sock);
        for (var c = 2; c <= 4; c += 1)
        {
            if (c != s_pid && objCoopManager.slot_active[c] && objCoopManager.slot_proto_ok[c] && objCoopManager.slot_room[c] == rm_id)
            {
                if (_force_tcp_e30)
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
    // 对话/战前剧情保护 + 花狮王前置隔离：处于本地对话过场或未满足花狮王前置条件时，绝不覆写或静默销毁房间内任何 NPC/护卫实例
    if (!instance_exists(objBossHP) && scrCoopIsLocalInDialogueOrCutscene())
    {
        return 0;
    }
    if (rm_id == rm_18_9 && (!instance_exists(objBossHP) || scrCoopIsSpierBlionePostFightPeace() || !scrCoopIsLocalBossPrereqMet(rm_18_9, objSpierBlione)))
    {
        return 0;
    }
    if (scrCoopGetRoomAuthorityPid(rm_id) != s_pid)
    {
        return 0;
    }

    if (seq <= objCoopManager.enemy_rx_seq[s_pid] && (objCoopManager.enemy_rx_seq[s_pid] - seq) <= 10000)
    {
        return 0;
    }
    objCoopManager.enemy_rx_seq[s_pid] = seq;

    scrCoopEnsureRoomEnemyIds();

    var in_gang_boss = instance_exists(objAllFnakkersAreAMiniBossController);
    if (is_full >= 1)
    {
        with (parEnemy)
        {
            if (scrCoopEnemyGetSyncKind(id) > 0)
            {
                if (!variable_instance_exists(id, "coop_missing_snaps") && in_gang_boss)
                {
                    coop_missing_snaps = 0;
                }
                if (variable_instance_exists(id, "coop_missing_snaps"))
                {
                    var fast_purge = (is_full >= 2 && ((variable_instance_exists(id, "coop_has_net") && coop_has_net) || in_gang_boss));
                    coop_missing_snaps += (fast_purge ? 2 : 1);
                }
            }
        }
        with (objSpom)
        {
            if (scrCoopEnemyGetSyncKind(id) > 0 && variable_instance_exists(id, "coop_missing_snaps"))
            {
                var fast_spom = (is_full >= 2 && variable_instance_exists(id, "coop_has_net") && coop_has_net);
                coop_missing_snaps += (fast_spom ? 2 : 1);
            }
        }
    }

    for (var i = 0; i < batch_cnt; i += 1)
    {
        var eid = buffer_read(buf, buffer_u16);
        var obj_idx = buffer_read(buf, buffer_u16);
        var rx = buffer_read(buf, buffer_f32);
        var ry = buffer_read(buf, buffer_f32);
        var rvx = buffer_read(buf, buffer_f32);
        var rvy = buffer_read(buf, buffer_f32);
        var rhp1 = buffer_read(buf, buffer_s16);
        var rdir = buffer_read(buf, buffer_s8);
        var rflags = buffer_read(buf, buffer_u8);
        var rp1 = buffer_read(buf, buffer_f32);
        var rp2 = buffer_read(buf, buffer_f32);

        var target = scrCoopFindOrSpawnPuppetEnemy(eid, obj_idx, rx, ry, rhp1);
        if (target != noone && target > 0 && instance_exists(target))
        {
            with (target)
            {
                var first_pkt = (!variable_instance_exists(id, "coop_has_net") || !coop_has_net);
                coop_has_net = true;
                coop_missing_snaps = 0;
                coop_net_x = rx;
                coop_net_y = ry;
                coop_net_vx = rvx;
                coop_net_vy = rvy;
                coop_net_dir = (rdir < 0) ? -1 : 1;
                coop_net_flags = rflags;
                coop_net_p1 = rp1;
                coop_net_p2 = rp2;
                if (rhp1 > 0 || object_index == objBulgaSelfdestruct)
                {
                    Hp[1] = rhp1;
                    if (Hp[2] < rhp1)
                    {
                        Hp[2] = rhp1;
                    }
                    if (variable_instance_exists(id, "HPdisp"))
                    {
                        HPdisp = clamp(10 - round(10 * (Hp[1] / max(1, Hp[2]))), 0, 10);
                    }
                }
                if (object_index == objBulgaSelfdestruct)
                {
                    if (first_pkt)
                    {
                        scrMusicEventReplace(869);
                    }
                    if (instance_exists(objBulga))
                    {
                        with (objBulga)
                        {
                            x = -9999;
                            y = -9999;
                            instance_destroy();
                        }
                    }
                }
                if (rm_id == rm_24_399 && rx > 210 && instance_exists(objVerminCage) && (obj_idx == parSewerVermin || object_is_ancestor(obj_idx, parSewerVermin)))
                {
                    with (objVerminCage) { instance_destroy(); }
                }
                if (first_pkt || point_distance(x, y, rx, ry) > 160)
                {
                    x = rx;
                    y = ry;
                    xprevious = rx;
                    yprevious = ry;
                }
            }
        }
    }

    if (is_full >= 1)
    {
        with (parEnemy)
        {
            if (scrCoopEnemyGetSyncKind(id) > 0 && variable_instance_exists(id, "coop_missing_snaps"))
            {
                if (coop_missing_snaps >= 2)
                {
                    if (object_index == objBulgaSelfdestruct && instance_exists(objVerminCreator))
                    {
                        coop_missing_snaps = 2;
                    }
                    else if ((variable_instance_exists(id, "coop_has_net") && coop_has_net) || in_gang_boss)
                    {
                        if (object_index != objBulga)
                        {
                            Hp[1] = 0;
                        }
                        scrEnemyDie();
                    }
                    else
                    {
                        scrCoopSilentRemoveClearedEnemy(id);
                    }
                }
            }
        }
        with (objSpom)
        {
            if (scrCoopEnemyGetSyncKind(id) > 0 && variable_instance_exists(id, "coop_missing_snaps"))
            {
                if (coop_missing_snaps >= 2)
                {
                    if (variable_instance_exists(id, "coop_has_net") && coop_has_net)
                    {
                        Hp[1] = 0;
                        scrEnemyDie();
                    }
                    else
                    {
                        scrCoopSilentRemoveClearedEnemy(id);
                    }
                }
            }
        }
    }
    return 1;
}

function scrCoopPuppetStepEnemy()
{
    if (object_index == objBulga && !variable_instance_exists(id, "angle2"))
    {
        angle2 = 0;
    }
    else if (object_index == objWaterKneft && !variable_instance_exists(id, "UD"))
    {
        UD = 0;
    }
    if (!variable_instance_exists(id, "coop_has_net") || !coop_has_net)
    {
        wspeed = 0;
        vsp = 0;
        hspeed = 0;
        vspeed = 0;
        speed = 0;
        return 0;
    }

    var kind = scrCoopEnemyGetSyncKind(id);
    if (kind == 6)
    {
        if (!variable_instance_exists(id, "down"))
        {
            down = 0;
        }
        dir = coop_net_dir;
        down = lerp(down, coop_net_p1, 0.45);
        downx = xstart + lengthdir_x(down, image_angle - 90);
        downy = ystart + lengthdir_y(down, image_angle - 90);
        x = downx;
        y = downy;
        face_img = clamp(round(coop_net_p2), 0, 2);
        var want_atk = (coop_net_flags & 1) ? 1 : 0;
        if (want_atk && sprite_index != sprWorm1Atk)
        {
            sprite_index = sprWorm1Atk;
            atk = 1;
            img = 0;
            alarmSet(0, 2);
        }
        else if (!want_atk && sprite_index != sprWorm1Idle)
        {
            sprite_index = sprWorm1Idle;
            atk = 0;
            img = 0;
            alarmSet(0, 12);
        }
        return 1;
    }

    var pred_x = coop_net_x + (coop_net_vx * 0.4);
    var pred_y = coop_net_y + (coop_net_vy * 0.4);
    var dist = point_distance(x, y, pred_x, pred_y);
    if (dist > 160)
    {
        x = coop_net_x;
        y = coop_net_y;
    }
    else if (dist > 0.35)
    {
        var blend_t = clamp(0.36 * global.DELTA, 0.15, 0.75);
        x = lerp(x, pred_x, blend_t);
        y = lerp(y, pred_y, blend_t);
    }
    else
    {
        x = pred_x;
        y = pred_y;
    }

    if (kind == 1)
    {
        if (!variable_instance_exists(id, "A"))
        {
            A = 0;
        }
        if (!variable_instance_exists(id, "holdup"))
        {
            holdup = 0;
        }
        if (!variable_instance_exists(id, "special_ani_prog"))
        {
            special_ani_prog = 0;
        }
        dir = coop_net_dir;
        wspeed = coop_net_vx;
        vsp = coop_net_vy;
        free = (coop_net_flags & 1) ? 1 : 0;
        violent = (coop_net_flags & 2) ? true : false;
        eating = (coop_net_flags & 4) ? true : false;
        duck = (coop_net_flags & 8) ? 1 : 0;
        hat = round(coop_net_p2);
        var raw_fnak_mv = coop_net_p1;
        var prev_raw_fnak_mv = variable_instance_exists(id, "coop_last_raw_fnak_mv") ? coop_last_raw_fnak_mv : -999;
        coop_last_raw_fnak_mv = raw_fnak_mv;
        var r_mv = raw_fnak_mv;
        if (raw_fnak_mv == 2 || raw_fnak_mv == 32)
        {
            r_mv = 2.1;
            duck = 0;
            if (prev_raw_fnak_mv != 2 && prev_raw_fnak_mv != 32)
            {
                img[2] = (dir == 1) ? 4 : 3;
                img[3] = (dir == 1) ? 3 : 4;
                ang[4] = 90;
                ang[5] = 90;
                if (!variable_instance_exists(id, "coop_fnak_jmp_ms") || (current_time - coop_fnak_jmp_ms) >= 180)
                {
                    coop_fnak_jmp_ms = current_time;
                    scrSound(1);
                }
            }
        }
        else if (r_mv == 3 || r_mv == 3.5)
        {
            r_mv = 3.1;
        }
        else if (r_mv == 8)
        {
            r_mv = 8.1;
        }
        else if (r_mv == 9)
        {
            r_mv = (coop_net_dir < 0) ? 9.1 : 9.2;
        }
        else if (r_mv == 10)
        {
            r_mv = 10.1;
        }
        else if (r_mv == 33)
        {
            r_mv = 33.1;
        }
        var prev_net_mv = variable_instance_exists(id, "coop_last_net_mv") ? coop_last_net_mv : -999;
        if (r_mv != prev_net_mv)
        {
            coop_last_net_mv = r_mv;
            if (r_mv == 3.1 || r_mv == 8.1)
            {
                A = 40;
            }
            else if (r_mv == 5 || r_mv == 10.1 || r_mv == 20 || r_mv == 20.1 || r_mv == 33.1)
            {
                A = 20;
            }
            else if (r_mv == 9.1)
            {
                A = ang[5];
            }
            else if (r_mv == 9.2)
            {
                A = ang[4];
            }
        }
        move = r_mv;
        TABLETARGET = -1;
        if (!variable_instance_exists(id, "TARGET") || TARGET <= 0 || !instance_exists(TARGET))
        {
            TARGET = instance_exists(objBobo) ? objBobo.id : id;
        }
        scrFnakkerAnimations();
        scrNPCbasicStepWepSwap();
    }
    else if (kind == 2)
    {
        dir = coop_net_dir;
        wspeed = coop_net_vx;
        vsp = coop_net_vy;
        free = (coop_net_flags & 1) ? 1 : 0;
        angry = (coop_net_flags & 2) ? 1 : 0;
        RUN = (coop_net_flags & 4) ? true : false;
        var r_bmv = coop_net_p1;
        if (r_bmv == 7 && (!instance_exists(objBobo) || (variable_global_exists("coop_downed") && global.coop_downed)))
        {
            r_bmv = 1;
        }
        var prev_bmv = variable_instance_exists(id, "coop_last_net_bmv") ? coop_last_net_bmv : -999;
        if (r_bmv != prev_bmv)
        {
            coop_last_net_bmv = r_bmv;
            if (r_bmv == 3)
            {
                alarmSet(2, 30);
            }
            else if (r_bmv == 3.1)
            {
                FULL_ANGLE = -dir * 36;
                ang_head = dir * 40;
                ang_arm1 = 0;
                ang_arm2 = 0;
                ang_leg1 = 50;
                ang_leg2 = 50;
                ud_body = 4;
            }
        }
        move = r_bmv;
        head = round(coop_net_p2);
        scrBlioneAnimations();
    }
    else if (kind == 3)
    {
        dir = coop_net_dir;
        wspeed = 0;
        vsp = 0;
        hspeed = 0;
        vspeed = 0;
        yscale = coop_net_p1;
        angle = coop_net_p2;
        image_angle = coop_net_p2;
        if (object_index == objWaterKnijp)
        {
            sprite_index = (coop_net_flags & 1) ? sprKnijpSuckRadio : sprKnijp;
        }
    }
    else if (kind == 4)
    {
        dir = coop_net_dir;
        wspeed = coop_net_vx;
        if (object_index == objKregp)
        {
            ani = coop_net_p2;
            img[3] += global.DELTA * (0.15 + (0.3 * abs(wspeed)));
            if (img[3] > 6.4)
            {
                img[3] = 0;
            }
        }
        else if (object_index == objBulga)
        {
            shake = coop_net_p1;
            angle = lengthdir_x(5, x * 28);
            angle2 = lengthdir_x(-5, 50 + (x * 28));
        }
        else
        {
            angle = lengthdir_x(20, x * 28);
            angle2 = lengthdir_x(-30, 50 + (x * 28));
        }
    }
    else if (kind == 5)
    {
        hspeed = 0;
        vspeed = 0;
        speed = 0;
        if (object_index == objKnefWater)
        {
            dir = coop_net_dir;
            image_angle = coop_net_p1;
            ani = coop_net_p2;
        }
        else if (object_index == objMuilkruip)
        {
            spd = 0;
            angle = coop_net_p1;
            ani = coop_net_p2;
        }
        else if (object_index == objOldTwnKneft1)
        {
            dir = coop_net_dir;
            wspeed = coop_net_vx;
            myAngle = coop_net_p1;
            var packed_otk = round(coop_net_p2);
            mouthImg = packed_otk mod 10;
            eyeImg = packed_otk div 10;
        }
        else if (object_index == objWaterKneft)
        {
            ani += 5;
            if (ani >= 360) { ani -= 360; }
            UD = lengthdir_x(3, ani);
            ang = coop_net_p1;
            var packed_wk = round(coop_net_p2);
            mouthImg = packed_wk mod 10;
            img = packed_wk div 10;
        }
    }
    else if (kind == 7)
    {
        dir = coop_net_dir;
        hspeed = 0;
        vspeed = 0;
        speed = 0;
        face_ind = round(coop_net_p2);
    }
    else if (kind == 8)
    {
        hspeed = 0;
        vspeed = 0;
        speed = 0;
        hsp = 0;
        vsp = coop_net_vy;
        ani += 4;
        eyeAlpha = 1;
        FLOAT = coop_net_p1;
        brkIMG = round(coop_net_p2);
    }
    else if (kind == 9)
    {
        hspeed = 0;
        vspeed = 0;
        speed = 0;
        var _bsd_sz = clamp(coop_net_flags & 15, 1, 6);
        if (_bsd_sz != size)
        {
            size = _bsd_sz;
            image_xscale = 0.8;
            image_yscale = 0.8;
            alarmSet(0, 1);
        }
        fill = clamp(coop_net_p1, 0, 100);
        if (coop_net_p2 > 0)
        {
            col = round(coop_net_p2);
        }
        if (image_xscale < 1)
        {
            image_xscale = mean(image_xscale, 1);
            if (image_xscale > 0.99)
            {
                image_xscale = 1;
            }
        }
        image_yscale = image_xscale;
        startimg = 4 + ((size - 1) * 4);
        ani += ((0.01 * fill) + (1 * size));
    }
    return 1;
}

function scrCoopSendEnemyProj(arg0, arg1, arg2, arg3, arg4, arg5, arg6, arg7)
{
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0)
    {
        return 0;
    }
    var my_rm = scrCoopGetActualRoom();
    if (my_rm < 0 || scrCoopSameRoomCount() <= 0 || !scrCoopAmIRoomAuthority(my_rm))
    {
        return 0;
    }
    var obj_idx = arg0;
    var px = arg1;
    var py = arg2;
    var vx = arg3;
    var vy = arg4;
    var grav = arg5;
    var spr = clamp(round(arg6), 0, 65000);
    var ang_plus = arg7;

    with (objCoopManager)
    {
        buffer_seek(tx_buf, buffer_seek_start, 0);
        buffer_write(tx_buf, buffer_u16, 22352);
        buffer_write(tx_buf, buffer_u8, 31);
        buffer_write(tx_buf, buffer_u8, global.coop_local_pid);
        buffer_write(tx_buf, buffer_s16, my_rm);
        buffer_write(tx_buf, buffer_u16, obj_idx);
        buffer_write(tx_buf, buffer_f32, px);
        buffer_write(tx_buf, buffer_f32, py);
        buffer_write(tx_buf, buffer_f32, vx);
        buffer_write(tx_buf, buffer_f32, vy);
        buffer_write(tx_buf, buffer_f32, grav);
        buffer_write(tx_buf, buffer_u16, spr);
        buffer_write(tx_buf, buffer_f32, ang_plus);
        scrCoopSendTxBufToRoomPeers(my_rm, false);
    }
    return 1;
}

function scrCoopHandleEnemyProjPacket(arg0, arg1, arg2)
{
    var n_id = arg0;
    var buf = arg1;
    var bsize = arg2;
    if (bsize < 34)
    {
        return 0;
    }

    var s_pid = buffer_read(buf, buffer_u8);
    if (!scrCoopVerifyPeerPacketOrigin(n_id, s_pid))
    {
        return 0;
    }
    var rm_id = buffer_read(buf, buffer_s16);
    var obj_idx = buffer_read(buf, buffer_u16);
    var px = buffer_read(buf, buffer_f32);
    var py = buffer_read(buf, buffer_f32);
    var vx = buffer_read(buf, buffer_f32);
    var vy = buffer_read(buf, buffer_f32);
    var grav = buffer_read(buf, buffer_f32);
    var spr = buffer_read(buf, buffer_u16);
    var ang_plus = buffer_read(buf, buffer_f32);

    if (rm_id < 0 || !room_exists(rm_id))
    {
        return 0;
    }
    if (global.coop_mode == 1 && instance_exists(objCoopManager) && objCoopManager.slot_room[s_pid] != rm_id)
    {
        return 0;
    }
    if (global.coop_mode == 1)
    {
        scrCoopRelayPacketToRoomPeers(s_pid, rm_id, buf, bsize);
    }
    if (scrCoopIsInTitleScreen() || scrCoopGetActualRoom() != rm_id || scrCoopIsWipeFrozen())
    {
        return 0;
    }
    // 对话/战前剧情保护 + 花狮王前置隔离：处于本地对话过场或未满足花狮王前置条件时，绝不覆写或静默销毁房间内任何 NPC/护卫实例
    if (!instance_exists(objBossHP) && scrCoopIsLocalInDialogueOrCutscene())
    {
        return 0;
    }
    if (rm_id == rm_18_9 && (!instance_exists(objBossHP) || scrCoopIsSpierBlionePostFightPeace() || !scrCoopIsLocalBossPrereqMet(rm_18_9, objSpierBlione)))
    {
        return 0;
    }
    if (scrCoopGetRoomAuthorityPid(rm_id) != s_pid)
    {
        return 0;
    }

    var rk = instance_create(px, py, obj_idx);
    if (instance_exists(rk))
    {
        rk.coop_is_remote = true;
        with (rk)
        {
            alarmSet(0, -1);
            alarm[0] = -1;
        }
        if (obj_idx == objFnakiantRock)
        {
            rk.hsp = vx * 0.7;
            rk.vsp = vy;
            rk.grav = grav;
            rk.speed = 0;
            rk.hspeed = 0;
            rk.vspeed = 0;
            rk.gravity = 0;
            if (variable_instance_exists(rk, "d_hspeed")) { rk.d_hspeed = 0; }
            if (variable_instance_exists(rk, "d_vspeed")) { rk.d_vspeed = 0; }
            if (variable_instance_exists(rk, "d_gravity")) { rk.d_gravity = 0; }
        }
        else if (obj_idx == objBlioneSlash)
        {
            rk.image_xscale = (vx < 0) ? -1 : 1;
            rk.image_angle = vy;
            rk.hspeed = 0;
            rk.vspeed = 0;
            rk.gravity = 0;
            scrSoundSpec(149);
        }
        else if (obj_idx == objChefnaquerRock)
        {
            var _chr_spdm = variable_instance_exists(rk, "spdm") ? max(1, rk.spdm) : 8;
            rk.hsp = clamp(vx, -_chr_spdm, _chr_spdm);
            rk.vsp = clamp(vy, -_chr_spdm, _chr_spdm);
            rk.grav = grav;
            rk.speed = 0;
            rk.hspeed = 0;
            rk.vspeed = 0;
            rk.gravity = 0;
            if (variable_instance_exists(rk, "d_hspeed")) { rk.d_hspeed = 0; }
            if (variable_instance_exists(rk, "d_vspeed")) { rk.d_vspeed = 0; }
            if (variable_instance_exists(rk, "d_gravity")) { rk.d_gravity = 0; }
        }
        else if (obj_idx == objFnakSlabRock)
        {
            rk.hspeed = vx;
            rk.vspeed = vy;
            rk.gravity = grav;
            rk.cluster = false;
            rk.alarm[0] = 62;
            with (rk)
            {
                deltamove_convert();
            }
        }
        else if (obj_idx == objEnemyProjectileMain)
        {
            rk.visible = true;
            rk.TYPE = spr div 10000;
            var _eps = (spr mod 10000) / 1000.0;
            if (_eps <= 0)
            {
                _eps = 0.2;
            }
            rk.image_xscale = _eps;
            rk.image_yscale = _eps;
            rk.image_blend = round(ang_plus);
            rk.hspeed = vx;
            rk.vspeed = vy;
            rk.gravity = grav;
            rk.GRAVITY_BACKUP = grav;
            with (rk)
            {
                deltamove_convert();
            }
        }
        else if (obj_idx == objVerminBlopBounce)
        {
            rk.hsp = vx;
            rk.vsp = vy;
            rk.grav = grav;
            rk.hspeed = 0;
            rk.vspeed = 0;
            rk.gravity = 0;
            rk.image_xscale = 0.7;
            rk.image_yscale = 0.7;
            if (spr > 0)
            {
                rk.SCALE = spr / 1000.0;
            }
        }
        else if (obj_idx == objBulgaWave)
        {
            rk.hspeed = vx;
            rk.vspeed = 0;
            rk.gravity = 0;
        }
        else
        {
            rk.hspeed = vx;
            rk.vspeed = vy;
            rk.gravity = grav;
            rk.sprite_index = spr;
            rk.AngPlus = ang_plus;
        }
    }
    return 1;
}

function scrCoopOnParFnakDied()
{
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0 || scrCoopIsWipeFrozen())
    {
        return 0;
    }
    if ((variable_global_exists("coop_handling_remote_bosskill") && global.coop_handling_remote_bosskill) || (variable_global_exists("coop_silent_boss_cleanup") && global.coop_silent_boss_cleanup))
    {
        return 0;
    }
    var my_rm = scrCoopGetActualRoom();
    if (my_rm >= 0 && scrCoopSameRoomCount() > 0 && scrCoopAmIRoomAuthority(my_rm))
    {
        scrCoopSendEnemySnapshotFullTcpNow();
        return 1;
    }
    return 0;
}
