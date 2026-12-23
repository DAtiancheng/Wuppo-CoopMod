if (instance_number(objCoopManager) > 1)
{
    instance_destroy();
    exit;
}

tx_buf = buffer_create(2048, buffer_grow, 1);
tcp_server = -1;
tcp_client = -1;
udp_sock = -1;
local_udp_port = -1;
target_ip = "127.0.0.1";
target_port = 25777;

global.coop_mode = 0;
global.coop_local_pid = 0;
global.coop_last_world_room = -1;
global.coop_suppress_pause = 0;
global.coop_applying_remote_dmg = false;
global.coop_force_spawning_boss = false;
global.coop_downed = false;
global.coop_wiping = false;
global.coop_silent_boss_cleanup = false;
global.coop_handling_remote_bosskill = false;
global.coop_steam_transport = false;
global.coop_steam_joining = false;
global.coop_steam_join_label = "";
global.coop_actual_host_port = 25777;
steam_auto_nick_done = false;
host_steam_lobby_announced = false;
steam_host_timer = 0;
steam_join_timer = 0;
atk_dummy = noone;
downed_timer = 0;
downed_in_boss = false;
ko_victory_watchdog = 0;
stuck_bosshp_watchdog = 0;
wipe_freeze_timer = 0;
revive_hold_timer = 0;
revive_target_pid = 0;
boss_sync_tick = 0;
boss_puppet_tick = 0;
boss_reliable_tick = 0;
boss_tx_seq = 1;
last_req_sync_room = -99;
enemy_sync_tick = 0;
enemy_tx_seq = 1;
enemy_rr_cursor = 0;
room_next_eid = 1;
eid_assigned_room = -99;
eid_init_count = 0;
host_room_enter_counter = 1;

client_connecting = false;
client_tcp_connected = false;
client_udp_ready = false;
client_token = 0;
connect_timer = 0;
udp_rx_watchdog = 0;
local_seq = 1;
host_last_seq = 0;
host_last_seen = current_time;
client_roster_init = false;
host_boss_scale_mode = 1;
sync_tick = 0;
ping_tick = 0;
last_synced_room = -99;
last_local_x = 0;
last_local_y = 0;
prev_local_boss_ready = false;
phase_merge_cd = 0;
boss_diag_tick = 0;
diag_drop_last_ms = 0;
diag_drop_last_key = "";
diag_missing_bosshp_ticks = 0;
diag_missing_bosshp_logged_rm = -99;
debug_boss_warp_idx = -1;
debug_toast_timer = 0;
debug_toast_msg = "";
net_toast_timer = 0;
net_toast_msg = "";
net_toast_kind = 0;
dialogue_block_cd = 0;
debug_pending_warp_rm = -1;
debug_pending_warp_x = 0;
debug_pending_warp_y = 0;
debug_dark_glow_active = false;

for (var i = 1; i <= 4; i += 1)
{
    slot_active[i] = false;
    slot_proto_ok[i] = false;
    slot_tcp_sock[i] = -1;
    slot_avatar[i] = noone;
    slot_name[i] = "P" + string(i);
    slot_color_idx[i] = 0;
    slot_room[i] = -1;
    slot_room_seq[i] = 0;
    enemy_rx_seq[i] = 0;
    boss_rx_seq[i] = 0;
    slot_dead[i] = false;
    slot_in_boss[i] = false;
    slot_boss_ready[i] = true;
    slot_ping[i] = 0;
    slot_udp_ip[i] = "";
    slot_udp_port[i] = -1;
    slot_udp_verified[i] = false;
    slot_udp_watchdog[i] = 0;
    slot_token[i] = 0;
    slot_last_seq[i] = 0;
    slot_last_seen[i] = current_time;
}

pending_boss_rm = -1;
pending_boss_obj = 0;
pending_boss_hp1 = 0;
pending_boss_hp2 = 0;
pending_boss_x = 0;
pending_boss_y = 0;
pending_boss_has_pos = false;
pending_boss_ms = -999999;

scrCoopLoadConfig();
var _st_boot_ok = wuppo_steam_init();
scrCoopLog("[Steam] Boot init: ready=" + string(_st_boot_ok) + " diag=" + string(wuppo_steam_get_last_error()) + " steam_active=" + string(variable_global_exists("STEAM_ACTIVE") ? global.STEAM_ACTIVE : -1));
scrCoopSyncSteamAutoNickname();
debug_hb = 0;
global.coop_status_msg = scrCoopText("就绪", "Ready");
scrCoopLog("[objCoopManager] Create_0 finished! lang=" + string(global.language) + " titlescreen=" + string(global.titlescreen));
