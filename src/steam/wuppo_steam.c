/*
 * wuppo_steam.c — 32-bit (x86) Steamworks Native Lobby, Shift+Tab Invite & P2P Loopback Bridge
 * for Wuppo: Definitive Edition (v1.0.65, GMS 2.3 Runner, AppID 400630).
 *
 * Design & Safety Guarantees:
 *   1. Dynamically binds Wuppo's loaded steam_api.dll via GetModuleHandleA + GetProcAddress.
 *      Zero .lib dependency; gracefully degrades to IP:Port mode if Steam is offline/absent.
 *   2. NEVER calls SteamAPI_Init or SteamAPI_RunCallbacks (Wuppo.exe already runs both on the
 *      main thread; calling RunCallbacks again would steal vanilla achievement/leaderboard events).
 *   3. Polls SteamAPICall_t results (CreateLobby / JoinLobby / RequestLobbyList) via
 *      SteamAPI_ISteamUtils_GetAPICallResult on the main thread inside wuppo_steam_poll().
 *   4. Registers passive callbacks (GameLobbyJoinRequested_t [333], P2PSessionRequest_t [1202],
 *      P2PSessionConnectFail_t [1203]) using exact Win32 MSVC x86 CCallbackBase ABI.
 *   5. Bridges Steam P2P Channel 0 (Reliable stream) <-> 127.0.0.1 TCP and Channel 1
 *      (UnreliableNoDelay datagrams) <-> 127.0.0.1 UDP (unique ephemeral UDP port per peer on
 *      Host) so existing GML pkt=1..40 netcode, GMS 12-byte framing, UDP verification, and
 *      mixed Steam P2P + LAN/IP rooms work with zero protocol changes.
 */

#define WIN32_LEAN_AND_MEAN
#include <winsock2.h>
#include <ws2tcpip.h>
#include <windows.h>
#include <stdint.h>
#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <wchar.h>

#define GM_EXPORT __declspec(dllexport)

#ifndef SIO_UDP_CONNRESET
#define SIO_UDP_CONNRESET 0x9800000CU
#endif

#define WUPPO_APP_ID 400630ULL

/* Steamworks Constants */
#define k_ELobbyTypePrivate       0
#define k_ELobbyTypeFriendsOnly   1
#define k_ELobbyTypePublic        2

#define k_ELobbyComparisonEqual         0
#define k_ELobbyDistanceFilterWorldwide 3
#define k_EFriendFlagImmediate          0x04

#define k_EP2PSendUnreliable          0
#define k_EP2PSendUnreliableNoDelay   1
#define k_EP2PSendReliable            2
#define k_EP2PSendReliableWithBuffer  3

#define k_EResultOK 1
#define k_EChatRoomEnterResponseSuccess 1

#define k_iCallback_GameLobbyJoinRequested  333
#define k_iCallback_LobbyEnter              504
#define k_iCallback_LobbyMatchList          510
#define k_iCallback_LobbyCreated            513
#define k_iCallback_P2PSessionRequest       1202
#define k_iCallback_P2PSessionConnectFail   1203

/* P2P Channels */
#define P2P_CH_TCP   0
#define P2P_CH_UDP   1
#define P2P_CH_CTRL  2

#define CTRL_MAGIC_0 'W'
#define CTRL_MAGIC_1 'P'
#define CTRL_MAGIC_2 'C'
#define CTRL_CMD_CONNECT    0x01
#define CTRL_CMD_DISCONNECT 0x02

#define ROLE_IDLE    0
#define ROLE_HOST    1
#define ROLE_CLIENT  2

#define HOST_STATE_IDLE      0
#define HOST_STATE_CREATING  1
#define HOST_STATE_READY     2
#define HOST_STATE_FAILED   -1

#define JOIN_STATE_IDLE      0
#define JOIN_STATE_ENTERING  1
#define JOIN_STATE_READY     2
#define JOIN_STATE_FAILED   -1

#define MAX_STEAM_PEERS      6
#define TCP_OUT_BUF_CAP      65536
#define P2P_TCP_CHUNK_MAX    1024
#define P2P_RX_BUF_MAX       8192
#define MAX_BROWSER_LOBBIES  16

/* ============================================================================
 * Steamworks Structs — Windows x86 uses VALVE_CALLBACK_PACK_LARGE (#pragma pack(8))
 * Verified directly against Wuppo.exe (UserStatsReceived_t = 24B) & steam_api.dll.
 * ============================================================================ */
#pragma pack(push, 8)

typedef struct {
    int32_t  m_eResult;
    uint32_t _pad0;
    uint64_t m_ulSteamIDLobby;
} LobbyCreated_t;

typedef struct {
    uint64_t m_ulSteamIDLobby;
    uint32_t m_rgfChatPermissions;
    uint8_t  m_bLocked;
    uint8_t  _pad0[3];
    uint32_t m_EChatRoomEnterResponse;
    uint32_t _pad1;
} LobbyEnter_t;

typedef struct {
    uint32_t m_nLobbiesMatching;
} LobbyMatchList_t;

typedef struct {
    uint64_t m_steamIDLobby;
    uint64_t m_steamIDFriend;
} GameLobbyJoinRequested_t;

typedef struct {
    uint64_t m_steamIDRemote;
} P2PSessionRequest_t;

typedef struct {
    uint64_t m_steamIDRemote;
    uint8_t  m_eP2PSessionError;
    uint8_t  _pad0[7];
} P2PSessionConnectFail_t;

typedef struct {
    uint64_t m_gameID;
    uint32_t m_unGameIP;
    uint16_t m_usGamePort;
    uint16_t m_usQueryPort;
    uint64_t m_steamIDLobby;
} FriendGameInfo_t;

#pragma pack(pop)

/* Exact MSVC x86 CCallbackBase layout (12 bytes) */
typedef void (__attribute__((thiscall)) *FnCbRunCallResult)(void* self, void* pvParam, int bIOFailure, uint64_t hSteamAPICall);
typedef void (__attribute__((thiscall)) *FnCbRun)(void* self, void* pvParam);
typedef int  (__attribute__((thiscall)) *FnCbGetSize)(void* self);

typedef struct {
    FnCbRunCallResult fn_run_call_result; /* vtable[0]: ret 16 */
    FnCbRun           fn_run;             /* vtable[1]: ret 4  */
    FnCbGetSize       fn_get_size;        /* vtable[2]: ret    */
} SteamCallbackVTable;

typedef struct {
    const SteamCallbackVTable* vtable;
    uint8_t  m_nCallbackFlags;
    uint8_t  _pad[3];
    int32_t  m_iCallback;
} SteamCallbackObj;

_Static_assert(sizeof(void*) == 4, "wuppo_steam.dll must be compiled as 32-bit x86!");
_Static_assert(sizeof(SteamCallbackObj) == 12, "CCallbackBase must be 12 bytes");
_Static_assert(sizeof(LobbyCreated_t) == 16 && offsetof(LobbyCreated_t, m_ulSteamIDLobby) == 8, "LobbyCreated_t layout");
_Static_assert(sizeof(LobbyEnter_t) == 24 && offsetof(LobbyEnter_t, m_EChatRoomEnterResponse) == 16, "LobbyEnter_t layout");
_Static_assert(sizeof(LobbyMatchList_t) == 4, "LobbyMatchList_t layout");
_Static_assert(sizeof(GameLobbyJoinRequested_t) == 16 && offsetof(GameLobbyJoinRequested_t, m_steamIDFriend) == 8, "GameLobbyJoinRequested_t layout");
_Static_assert(sizeof(P2PSessionRequest_t) == 8, "P2PSessionRequest_t layout");
_Static_assert(sizeof(P2PSessionConnectFail_t) == 16, "P2PSessionConnectFail_t layout");
_Static_assert(sizeof(FriendGameInfo_t) == 24 && offsetof(FriendGameInfo_t, m_steamIDLobby) == 16, "FriendGameInfo_t layout");

/* ============================================================================
 * Dynamic Function Pointers for steam_api.dll (All verified __cdecl)
 * ============================================================================ */
typedef void*       (__cdecl *PFN_SteamGetter)(void);
typedef int32_t     (__cdecl *PFN_GetHSteamPipe)(void);
typedef int32_t     (__cdecl *PFN_GetHSteamUser)(void);
typedef void*       (__cdecl *PFN_Client_GetIface4)(void* client, int32_t hUser, int32_t hPipe, const char* ver);
typedef void*       (__cdecl *PFN_Client_GetUtils3)(void* client, int32_t hPipe, const char* ver);
typedef void        (__cdecl *PFN_RegisterCallback)(void* pCallback, int iCallback);
typedef void        (__cdecl *PFN_UnregisterCallback)(void* pCallback);

typedef uint8_t     (__cdecl *PFN_User_BLoggedOn)(void* self);
typedef uint64_t    (__cdecl *PFN_User_GetSteamID)(void* self);

typedef const char* (__cdecl *PFN_Friends_GetPersonaName)(void* self);
typedef const char* (__cdecl *PFN_Friends_GetFriendPersonaName)(void* self, uint64_t friendId);
typedef int         (__cdecl *PFN_Friends_GetFriendCount)(void* self, int flags);
typedef uint64_t    (__cdecl *PFN_Friends_GetFriendByIndex)(void* self, int idx, int flags);
typedef uint8_t     (__cdecl *PFN_Friends_GetFriendGamePlayed)(void* self, uint64_t friendId, FriendGameInfo_t* outInfo);
typedef uint8_t     (__cdecl *PFN_Friends_HasFriend)(void* self, uint64_t friendId, int flags);
typedef void        (__cdecl *PFN_Friends_ActivateGameOverlayInviteDialog)(void* self, uint64_t lobbyId);
typedef uint8_t     (__cdecl *PFN_Friends_SetRichPresence)(void* self, const char* key, const char* val);
typedef void        (__cdecl *PFN_Friends_ClearRichPresence)(void* self);

typedef uint64_t    (__cdecl *PFN_MM_CreateLobby)(void* self, int eLobbyType, int cMaxMembers);
typedef uint64_t    (__cdecl *PFN_MM_JoinLobby)(void* self, uint64_t lobbyId);
typedef void        (__cdecl *PFN_MM_LeaveLobby)(void* self, uint64_t lobbyId);
typedef uint64_t    (__cdecl *PFN_MM_GetLobbyOwner)(void* self, uint64_t lobbyId);
typedef uint8_t     (__cdecl *PFN_MM_SetLobbyData)(void* self, uint64_t lobbyId, const char* key, const char* val);
typedef const char* (__cdecl *PFN_MM_GetLobbyData)(void* self, uint64_t lobbyId, const char* key);
typedef uint8_t     (__cdecl *PFN_MM_SetLobbyType)(void* self, uint64_t lobbyId, int eLobbyType);
typedef uint8_t     (__cdecl *PFN_MM_SetLobbyJoinable)(void* self, uint64_t lobbyId, uint8_t bJoinable);
typedef uint64_t    (__cdecl *PFN_MM_RequestLobbyList)(void* self);
typedef void        (__cdecl *PFN_MM_AddRequestLobbyListStringFilter)(void* self, const char* key, const char* val, int cmp);
typedef void        (__cdecl *PFN_MM_AddRequestLobbyListDistanceFilter)(void* self, int eLobbyDistanceFilter);
typedef uint64_t    (__cdecl *PFN_MM_GetLobbyByIndex)(void* self, int idx);
typedef int         (__cdecl *PFN_MM_GetNumLobbyMembers)(void* self, uint64_t lobbyId);
typedef uint64_t    (__cdecl *PFN_MM_GetLobbyMemberByIndex)(void* self, uint64_t lobbyId, int idx);
typedef int         (__cdecl *PFN_MM_GetLobbyMemberLimit)(void* self, uint64_t lobbyId);
typedef uint8_t     (__cdecl *PFN_MM_RequestLobbyData)(void* self, uint64_t lobbyId);

