// Wuppo: Definitive Edition Online Co-op Mod — 10-Language Official Localization Module
// Supported vanilla global.language codes:
// 0 = ENG (English & default fallback)
// 1 = CHI / CHIwg (Simplified Chinese, UTR + happyfont.ttf)
// 2 = TRA (Traditional Chinese, UTR + takeoff2.ttf)
// 3 = JAP (Japanese, UTR + rounded-mgenplus-1c-regular.ttf)
// 4 = KOR (Korean, UTR + BMYEONSUNG_ttf.ttf)
// 5 = GER (German, sprFontMainWhite)
// 6 = PTBR (Brazilian Portuguese, sprFontMainWhite)
// 7 = POL (Polish, sprFontMainWhite)
// 8 = RUS (Russian, sprFontMainWhiteRussian — lacks ASCII '-', '[', ']', '|', '·', '<', '>')
// 9 = TUR (Turkish, sprFontMainWhite)

function scrCoopGetLangId()
{
    if (!variable_global_exists("language"))
    {
        return 0;
    }
    switch (string(global.language))
    {
        case "CHI":
        case "CHIwg":
            return 1;
        case "TRA":
            return 2;
        case "JAP":
            return 3;
        case "KOR":
            return 4;
        case "GER":
            return 5;
        case "PTBR":
            return 6;
        case "POL":
            return 7;
        case "RUS":
            return 8;
        case "TUR":
            return 9;
        default:
            return 0;
    }
}

function scrCoopSanitizeForFont(arg0)
{
    var s = string(arg0);
    if (scrUTR_available())
    {
        return s;
    }
    var lid = scrCoopGetLangId();
    s = string_replace_all(s, "->", ":");
    s = string_replace_all(s, "[", "(");
    s = string_replace_all(s, "]", ")");
    s = string_replace_all(s, "<", "(");
    s = string_replace_all(s, ">", ")");
    s = string_replace_all(s, "【", "(");
    s = string_replace_all(s, "】", ")");
    s = string_replace_all(s, "|", "/");
    s = string_replace_all(s, "_", "*");
    if (lid == 8)
    {
        s = string_replace_all(s, "·", "/");
        s = string_replace_all(s, "-", "—");
    }
    else
    {
        s = string_replace_all(s, "·", "-");
    }
    return s;
}

function scrCoopPick10(arg0, arg1, arg2, arg3, arg4, arg5, arg6, arg7, arg8, arg9)
{
    switch (scrCoopGetLangId())
    {
        case 1: return arg1;
        case 2: return arg2;
        case 3: return arg3;
        case 4: return arg4;
        case 5: return arg5;
        case 6: return arg6;
        case 7: return arg7;
        case 8: return arg8;
        case 9: return arg9;
        default: return arg0;
    }
}

