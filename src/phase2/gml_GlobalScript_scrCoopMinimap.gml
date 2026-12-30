function scrCoopParseRoomGridXY(arg0)
{
    var parsed = scrCoopParseAnyRoomXY(arg0);
    if (!parsed[0])
    {
        return parsed;
    }
    var rx = parsed[1];
    var ry = parsed[2];
    if (abs(rx) > 500 || abs(ry) > 500 || rx == -1346 || (rx == 6 && ry > 12) || (rx > 6 && (ry == 205 || ry == 275)))
    {
        parsed[0] = false;
        parsed[1] = 0;
        parsed[2] = 0;
        return parsed;
    }
    return parsed;
}

function scrCoopMinimapGetPeerColor(arg0, arg1)
{
    var pid = arg0;
    var cidx = arg1;
    if (cidx > 0)
    {
        return scrCoopGetColorValue(cidx);
    }
    switch (pid)
    {
        case 1: return make_colour_rgb(105, 215, 255);
        case 2: return make_colour_rgb(255, 140, 190);
        case 3: return make_colour_rgb(125, 245, 175);
        case 4: return make_colour_rgb(200, 155, 255);
        default: return make_colour_rgb(105, 215, 255);
    }
}

function scrCoopDrawMinimapPeers(arg0, arg1, arg2, arg3, arg4, arg5, arg6)
{
    if (!variable_global_exists("coop_mode") || global.coop_mode == 0 || !instance_exists(objCoopManager))
    {
        return 0;
    }
    var drax = arg0;
    var dray = arg1;
    var width = arg2;
    var height = arg3;
    var getarea = arg4;
    var area_colour = arg5;
    var icon_color = arg6;

    var peer_pid;
    var peer_rx;
    var peer_ry;
    var peer_cidx;
    var peer_dead;
    var peer_done;
    var pcnt = 0;

    for (var p = 1; p <= 4; p += 1)
    {
        if (p != global.coop_local_pid && objCoopManager.slot_active[p])
        {
            var prm = objCoopManager.slot_room[p];
            var parsed = scrCoopParseRoomGridXY(prm);
            if (parsed[0])
            {
                var trx = parsed[1];
                var try_y = parsed[2];
                if (scrMinimapGetArea(trx, try_y) == getarea)
                {
                    peer_pid[pcnt] = p;
                    peer_rx[pcnt] = trx;
                    peer_ry[pcnt] = try_y;
                    peer_cidx[pcnt] = objCoopManager.slot_color_idx[p];
                    peer_dead[pcnt] = objCoopManager.slot_dead[p];
                    peer_done[pcnt] = false;
                    pcnt += 1;
                }
            }
        }
    }
    if (pcnt <= 0)
    {
        return 0;
    }

    var aniscal_calc = (time * 0.1) - 0.35;
    var p_aniscal = clamp(aniscal_calc, 0, 1);
    if (aniscal_calc < 1.5707963267948966 && aniscal_calc > 0)
    {
        p_aniscal += (0.25 * sin(2 * aniscal_calc));
    }
    if (p_aniscal <= 0.02)
    {
        return 0;
    }

    var std_spr = scrMinimapGetRoomSprite(16, 12);
    var grid_h = ds_grid_height(minimap);
    var grid_w = ds_grid_width(minimap);
    var out_col = merge_colour(icon_color, c_black, 0.58);

    draw_set_font(global.font_small_n_white);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);

    for (var i = 0; i < pcnt; i += 1)
    {
        if (peer_done[i])
        {
            continue;
        }
        var cx_grid = peer_rx[i];
        var cy_grid = peer_ry[i];
        var grp_idx;
        var grp_cnt = 0;
        for (var j = i; j < pcnt; j += 1)
        {
            if (!peer_done[j] && peer_rx[j] == cx_grid && peer_ry[j] == cy_grid)
            {
                grp_idx[grp_cnt] = j;
                grp_cnt += 1;
                peer_done[j] = true;
            }
        }
        if (!variable_global_exists("coop_minimap_last_max_grp") || grp_cnt > global.coop_minimap_last_max_grp)
        {
            global.coop_minimap_last_max_grp = grp_cnt;
        }

        var is_explored = false;
        var cell_spr = scrMinimapGetRoomSprite(cx_grid, cy_grid);
        var has_facility = false;
        for (var r = 0; r < grid_h; r += 1)
        {
            if (ds_grid_get(minimap, 0, r) == -1)
            {
                break;
            }
            if (ds_grid_get(minimap, 4, r) == getarea && ds_grid_get(minimap, 2, r) == cx_grid && ds_grid_get(minimap, 3, r) == cy_grid)
            {
                is_explored = true;
                var gspr = ds_grid_get(minimap, 5, r);
                if (gspr > 0)
                {
                    cell_spr = gspr;
                }
                var hb = (ds_grid_get(minimap, 6, r) == 1);
                var hs = (ds_grid_get(minimap, 7, r) == 1);
                var hp = (grid_w > 8 && ds_grid_get(minimap, 8, r) == 1);
                has_facility = (hb || hs || hp);
                break;
            }
        }

        var has_local = (global.room_x == cx_grid && global.room_y == cy_grid);
        var has_poi = false;
        for (var pa = 0; pa < array_length_1d(points_of_interest_main); pa += 2)
        {
            if (points_of_interest_main[pa] == cx_grid && points_of_interest_main[pa + 1] == cy_grid)
            {
                has_poi = true;
                break;
            }
        }
        if (!has_poi)
        {
            for (var pb = 0; pb < array_length_1d(points_of_interest_side); pb += 2)
            {
                if (points_of_interest_side[pb] == cx_grid && points_of_interest_side[pb + 1] == cy_grid)
                {
                    has_poi = true;
                    break;
                }
            }
        }

        var base_x = drax + (cx_grid * width);
        var base_y = dray + (cy_grid * height);
        var center_x = base_x - sprite_get_xoffset(cell_spr) + (0.5 * sprite_get_width(cell_spr));
        var center_y = base_y - sprite_get_yoffset(cell_spr) + (0.5 * sprite_get_height(cell_spr));
        var first_col = scrCoopMinimapGetPeerColor(peer_pid[grp_idx[0]], peer_cidx[grp_idx[0]]);

        if (!is_explored)
        {
            draw_sprite_ext(cell_spr, 0, base_x, base_y, 0.95 * p_aniscal, 0.95 * p_aniscal, 0, merge_colour(area_colour, c_black, 0.55), 0.36);
            var upulse = 0.24 + lengthdir_x(0.09, 0.26 * current_time);
            draw_sprite_ext(cell_spr, 0, base_x, base_y, 0.88 * p_aniscal, 0.88 * p_aniscal, 0, merge_colour(area_colour, first_col, 0.45), upulse);
        }
        else if (!has_local)
        {
            draw_sprite_ext(cell_spr, 0, base_x, base_y, 0.96 * p_aniscal, 0.96 * p_aniscal, 0, first_col, 0.16 + lengthdir_x(0.09, 0.26 * current_time));
        }

        var center_busy = (has_local || has_facility);
        for (var k = 0; k < grp_cnt; k += 1)
        {
            var idx = grp_idx[k];
            var t_pid = peer_pid[idx];
            var t_col = scrCoopMinimapGetPeerColor(t_pid, peer_cidx[idx]);
            var t_dead = peer_dead[idx];
            if (t_dead)
            {
                t_col = make_colour_rgb(255, 95, 95);
            }

            var ico_scale = 0.90;
            var off_x = 0;
            var off_y = 0;
            if (!center_busy)
            {
                if (grp_cnt == 1)
                {
                    ico_scale = 0.90;
                    if (has_poi)
                    {
                        off_x = -2;
                        off_y = 1;
                    }
                }
                else if (grp_cnt == 2)
                {
                    ico_scale = 0.72;
                    off_x = (k == 0) ? (-0.21 * width) : (0.21 * width);
                    off_y = 1;
                }
                else
                {
                    ico_scale = 0.66;
                    if (k == 0) { off_x = -0.23 * width; off_y = 3; }
                    else if (k == 1) { off_x = 0.23 * width; off_y = 3; }
                    else { off_x = 0; off_y = -4; }
                }
            }
            else
            {
                ico_scale = 0.72;
                if (k == 0)
                {
                    off_x = -0.28 * width;
                    off_y = 0.15 * height;
                }
                else if (k == 1)
                {
                    off_x = 0.28 * width;
                    off_y = 0.15 * height;
                }
                else
                {
                    off_x = -0.28 * width;
                    off_y = -0.20 * height;
                }
            }

            var ix = round(center_x + off_x);
            var iy = round(center_y + off_y);
            var f_scale = ico_scale * p_aniscal;
            var p_alpha = is_explored ? 0.96 : 0.85;

            draw_sprite_ext(std_spr, 1, ix - 1, iy, f_scale, f_scale, 0, out_col, 0.88 * p_alpha);
            draw_sprite_ext(std_spr, 1, ix + 1, iy, f_scale, f_scale, 0, out_col, 0.88 * p_alpha);
            draw_sprite_ext(std_spr, 1, ix, iy - 1, f_scale, f_scale, 0, out_col, 0.88 * p_alpha);
            draw_sprite_ext(std_spr, 1, ix, iy + 1, f_scale, f_scale, 0, out_col, 0.88 * p_alpha);
            draw_sprite_ext(std_spr, 1, ix, iy, f_scale, f_scale, 0, t_col, p_alpha);

            if (p_aniscal >= 0.75)
            {
                var plbl = "P" + string(t_pid);
                var lx = (off_x > 2) ? (ix + 2) : (ix - 9);
                var ly = iy - 10;
                draw_set_alpha_optimalised(0.88 * p_alpha);
                draw_set_kolor_optimalised(0);
                draw_text_transformed(lx + 1, ly + 1, plbl, 0.65, 0.65, 0);
                draw_text_transformed(lx - 1, ly, plbl, 0.65, 0.65, 0);
                draw_set_alpha_optimalised(p_alpha);
                draw_set_kolor_optimalised(t_col);
                draw_text_transformed(lx, ly, plbl, 0.65, 0.65, 0);
            }
        }
    }

    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_kolor_optimalised(16777215);
    draw_set_alpha_optimalised(1);
    return 1;
}