typedef uint8_t     (__cdecl *PFN_Net_SendP2PPacket)(void* self, uint64_t remoteId, const void* data, uint32_t cubData, int eSendType, int nChannel);
typedef uint8_t     (__cdecl *PFN_Net_IsP2PPacketAvailable)(void* self, uint32_t* pcubMsgSize, int nChannel);
typedef uint8_t     (__cdecl *PFN_Net_ReadP2PPacket)(void* self, void* pubDest, uint32_t cubDest, uint32_t* pcubMsgSize, uint64_t* pRemoteId, int nChannel);
typedef uint8_t     (__cdecl *PFN_Net_AcceptP2PSessionWithUser)(void* self, uint64_t remoteId);
typedef uint8_t     (__cdecl *PFN_Net_CloseP2PSessionWithUser)(void* self, uint64_t remoteId);
typedef uint8_t     (__cdecl *PFN_Net_AllowP2PPacketRelay)(void* self, uint8_t bAllow);

typedef uint8_t     (__cdecl *PFN_Utils_IsAPICallCompleted)(void* self, uint64_t hCall, uint8_t* pbFailed);
typedef uint8_t     (__cdecl *PFN_Utils_GetAPICallResult)(void* self, uint64_t hCall, void* pCallback, int cubCallback, int iCallbackExpected, uint8_t* pbFailed);
typedef uint8_t     (__cdecl *PFN_Utils_IsOverlayEnabled)(void* self);

static struct {
    HMODULE dll;
    PFN_SteamGetter SteamClient;
    PFN_GetHSteamPipe GetHSteamPipe;
    PFN_GetHSteamUser GetHSteamUser;
    PFN_Client_GetIface4 Client_GetISteamUser;
    PFN_Client_GetIface4 Client_GetISteamFriends;
    PFN_Client_GetUtils3 Client_GetISteamUtils;
    PFN_Client_GetIface4 Client_GetISteamMatchmaking;
    PFN_Client_GetIface4 Client_GetISteamNetworking;

    PFN_SteamGetter SteamUser;
    PFN_SteamGetter SteamFriends;
    PFN_SteamGetter SteamMatchmaking;
    PFN_SteamGetter SteamNetworking;
    PFN_SteamGetter SteamUtils;
    PFN_RegisterCallback RegisterCallback;
    PFN_UnregisterCallback UnregisterCallback;

    void* ctx_user;
    void* ctx_friends;
    void* ctx_matchmaking;
    void* ctx_networking;
    void* ctx_utils;

    PFN_User_BLoggedOn BLoggedOn;
    PFN_User_GetSteamID GetSteamID;

    PFN_Friends_GetPersonaName GetPersonaName;
    PFN_Friends_GetFriendPersonaName GetFriendPersonaName;
    PFN_Friends_GetFriendCount GetFriendCount;
    PFN_Friends_GetFriendByIndex GetFriendByIndex;
    PFN_Friends_GetFriendGamePlayed GetFriendGamePlayed;
    PFN_Friends_HasFriend HasFriend;
    PFN_Friends_ActivateGameOverlayInviteDialog ActivateGameOverlayInviteDialog;
    PFN_Friends_SetRichPresence SetRichPresence;
    PFN_Friends_ClearRichPresence ClearRichPresence;

    PFN_MM_CreateLobby CreateLobby;
    PFN_MM_JoinLobby JoinLobby;
    PFN_MM_LeaveLobby LeaveLobby;
    PFN_MM_GetLobbyOwner GetLobbyOwner;
    PFN_MM_SetLobbyData SetLobbyData;
    PFN_MM_GetLobbyData GetLobbyData;
    PFN_MM_SetLobbyType SetLobbyType;
    PFN_MM_SetLobbyJoinable SetLobbyJoinable;
    PFN_MM_RequestLobbyList RequestLobbyList;
    PFN_MM_AddRequestLobbyListStringFilter AddRequestLobbyListStringFilter;
    PFN_MM_AddRequestLobbyListDistanceFilter AddRequestLobbyListDistanceFilter;
    PFN_MM_GetLobbyByIndex GetLobbyByIndex;
    PFN_MM_GetNumLobbyMembers GetNumLobbyMembers;
    PFN_MM_GetLobbyMemberByIndex GetLobbyMemberByIndex;
    PFN_MM_GetLobbyMemberLimit GetLobbyMemberLimit;
    PFN_MM_RequestLobbyData RequestLobbyData;

    PFN_Net_SendP2PPacket SendP2PPacket;
    PFN_Net_IsP2PPacketAvailable IsP2PPacketAvailable;
    PFN_Net_ReadP2PPacket ReadP2PPacket;
    PFN_Net_AcceptP2PSessionWithUser AcceptP2PSessionWithUser;
    PFN_Net_CloseP2PSessionWithUser CloseP2PSessionWithUser;
    PFN_Net_AllowP2PPacketRelay AllowP2PPacketRelay;

    PFN_Utils_IsAPICallCompleted IsAPICallCompleted;
    PFN_Utils_GetAPICallResult GetAPICallResult;
    PFN_Utils_IsOverlayEnabled IsOverlayEnabled;
} S;

/* ============================================================================
 * Runtime State
 * ============================================================================ */
typedef struct {
    int      active;
    uint64_t steam_id;
    uint32_t nonce;
    SOCKET   tcp_sock;
    int      tcp_connected;
    SOCKET   udp_sock;
    int      seen_in_lobby;
    DWORD    created_tick;
    DWORD    last_rx_tick;
    int      tcp_out_len;
    uint8_t  tcp_out_buf[TCP_OUT_BUF_CAP];
} HostSteamPeer;

typedef struct {
    uint64_t lobby_id;
    int      is_friend;
    uint64_t friend_id;
} BrowserLobbyEntry;

static int      g_wsa_ok = 0;
static DWORD    g_last_init_attempt_tick = 0;
static int      g_steam_ok = 0;
static int      g_callbacks_registered = 0;
static int      g_cli_cmdline_checked = 0;
static uint64_t g_my_steam_id = 0;

static int      g_role = ROLE_IDLE;
static uint64_t g_current_lobby = 0;
static uint64_t g_host_steam_id = 0;

/* Host state */
static uint16_t g_host_port = 25777;
static int      g_lobby_public = 0;
static int      g_online_count = 1;
static char     g_host_name[64] = "Wum";
static char     g_proto_ver[16] = "2";
static uint64_t g_call_create_lobby = 0;
static int      g_host_state = HOST_STATE_IDLE;
static DWORD    g_last_member_sweep_tick = 0;
static uint64_t g_meta_synced_lobby = 0;
static int      g_meta_synced_count = -1;
static uint16_t g_meta_synced_port  = 0;
static char     g_meta_synced_name[64] = "";
static char     g_meta_synced_proto[16] = "";
static HostSteamPeer g_peers[MAX_STEAM_PEERS];

/* Client proxy state */
static uint64_t g_call_join_lobby = 0;
static uint64_t g_joining_lobby_target = 0;
static int      g_join_state = JOIN_STATE_IDLE;
static uint16_t g_cli_proxy_port = 0;
static uint32_t g_cli_nonce = 1;
static SOCKET   g_cli_listen_tcp = INVALID_SOCKET;
static SOCKET   g_cli_tcp_sock   = INVALID_SOCKET;
static SOCKET   g_cli_udp_sock   = INVALID_SOCKET;
static uint16_t g_cli_gml_udp_port = 0;
static int      g_cli_sent_connect = 0;
static int      g_cli_tcp_accepted = 0;
static int      g_cli_tcp_out_len = 0;
static uint8_t  g_cli_tcp_out_buf[TCP_OUT_BUF_CAP];

/* Invite & Lobby Browser state */
static uint64_t g_pending_invite_lobby = 0;
static uint64_t g_pending_invite_friend = 0;

static uint64_t g_call_lobby_list = 0;
static int      g_search_state = 0; /* 0=idle, 1=searching, 2=done, -1=failed */
static char     g_search_proto[16] = "2";
static int      g_browser_count = 0;
static BrowserLobbyEntry g_browser_list[MAX_BROWSER_LOBBIES];

static char     g_last_error[128] = "";
static char     g_ret_small[256];
static char     g_ret_lobbies[4096];
static uint8_t  g_io_buf[P2P_RX_BUF_MAX];

/* ============================================================================
 * Helpers
 * ============================================================================ */
static void close_sock(SOCKET* ps) {
    if (ps && *ps != INVALID_SOCKET) {
        closesocket(*ps);
        *ps = INVALID_SOCKET;
    }
}

static void configure_nonblocking_tcp(SOCKET s) {
    u_long nb = 1;
    int one = 1;
    int buf_sz = 262144;
    ioctlsocket(s, FIONBIO, &nb);
    setsockopt(s, IPPROTO_TCP, TCP_NODELAY, (const char*)&one, sizeof(one));
    setsockopt(s, SOL_SOCKET, SO_SNDBUF, (const char*)&buf_sz, sizeof(buf_sz));
    setsockopt(s, SOL_SOCKET, SO_RCVBUF, (const char*)&buf_sz, sizeof(buf_sz));
}

static void configure_nonblocking_udp(SOCKET s) {
    u_long nb = 1;
    int buf_sz = 262144;
    BOOL conn_reset = FALSE;
    DWORD bytes_ret = 0;
    ioctlsocket(s, FIONBIO, &nb);
    setsockopt(s, SOL_SOCKET, SO_SNDBUF, (const char*)&buf_sz, sizeof(buf_sz));
    setsockopt(s, SOL_SOCKET, SO_RCVBUF, (const char*)&buf_sz, sizeof(buf_sz));
    WSAIoctl(s, SIO_UDP_CONNRESET, &conn_reset, sizeof(conn_reset), NULL, 0, &bytes_ret, NULL, NULL);
}

static uint64_t parse_lobby_uint64(const char* s) {
    if (!s || !*s) return 0;
    /* Support steam://joinlobby/<appid>/<lobbyid>/... or +connect_lobby <lobbyid> or raw decimal */
    const char* jl = strstr(s, "joinlobby/");
    if (jl) {
        jl += 10;
        while (*jl >= '0' && *jl <= '9') jl++;
        if (*jl == '/') {
            jl++;
            return _strtoui64(jl, NULL, 10);
        }
    }
    const char* cl = strstr(s, "+connect_lobby");
    if (cl) {
        cl += 14;
        while (*cl == ' ' || *cl == '\t' || *cl == '"') cl++;
        return _strtoui64(cl, NULL, 10);
    }
    while (*s && (*s < '0' || *s > '9')) s++;
    if (!*s) return 0;
    return _strtoui64(s, NULL, 10);
}

static void sanitize_pipe_newline(char* dst, size_t cap, const char* src) {
    if (!dst || cap == 0) return;
    if (!src) { dst[0] = '\0'; return; }
    size_t j = 0;
    for (size_t i = 0; src[i] != '\0' && j + 1 < cap; i++) {
        char c = src[i];
        if (c == '|' || c == '\r' || c == '\n') c = ' ';
        dst[j++] = c;
    }
    dst[j] = '\0';
}