function scrCoopTr(arg0)
{
    var k = string(arg0);
    switch (k)
    {
        // --- Entry & Headers ---
        case "menu_entry":
            return scrCoopPick10("Online Co-op", "在线联机", "線上聯機", "オンライン協力", "온라인 협동", "Online-Koop", "Co-op Online", "Kooperacja", "Онлайн кооп", "Çevrimiçi Co-op");
        case "panel_title":
            return scrCoopPick10("WUPPO ONLINE CO-OP", "WUPPO 在线联机", "WUPPO 線上聯機", "WUPPO オンライン協力", "WUPPO 온라인 협동", "WUPPO ONLINE-KOOP", "WUPPO CO-OP ONLINE", "WUPPO KOOPERACJA", "WUPPO ОНЛАЙН КООП", "WUPPO ÇEVRİMİÇİ CO-OP");
        case "steam_list_title":
            return scrCoopPick10("STEAM CO-OP LOBBIES", "STEAM 在线房间列表", "STEAM 線上房間列表", "STEAM 部屋一覧", "STEAM 온라인 방 목록", "STEAM-KOOP-RÄUME", "SALAS STEAM CO-OP", "POKOJE STEAM CO-OP", "КОМНАТЫ STEAM", "STEAM CO-OP ODALARI");
        case "status_ready":
            return scrCoopPick10("Ready", "就绪", "就緒", "準備完了", "준비 완료", "Bereit", "Pronto", "Gotowe", "Готово", "Hazır");
        case "badge_offline":
            return scrCoopPick10("OFFLINE", "未连接", "未連線", "未接続", "오프라인", "OFFLINE", "OFFLINE", "ROZŁĄCZONO", "НЕ В СЕТИ", "ÇEVRİMDIŞI");
        case "badge_joining":
            return scrCoopPick10("JOINING...", "连接中...", "連線中...", "参加中...", "참가 중...", "BEITRITT...", "ENTRANDO...", "DOŁĄCZANIE...", "ВХОД...", "KATILIYOR...");
        case "badge_connecting":
            return scrCoopPick10("CONNECTING", "连接中...", "連線中...", "接続中...", "연결 중...", "VERBINDEN...", "CONECTANDO", "ŁĄCZENIE...", "СВЯЗЬ...", "BAĞLANIYOR");
        case "loc_title":
            return scrCoopPick10("Title", "主菜单", "主選單", "タイトル", "타이틀", "Titel", "Título", "Menu", "Меню", "Menü");
        case "loc_me":
            return scrCoopPick10("Me", "我", "我", "自分", "나", "Ich", "Eu", "Ja", "Я", "Ben");
        case "loc_here":
            return scrCoopPick10("Here", "同房", "同房", "同室", "같은 방", "Hier", "Aqui", "Tutaj", "Здесь", "Burada");

        // --- Wum Tint Colors ---
        case "col_default":
            return scrCoopPick10("Default", "原版默认", "原版預設", "デフォルト", "기본값", "Standard", "Padrão", "Domyślny", "Стандарт", "Varsayılan");
        case "col_sky":
            return scrCoopPick10("Sky Blue", "天蓝", "天藍", "スカイブルー", "하늘색", "Himmelblau", "Azul Céu", "Błękitny", "Голубой", "Gök Mavisi");
        case "col_pink":
            return scrCoopPick10("Sakura Pink", "樱粉", "櫻粉", "サクラピンク", "벚꽃 핑크", "Kirschrosa", "Rosa Sakura", "Różowy", "Розовый", "Kiraz Pembesi");
        case "col_mint":
            return scrCoopPick10("Mint Green", "薄荷绿", "薄荷綠", "ミント", "민트 그린", "Mintgrün", "Verde Menta", "Miętowy", "Мятный", "Nane Yeşili");
        case "col_lemon":
            return scrCoopPick10("Lemon", "柠檬黄", "檸檬黃", "レモン", "레몬 옐로우", "Zitrone", "Amarelo", "Cytrynowy", "Лимонный", "Limon Sarısı");
        case "col_lavender":
            return scrCoopPick10("Lavender", "薰衣草紫", "薰衣草紫", "ラベンダー", "라벤더", "Lavendel", "Lavanda", "Lawendowy", "Лаванда", "Lavanta");
        case "col_coral":
            return scrCoopPick10("Coral", "珊瑚橙", "珊瑚橙", "コーラル", "코랄 오렌지", "Koralle", "Coral", "Koralowy", "Коралл", "Mercan");

        // --- Boss Scaling & Difficulty ---
        case "bscale_off":
            return scrCoopPick10("Off 1.0x", "关闭 1.0x", "關閉 1.0x", "オフ 1.0x", "끄기 1.0x", "Aus 1.0x", "Desl. 1.0x", "Wył. 1.0x", "Выкл 1.0x", "Kapalı 1.0x");
        case "bscale_auto":
            return scrCoopPick10("Auto +0.5x/P", "标准 每人+0.5x", "標準 每人+0.5x", "標準 +0.5x/人", "표준 인당+0.5x", "Auto +0.5x/S", "Padrão +0.5x", "Auto +0.5x", "Авто +0.5x", "Oto +0.5x");
        case "bscale_hard":
            return scrCoopPick10("Hard +1.0x/P", "高难 每人+1.0x", "高難 每人+1.0x", "高難度 +1.0x/人", "고난도 인당+1.0x", "Hart +1.0x/S", "Difícil +1.0x", "Trudny +1.0x", "Хард +1.0x", "Zor +1.0x");
        case "diff_easy":
            return scrCoopPick10("Easy", "简单", "簡單", "イージー", "쉬움", "Leicht", "Fácil", "Łatwy", "Лёгкий", "Kolay");
        case "diff_normal":
            return scrCoopPick10("Normal", "普通", "普通", "ノーマル", "보통", "Normal", "Normal", "Normalny", "Норма", "Normal");
        case "diff_hard":
            return scrCoopPick10("Hard", "困难", "困難", "ハード", "어려움", "Schwer", "Difícil", "Trudny", "Сложный", "Zor");
        case "diff_insane":
            return scrCoopPick10("Insane", "疯狂", "瘋狂", "インセイン", "광기", "Wahnsinn", "Insano", "Szalony", "Безумие", "Çılgın");
        case "hdr_diff_prefix":
            return scrCoopPick10(" - ", " · 难度:", " · 難度:", " · 難易度:", " · 난이도:", " - ", " - ", " - ", " / ", " - ");

        // --- F8 Main Panel Form & Buttons ---
        case "lbl_host_port":
            return scrCoopPick10("Host Port", "创建端口", "建立連接埠", "ホストポート", "호스트 포트", "Host-Port", "Porta Host", "Port Hosta", "Порт хоста", "Kurucu Port");
        case "btn_host":
            return scrCoopPick10("Host", "创建房间", "建立房間", "部屋作成", "방 만들기", "Erstellen", "Criar", "Stwórz", "Создать", "Oda Kur");
        case "btn_rehost":
            return scrCoopPick10("Re-Host", "重开房间", "重開房間", "再作成", "방 재생성", "Neustart", "Recriar", "Od nowa", "Заново", "Yeniden");
        case "lbl_steam_off":
            return scrCoopPick10("Steam Offline", "Steam 未登录", "Steam 未登入", "Steam 未接続", "Steam 오프라인", "Steam Offline", "Steam Offline", "Steam Offline", "Steam не в сети", "Steam Kapalı");
        case "btn_steam_list":
            return scrCoopPick10("Steam List", "搜 Steam 房", "搜 Steam 房", "部屋検索", "방 찾기", "Raumliste", "Salas", "Szukaj", "Список", "Odalar");
        case "lbl_mode_steam":
            return scrCoopPick10("Mode: Steam P2P", "联机方式: Steam 直连", "連線方式: Steam 直連", "接続: Steam P2P", "방식: Steam P2P", "Modus: Steam P2P", "Modo: Steam P2P", "Tryb: Steam P2P", "Режим: Steam P2P", "Mod: Steam P2P");
        case "lbl_mode_ip":
            return scrCoopPick10("Mode: Direct IP", "联机方式: IP 直连", "連線方式: IP 直連", "接続: IP 直接", "방식: IP 직결", "Modus: Direkt-IP", "Modo: IP Direto", "Tryb: Adres IP", "Режим: Прямой IP", "Mod: Doğrudan IP");
        case "btn_invite":
            return scrCoopPick10("Invite", "邀请好友", "邀請好友", "招待", "친구 초대", "Einladen", "Convidar", "Zaproś", "Пригл.", "Davet Et");
        case "lbl_steam_perm":
            return scrCoopPick10("Steam Room", "Steam 权限", "Steam 權限", "公開設定", "Steam 공개", "Steam-Raum", "Sala Steam", "Pokój Steam", "Доступ Steam", "Steam Odası");
        case "vis_public":
            return scrCoopPick10("Public", "公开大厅", "公開大廳", "公開", "전체 공개", "Öffentlich", "Pública", "Publiczny", "Открытый", "Herkese Açık");
        case "vis_friends":
            return scrCoopPick10("Friends Only", "仅好友", "僅限好友", "フレンドのみ", "친구 전용", "Nur Freunde", "Só Amigos", "Znajomi", "Друзья", "Sadece Arkadaş");
        case "vis_friends_short":
            return scrCoopPick10("Friends", "仅好友", "僅好友", "フレンド", "친구", "Freunde", "Amigos", "Znajomi", "Друзья", "Arkadaşlar");
        case "lbl_ip_port":
            return scrCoopPick10("IP:Port", "直连地址", "直連位址", "接続先IP", "직접 연결", "IP:Port", "IP:Porta", "IP:Port", "IP:Порт", "IP:Port");
        case "btn_join":
            return scrCoopPick10("Join", "加入房间", "加入房間", "参加する", "참가하기", "Beitreten", "Entrar", "Dołącz", "Войти", "Katıl");
        case "btn_join_short":
            return scrCoopPick10("Join", "加入", "加入", "参加", "참가", "Beitr.", "Entrar", "Dołącz", "Войти", "Katıl");
        case "lbl_nickname":
            return scrCoopPick10("Nickname", "玩家昵称", "玩家暱稱", "プレイヤー名", "플레이어 이름", "Spielername", "Apelido", "Pseudonim", "Имя игрока", "Takma Ad");
        case "lbl_tint":
            return scrCoopPick10("Wum Tint Color", "角色外观颜色", "角色外觀顏色", "ウムのカラー", "우무 색상", "Wum-Farbe", "Cor do Wum", "Kolor Wuma", "Цвет Вума", "Wum Rengi");
        case "lbl_boss_scale":
            return scrCoopPick10("Boss HP Scaling", "Boss 血量倍率", "Boss 血量倍率", "ボスHP倍率", "보스 체력 배율", "Boss-KP-Skala", "HP dos Chefes", "HP Bossów", "ОЗ боссов", "Boss Can Çarpanı");
        case "btn_disconnect":
            return scrCoopPick10("Disconnect", "断开连接", "中斷連線", "切断する", "연결 끊기", "Trennen", "Desconectar", "Rozłącz", "Отключиться", "Bağlantıyı Kes");
        case "btn_back_game":
            return scrCoopPick10("Back", "返回游戏", "返回遊戲", "ゲームに戻る", "돌아가기", "Zurück", "Voltar", "Wróć", "Назад", "Geri Dön");
        case "hint_f8":
            return scrCoopPick10("Press F8 to toggle", "按 F8 开关面板", "按 F8 開關面板", "F8キーで開閉", "F8 키로 패널 열기/닫기", "F8 zum Ein-/Ausblenden", "Pressione F8 p/ abrir/fechar", "F8 przełącza panel", "F8 — открыть/закрыть меню", "Açmak/kapatmak için F8");

        // --- Steam Lobby Sub-Page ---
        case "st_searching":
            return scrCoopPick10("SEARCHING...", "搜索中...", "搜尋中...", "検索中...", "검색 중...", "SUCHE...", "BUSCANDO...", "SZUKANIE...", "ПОИСК...", "ARANIYOR...");
        case "st_failed":
            return scrCoopPick10("FAILED", "搜索失败", "搜尋失敗", "検索失敗", "검색 실패", "FEHLER", "FALHOU", "BŁĄD", "ОШИБКА", "BAŞARISIZ");
        case "st_searching_body":
            return scrCoopPick10("Searching...", "正在搜索房间...", "正在搜尋房間...", "部屋を検索しています...", "방을 검색하는 중...", "Suche Räume...", "Buscando salas...", "Szukanie pokoi...", "Поиск комнат...", "Odalar aranıyor...");
        case "st_empty_hint":
            return scrCoopPick10("Click Refresh below or ask Host to Invite you", "可点下方【刷新列表】或让房主直接邀请你", "可點下方【重新整理】或請房主直接邀請你", "下の「更新」を押すかホストから招待を受けてください", "아래 새로고침을 누르거나 호스트에게 초대를 요청하세요", "Unten Aktualisieren klicken oder Einladung anfordern", "Clique em Atualizar ou peça um convite ao Host", "Kliknij Odśwież poniżej lub poproś hosta o zaproszenie", "Нажмите Обновить ниже или попросите приглашение", "Aşağıdan Yenile'ye basın veya davet isteyin");
        case "tag_public":
            return scrCoopPick10("(Public) ", "【公开】", "【公開】", "【公開】", "(공개) ", "(Öff.) ", "(Públ.) ", "(Publ.) ", "(Откр.) ", "(Açık) ");
        case "tag_local":
            return scrCoopPick10("(Local) ", "【本机】", "【本機】", "【ローカル】", "(로컬) ", "(Lokal) ", "(Local) ", "(Lokal) ", "(Локал.) ", "(Yerel) ");
        case "tag_friend":
            return scrCoopPick10("(Friend) ", "【好友】", "【好友】", "【フレンド】", "(친구) ", "(Freund) ", "(Amigo) ", "(Znaj.) ", "(Друг) ", "(Arkadaş) ");
        case "btn_refresh":
            return scrCoopPick10("Refresh", "刷新列表", "重新整理", "リスト更新", "새로고침", "Aktualisieren", "Atualizar", "Odśwież", "Обновить", "Yenile");
        case "btn_back_page":
            return scrCoopPick10("Back", "返回上页", "返回上頁", "戻る", "뒤로", "Zurück", "Voltar", "Wstecz", "Назад", "Geri");
        case "hint_esc_scroll":
            return scrCoopPick10("Scroll wheel / Arrows - Press ESC to go back", "滚轮 / 方向键翻页 · 按 ESC 返回上一页", "滾輪 / 方向鍵翻頁 · 按 ESC 返回上一頁", "ホイール/矢印でスクロール · ESCで戻る", "마우스 휠/방향키 스크롤 · ESC로 뒤로", "Mausrad / Pfeile - ESC zum Zurückkehren", "Roda do mouse / Setas - ESC para voltar", "Rolka / Strzałki - ESC aby wrócić", "Колесо / Стрелки — ESC чтобы вернуться", "Tekerlek / Oklar - Geri dönmek için ESC");
        case "hint_esc_back":
            return scrCoopPick10("Press ESC to go back", "按 ESC 返回上一页", "按 ESC 返回上一頁", "ESCキーで戻る", "ESC 키를 눌러 뒤로", "ESC zum Zurückkehren", "Pressione ESC para voltar", "Naciśnij ESC aby wrócić", "Нажмите ESC чтобы вернуться", "Geri dönmek için ESC");

        // --- Esc HUD & Boss Prereq Banner ---
        case "hud_auth":
            return scrCoopPick10("/Auth", "·控怪", "·控怪", "·ホスト権", "·제어", "/Auth", "/Host", "/Auth", "/Хост", "/Yetki");
        case "hud_sync":
            return scrCoopPick10("/Sync", "·同步", "·同步", "·同期", "·동기화", "/Sync", "/Sinc", "/Sync", "/Синхр", "/Senk");
        case "hud_connecting":
            return scrCoopPick10("Connecting...", "正在连接房主...", "正在連線至房主...", "ホストに接続中...", "호스트에 연결 중...", "Verbinde...", "Conectando...", "Łączenie...", "Подключение...", "Bağlanıyor...");
        case "hud_phase_prereq":
            return scrCoopPick10("Teammate is in a Boss fight (Story prerequisite not met)", "队友正在进行 Boss 战（你尚未触发前置剧情）", "隊友正在進行 Boss 戰（你尚未觸發前置劇情）", "味方がボス戦中です（前提ストーリー未達成）", "팀원이 보스전 진행 중입니다 (선행 스토리 미달성)", "Teammitglied im Bosskampf (Story-Bedingung fehlt)", "Aliado em luta de Chefe (pré-requisito pendente)", "Sojusznik walczy z Bossem (brak postępu fabuły)", "Союзник в бою с боссом (сюжет ещё не открыт)", "Takım arkadaşı Boss savaşında (hikaye şartı eksik)");

        // --- Network / Steam Status & Toasts ---
        case "msg_steam_offline":
            return scrCoopPick10("Steam is offline", "未检测到 Steam 登录", "未偵測到 Steam 登入", "Steamがオフラインです", "Steam 로그인을 찾을 수 없습니다", "Steam ist offline", "Steam está offline", "Steam jest offline", "Steam не в сети", "Steam çevrimdışı");
        case "msg_scale_locked":
            return scrCoopPick10("Locked while in a room", "仅限建房前修改倍率", "僅限開房前修改倍率", "部屋作成前のみ変更可能", "방 생성 전에만 변경 가능", "Nur vor Raumstart änderbar", "Bloqueado dentro da sala", "Zablokowane w pokoju", "Меняется только до создания", "Odadayken değiştirilemez");
        case "msg_disconnected":
            return scrCoopPick10("Disconnected", "已断开连接", "已中斷連線", "切断しました", "연결이 해제되었습니다", "Verbindung getrennt", "Desconectado", "Rozłączono", "Отключено", "Bağlantı kesildi");
        case "msg_self_lobby":
            return scrCoopPick10("Cannot join own Steam lobby (use 127.0.0.1)", "不能加入同账号 Steam 房，本机双开请用 IP 直连", "無法加入同帳號 Steam 房，本機雙開請用 IP 直連", "同一Steamアカウントの部屋には参加できません(127.0.0.1を使用)", "같은 Steam 계정 방에는 참가할 수 없습니다 (127.0.0.1 사용)", "Eigener Steam-Raum (nutze 127.0.0.1 lokal)", "Não pode entrar na própria sala Steam (use 127.0.0.1)", "Nie można dołączyć do własnego lobby (użyj 127.0.0.1)", "Нельзя войти в своё лобби Steam (исп. 127.0.0.1)", "Kendi Steam odanıza giremezsiniz (127.0.0.1 kullanın)");
        case "msg_lobby_full":
            return scrCoopPick10("Lobby is full (4/4)", "房间人数已满 4/4", "房間人數已滿 4/4", "部屋が満員です (4/4)", "방 인원이 가득 찼습니다 (4/4)", "Raum ist voll (4/4)", "Sala cheia (4/4)", "Pokój jest pełny (4/4)", "Комната полна (4/4)", "Oda dolu (4/4)");
        case "msg_lobby_not_found":
            return scrCoopPick10("Lobby closed or not found", "房间已关闭或不存在", "房間已關閉或不存在", "部屋が閉じられたか見つかりません", "방이 닫혔거나 존재하지 않습니다", "Raum geschlossen oder nicht gefunden", "Sala fechada ou não encontrada", "Pokój zamknięty lub nie istnieje", "Комната закрыта или не найдена", "Oda kapandı veya bulunamadı");
        case "msg_invalid_lobby":
            return scrCoopPick10("Invalid Lobby ID or link", "无效的房间号或邀请链接", "無效的房間號或邀請連結", "無効な部屋IDまたは招待リンク", "유효하지 않은 방 ID 또는 링크", "Ungültige Raum-ID oder Link", "ID da sala ou link inválido", "Nieprawidłowe ID pokoju", "Неверный ID комнаты или ссылка", "Geçersiz Oda ID veya bağlantı");
        case "msg_join_failed":
            return scrCoopPick10("Failed to join lobby", "加入房间失败", "加入房間失敗", "部屋への参加に失敗しました", "방 참가 실패", "Beitritt fehlgeschlagen", "Falha ao entrar na sala", "Nie udało się dołączyć", "Не удалось войти в комнату", "Odaya katılma başarısız");
        case "msg_direct_mode_rehost":
            return scrCoopPick10("Direct IP mode - Click Re-Host to retry Steam Lobby", "当前为端口直连，点【重开房间】可重试 Steam 建房", "目前為連接埠直連，點【重開房間】可重試 Steam 開房", "現在IP直結モードです。「再作成」でSteam部屋を再試行", "현재 IP 직결 모드입니다. 방 재생성으로 Steam 재시도", "Direkt-IP aktiv - Neustart für Steam-Raum", "Modo IP Direto - Clique Recriar p/ Sala Steam", "Tryb IP - kliknij Od nowa dla pokoju Steam", "Режим IP — нажмите Заново для лобби Steam", "Doğrudan IP modu - Steam için Yeniden'e basın");
        case "msg_lobby_creating":
            return scrCoopPick10("Lobby creating, please wait", "房间创建中，请稍候", "房間建立中，請稍候", "部屋を作成中です...", "방 생성 중입니다. 잠시만 기다려 주세요", "Raum wird erstellt, bitte warten", "Criando sala, aguarde", "Tworzenie pokoju, czekaj", "Создание комнаты, подождите", "Oda kuruluyor, lütfen bekleyin");
        case "msg_invite_opened":
            return scrCoopPick10("Steam Invite opened", "已打开 Steam 好友邀请", "已開啟 Steam 好友邀請", "Steam招待画面を開きました", "Steam 친구 초대 창을 열었습니다", "Steam-Einladung geöffnet", "Convite Steam aberto", "Otwarto zaproszenie Steam", "Окно приглашения Steam открыто", "Steam davet penceresi açıldı");
        case "msg_overlay_copied":
            return scrCoopPick10("Overlay disabled - Join link copied", "Steam 覆盖未开启，已复制进房链接", "Steam 介面未開啟，已複製進房連結", "オーバーレイ無効のため参加リンクをコピーしました", "오버레이 비활성 상태 - 참가 링크 복사됨", "Overlay aus - Beitrittslink kopiert", "Overlay desativado - Link copiado", "Nakładka wył. - skopiowano link", "Оверлей выкл. — ссылка скопирована", "Arayüz kapalı - Katılma linki kopyalandı");
        case "msg_link_copied":
            return scrCoopPick10("Copied Steam join link", "已复制进房链接", "已複製進房連結", "参加リンクをコピーしました", "참가 링크를 복사했습니다", "Steam-Link kopiert", "Link da sala copiado", "Skopiowano link Steam", "Ссылка на вход скопирована", "Steam katılma linki kopyalandı");
        case "msg_lobby_ready_toast":
            return scrCoopPick10("Lobby Ready", "房间已创建", "房間已建立", "部屋を作成しました", "방이 생성되었습니다", "Raum bereit", "Sala criada", "Pokój gotowy", "Комната создана", "Oda hazır");
        case "msg_already_in_this_lobby":
            return scrCoopPick10("Already in this Steam lobby", "你当前已在该 Steam 房间中", "你目前已在該 Steam 房間中", "既にこのSteam部屋に参加しています", "이미 해당 Steam 방에 참가 중입니다", "Bereits in diesem Steam-Raum", "Você já está nesta sala Steam", "Już jesteś w tym pokoju Steam", "Вы уже в этой комнате Steam", "Zaten bu Steam odasındasınız");
        case "msg_already_in_room":
            return scrCoopPick10("Already in a co-op room - Disconnect first", "当前已在联机房间中，请先断开连接再接受新邀请", "目前已在連線房間中，請先中斷連線再接受新邀請", "参加中の部屋を切断してから新しい招待を受けてください", "이미 협동 방에 있습니다. 먼저 연결을 끊어주세요", "Bereits im Raum - Bitte zuerst trennen", "Já está em uma sala - Desconecte primeiro", "Już jesteś w pokoju - najpierw się rozłącz", "Вы уже в комнате — сперва отключитесь", "Zaten bir odadasınız - Önce bağlantıyı kesin");
        case "msg_steam_join_timeout":
            return scrCoopPick10("Joining Steam lobby timed out", "加入 Steam 大厅超时，请重试", "加入 Steam 大廳逾時，請重試", "Steam部屋への参加がタイムアウトしました", "Steam 방 참가 시간이 초과되었습니다", "Zeitüberschreitung beim Steam-Beitritt", "Tempo esgotado ao entrar na sala Steam", "Przekroczono czas dołączania Steam", "Время входа в лобби Steam истекло", "Steam odasına katılma zaman aşımı");
        case "msg_steam_not_ready":
            return scrCoopPick10("Steam not ready! Cannot join Steam lobby.", "Steam 未就绪或未登录，无法通过 Steam 加入房间!", "Steam 未就緒或未登入，無法透過 Steam 加入房間!", "Steam未接続のためSteam部屋に参加できません!", "Steam이 준비되지 않아 방에 참가할 수 없습니다!", "Steam nicht bereit! Beitritt nicht möglich.", "Steam não está pronto! Impossível entrar.", "Steam niegotowy! Nie można dołączyć.", "Steam не готов! Вход невозможен.", "Steam hazır değil! Odaya girilemiyor.");
        case "msg_socket_fail":
            return scrCoopPick10("Failed to create TCP socket!", "创建客户端套接字失败!", "建立客戶端 Socket 失敗!", "TCPソケットの作成に失敗しました!", "클라이언트 소켓 생성 실패!", "TCP-Socket fehlgeschlagen!", "Falha ao criar soquete TCP!", "Błąd tworzenia gniazda TCP!", "Ошибка создания TCP сокета!", "TCP soketi oluşturulamadı!");
        case "msg_lost_host":
            return scrCoopPick10("Lost connection to Host", "与房主连接已断开", "與房主的連線已中斷", "ホストとの接続が切断されました", "호스트와의 연결이 끊어졌습니다", "Verbindung zum Host verloren", "Conexão com o Host perdida", "Utracono połączenie z hostem", "Потеряна связь с хостом", "Kurucu ile bağlantı koptu");
        case "msg_tcp_handshaking":
            return scrCoopPick10("TCP connected, handshaking...", "TCP 已连通, 正在握手...", "TCP 已連通, 正在交握...", "TCP接続完了、ハンドシェイク中...", "TCP 연결됨, 핸드셰이크 중...", "TCP verbunden, Handshake...", "TCP conectado, sincronizando...", "Połączono TCP, uzgadnianie...", "TCP подключён, рукопожатие...", "TCP bağlandı, eşleşiliyor...");
        case "msg_room_full_4":
            return scrCoopPick10("Room is full (Max 4)!", "房间已满 (最多 4 人)!", "房間已滿 (最多 4 人)!", "部屋が満員です (最大4人)!", "방이 가득 찼습니다 (최대 4명)!", "Raum ist voll (Max. 4)!", "A sala está cheia (Máx. 4)!", "Pokój jest pełny (Maks. 4)!", "Комната полна (макс. 4)!", "Oda dolu (Maks. 4 kişi)!");
        case "msg_proto_mismatch_kick":
            return scrCoopPick10("Protocol mismatch! Please update MOD to match Host.", "联机协议版本不匹配，请与房主更新至同一版 MOD!", "聯機協定版本不符，請與房主更新至同一版 MOD!", "通信プロトコル不一致! ホストと同じMODに更新してください", "프로토콜 버전 불일치! 호스트와 같은 버전으로 업데이트하세요", "Protokoll-Konflikt! Bitte MOD aktualisieren.", "Versão incompatível! Atualize o MOD igual ao Host.", "Niezgodna wersja MOD! Zaktualizuj MOD.", "Версии MOD не совпадают! Обновите MOD.", "Protokol uyumsuz! MOD sürümünü eşitleyin.");
        case "msg_host_closed":
            return scrCoopPick10("Host closed the room", "房主已关闭房间", "房主已關閉房間", "ホストが部屋を閉じました", "호스트가 방을 닫았습니다", "Host hat den Raum geschlossen", "O Host fechou a sala", "Host zamknął pokój", "Хост закрыл комнату", "Kurucu odayı kapattı");
        case "msg_p2p_timeout":
            return scrCoopPick10("Steam P2P handshake timeout!", "Steam P2P 握手超时，请确认房主仍在房间内", "Steam P2P 交握逾時，請確認房主仍在房間內", "Steam P2P接続タイムアウト! ホスト在室を確認してください", "Steam P2P 핸드셰이크 시간 초과!", "Steam-P2P-Zeitüberschreitung!", "Tempo esgotado no Steam P2P!", "Limit czasu połączenia Steam P2P!", "Таймаут подключения Steam P2P!", "Steam P2P bağlantı zaman aşımı!");
        case "msg_direct_timeout":
            return scrCoopPick10("Connect timeout! Check IP:Port & firewall", "直连超时, 请检查房主 IP:Port 与防火墙", "直連逾時, 請檢查房主 IP:Port 與防火牆", "接続タイムアウト! IP:Portとファイアウォールを確認", "연결 시간 초과! IP:Port 및 방화벽을 확인하세요", "Zeitüberschreitung! IP:Port & Firewall prüfen", "Tempo esgotado! Verifique IP:Porta e firewall", "Limit czasu! Sprawdź IP:Port i zaporę", "Таймаут! Проверьте IP:Порт и брандмауэр", "Zaman aşımı! IP:Port ve güvenlik duvarını kontrol edin");
        case "msg_hb_timeout_18s":
            return scrCoopPick10("Connection to Host timed out (18s)", "与房主连接超时 (18s 无响应)", "與房主連線逾時 (18s 無回應)", "ホストとの通信がタイムアウトしました (18秒)", "호스트 응답 시간 초과 (18초)", "Host antwortet nicht (18s Timeout)", "Conexão com o Host expirou (18s)", "Brak odpowiedzi hosta (18s)", "Потеряна связь с хостом (таймаут 18с)", "Kurucu bağlantısı zaman aşımı (18sn)");

        // --- Parameterized Templates ({0}, {1}) ---
        case "p_host_badge":
            return scrCoopPick10("HOST P1 {0}/4", "房主 P1 {0}/4", "房主 P1 {0}/4", "ホスト P1 {0}/4", "호스트 P1 {0}/4", "HOST P1 {0}/4", "HOST P1 {0}/4", "HOST P1 {0}/4", "ХОСТ P1 {0}/4", "KURUCU P1 {0}/4");
        case "p_client_badge":
            return scrCoopPick10("CLIENT P{0}", "客机 P{0}", "客機 P{0}", "ゲスト P{0}", "클라이언트 P{0}", "GAST P{0}", "CLIENTE P{0}", "GRACZ P{0}", "ИГРОК P{0}", "OYUNCU P{0}");
        case "p_found_lobbies":
            return scrCoopPick10("{0} FOUND{1}", "找到 {0} 个房间{1}", "找到 {0} 個房間{1}", "{0} 件検出{1}", "{0}개 발견{1}", "{0} GEFUNDEN{1}", "{0} SALAS{1}", "ZNALEZIONO {0}{1}", "НАЙДЕНО: {0}{1}", "{0} ODA{1}");
        case "p_lobby_perm":
            return scrCoopPick10("Lobby: {0}", "房间权限: {0}", "房間權限: {0}", "公開設定: {0}", "방 권한: {0}", "Raum: {0}", "Sala: {0}", "Pokój: {0}", "Доступ: {0}", "Oda: {0}");
        case "p_proto_pair":
            return scrCoopPick10("Protocol mismatch v{0} / v{1}", "协议版本不匹配 v{0} / v{1}", "協定版本不符 v{0} / v{1}", "プロトコル不一致 v{0} / v{1}", "프로토콜 불일치 v{0} / v{1}", "Protokoll-Konflikt v{0} / v{1}", "Protocolo incompatível v{0} / v{1}", "Niezgodny protokół v{0} / v{1}", "Разные версии протокола v{0} / v{1}", "Protokol uyumsuz v{0} / v{1}");
        case "p_loopback_ok":
            return scrCoopPick10("Connected via 127.0.0.1:{0}", "已通过本机回环直连端口 {0}", "已透過本機迴路直連連接埠 {0}", "ローカル 127.0.0.1:{0} で接続しました", "로컬 루프백 포트 {0} 연결됨", "Lokal verbunden über 127.0.0.1:{0}", "Conectado via 127.0.0.1:{0}", "Połączono lokalnie 127.0.0.1:{0}", "Подключено локально 127.0.0.1:{0}", "127.0.0.1:{0} üzerinden bağlandı");
        case "p_join_fail_err":
            return scrCoopPick10("Join failed: {0}", "加入房间失败: {0}", "加入房間失敗: {0}", "参加失敗: {0}", "참가 실패: {0}", "Beitrittsfehler: {0}", "Falha ao entrar: {0}", "Błąd dołączania: {0}", "Ошибка входа: {0}", "Katılma hatası: {0}");
        case "p_lobby_ready_port_vis":
            return scrCoopPick10("Lobby Ready :{0} - {1}", "房间已创建 · 端口 {0} · {1}", "房間已建立 · 連接埠 {0} · {1}", "部屋作成完了 :{0} · {1}", "방 생성됨 · 포트 {0} · {1}", "Raum bereit :{0} - {1}", "Sala pronta :{0} - {1}", "Pokój gotowy :{0} - {1}", "Комната :{0} — {1}", "Oda hazır :{0} - {1}");
        case "p_lobby_ready_port":
            return scrCoopPick10("Lobby Ready - Port {0}", "房间已创建 · 自动切换至端口 {0}", "房間已建立 · 自動切換至連接埠 {0}", "部屋作成完了 · ポート {0}", "방 생성됨 · 포트 {0}", "Raum bereit - Port {0}", "Sala pronta - Porta {0}", "Pokój gotowy - Port {0}", "Комната создана — порт {0}", "Oda hazır - Port {0}");
        case "p_steam_fb_port":
            return scrCoopPick10("Steam Lobby failed, fallback to :{0} direct", "Steam 建房超时，已降级为端口 {0} 直连", "Steam 開房逾時，已降級為連接埠 {0} 直連", "Steam作成失敗、ポート {0} 直結に切替", "Steam 방 생성 실패, 포트 {0} 직결로 전환", "Steam-Raum fehlgeschlagen, Direkt-Port :{0}", "Falha no Steam, usando porta direta :{0}", "Błąd Steam, przełączono na port :{0}", "Сбой Steam, переход на прямой порт :{0}", "Steam başarısız, doğrudan port :{0}");
        case "p_ports_busy":
            return scrCoopPick10("Host failed: ports {0}-{1} busy", "创建失败: 端口 {0}-{1} 均被占用", "建立失敗: 連接埠 {0}-{1} 均被佔用", "作成失敗: ポート {0}-{1} 使用中", "생성 실패: 포트 {0}-{1} 사용 중", "Fehler: Ports {0}-{1} belegt", "Falha: portas {0}-{1} ocupadas", "Błąd: porty {0}-{1} zajęte", "Ошибка: порты {0}—{1} заняты", "Hata: port {0}-{1} kullanımda");
        case "p_port_shift_creating":
            return scrCoopPick10("Port {0} busy, using :{1} - Creating Lobby...", "端口 {0} 被占用，已切换至 {1} · 正在创建房间...", "連接埠 {0} 被佔用，已切換至 {1} · 正在建立房間...", "ポート {0} 使用中、{1} で部屋作成中...", "포트 {0} 사용 중, {1} 방 생성 중...", "Port {0} belegt, nutze :{1} - Erstelle...", "Porta {0} ocupada, usando :{1} - Criando...", "Port {0} zajęty, użyto :{1} - Tworzenie...", "Порт {0} занят, выбран :{1} — создание...", "Port {0} dolu, :{1} seçildi - Kuruluyor...");
        case "p_port_shifted":
            return scrCoopPick10("Auto-switched to port {0}", "端口被占用，已自动切换至 {0}", "連接埠被佔用，已自動切換至 {0}", "空きポート {0} に自動切替しました", "포트 사용 중 - {0}번으로 자동 변경", "Automatisch auf Port {0} gewechselt", "Alternado para a porta {0}", "Przełączono na port {0}", "Автопереход на порт {0}", "Otomatik port {0} seçildi");
        case "p_creating_lobby":
            return scrCoopPick10("Creating Lobby...", "正在创建房间...", "正在建立房間...", "部屋を作成中...", "방 생성 중...", "Erstelle Raum...", "Criando sala...", "Tworzenie pokoju...", "Создание комнаты...", "Oda kuruluyor...");
        case "p_hosting_on":
            return scrCoopPick10("Hosting on :{0}", "房间已创建 · 端口 {0}", "房間已建立 · 連接埠 {0}", "部屋作成完了 · ポート {0}", "호스팅 중 · 포트 {0}", "Raum aktiv auf :{0}", "Hospedando em :{0}", "Hostowanie na :{0}", "Комната открыта :{0}", "Oda aktif :{0}");
        case "p_joining_steam":
            return scrCoopPick10("Joining {0}'s Steam lobby...", "正在加入 {0} 的 Steam 房间...", "正在加入 {0} 的 Steam 房間...", "{0} のSteam部屋に参加中...", "{0}님의 Steam 방 참가 중...", "Trete {0}s Steam-Raum bei...", "Entrando na sala Steam de {0}...", "Dołączanie do pokoju {0}...", "Вход в комнату Steam ({0})...", "{0} Steam odasına giriliyor...");
        case "p_bad_ip":
            return scrCoopPick10("Invalid IP address: {0}", "IP 地址格式错误: {0}", "IP 位址格式錯誤: {0}", "無効なIPアドレス: {0}", "잘못된 IP 주소 형식: {0}", "Ungültige IP-Adresse: {0}", "Endereço IP inválido: {0}", "Błędny adres IP: {0}", "Неверный формат IP: {0}", "Geçersiz IP adresi: {0}");
        case "p_connecting_to":
            return scrCoopPick10("Connecting to {0}...", "正在连接 {0}...", "正在連線至 {0}...", "{0} に接続中...", "{0}에 연결 중...", "Verbinde mit {0}...", "Conectando a {0}...", "Łączenie z {0}...", "Подключение к {0}...", "{0} adresine bağlanılıyor...");
        case "p_connect_err":
            return scrCoopPick10("Connect error: {0}", "无法发起连接: {0}", "無法發起連線: {0}", "接続エラー: {0}", "연결 시작 실패: {0}", "Verbindungsfehler: {0}", "Erro ao conectar: {0}", "Błąd połączenia: {0}", "Ошибка подключения: {0}", "Bağlantı hatası: {0}");
        case "p_handshaking_p":
            return scrCoopPick10("Player P{0} handshaking...", "玩家 P{0} 正在握手...", "玩家 P{0} 正在交握...", "プレイヤー P{0} 接続処理中...", "플레이어 P{0} 핸드셰이크 중...", "Spieler P{0} verbindet...", "Jogador P{0} conectando...", "Gracz P{0} łączy się...", "Игрок P{0} подключается...", "Oyuncu P{0} bağlanıyor...");
        case "p_peer_left_cnt":
            return scrCoopPick10("{0} left ({1}/4)", "{0} 已离开房间 ({1}/4)", "{0} 已離開房間 ({1}/4)", "{0} が退出しました ({1}/4)", "{0}님이 퇴장했습니다 ({1}/4)", "{0} hat verlassen ({1}/4)", "{0} saiu ({1}/4)", "{0} opuścił pokój ({1}/4)", "{0} вышел ({1}/4)", "{0} ayrıldı ({1}/4)");
        case "p_conn_refused":
            return scrCoopPick10("Connection refused ({0})", "连接超时或被拒绝 ({0})", "連線逾時或被拒絕 ({0})", "接続タイムアウトまたは拒否 ({0})", "연결 시간 초과 또는 거부됨 ({0})", "Verbindung abgelehnt ({0})", "Conexão recusada ({0})", "Odrzucono połączenie ({0})", "Отказ или таймаут ({0})", "Bağlantı reddedildi ({0})");
        case "p_reject_proto":
            return scrCoopPick10("Rejected mismatched client (proto v{0} != v{1})", "已拒绝旧版/不兼容客户端连接 (协议 v{0} != v{1})", "已拒絕不相容客戶端連線 (協定 v{0} != v{1})", "非互換クライアントを拒否 (v{0} != v{1})", "호환되지 않는 클라이언트 거부됨 (v{0} != v{1})", "Inkompatibler Client abgelehnt (v{0} != v{1})", "Cliente incompatível recusado (v{0} != v{1})", "Odrzucono niezgodnego klienta (v{0} != v{1})", "Отклонён клиент (протокол v{0} != v{1})", "Uyumsuz istemci reddedildi (v{0} != v{1})");
        case "p_peer_joined_cnt":
            return scrCoopPick10("{0} joined! ({1}/4)", "{0} 加入联机! ({1}/4)", "{0} 加入連線! ({1}/4)", "{0} が参加しました! ({1}/4)", "{0}님이 참가했습니다! ({1}/4)", "{0} ist beigetreten! ({1}/4)", "{0} entrou! ({1}/4)", "{0} dołączył! ({1}/4)", "{0} присоединился! ({1}/4)", "{0} katıldı! ({1}/4)");
        case "p_host_proto_mismatch":
            return scrCoopPick10("Protocol mismatch (Host v{0} / Local v{1})! Update MOD.", "联机协议版本不匹配 (房主 v{0} / 本地 v{1})，请双方更新至同一版 MOD!", "聯機協定版本不符 (房主 v{0} / 本機 v{1})，請雙方更新至同一版 MOD!", "プロトコル不一致 (ホスト v{0} / 自分 v{1})! MODを更新してください", "프로토콜 불일치 (호스트 v{0} / 로컬 v{1})! MOD를 업데이트하세요", "Protokoll-Konflikt (Host v{0} / Lokal v{1})! MOD updaten.", "Protocolo diferente (Host v{0} / Local v{1})! Atualize o MOD.", "Niezgodny protokół (Host v{0} / Ty v{1})! Zaktualizuj MOD.", "Разные версии (Хост v{0} / Вы v{1})! Обновите MOD.", "Protokol farklı (Kurucu v{0} / Sen v{1})! MOD'u güncelleyin.");
        case "p_connected_as":
            return scrCoopPick10("Connected as P{0}", "已加入房间 P{0}", "已加入房間 P{0}", "P{0} として参加しました", "P{0}(으)로 참가 완료", "Verbunden als P{0}", "Conectado como P{0}", "Połączono jako P{0}", "Вы вошли как P{0}", "P{0} olarak bağlanıldı");
        case "p_peer_joined":
            return scrCoopPick10("{0} joined!", "{0} 加入联机!", "{0} 加入連線!", "{0} が参加しました!", "{0}님이 참가했습니다!", "{0} beigetreten!", "{0} entrou!", "{0} dołączył!", "{0} в игре!", "{0} katıldı!");
        case "p_peer_left":
            return scrCoopPick10("{0} left", "{0} 已离开房间", "{0} 已離開房間", "{0} が退出しました", "{0}님이 나갔습니다", "{0} hat verlassen", "{0} saiu", "{0} wyszedł", "{0} вышел", "{0} ayrıldı");
        case "p_peer_disc":
            return scrCoopPick10("{0} disconnected", "{0} 已断开连接", "{0} 已中斷連線", "{0} が切断しました", "{0}님의 연결이 끊겼습니다", "{0} getrennt", "{0} desconectou", "{0} rozłączył się", "{0} отключился", "{0} bağlantıyı kesti");
        case "p_peer_timeout_cnt":
            return scrCoopPick10("{0} timed out ({1}/4)", "{0} 连接超时已掉线 ({1}/4)", "{0} 連線逾時已斷線 ({1}/4)", "{0} がタイムアウト切断 ({1}/4)", "{0}님 연결 시간 초과 ({1}/4)", "{0} Timeout ({1}/4)", "{0} caiu por tempo ({1}/4)", "{0} przekroczył czas ({1}/4)", "{0} вылетел по таймауту ({1}/4)", "{0} zaman aşımı ({1}/4)");
    }
    return k;
}