static int is_user_in_current_lobby(uint64_t user_id) {
    if (!g_steam_ok || g_current_lobby == 0 || user_id == 0) return 0;
    void* mm = S.ctx_matchmaking;
    if (!mm) return 0;
    int n = S.GetNumLobbyMembers(mm, g_current_lobby);
    for (int i = 0; i < n; i++) {
        if (S.GetLobbyMemberByIndex(mm, g_current_lobby, i) == user_id) {
            return 1;
        }
    }
    return 0;
}

static int is_remote_allowed_for_host(uint64_t user_id) {
    if (!g_steam_ok || g_role != ROLE_HOST || g_current_lobby == 0) return 0;
    if (user_id == 0 || user_id == g_my_steam_id) return 0;
    if (is_user_in_current_lobby(user_id)) return 1;
    if (!g_lobby_public) {
        void* fr = S.ctx_friends;
        if (fr && S.HasFriend(fr, user_id, k_EFriendFlagImmediate)) {
            return 1;
        }
        return 0;
    }
    int active_peers = 0;
    for (int i = 0; i < MAX_STEAM_PEERS; i++) {
        if (g_peers[i].active) active_peers++;
    }
    return (active_peers < 4) ? 1 : 0;
}

static void send_p2p_ctrl(uint64_t remote_id, uint8_t cmd, uint32_t nonce) {
    if (!g_steam_ok || remote_id == 0) return;
    void* net = S.ctx_networking;
    if (!net) return;
    uint8_t pkt[8];
    pkt[0] = CTRL_MAGIC_0;
    pkt[1] = CTRL_MAGIC_1;
    pkt[2] = CTRL_MAGIC_2;
    pkt[3] = cmd;
    memcpy(pkt + 4, &nonce, 4);
    S.SendP2PPacket(net, remote_id, pkt, 8, k_EP2PSendReliable, P2P_CH_CTRL);
}

static void update_host_lobby_and_rp(void) {
    if (!g_steam_ok || g_role != ROLE_HOST || g_current_lobby == 0) return;
    int lobby_changed = (g_meta_synced_lobby != g_current_lobby);
    int count_changed = (lobby_changed || g_meta_synced_count != g_online_count);
    int port_changed  = (lobby_changed || g_meta_synced_port != g_host_port);
    int name_changed  = (lobby_changed || strcmp(g_meta_synced_name, g_host_name) != 0);
    int proto_changed = (lobby_changed || strcmp(g_meta_synced_proto, g_proto_ver) != 0);

    if (!count_changed && !port_changed && !name_changed && !proto_changed) {
        return;
    }

    void* mm = S.ctx_matchmaking;
    void* fr = S.ctx_friends;
    char num_buf[16];
    char port_buf[16];
    char my_id_buf[32];
    char connect_buf[64];
    char status_buf[96];

    if (mm) {
        if (proto_changed) {
            S.SetLobbyData(mm, g_current_lobby, "wuppo_coop_proto", g_proto_ver);
        }
        if (name_changed) {
            S.SetLobbyData(mm, g_current_lobby, "host_name", g_host_name);
        }
        if (count_changed) {
            snprintf(num_buf, sizeof(num_buf), "%d", g_online_count);
            S.SetLobbyData(mm, g_current_lobby, "slots_used", num_buf);
        }
        if (port_changed) {
            snprintf(port_buf, sizeof(port_buf), "%u", (unsigned)g_host_port);
            S.SetLobbyData(mm, g_current_lobby, "host_port", port_buf);
        }
        if (lobby_changed && g_my_steam_id != 0) {
            snprintf(my_id_buf, sizeof(my_id_buf), "%llu", (unsigned long long)g_my_steam_id);
            S.SetLobbyData(mm, g_current_lobby, "host_steam_id", my_id_buf);
        }
    }
    if (fr) {
        if (lobby_changed) {
            snprintf(connect_buf, sizeof(connect_buf), "+connect_lobby %llu", (unsigned long long)g_current_lobby);
            S.SetRichPresence(fr, "connect", connect_buf);
        }
        if (count_changed) {
            snprintf(status_buf, sizeof(status_buf), "Wuppo 在线联机 (%d/4)", g_online_count);
            S.SetRichPresence(fr, "status", status_buf);
        }
    }

    g_meta_synced_lobby = g_current_lobby;
    g_meta_synced_count = g_online_count;
    g_meta_synced_port  = g_host_port;
    snprintf(g_meta_synced_name, sizeof(g_meta_synced_name), "%s", g_host_name);
    snprintf(g_meta_synced_proto, sizeof(g_meta_synced_proto), "%s", g_proto_ver);
}

static void destroy_host_peer(HostSteamPeer* p, int notify_remote, int close_p2p) {
    if (!p || !p->active) return;
    if (notify_remote && p->steam_id != 0) {
        send_p2p_ctrl(p->steam_id, CTRL_CMD_DISCONNECT, p->nonce);
    }
    close_sock(&p->tcp_sock);
    close_sock(&p->udp_sock);
    if (close_p2p && g_steam_ok && p->steam_id != 0) {
        void* net = S.ctx_networking;
        if (net) S.CloseP2PSessionWithUser(net, p->steam_id);
    }
    memset(p, 0, sizeof(*p));
    p->tcp_sock = INVALID_SOCKET;
    p->udp_sock = INVALID_SOCKET;
}

static HostSteamPeer* find_host_peer(uint64_t steam_id) {
    for (int i = 0; i < MAX_STEAM_PEERS; i++) {
        if (g_peers[i].active && g_peers[i].steam_id == steam_id) {
            return &g_peers[i];
        }
    }
    return NULL;
}

static HostSteamPeer* ensure_host_peer(uint64_t steam_id, uint32_t nonce) {
    if (steam_id == 0 || steam_id == g_my_steam_id || g_role != ROLE_HOST) return NULL;
    HostSteamPeer* existing = find_host_peer(steam_id);
    if (existing) {
        if (nonce != 0 && existing->nonce != 0 && existing->nonce != nonce) {
            /* Same friend reconnected with a fresh session nonce: drop old loopback socket immediately */
            destroy_host_peer(existing, 0, 0);
        } else {
            if (existing->nonce == 0 && nonce != 0) existing->nonce = nonce;
            existing->last_rx_tick = GetTickCount();
            return existing;
        }
    }
    if (!is_remote_allowed_for_host(steam_id)) return NULL;

    int free_idx = -1;
    for (int i = 0; i < MAX_STEAM_PEERS; i++) {
        if (!g_peers[i].active) { free_idx = i; break; }
    }
    if (free_idx < 0) return NULL;

    SOCKET ts = socket(AF_INET, SOCK_STREAM, IPPROTO_TCP);
    if (ts == INVALID_SOCKET) return NULL;
    configure_nonblocking_tcp(ts);

    struct sockaddr_in host_addr;
    memset(&host_addr, 0, sizeof(host_addr));
    host_addr.sin_family = AF_INET;
    host_addr.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
    host_addr.sin_port = htons(g_host_port);

    int rc = connect(ts, (struct sockaddr*)&host_addr, sizeof(host_addr));
    int connected_now = 0;
    if (rc == 0) {
        connected_now = 1;
    } else {
        int err = WSAGetLastError();
        if (err != WSAEWOULDBLOCK && err != WSAEINPROGRESS) {
            closesocket(ts);
            return NULL;
        }
    }

    SOCKET us = socket(AF_INET, SOCK_DGRAM, IPPROTO_UDP);
    if (us == INVALID_SOCKET) {
        closesocket(ts);
        return NULL;
    }
    configure_nonblocking_udp(us);

    struct sockaddr_in bind_any_lo;
    memset(&bind_any_lo, 0, sizeof(bind_any_lo));
    bind_any_lo.sin_family = AF_INET;
    bind_any_lo.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
    bind_any_lo.sin_port = 0; /* Distinct ephemeral UDP port per Steam peer */
    if (bind(us, (struct sockaddr*)&bind_any_lo, sizeof(bind_any_lo)) == SOCKET_ERROR) {
        closesocket(ts);
        closesocket(us);
        return NULL;
    }

    HostSteamPeer* p = &g_peers[free_idx];
    memset(p, 0, sizeof(*p));
    p->active = 1;
    p->steam_id = steam_id;
    p->nonce = nonce;
    p->tcp_sock = ts;
    p->tcp_connected = connected_now;
    p->udp_sock = us;
    p->seen_in_lobby = is_user_in_current_lobby(steam_id);
    p->created_tick = GetTickCount();
    p->last_rx_tick = p->created_tick;
    p->tcp_out_len = 0;
    return p;
}

static void drain_all_p2p_queues(void) {
    if (!g_steam_ok) return;
    void* net = S.ctx_networking;
    if (!net) return;
    for (int ch = 0; ch <= 2; ch++) {
        uint32_t msg_sz = 0;
        int guard = 0;
        while (guard++ < 128 && S.IsP2PPacketAvailable(net, &msg_sz, ch)) {
            uint64_t r_id = 0;
            uint32_t got = 0;
            if (!S.ReadP2PPacket(net, g_io_buf, sizeof(g_io_buf), &got, &r_id, ch)) break;
        }
    }
}

static void leave_session_internal(void) {
    if (g_role == ROLE_HOST) {
        for (int i = 0; i < MAX_STEAM_PEERS; i++) {
            if (g_peers[i].active) {
                destroy_host_peer(&g_peers[i], 1, 1);
            }
        }
    } else if (g_role == ROLE_CLIENT) {
        if (g_host_steam_id != 0 && g_cli_sent_connect) {
            send_p2p_ctrl(g_host_steam_id, CTRL_CMD_DISCONNECT, g_cli_nonce);
        }
        close_sock(&g_cli_tcp_sock);
        close_sock(&g_cli_listen_tcp);
        close_sock(&g_cli_udp_sock);
        if (g_steam_ok && g_host_steam_id != 0) {
            void* net = S.ctx_networking;
            if (net) S.CloseP2PSessionWithUser(net, g_host_steam_id);
        }
    }

    if (g_steam_ok) {
        void* mm = S.ctx_matchmaking;
        void* fr = S.ctx_friends;
        if (mm && g_current_lobby != 0) {
            if (g_role == ROLE_HOST) {
                S.SetLobbyJoinable(mm, g_current_lobby, 0);
                S.SetLobbyData(mm, g_current_lobby, "wuppo_coop_proto", "0");
            }
            S.LeaveLobby(mm, g_current_lobby);
        }
        if (fr) {
            S.ClearRichPresence(fr);
        }
    }

    drain_all_p2p_queues();

    g_role = ROLE_IDLE;
    g_current_lobby = 0;
    g_host_steam_id = 0;
    g_call_create_lobby = 0;
    g_host_state = HOST_STATE_IDLE;
    g_call_join_lobby = 0;
    g_joining_lobby_target = 0;
    g_join_state = JOIN_STATE_IDLE;
    g_cli_proxy_port = 0;
    g_cli_gml_udp_port = 0;
    g_cli_sent_connect = 0;
    g_cli_tcp_accepted = 0;
    g_cli_tcp_out_len = 0;
    g_meta_synced_lobby = 0;
    g_meta_synced_count = -1;
    g_meta_synced_port  = 0;
    g_meta_synced_name[0] = '\0';
    g_meta_synced_proto[0] = '\0';
}

/* ============================================================================
 * Steamworks Passive Callbacks (MSVC x86 __thiscall CCallbackBase vtables)
 * Invoked by Wuppo.exe's main-thread SteamAPI_RunCallbacks().
 * ============================================================================ */
static void __attribute__((thiscall)) cb_join_req_run(void* self, void* pvParam) {
    (void)self;
    if (!pvParam) return;
    GameLobbyJoinRequested_t* ev = (GameLobbyJoinRequested_t*)pvParam;
    if (ev->m_steamIDLobby != 0) {
        g_pending_invite_lobby = ev->m_steamIDLobby;
        g_pending_invite_friend = ev->m_steamIDFriend;
    }
}
static void __attribute__((thiscall)) cb_join_req_run_cr(void* self, void* pvParam, int bIOFailure, uint64_t hCall) {
    (void)hCall;
    if (!bIOFailure) cb_join_req_run(self, pvParam);
}
static int __attribute__((thiscall)) cb_join_req_size(void* self) {
    (void)self;
    return (int)sizeof(GameLobbyJoinRequested_t);
}
static const SteamCallbackVTable g_vt_join_req = { cb_join_req_run_cr, cb_join_req_run, cb_join_req_size };
static SteamCallbackObj g_cb_join_req = { &g_vt_join_req, 0, {0,0,0}, 0 };

static void __attribute__((thiscall)) cb_p2p_req_run(void* self, void* pvParam) {
    (void)self;
    if (!pvParam || !g_steam_ok) return;
    P2PSessionRequest_t* ev = (P2PSessionRequest_t*)pvParam;
    uint64_t rid = ev->m_steamIDRemote;
    if (rid == 0 || rid == g_my_steam_id) return;

    int allow = 0;
    if (g_role == ROLE_HOST && g_current_lobby != 0) {
        allow = is_remote_allowed_for_host(rid);
    } else if (g_role == ROLE_CLIENT && rid == g_host_steam_id) {
        allow = 1;
    }
    if (allow) {
        void* net = S.ctx_networking;
        if (net) S.AcceptP2PSessionWithUser(net, rid);
    }
}
static void __attribute__((thiscall)) cb_p2p_req_run_cr(void* self, void* pvParam, int bIOFailure, uint64_t hCall) {
    (void)hCall;
    if (!bIOFailure) cb_p2p_req_run(self, pvParam);
}
static int __attribute__((thiscall)) cb_p2p_req_size(void* self) {
    (void)self;
    return (int)sizeof(P2PSessionRequest_t);
}
static const SteamCallbackVTable g_vt_p2p_req = { cb_p2p_req_run_cr, cb_p2p_req_run, cb_p2p_req_size };
static SteamCallbackObj g_cb_p2p_req = { &g_vt_p2p_req, 0, {0,0,0}, 0 };

static void __attribute__((thiscall)) cb_p2p_fail_run(void* self, void* pvParam) {
    (void)self;
    if (!pvParam) return;
    P2PSessionConnectFail_t* ev = (P2PSessionConnectFail_t*)pvParam;
    uint64_t rid = ev->m_steamIDRemote;
    if (rid == 0) return;
    if (g_role == ROLE_HOST) {
        HostSteamPeer* p = find_host_peer(rid);
        if (p) destroy_host_peer(p, 0, 1);
    } else if (g_role == ROLE_CLIENT && rid == g_host_steam_id) {
        close_sock(&g_cli_tcp_sock);
    }
}
static void __attribute__((thiscall)) cb_p2p_fail_run_cr(void* self, void* pvParam, int bIOFailure, uint64_t hCall) {
    (void)hCall;
    if (!bIOFailure) cb_p2p_fail_run(self, pvParam);
}
static int __attribute__((thiscall)) cb_p2p_fail_size(void* self) {
    (void)self;
    return (int)sizeof(P2PSessionConnectFail_t);
}
static const SteamCallbackVTable g_vt_p2p_fail = { cb_p2p_fail_run_cr, cb_p2p_fail_run, cb_p2p_fail_size };
static SteamCallbackObj g_cb_p2p_fail = { &g_vt_p2p_fail, 0, {0,0,0}, 0 };

/* ============================================================================
 * Poll Helpers (APICallResult & Loopback Socket Pumping)
 * ============================================================================ */
static int poll_api_call_result(uint64_t hCall, void* out_buf, int primary_sz, int alt_sz, int expected_cb, uint8_t* out_failed) {
    void* utils = S.ctx_utils;
    if (!utils || hCall == 0) return 0;
    uint8_t failed = 0;
    if (!S.IsAPICallCompleted(utils, hCall, &failed)) {
        return 0;
    }
    if (S.GetAPICallResult(utils, hCall, out_buf, primary_sz, expected_cb, &failed)) {
        *out_failed = failed;
        return 1;
    }
    if (alt_sz > 0 && S.GetAPICallResult(utils, hCall, out_buf, alt_sz, expected_cb, &failed)) {
        *out_failed = failed;
        return 1;
    }
    *out_failed = 1;
    return 1;
}

static void add_browser_lobby_unique(uint64_t lobby_id, int is_friend, uint64_t friend_id) {
    if (lobby_id == 0) return;
    if (g_current_lobby != 0 && lobby_id == g_current_lobby) return;
    for (int i = 0; i < g_browser_count; i++) {
        if (g_browser_list[i].lobby_id == lobby_id) {
            if (is_friend && !g_browser_list[i].is_friend) {
                g_browser_list[i].is_friend = 1;
                g_browser_list[i].friend_id = friend_id;
            }
            return;
        }
    }
    if (g_browser_count >= MAX_BROWSER_LOBBIES) return;
    g_browser_list[g_browser_count].lobby_id = lobby_id;
    g_browser_list[g_browser_count].is_friend = is_friend;
    g_browser_list[g_browser_count].friend_id = friend_id;
    g_browser_count++;

    void* mm = S.ctx_matchmaking;
    if (mm) S.RequestLobbyData(mm, lobby_id);
}

static int bind_client_loopback_proxy(void) {
    close_sock(&g_cli_tcp_sock);
    close_sock(&g_cli_listen_tcp);
    close_sock(&g_cli_udp_sock);
    g_cli_proxy_port = 0;
    g_cli_gml_udp_port = 0;
    g_cli_sent_connect = 0;
    g_cli_tcp_accepted = 0;
    g_cli_tcp_out_len = 0;

    uint16_t base_p = (uint16_t)(26100 + (GetTickCount() % 700));
    for (int attempt = 0; attempt < 150; attempt++) {
        uint16_t try_port = (uint16_t)(base_p + attempt);
        SOCKET ls = socket(AF_INET, SOCK_STREAM, IPPROTO_TCP);
        if (ls == INVALID_SOCKET) return 0;
        configure_nonblocking_tcp(ls);

        struct sockaddr_in addr;
        memset(&addr, 0, sizeof(addr));
        addr.sin_family = AF_INET;
        addr.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
        addr.sin_port = htons(try_port);

        if (bind(ls, (struct sockaddr*)&addr, sizeof(addr)) == SOCKET_ERROR || listen(ls, 4) == SOCKET_ERROR) {
            closesocket(ls);
            continue;
        }

        SOCKET us = socket(AF_INET, SOCK_DGRAM, IPPROTO_UDP);
        if (us == INVALID_SOCKET) {
            closesocket(ls);
            return 0;
        }
        configure_nonblocking_udp(us);

        if (bind(us, (struct sockaddr*)&addr, sizeof(addr)) == SOCKET_ERROR) {
            closesocket(us);
            closesocket(ls);
            continue;
        }

        g_cli_listen_tcp = ls;
        g_cli_udp_sock = us;
        g_cli_proxy_port = try_port;
        return 1;
    }
    return 0;
}

static int flush_tcp_out_buffer(SOCKET s, uint8_t* buf, int* plen) {
    if (s == INVALID_SOCKET || *plen <= 0) return 1;
    int sent = send(s, (const char*)buf, *plen, 0);
    if (sent > 0) {
        if (sent < *plen) {
            memmove(buf, buf + sent, (size_t)(*plen - sent));
        }
        *plen -= sent;
        return 1;
    }
    if (sent == SOCKET_ERROR) {
        int err = WSAGetLastError();
        if (err == WSAEWOULDBLOCK || err == WSAEINPROGRESS) return 1;
        return 0;
    }
    return 0;
}

static int queue_or_send_tcp(SOCKET s, int is_connected, uint8_t* out_buf, int* out_len, const uint8_t* data, int len) {
    if (len <= 0) return 1;
    if (is_connected && *out_len == 0 && s != INVALID_SOCKET) {
        int sent = send(s, (const char*)data, len, 0);
        if (sent >= len) return 1;
        if (sent > 0) {
            data += sent;
            len -= sent;
        } else if (sent == 0) {
            return 0;
        } else {
            int err = WSAGetLastError();
            if (err != WSAEWOULDBLOCK && err != WSAEINPROGRESS && err != WSAENOTCONN) {
                return 0;
            }
        }
    }
    if (*out_len + len > TCP_OUT_BUF_CAP) {
        return 0;
    }
    memcpy(out_buf + *out_len, data, (size_t)len);
    *out_len += len;
    return 1;
}