function scrCoopTr1(arg0, arg1)
{
    var s = scrCoopTr(arg0);
    return string_replace_all(s, "{0}", string(arg1));
}

function scrCoopTr2(arg0, arg1, arg2)
{
    var s = scrCoopTr(arg0);
    s = string_replace_all(s, "{0}", string(arg1));
    return string_replace_all(s, "{1}", string(arg2));
}

function scrCoopFormatHudBossTag(arg0)
{
    var bstr = string_format(arg0, 1, 1);
    var sep = scrUTR_available() ? " · " : " / ";
    return sep + "Boss:" + bstr + "x";
}

function scrCoopFormatHudHost(arg0, arg1, arg2, arg3, arg4, arg5)
{
    var h_tr = arg0;
    var act_p = string(arg1);
    var online_n = string(arg2);
    var same_n = string(arg3);
    var auth_tag = string(arg4);
    var boss_tag = string(arg5);
    var host_lbl = scrCoopPick10("Host ", "联机房主 ", "連線房主 ", "ホスト ", "호스트 ", "Host ", "Host ", "Host ", "Хост ", "Kurucu ");
    var p_unit = scrCoopPick10("/4P", "/4人", "/4人", "/4人", "/4명", "/4S", "/4J", "/4G", "/4И", "/4K");
    var here_lbl = scrCoopTr("loc_here") + ":" + same_n;
    var sep = scrUTR_available() ? " · " : " / ";
    return host_lbl + h_tr + act_p + sep + online_n + p_unit + sep + here_lbl + auth_tag + boss_tag;
}

function scrCoopFormatHudClient(arg0, arg1, arg2, arg3, arg4, arg5, arg6)
{
    var pid_s = string(arg0);
    var via_steam = arg1;
    var pg_s = string(arg2);
    var online_n = string(arg3);
    var same_n = string(arg4);
    var auth_tag = string(arg5);
    var boss_tag = string(arg6);
    var tr_mid = via_steam ? " Steam " : " ";
    if (!via_steam && scrUTR_available())
    {
        tr_mid = scrCoopPick10(" ", " 在线 ", " 線上 ", " ", " ", " ", " ", " ", " ", " ");
    }
    var p_unit = scrCoopPick10("/4P", "/4人", "/4人", "/4人", "/4명", "/4S", "/4J", "/4G", "/4И", "/4K");
    var here_lbl = scrCoopTr("loc_here") + ":" + same_n;
    var sep = scrUTR_available() ? " · " : " / ";
    return "P" + pid_s + tr_mid + pg_s + "ms" + sep + online_n + p_unit + sep + here_lbl + auth_tag + boss_tag;
}