static void pump_host_bridge(void) {
    void* net = S.ctx_networking;
    if (!net) return;
    DWORD now = GetTickCount();

    /* 1. Drain P2P Control Channel 2 (CONNECT / DISCONNECT) */
    uint32_t msg_sz = 0;
    int guard = 0;
    while (guard++ < 64 && S.IsP2PPacketAvailable(net, &msg_sz, P2P_CH_CTRL)) {
        uint64_t r_id = 0;
        uint32_t got = 0;
        if (!S.ReadP2PPacket(net, g_io_buf, sizeof(g_io_buf), &got, &r_id, P2P_CH_CTRL)) break;
        if (got >= 8 && r_id != 0 && r_id != g_my_steam_id &&
            g_io_buf[0] == CTRL_MAGIC_0 && g_io_buf[1] == CTRL_MAGIC_1 && g_io_buf[2] == CTRL_MAGIC_2) {
            uint8_t cmd = g_io_buf[3];
            uint32_t nonce = 0;
            memcpy(&nonce, g_io_buf + 4, 4);
            if (cmd == CTRL_CMD_CONNECT) {
                if (is_remote_allowed_for_host(r_id)) {
                    S.AcceptP2PSessionWithUser(net, r_id);
                    ensure_host_peer(r_id, nonce);
                }
            } else if (cmd == CTRL_CMD_DISCONNECT) {
                HostSteamPeer* p = find_host_peer(r_id);
                if (p && (nonce == 0 || p->nonce == 0 || p->nonce == nonce)) {
                    destroy_host_peer(p, 0, 1);
                }
            }
        }
    }

    /* 2. Drain P2P Channel 0 (Reliable TCP stream: [nonce_u32] + payload) */
    guard = 0;
    while (guard++ < 256 && S.IsP2PPacketAvailable(net, &msg_sz, P2P_CH_TCP)) {
        uint64_t r_id = 0;
        uint32_t got = 0;
        if (!S.ReadP2PPacket(net, g_io_buf, sizeof(g_io_buf), &got, &r_id, P2P_CH_TCP)) break;
        if (got <= 4 || r_id == 0 || r_id == g_my_steam_id) continue;
        uint32_t nonce = 0;
        memcpy(&nonce, g_io_buf, 4);
        HostSteamPeer* p = ensure_host_peer(r_id, nonce);
        if (!p) continue;
        p->last_rx_tick = now;
        if (!queue_or_send_tcp(p->tcp_sock, p->tcp_connected, p->tcp_out_buf, &p->tcp_out_len, g_io_buf + 4, (int)(got - 4))) {
            destroy_host_peer(p, 1, 1);
        }
    }

    /* 3. Drain P2P Channel 1 (Unreliable UDP datagram -> peer's dedicated local UDP socket -> 127.0.0.1:g_host_port) */
    struct sockaddr_in host_udp_dst;
    memset(&host_udp_dst, 0, sizeof(host_udp_dst));
    host_udp_dst.sin_family = AF_INET;
    host_udp_dst.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
    host_udp_dst.sin_port = htons(g_host_port);

    guard = 0;
    while (guard++ < 256 && S.IsP2PPacketAvailable(net, &msg_sz, P2P_CH_UDP)) {
        uint64_t r_id = 0;
        uint32_t got = 0;
        if (!S.ReadP2PPacket(net, g_io_buf, sizeof(g_io_buf), &got, &r_id, P2P_CH_UDP)) break;
        if (got == 0 || r_id == 0) continue;
        HostSteamPeer* p = find_host_peer(r_id);
        if (!p || p->udp_sock == INVALID_SOCKET) continue;
        p->last_rx_tick = now;
        sendto(p->udp_sock, (const char*)g_io_buf, (int)got, 0, (struct sockaddr*)&host_udp_dst, sizeof(host_udp_dst));
    }

    /* 4. Pump each active HostSteamPeer's local TCP & UDP sockets -> Steam P2P */
    int check_lobby_members = 0;
    if ((now - g_last_member_sweep_tick) >= 750) {
        g_last_member_sweep_tick = now;
        check_lobby_members = (g_current_lobby != 0);
    }

    for (int i = 0; i < MAX_STEAM_PEERS; i++) {
        HostSteamPeer* p = &g_peers[i];
        if (!p->active) continue;

        if (check_lobby_members) {
            int in_lob = is_user_in_current_lobby(p->steam_id);
            if (in_lob) {
                p->seen_in_lobby = 1;
            } else if (p->seen_in_lobby || (now - p->created_tick) > 5000) {
                /* Peer left the Steam Lobby! Close local sockets so Host GML drops slot immediately */
                destroy_host_peer(p, 0, 1);
                continue;
            }
        }

        if (!p->tcp_connected && p->tcp_sock != INVALID_SOCKET) {
            fd_set wfds, efds;
            struct timeval tv = {0, 0};
            FD_ZERO(&wfds);
            FD_ZERO(&efds);
            FD_SET(p->tcp_sock, &wfds);
            FD_SET(p->tcp_sock, &efds);
            int sr = select(0, NULL, &wfds, &efds, &tv);
            if (sr > 0) {
                if (FD_ISSET(p->tcp_sock, &efds)) {
                    destroy_host_peer(p, 1, 1);
                    continue;
                }
                if (FD_ISSET(p->tcp_sock, &wfds)) {
                    int so_err = 0;
                    int opt_len = sizeof(so_err);
                    getsockopt(p->tcp_sock, SOL_SOCKET, SO_ERROR, (char*)&so_err, &opt_len);
                    if (so_err != 0) {
                        destroy_host_peer(p, 1, 1);
                        continue;
                    }
                    p->tcp_connected = 1;
                }
            }
        }

        if (p->tcp_connected) {
            if (!flush_tcp_out_buffer(p->tcp_sock, p->tcp_out_buf, &p->tcp_out_len)) {
                destroy_host_peer(p, 1, 1);
                continue;
            }

            int r_guard = 0;
            int peer_closed = 0;
            while (r_guard++ < 64) {
                uint8_t chunk_pkt[4 + P2P_TCP_CHUNK_MAX];
                int n = recv(p->tcp_sock, (char*)(chunk_pkt + 4), P2P_TCP_CHUNK_MAX, 0);
                if (n > 0) {
                    memcpy(chunk_pkt, &p->nonce, 4);
                    if (!S.SendP2PPacket(net, p->steam_id, chunk_pkt, (uint32_t)(4 + n), k_EP2PSendReliableWithBuffer, P2P_CH_TCP) &&
                        !S.SendP2PPacket(net, p->steam_id, chunk_pkt, (uint32_t)(4 + n), k_EP2PSendReliable, P2P_CH_TCP)) {
                        peer_closed = 1;
                        break;
                    }
                } else if (n == 0) {
                    peer_closed = 1;
                    break;
                } else {
                    int err = WSAGetLastError();
                    if (err != WSAEWOULDBLOCK && err != WSAEINPROGRESS) {
                        peer_closed = 1;
                    }
                    break;
                }
            }
            if (peer_closed) {
                /* Host GML closed the peer's TCP socket or P2P send failed: close cleanly without dropping mid-stream bytes */
                destroy_host_peer(p, 1, 1);
                continue;
            }
        }

        if (p->udp_sock != INVALID_SOCKET) {
            int u_guard = 0;
            while (u_guard++ < 64) {
                struct sockaddr_in from_a;
                int from_len = sizeof(from_a);
                int n = recvfrom(p->udp_sock, (char*)g_io_buf, (int)sizeof(g_io_buf), 0, (struct sockaddr*)&from_a, &from_len);
                if (n > 0) {
                    int send_mode = (n > 1150) ? k_EP2PSendReliable : k_EP2PSendUnreliableNoDelay;
                    S.SendP2PPacket(net, p->steam_id, g_io_buf, (uint32_t)n, send_mode, P2P_CH_UDP);
                } else {
                    if (n == SOCKET_ERROR && WSAGetLastError() == WSAECONNRESET) continue;
                    break;
                }
            }
        }
    }
}

static void pump_client_bridge(void) {
    void* net = S.ctx_networking;
    if (!net || g_join_state != JOIN_STATE_READY || g_host_steam_id == 0) return;

    /* 1. Accept GML's local TCP connection to 127.0.0.1:g_cli_proxy_port */
    if (g_cli_tcp_sock == INVALID_SOCKET && g_cli_listen_tcp != INVALID_SOCKET) {
        struct sockaddr_in caddr;
        int clen = sizeof(caddr);
        SOCKET acc = accept(g_cli_listen_tcp, (struct sockaddr*)&caddr, &clen);
        if (acc != INVALID_SOCKET) {
            configure_nonblocking_tcp(acc);
            g_cli_tcp_sock = acc;
            g_cli_tcp_accepted = 1;
            S.AcceptP2PSessionWithUser(net, g_host_steam_id);
            send_p2p_ctrl(g_host_steam_id, CTRL_CMD_CONNECT, g_cli_nonce);
            g_cli_sent_connect = 1;
        }
    }

    /* 2. Drain P2P Control Channel 2 */
    uint32_t msg_sz = 0;
    int guard = 0;
    while (guard++ < 64 && S.IsP2PPacketAvailable(net, &msg_sz, P2P_CH_CTRL)) {
        uint64_t r_id = 0;
        uint32_t got = 0;
        if (!S.ReadP2PPacket(net, g_io_buf, sizeof(g_io_buf), &got, &r_id, P2P_CH_CTRL)) break;
        if (got >= 8 && r_id == g_host_steam_id &&
            g_io_buf[0] == CTRL_MAGIC_0 && g_io_buf[1] == CTRL_MAGIC_1 && g_io_buf[2] == CTRL_MAGIC_2) {
            uint8_t cmd = g_io_buf[3];
            uint32_t nonce = 0;
            memcpy(&nonce, g_io_buf + 4, 4);
            if (cmd == CTRL_CMD_DISCONNECT && (nonce == 0 || nonce == g_cli_nonce)) {
                close_sock(&g_cli_tcp_sock);
            }
        }
    }

    /* 3. Drain P2P Channel 0 (Host -> Client TCP bytes) */
    guard = 0;
    while (guard++ < 256 && S.IsP2PPacketAvailable(net, &msg_sz, P2P_CH_TCP)) {
        uint64_t r_id = 0;
        uint32_t got = 0;
        if (!S.ReadP2PPacket(net, g_io_buf, sizeof(g_io_buf), &got, &r_id, P2P_CH_TCP)) break;
        if (got <= 4 || r_id != g_host_steam_id) continue;
        uint32_t nonce = 0;
        memcpy(&nonce, g_io_buf, 4);
        if (nonce != 0 && nonce != g_cli_nonce) continue;
        if (g_cli_tcp_accepted && g_cli_tcp_sock == INVALID_SOCKET) continue;
        if (!queue_or_send_tcp(g_cli_tcp_sock, (g_cli_tcp_sock != INVALID_SOCKET), g_cli_tcp_out_buf, &g_cli_tcp_out_len, g_io_buf + 4, (int)(got - 4))) {
            close_sock(&g_cli_tcp_sock);
            g_cli_tcp_out_len = 0;
        }
    }

    /* 4. Drain P2P Channel 1 (Host -> Client UDP datagram) */
    guard = 0;
    while (guard++ < 256 && S.IsP2PPacketAvailable(net, &msg_sz, P2P_CH_UDP)) {
        uint64_t r_id = 0;
        uint32_t got = 0;
        if (!S.ReadP2PPacket(net, g_io_buf, sizeof(g_io_buf), &got, &r_id, P2P_CH_UDP)) break;
        if (got == 0 || r_id != g_host_steam_id) continue;
        if (g_cli_udp_sock != INVALID_SOCKET && g_cli_gml_udp_port != 0) {
            struct sockaddr_in gml_udp_dst;
            memset(&gml_udp_dst, 0, sizeof(gml_udp_dst));
            gml_udp_dst.sin_family = AF_INET;
            gml_udp_dst.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
            gml_udp_dst.sin_port = htons(g_cli_gml_udp_port);
            sendto(g_cli_udp_sock, (const char*)g_io_buf, (int)got, 0, (struct sockaddr*)&gml_udp_dst, sizeof(gml_udp_dst));
        }
    }

    /* 5. Flush Client TCP out buffer & read outbound TCP bytes from GML -> Host P2P Channel 0 */
    if (g_cli_tcp_sock != INVALID_SOCKET) {
        if (!flush_tcp_out_buffer(g_cli_tcp_sock, g_cli_tcp_out_buf, &g_cli_tcp_out_len)) {
            close_sock(&g_cli_tcp_sock);
            g_cli_tcp_out_len = 0;
        } else {
            int r_guard = 0;
            while (r_guard++ < 64) {
                uint8_t chunk_pkt[4 + P2P_TCP_CHUNK_MAX];
                int n = recv(g_cli_tcp_sock, (char*)(chunk_pkt + 4), P2P_TCP_CHUNK_MAX, 0);
                if (n > 0) {
                    memcpy(chunk_pkt, &g_cli_nonce, 4);
                    if (!S.SendP2PPacket(net, g_host_steam_id, chunk_pkt, (uint32_t)(4 + n), k_EP2PSendReliableWithBuffer, P2P_CH_TCP) &&
                        !S.SendP2PPacket(net, g_host_steam_id, chunk_pkt, (uint32_t)(4 + n), k_EP2PSendReliable, P2P_CH_TCP)) {
                        close_sock(&g_cli_tcp_sock);
                        g_cli_tcp_out_len = 0;
                        break;
                    }
                } else if (n == 0) {
                    close_sock(&g_cli_tcp_sock);
                    g_cli_tcp_out_len = 0;
                    break;
                } else {
                    int err = WSAGetLastError();
                    if (err != WSAEWOULDBLOCK && err != WSAEINPROGRESS) {
                        close_sock(&g_cli_tcp_sock);
                        g_cli_tcp_out_len = 0;
                    }
                    break;
                }
            }
        }
    }

    /* 6. Read outbound UDP datagrams from GML -> learn g_cli_gml_udp_port & forward to Host P2P Channel 1 */
    if (g_cli_udp_sock != INVALID_SOCKET) {
        int u_guard = 0;
        while (u_guard++ < 64) {
            struct sockaddr_in from_a;
            int from_len = sizeof(from_a);
            int n = recvfrom(g_cli_udp_sock, (char*)g_io_buf, (int)sizeof(g_io_buf), 0, (struct sockaddr*)&from_a, &from_len);
            if (n > 0) {
                g_cli_gml_udp_port = ntohs(from_a.sin_port);
                int send_mode = (n > 1150) ? k_EP2PSendReliable : k_EP2PSendUnreliableNoDelay;
                S.SendP2PPacket(net, g_host_steam_id, g_io_buf, (uint32_t)n, send_mode, P2P_CH_UDP);
            } else {
                if (n == SOCKET_ERROR && WSAGetLastError() == WSAECONNRESET) continue;
                break;
            }
        }
    }
}

/* ============================================================================
 * GML Exported Functions (All __cdecl, strictly double / const char*)
 * ============================================================================ */

static int is_real_valve_steam_client_active(void) {
    HMODULE hClient = GetModuleHandleA("steamclient.dll");
    if (!hClient) {
        hClient = GetModuleHandleA("steamclient64.dll");
    }
    if (!hClient) {
        return 0; /* Standalone steam_api.dll emulator (Goldberg / Codex / SSE) */
    }

    /* Check HKCU\Software\Valve\Steam\ActiveProcess -> pid > 0 */
    HKEY hKey = NULL;
    DWORD activePid = 0;
    DWORD valType = 0;
    DWORD valSize = sizeof(activePid);
    if (RegOpenKeyExA(HKEY_CURRENT_USER, "Software\\Valve\\Steam\\ActiveProcess", 0, KEY_READ, &hKey) == ERROR_SUCCESS) {
        if (RegQueryValueExA(hKey, "pid", NULL, &valType, (LPBYTE)&activePid, &valSize) != ERROR_SUCCESS ||
            (valType != REG_DWORD && valType != REG_BINARY)) {
            activePid = 0;
        }
        RegCloseKey(hKey);
    }
    if (activePid == 0) {
        return 0;
    }

    /* Ensure steamclient.dll wasn't dropped fake next to Wuppo.exe */
    wchar_t clientPath[MAX_PATH] = {0};
    wchar_t exePath[MAX_PATH] = {0};
    if (GetModuleFileNameW(hClient, clientPath, MAX_PATH) > 0 &&
        GetModuleFileNameW(NULL, exePath, MAX_PATH) > 0) {
        wchar_t* cSlash = wcsrchr(clientPath, L'\\');
        wchar_t* eSlash = wcsrchr(exePath, L'\\');
        if (cSlash && eSlash) {
            *cSlash = L'\0';
            *eSlash = L'\0';
            if (_wcsicmp(clientPath, exePath) == 0) {
                return 0;
            }
        }
    }
    return 1;
}

GM_EXPORT double __cdecl wuppo_steam_init(void) {
    if (!g_wsa_ok) {
        WSADATA wsa;
        if (WSAStartup(MAKEWORD(2, 2), &wsa) == 0) {
            g_wsa_ok = 1;
        }
    }
    for (int i = 0; i < MAX_STEAM_PEERS; i++) {
        if (!g_peers[i].active) {
            g_peers[i].tcp_sock = INVALID_SOCKET;
            g_peers[i].udp_sock = INVALID_SOCKET;
        }
    }

    if (!g_cli_cmdline_checked) {
        g_cli_cmdline_checked = 1;
        const char* cmd = GetCommandLineA();
        if (cmd && strstr(cmd, "+connect_lobby")) {
            uint64_t boot_lob = parse_lobby_uint64(cmd);
            if (boot_lob != 0) {
                g_pending_invite_lobby = boot_lob;
                g_pending_invite_friend = 0;
            }
        }
    }

    if (g_steam_ok) {
        void* u = S.ctx_user;
        if (u && S.BLoggedOn(u)) return 1.0;
        return 0.0;
    }

    HMODULE h = GetModuleHandleA("steam_api.dll");
    if (!h) {
        snprintf(g_last_error, sizeof(g_last_error), "no_steam_api_dll");
        return 0.0;
    }
    if (!is_real_valve_steam_client_active()) {
        snprintf(g_last_error, sizeof(g_last_error), "steam_emu_or_no_client");
        return 0.0;
    }

    memset(&S, 0, sizeof(S));
    S.dll = h;

    #define BIND_SYM(field, sym_name) do { \
        S.field = (typeof(S.field))(void*)GetProcAddress(h, sym_name); \
        if (!S.field) { \
            snprintf(g_last_error, sizeof(g_last_error), "missing_sym_%s", sym_name); \
            return 0.0; \
        } \
    } while (0)

    BIND_SYM(SteamClient,                  "SteamClient");
    BIND_SYM(GetHSteamPipe,                "SteamAPI_GetHSteamPipe");
    BIND_SYM(GetHSteamUser,                "SteamAPI_GetHSteamUser");
    BIND_SYM(Client_GetISteamUser,         "SteamAPI_ISteamClient_GetISteamUser");
    BIND_SYM(Client_GetISteamFriends,      "SteamAPI_ISteamClient_GetISteamFriends");
    BIND_SYM(Client_GetISteamUtils,        "SteamAPI_ISteamClient_GetISteamUtils");
    BIND_SYM(Client_GetISteamMatchmaking,  "SteamAPI_ISteamClient_GetISteamMatchmaking");
    BIND_SYM(Client_GetISteamNetworking,   "SteamAPI_ISteamClient_GetISteamNetworking");

    BIND_SYM(SteamUser,        "SteamUser");
    BIND_SYM(SteamFriends,     "SteamFriends");
    BIND_SYM(SteamMatchmaking, "SteamMatchmaking");
    BIND_SYM(SteamNetworking,  "SteamNetworking");
    BIND_SYM(SteamUtils,       "SteamUtils");
    BIND_SYM(RegisterCallback,   "SteamAPI_RegisterCallback");
    BIND_SYM(UnregisterCallback, "SteamAPI_UnregisterCallback");

    BIND_SYM(BLoggedOn,  "SteamAPI_ISteamUser_BLoggedOn");
    BIND_SYM(GetSteamID, "SteamAPI_ISteamUser_GetSteamID");

    BIND_SYM(GetPersonaName,                  "SteamAPI_ISteamFriends_GetPersonaName");
    BIND_SYM(GetFriendPersonaName,            "SteamAPI_ISteamFriends_GetFriendPersonaName");
    BIND_SYM(GetFriendCount,                  "SteamAPI_ISteamFriends_GetFriendCount");
    BIND_SYM(GetFriendByIndex,                "SteamAPI_ISteamFriends_GetFriendByIndex");
    BIND_SYM(GetFriendGamePlayed,             "SteamAPI_ISteamFriends_GetFriendGamePlayed");
    BIND_SYM(HasFriend,                       "SteamAPI_ISteamFriends_HasFriend");
    BIND_SYM(ActivateGameOverlayInviteDialog, "SteamAPI_ISteamFriends_ActivateGameOverlayInviteDialog");
    BIND_SYM(SetRichPresence,                 "SteamAPI_ISteamFriends_SetRichPresence");
    BIND_SYM(ClearRichPresence,               "SteamAPI_ISteamFriends_ClearRichPresence");

    BIND_SYM(CreateLobby,                       "SteamAPI_ISteamMatchmaking_CreateLobby");
    BIND_SYM(JoinLobby,                         "SteamAPI_ISteamMatchmaking_JoinLobby");
    BIND_SYM(LeaveLobby,                        "SteamAPI_ISteamMatchmaking_LeaveLobby");
    BIND_SYM(GetLobbyOwner,                     "SteamAPI_ISteamMatchmaking_GetLobbyOwner");
    BIND_SYM(SetLobbyData,                      "SteamAPI_ISteamMatchmaking_SetLobbyData");
    BIND_SYM(GetLobbyData,                      "SteamAPI_ISteamMatchmaking_GetLobbyData");
    BIND_SYM(SetLobbyType,                      "SteamAPI_ISteamMatchmaking_SetLobbyType");
    BIND_SYM(SetLobbyJoinable,                  "SteamAPI_ISteamMatchmaking_SetLobbyJoinable");
    BIND_SYM(RequestLobbyList,                   "SteamAPI_ISteamMatchmaking_RequestLobbyList");
    BIND_SYM(AddRequestLobbyListStringFilter,    "SteamAPI_ISteamMatchmaking_AddRequestLobbyListStringFilter");
    BIND_SYM(AddRequestLobbyListDistanceFilter,  "SteamAPI_ISteamMatchmaking_AddRequestLobbyListDistanceFilter");
    BIND_SYM(GetLobbyByIndex,                    "SteamAPI_ISteamMatchmaking_GetLobbyByIndex");
    BIND_SYM(GetNumLobbyMembers,                "SteamAPI_ISteamMatchmaking_GetNumLobbyMembers");
    BIND_SYM(GetLobbyMemberByIndex,             "SteamAPI_ISteamMatchmaking_GetLobbyMemberByIndex");
    BIND_SYM(GetLobbyMemberLimit,               "SteamAPI_ISteamMatchmaking_GetLobbyMemberLimit");
    BIND_SYM(RequestLobbyData,                  "SteamAPI_ISteamMatchmaking_RequestLobbyData");

    BIND_SYM(SendP2PPacket,            "SteamAPI_ISteamNetworking_SendP2PPacket");
    BIND_SYM(IsP2PPacketAvailable,     "SteamAPI_ISteamNetworking_IsP2PPacketAvailable");
    BIND_SYM(ReadP2PPacket,            "SteamAPI_ISteamNetworking_ReadP2PPacket");
    BIND_SYM(AcceptP2PSessionWithUser, "SteamAPI_ISteamNetworking_AcceptP2PSessionWithUser");
    BIND_SYM(CloseP2PSessionWithUser,  "SteamAPI_ISteamNetworking_CloseP2PSessionWithUser");
    BIND_SYM(AllowP2PPacketRelay,      "SteamAPI_ISteamNetworking_AllowP2PPacketRelay");

    BIND_SYM(IsAPICallCompleted, "SteamAPI_ISteamUtils_IsAPICallCompleted");
    BIND_SYM(GetAPICallResult,   "SteamAPI_ISteamUtils_GetAPICallResult");
    BIND_SYM(IsOverlayEnabled,   "SteamAPI_ISteamUtils_IsOverlayEnabled");

    #undef BIND_SYM

    /* Wuppo.exe initializes Steam via SteamAPI_InitSafe(), which leaves the global
     * SteamUser()/SteamMatchmaking() accessors NULL and requires resolving interfaces
     * via SteamClient() + SteamAPI_GetHSteamPipe() + SteamAPI_GetHSteamUser() using
     * the exact interface versions compiled into Wuppo's steam_api.dll. */
    S.ctx_user        = S.SteamUser();
    S.ctx_friends     = S.SteamFriends();
    S.ctx_utils       = S.SteamUtils();
    S.ctx_matchmaking = S.SteamMatchmaking();
    S.ctx_networking  = S.SteamNetworking();

    if (!S.ctx_user || !S.ctx_friends || !S.ctx_utils || !S.ctx_matchmaking || !S.ctx_networking) {
        void* client = S.SteamClient();
        int32_t hPipe = S.GetHSteamPipe();
        int32_t hUser = S.GetHSteamUser();
        if (!client || hPipe == 0 || hUser == 0) {
            snprintf(g_last_error, sizeof(g_last_error), "safe_ctx_uninit(client=%p,pipe=%d,user=%d)", client, (int)hPipe, (int)hUser);
            return 0.0;
        }
        if (!S.ctx_user)        S.ctx_user        = S.Client_GetISteamUser(client, hUser, hPipe, "SteamUser018");
        if (!S.ctx_friends)     S.ctx_friends     = S.Client_GetISteamFriends(client, hUser, hPipe, "SteamFriends015");
        if (!S.ctx_utils)       S.ctx_utils       = S.Client_GetISteamUtils(client, hPipe, "SteamUtils007");
        if (!S.ctx_matchmaking) S.ctx_matchmaking = S.Client_GetISteamMatchmaking(client, hUser, hPipe, "SteamMatchMaking009");
        if (!S.ctx_matchmaking) S.ctx_matchmaking = S.Client_GetISteamMatchmaking(client, hUser, hPipe, "SteamMatchmaking009");
        if (!S.ctx_networking)  S.ctx_networking  = S.Client_GetISteamNetworking(client, hUser, hPipe, "SteamNetworking005");
    }

    void* u = S.ctx_user;
    void* mm = S.ctx_matchmaking;
    void* net = S.ctx_networking;
    void* fr = S.ctx_friends;
    void* ut = S.ctx_utils;
    if (!u || !mm || !net || !fr || !ut) {
        snprintf(g_last_error, sizeof(g_last_error), "iface_null(u=%p,mm=%p,net=%p,fr=%p,ut=%p)", u, mm, net, fr, ut);
        return 0.0;
    }
    if (!S.BLoggedOn(u)) {
        snprintf(g_last_error, sizeof(g_last_error), "not_logged_on");
        return 0.0;
    }

    g_my_steam_id = S.GetSteamID(u);
    if (g_my_steam_id == 0) {
        snprintf(g_last_error, sizeof(g_last_error), "steam_id_zero");
        return 0.0;
    }

    S.AllowP2PPacketRelay(net, 1);

    if (!g_callbacks_registered) {
        g_cb_join_req.m_nCallbackFlags = 0;
        g_cb_join_req.m_iCallback = 0;
        S.RegisterCallback(&g_cb_join_req, k_iCallback_GameLobbyJoinRequested);

        g_cb_p2p_req.m_nCallbackFlags = 0;
        g_cb_p2p_req.m_iCallback = 0;
        S.RegisterCallback(&g_cb_p2p_req, k_iCallback_P2PSessionRequest);

        g_cb_p2p_fail.m_nCallbackFlags = 0;
        g_cb_p2p_fail.m_iCallback = 0;
        S.RegisterCallback(&g_cb_p2p_fail, k_iCallback_P2PSessionConnectFail);

        g_callbacks_registered = 1;
    }

    g_steam_ok = 1;
    snprintf(g_last_error, sizeof(g_last_error), "ok:%llu", (unsigned long long)g_my_steam_id);
    return 1.0;
}

GM_EXPORT double __cdecl wuppo_steam_is_ready(void) {
    if (!g_steam_ok) {
        DWORD now = GetTickCount();
        DWORD retry_ms = 500;
        if (strcmp(g_last_error, "steam_emu_or_no_client") == 0 ||
            strcmp(g_last_error, "no_steam_api_dll") == 0) {
            retry_ms = 5000;
        }
        if (g_last_init_attempt_tick == 0 || (now - g_last_init_attempt_tick) >= retry_ms) {
            g_last_init_attempt_tick = now;
            return wuppo_steam_init();
        }
        return 0.0;
    }
    void* u = S.ctx_user;
    if (!u || !S.BLoggedOn(u)) return 0.0;
    return 1.0;
}

GM_EXPORT double __cdecl wuppo_steam_cleanup(void) {
    leave_session_internal();
    if (g_callbacks_registered && S.UnregisterCallback) {
        S.UnregisterCallback(&g_cb_join_req);
        S.UnregisterCallback(&g_cb_p2p_req);
        S.UnregisterCallback(&g_cb_p2p_fail);
        g_callbacks_registered = 0;
    }
    g_steam_ok = 0;
    return 1.0;
}

GM_EXPORT const char* __cdecl wuppo_steam_get_persona_name(void) {
    if (wuppo_steam_is_ready() < 0.5) return "";
    void* fr = S.ctx_friends;
    if (!fr) return "";
    const char* nm = S.GetPersonaName(fr);
    return nm ? nm : "";
}

GM_EXPORT const char* __cdecl wuppo_steam_get_user_id_str(void) {
    if (wuppo_steam_is_ready() < 0.5 || g_my_steam_id == 0) return "";
    snprintf(g_ret_small, sizeof(g_ret_small), "%llu", (unsigned long long)g_my_steam_id);
    return g_ret_small;
}

GM_EXPORT double __cdecl wuppo_steam_host_start(double host_port, double is_public, const char* host_name, const char* proto_ver) {
    if (wuppo_steam_is_ready() < 0.5) return 0.0;
    leave_session_internal();

    g_role = ROLE_HOST;
    g_host_port = (uint16_t)((int)host_port);
    g_lobby_public = (is_public >= 0.5) ? 1 : 0;
    g_online_count = 1;
    sanitize_pipe_newline(g_host_name, sizeof(g_host_name), (host_name && *host_name) ? host_name : "Wum");
    sanitize_pipe_newline(g_proto_ver, sizeof(g_proto_ver), (proto_ver && *proto_ver) ? proto_ver : "2");
    g_last_error[0] = '\0';

    void* mm = S.ctx_matchmaking;
    if (!mm) {
        g_host_state = HOST_STATE_FAILED;
        g_role = ROLE_IDLE;
        return 0.0;
    }
    int ltype = g_lobby_public ? k_ELobbyTypePublic : k_ELobbyTypeFriendsOnly;
    g_call_create_lobby = S.CreateLobby(mm, ltype, 4);
    if (g_call_create_lobby == 0) {
        snprintf(g_last_error, sizeof(g_last_error), "create_call_zero");
        g_host_state = HOST_STATE_FAILED;
        g_role = ROLE_IDLE;
        return 0.0;
    }
    g_host_state = HOST_STATE_CREATING;
    return 1.0;
}

GM_EXPORT double __cdecl wuppo_steam_get_host_state(void) {
    return (double)g_host_state;
}

GM_EXPORT double __cdecl wuppo_steam_host_update_meta(double online_count, double is_public, const char* host_name) {
    if (!g_steam_ok || g_role != ROLE_HOST) return 0.0;
    int new_cnt = (int)online_count;
    if (new_cnt < 1) new_cnt = 1;
    if (new_cnt > 4) new_cnt = 4;
    int new_pub = (is_public >= 0.5) ? 1 : 0;

    g_online_count = new_cnt;
    if (host_name && *host_name) {
        sanitize_pipe_newline(g_host_name, sizeof(g_host_name), host_name);
    }
    if (new_pub != g_lobby_public) {
        g_lobby_public = new_pub;
        if (g_current_lobby != 0) {
            void* mm = S.ctx_matchmaking;
            if (mm) {
                S.SetLobbyType(mm, g_current_lobby, g_lobby_public ? k_ELobbyTypePublic : k_ELobbyTypeFriendsOnly);
            }
        }
    }
    if (g_current_lobby != 0) {
        update_host_lobby_and_rp();
    }
    return 1.0;
}

GM_EXPORT const char* __cdecl wuppo_steam_get_lobby_id_str(void) {
    if (!g_steam_ok || g_current_lobby == 0) return "";
    snprintf(g_ret_small, sizeof(g_ret_small), "%llu", (unsigned long long)g_current_lobby);
    return g_ret_small;
}

GM_EXPORT const char* __cdecl wuppo_steam_get_join_link(void) {
    if (!g_steam_ok || g_current_lobby == 0) return "";
    uint64_t owner = g_my_steam_id;
    void* mm = S.ctx_matchmaking;
    if (mm) {
        uint64_t lo = S.GetLobbyOwner(mm, g_current_lobby);
        if (lo != 0) owner = lo;
    }
    snprintf(g_ret_small, sizeof(g_ret_small), "steam://joinlobby/%llu/%llu/%llu",
             (unsigned long long)WUPPO_APP_ID,
             (unsigned long long)g_current_lobby,
             (unsigned long long)owner);
    return g_ret_small;
}

GM_EXPORT double __cdecl wuppo_steam_open_invite_dialog(void) {
    if (wuppo_steam_is_ready() < 0.5 || g_current_lobby == 0) return 0.0;
    void* ut = S.ctx_utils;
    void* fr = S.ctx_friends;
    if (!ut || !fr) return 0.0;
    if (!S.IsOverlayEnabled(ut)) {
        return 2.0; /* Overlay disabled in Steam settings -> caller copies join link & shows toast */
    }
    S.ActivateGameOverlayInviteDialog(fr, g_current_lobby);
    return 1.0;
}

GM_EXPORT const char* __cdecl wuppo_steam_pop_invite(void) {
    if (wuppo_steam_is_ready() < 0.5 || g_pending_invite_lobby == 0) return "";
    uint64_t lob = g_pending_invite_lobby;
    uint64_t fr_id = g_pending_invite_friend;
    g_pending_invite_lobby = 0;
    g_pending_invite_friend = 0;

    char friend_name[96] = "";
    if (fr_id != 0) {
        void* fr = S.ctx_friends;
        if (fr) {
            const char* raw = S.GetFriendPersonaName(fr, fr_id);
            sanitize_pipe_newline(friend_name, sizeof(friend_name), raw);
        }
    }
    snprintf(g_ret_small, sizeof(g_ret_small), "%llu|%s", (unsigned long long)lob, friend_name);
    return g_ret_small;
}

GM_EXPORT double __cdecl wuppo_steam_join_start(const char* lobby_id_or_url) {
    if (wuppo_steam_is_ready() < 0.5) {
        snprintf(g_last_error, sizeof(g_last_error), "steam_offline");
        return 0.0;
    }
    uint64_t lob = parse_lobby_uint64(lobby_id_or_url);
    if (lob == 0) {
        snprintf(g_last_error, sizeof(g_last_error), "invalid_lobby_id");
        return 0.0;
    }

    leave_session_internal();
    g_last_error[0] = '\0';

    if (!bind_client_loopback_proxy()) {
        snprintf(g_last_error, sizeof(g_last_error), "proxy_bind_failed");
        g_join_state = JOIN_STATE_FAILED;
        return 0.0;
    }

    void* mm = S.ctx_matchmaking;
    if (!mm) {
        leave_session_internal();
        snprintf(g_last_error, sizeof(g_last_error), "no_matchmaking");
        g_join_state = JOIN_STATE_FAILED;
        return 0.0;
    }

    g_role = ROLE_CLIENT;
    g_joining_lobby_target = lob;
    g_join_state = JOIN_STATE_ENTERING;
    g_cli_nonce = (uint32_t)((GetTickCount() ^ (uint32_t)(lob & 0xFFFFFFFFULL)) | 1U);

    g_call_join_lobby = S.JoinLobby(mm, lob);
    if (g_call_join_lobby == 0) {
        leave_session_internal();
        snprintf(g_last_error, sizeof(g_last_error), "join_call_zero");
        g_join_state = JOIN_STATE_FAILED;
        return 0.0;
    }
    return 1.0;
}

GM_EXPORT double __cdecl wuppo_steam_get_join_state(void) {
    return (double)g_join_state;
}

GM_EXPORT double __cdecl wuppo_steam_get_client_proxy_port(void) {
    return (double)g_cli_proxy_port;
}

GM_EXPORT const char* __cdecl wuppo_steam_get_last_error(void) {
    return g_last_error;
}

GM_EXPORT double __cdecl wuppo_steam_search_lobbies(const char* proto_ver) {
    if (wuppo_steam_is_ready() < 0.5) return 0.0;
    void* mm = S.ctx_matchmaking;
    void* fr = S.ctx_friends;
    if (!mm) return 0.0;

    g_browser_count = 0;
    sanitize_pipe_newline(g_search_proto, sizeof(g_search_proto), (proto_ver && *proto_ver) ? proto_ver : "2");

    /* 1. Immediately discover friends currently playing Wuppo (AppID 400630) in a Lobby (includes Friends-Only lobbies!) */
    if (fr) {
        int fcnt = S.GetFriendCount(fr, k_EFriendFlagImmediate);
        for (int i = 0; i < fcnt && g_browser_count < MAX_BROWSER_LOBBIES; i++) {
            uint64_t fid = S.GetFriendByIndex(fr, i, k_EFriendFlagImmediate);
            if (fid == 0 || fid == g_my_steam_id) continue;
            FriendGameInfo_t fg;
            memset(&fg, 0, sizeof(fg));
            if (S.GetFriendGamePlayed(fr, fid, &fg)) {
                uint32_t app_part = (uint32_t)(fg.m_gameID & 0xFFFFFFULL);
                if (app_part == (uint32_t)WUPPO_APP_ID && fg.m_steamIDLobby != 0) {
                    add_browser_lobby_unique(fg.m_steamIDLobby, 1, fid);
                }
            }
        }
    }

    /* 2. Query global Public lobbies matching wuppo_coop_proto (Worldwide so VPN/accelerators never hide lobbies) */
    S.AddRequestLobbyListDistanceFilter(mm, k_ELobbyDistanceFilterWorldwide);
    S.AddRequestLobbyListStringFilter(mm, "wuppo_coop_proto", g_search_proto, k_ELobbyComparisonEqual);
    g_call_lobby_list = S.RequestLobbyList(mm);
    g_search_state = (g_call_lobby_list != 0) ? 1 : ((g_browser_count > 0) ? 2 : -1);
    return 1.0;
}

GM_EXPORT const char* __cdecl wuppo_steam_get_lobbies_str(void) {
    if (wuppo_steam_is_ready() < 0.5) return "failed";
    void* mm = S.ctx_matchmaking;
    void* fr = S.ctx_friends;
    if (!mm) return "failed";

    const char* hdr = "idle";
    if (g_search_state == 1) hdr = "searching";
    else if (g_search_state == 2) hdr = "done";
    else if (g_search_state < 0) hdr = "failed";

    int pos = snprintf(g_ret_lobbies, sizeof(g_ret_lobbies), "%s", hdr);
    if (pos < 0) pos = 0;

    for (int i = 0; i < g_browser_count; i++) {
        uint64_t lid = g_browser_list[i].lobby_id;
        if (lid == 0) continue;
        if (g_current_lobby != 0 && lid == g_current_lobby) continue;

        const char* pver = S.GetLobbyData(mm, lid, "wuppo_coop_proto");
        if (!pver) pver = "";
        if (pver[0] != '\0' && strcmp(pver, g_search_proto) != 0) {
            continue;
        }

        uint64_t owner_id = S.GetLobbyOwner(mm, lid);
        if (owner_id == 0) {
            const char* owner_str = S.GetLobbyData(mm, lid, "host_steam_id");
            if (owner_str && *owner_str) {
                owner_id = _strtoui64(owner_str, NULL, 10);
            }
        }

        int is_fr = g_browser_list[i].is_friend ? 1 : 0;
        if (g_my_steam_id != 0 && owner_id != 0 && owner_id == g_my_steam_id) {
            is_fr = 2; /* Same Steam account on another window (local dual-box) */
        } else if (!is_fr && fr && owner_id != 0 && owner_id != g_my_steam_id) {
            if (S.HasFriend(fr, owner_id, k_EFriendFlagImmediate)) {
                is_fr = 1;
            }
        }

        const char* hname_raw = S.GetLobbyData(mm, lid, "host_name");
        char hname[96] = "";
        if (hname_raw && *hname_raw) {
            sanitize_pipe_newline(hname, sizeof(hname), hname_raw);
        } else if (is_fr == 2 && fr) {
            sanitize_pipe_newline(hname, sizeof(hname), S.GetPersonaName(fr));
        } else if (fr && g_browser_list[i].friend_id != 0) {
            sanitize_pipe_newline(hname, sizeof(hname), S.GetFriendPersonaName(fr, g_browser_list[i].friend_id));
        } else if (fr && owner_id != 0) {
            sanitize_pipe_newline(hname, sizeof(hname), S.GetFriendPersonaName(fr, owner_id));
        }
        if (!hname[0]) {
            snprintf(hname, sizeof(hname), "Steam #%llu", (unsigned long long)(lid % 10000ULL));
        }

        int members = S.GetNumLobbyMembers(mm, lid);
        const char* slots_str = S.GetLobbyData(mm, lid, "slots_used");
        if (slots_str && *slots_str) {
            int su = atoi(slots_str);
            if (su > members) members = su;
        }
        if (members <= 0) members = 1;

        int max_m = S.GetLobbyMemberLimit(mm, lid);
        if (max_m <= 0 || max_m > 4) max_m = 4;

        int hport = 0;
        const char* port_str = S.GetLobbyData(mm, lid, "host_port");
        if (port_str && *port_str) {
            int parsed_p = atoi(port_str);
            if (parsed_p >= 1024 && parsed_p <= 65530) {
                hport = parsed_p;
            }
        }

        char row[240];
        int rlen = snprintf(row, sizeof(row), "\n%llu|%d|%d|%d|%s|%s|%d",
                            (unsigned long long)lid,
                            is_fr,
                            members,
                            max_m,
                            (*pver ? pver : g_search_proto),
                            hname,
                            hport);
        if (rlen > 0 && (size_t)(pos + rlen + 1) < sizeof(g_ret_lobbies)) {
            memcpy(g_ret_lobbies + pos, row, (size_t)rlen);
            pos += rlen;
            g_ret_lobbies[pos] = '\0';
        }
    }
    return g_ret_lobbies;
}

GM_EXPORT double __cdecl wuppo_steam_leave(void) {
    leave_session_internal();
    return 1.0;
}

GM_EXPORT double __cdecl wuppo_steam_poll(void) {
    if (!g_steam_ok) {
        if (wuppo_steam_is_ready() < 0.5) return 0.0;
    }

    void* mm = S.ctx_matchmaking;
    void* fr = S.ctx_friends;

    /* 1. Poll pending CreateLobby call result (k_iCallback = 513) */
    if (g_call_create_lobby != 0) {
        LobbyCreated_t res;
        memset(&res, 0, sizeof(res));
        uint8_t io_fail = 0;
        if (poll_api_call_result(g_call_create_lobby, &res, (int)sizeof(LobbyCreated_t), 12, k_iCallback_LobbyCreated, &io_fail)) {
            g_call_create_lobby = 0;
            if (!io_fail && res.m_eResult == k_EResultOK && res.m_ulSteamIDLobby != 0 && g_role == ROLE_HOST) {
                g_current_lobby = res.m_ulSteamIDLobby;
                g_host_state = HOST_STATE_READY;
                if (mm) S.SetLobbyJoinable(mm, g_current_lobby, 1);
                update_host_lobby_and_rp();
            } else {
                snprintf(g_last_error, sizeof(g_last_error), "create_failed_%d", io_fail ? -1 : (int)res.m_eResult);
                if (g_role == ROLE_HOST) {
                    g_host_state = HOST_STATE_FAILED;
                }
            }
        }
    }

    /* 2. Poll pending JoinLobby call result (k_iCallback = 504) */
    if (g_call_join_lobby != 0) {
        LobbyEnter_t res;
        memset(&res, 0, sizeof(res));
        uint8_t io_fail = 0;
        if (poll_api_call_result(g_call_join_lobby, &res, (int)sizeof(LobbyEnter_t), 20, k_iCallback_LobbyEnter, &io_fail)) {
            g_call_join_lobby = 0;
            if (!io_fail && res.m_EChatRoomEnterResponse == k_EChatRoomEnterResponseSuccess && res.m_ulSteamIDLobby != 0 && g_role == ROLE_CLIENT) {
                g_current_lobby = res.m_ulSteamIDLobby;
                uint64_t owner = mm ? S.GetLobbyOwner(mm, g_current_lobby) : 0;
                if (owner == 0) {
                    leave_session_internal();
                    snprintf(g_last_error, sizeof(g_last_error), "no_owner");
                    g_join_state = JOIN_STATE_FAILED;
                } else if (owner == g_my_steam_id) {
                    leave_session_internal();
                    snprintf(g_last_error, sizeof(g_last_error), "self_lobby");
                    g_join_state = JOIN_STATE_FAILED;
                } else {
                    g_host_steam_id = owner;
                    g_join_state = JOIN_STATE_READY;
                    void* net = S.ctx_networking;
                    if (net) {
                        S.AcceptP2PSessionWithUser(net, owner);
                        send_p2p_ctrl(owner, CTRL_CMD_CONNECT, g_cli_nonce);
                        g_cli_sent_connect = 1;
                    }
                    if (fr) {
                        char connect_buf[64];
                        snprintf(connect_buf, sizeof(connect_buf), "+connect_lobby %llu", (unsigned long long)g_current_lobby);
                        S.SetRichPresence(fr, "connect", connect_buf);
                        S.SetRichPresence(fr, "status", "Wuppo 在线联机中");
                    }
                }
            } else {
                uint32_t resp = res.m_EChatRoomEnterResponse;
                leave_session_internal();
                if (resp == 4) snprintf(g_last_error, sizeof(g_last_error), "lobby_full");
                else if (resp == 2) snprintf(g_last_error, sizeof(g_last_error), "lobby_not_found");
                else snprintf(g_last_error, sizeof(g_last_error), "enter_err_%u", (unsigned)resp);
                g_join_state = JOIN_STATE_FAILED;
            }
        }
    }

    /* 3. Poll pending RequestLobbyList call result (k_iCallback = 510) */
    if (g_call_lobby_list != 0) {
        LobbyMatchList_t res;
        memset(&res, 0, sizeof(res));
        uint8_t io_fail = 0;
        if (poll_api_call_result(g_call_lobby_list, &res, (int)sizeof(LobbyMatchList_t), 0, k_iCallback_LobbyMatchList, &io_fail)) {
            g_call_lobby_list = 0;
            if (!io_fail && mm) {
                int count = (int)res.m_nLobbiesMatching;
                if (count > 32) count = 32;
                for (int i = 0; i < count; i++) {
                    uint64_t lid = S.GetLobbyByIndex(mm, i);
                    if (lid != 0) add_browser_lobby_unique(lid, 0, 0);
                }
                g_search_state = 2;
            } else {
                g_search_state = (g_browser_count > 0) ? 2 : -1;
            }
        }
    }

    /* 4. Pump active loopback <-> Steam P2P bridge */
    if (g_role == ROLE_HOST) {
        pump_host_bridge();
    } else if (g_role == ROLE_CLIENT) {
        pump_client_bridge();
    } else {
        drain_all_p2p_queues();
    }

    return 1.0;
}

BOOL WINAPI DllMain(HINSTANCE hinstDLL, DWORD fdwReason, LPVOID lpvReserved) {
    (void)hinstDLL;
    if (fdwReason == DLL_PROCESS_DETACH && lpvReserved == NULL) {
        /* Dynamic FreeLibrary unload (not process termination): unregister safely */
        wuppo_steam_cleanup();
    }
    return TRUE;
}
