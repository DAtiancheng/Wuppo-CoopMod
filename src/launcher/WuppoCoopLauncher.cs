using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Text;
using System.Text.RegularExpressions;
using System.Windows.Forms;
using Microsoft.Win32;

[assembly: AssemblyTitle("Wuppo 在线联机启动器 (免安装绿色版)")]
[assembly: AssemblyDescription("Wuppo: Definitive Edition 2-4人在线联机 MOD 免安装绿色启动器")]
[assembly: AssemblyCompany("Wuppo-CoopMod")]
[assembly: AssemblyProduct("Wuppo Online Co-op Mod")]
[assembly: AssemblyVersion("1.5.0.0")]
[assembly: AssemblyFileVersion("1.5.0.0")]

namespace WuppoCoop
{
    public static class LauncherProgram
    {
        [DllImport("user32.dll")]
        private static extern bool SetProcessDPIAware();

        public const string PatchResourceName = "WuppoCoop.Patch";

        [STAThread]
        public static int Main(string[] args)
        {
            try { SetProcessDPIAware(); } catch { }

            if (args != null && args.Length > 0)
            {
                string cmd = args[0].ToLowerInvariant();
                if (cmd == "--verify-only")
                {
                    try
                    {
                        string dir = args.Length > 1 ? args[1] : WuppoLocator.DetectWuppoDirectory();
                        if (string.IsNullOrEmpty(dir))
                        {
                            Console.Error.WriteLine("[Verify] Could not locate Wuppo directory.");
                            return 2;
                        }
                        LauncherEngine engine = new LauncherEngine();
                        string coopWin = engine.EnsureCoopDataWin(dir);
                        byte[] actualSha = DeltaCodec.ComputeFileSha256(coopWin);
                        if (!DeltaCodec.BytesEqual(actualSha, engine.ExpectedPatchedSha))
                        {
                            Console.Error.WriteLine("[Verify] SHA256 mismatch on " + coopWin);
                            return 3;
                        }
                        Console.WriteLine("[Verify] OK! Synthesized & verified: " + coopWin + " (SHA256=" + DeltaCodec.BytesToHex(actualSha) + ")");
                        return 0;
                    }
                    catch (Exception ex)
                    {
                        Console.Error.WriteLine("[Verify] Error: " + ex.Message);
                        return 1;
                    }
                }
            }

            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            Application.Run(new LauncherForm());
            return 0;
        }
    }

    internal enum GameDirState
    {
        Invalid,
        VanillaClean,
        VanillaWithCoopCache,
        SteamDefaultCoopWithBackup,
        SteamDefaultCoopNoBackup,
        UnknownModified
    }

    internal sealed class LauncherEngine
    {
        private struct CachedFileSha
        {
            public long Length;
            public long LastWriteUtcTicks;
            public byte[] Sha256;
        }

        public readonly int ExpectedVanillaLen;
        public readonly int ExpectedPatchedLen;
        public readonly byte[] ExpectedVanillaSha;
        public readonly byte[] ExpectedPatchedSha;
        private readonly Dictionary<string, CachedFileSha> _shaCache =
            new Dictionary<string, CachedFileSha>(StringComparer.OrdinalIgnoreCase);

        public LauncherEngine()
        {
            using (Stream s = OpenEmbeddedPatchStream())
            {
                DeltaCodec.ReadPatchHeader(
                    s,
                    out ExpectedVanillaLen,
                    out ExpectedPatchedLen,
                    out ExpectedVanillaSha,
                    out ExpectedPatchedSha);
            }
        }

        public Stream OpenEmbeddedPatchStream()
        {
            Stream s = Assembly.GetExecutingAssembly().GetManifestResourceStream(LauncherProgram.PatchResourceName);
            if (s == null)
            {
                throw new InvalidOperationException("启动器内置联机补丁资源缺失 (" + LauncherProgram.PatchResourceName + ")。");
            }
            return s;
        }

        private void RecordCachedSha(FileInfo fi, byte[] sha)
        {
            if (fi == null || sha == null) return;
            fi.Refresh();
            if (!fi.Exists) return;
            CachedFileSha entry;
            entry.Length = fi.Length;
            entry.LastWriteUtcTicks = fi.LastWriteTimeUtc.Ticks;
            entry.Sha256 = sha;
            _shaCache[fi.FullName] = entry;
        }

        private byte[] GetCachedFileSha256(FileInfo fi)
        {
            CachedFileSha cached;
            if (_shaCache.TryGetValue(fi.FullName, out cached) &&
                cached.Length == fi.Length &&
                cached.LastWriteUtcTicks == fi.LastWriteTimeUtc.Ticks &&
                cached.Sha256 != null)
            {
                return cached.Sha256;
            }
            byte[] computed = DeltaCodec.ComputeFileSha256(fi.FullName);
            CachedFileSha next;
            next.Length = fi.Length;
            next.LastWriteUtcTicks = fi.LastWriteTimeUtc.Ticks;
            next.Sha256 = computed;
            _shaCache[fi.FullName] = next;
            return computed;
        }

        private bool MatchesExpectedFile(string path, int expectedLen, byte[] expectedSha)
        {
            FileInfo fi = new FileInfo(path);
            if (!fi.Exists || fi.Length != expectedLen)
            {
                return false;
            }
            byte[] sha = GetCachedFileSha256(fi);
            return DeltaCodec.BytesEqual(sha, expectedSha);
        }

        private bool TryReadBytesWithExpectedHash(string path, int expectedLen, byte[] expectedSha, out byte[] fileBytes)
        {
            fileBytes = null;
            FileInfo fi = new FileInfo(path);
            if (!fi.Exists || fi.Length != expectedLen)
            {
                return false;
            }

            CachedFileSha cached;
            bool hasKnownMismatch =
                _shaCache.TryGetValue(fi.FullName, out cached) &&
                cached.Length == fi.Length &&
                cached.LastWriteUtcTicks == fi.LastWriteTimeUtc.Ticks &&
                cached.Sha256 != null &&
                !DeltaCodec.BytesEqual(cached.Sha256, expectedSha);
            if (hasKnownMismatch)
            {
                return false;
            }

            byte[] buf = File.ReadAllBytes(fi.FullName);
            if (buf.Length != expectedLen)
            {
                return false;
            }
            byte[] sha = DeltaCodec.ComputeSha256(buf);
            CachedFileSha next;
            next.Length = buf.Length;
            next.LastWriteUtcTicks = fi.LastWriteTimeUtc.Ticks;
            next.Sha256 = sha;
            _shaCache[fi.FullName] = next;

            if (!DeltaCodec.BytesEqual(sha, expectedSha))
            {
                return false;
            }
            fileBytes = buf;
            return true;
        }

        public GameDirState InspectDirectory(string dir, out string detailText)
        {
            detailText = "";
            if (string.IsNullOrEmpty(dir) || !Directory.Exists(dir))
            {
                detailText = "未选择有效的游戏安装目录";
                return GameDirState.Invalid;
            }

            string exePath = Path.Combine(dir, "Wuppo.exe");
            string dataWin = Path.Combine(dir, "data.win");
            if (!File.Exists(exePath) || !File.Exists(dataWin))
            {
                detailText = "所选目录下未找到 Wuppo.exe 或 data.win";
                return GameDirState.Invalid;
            }

            string coopWin = Path.Combine(dir, "data_coop.win");
            string bakWin  = Path.Combine(dir, "data.win.vanilla_bak");

            bool dataIsVanilla = MatchesExpectedFile(dataWin, ExpectedVanillaLen, ExpectedVanillaSha);
            bool dataIsPatched = !dataIsVanilla && MatchesExpectedFile(dataWin, ExpectedPatchedLen, ExpectedPatchedSha);

            if (dataIsVanilla)
            {
                bool hasValidCoop = MatchesExpectedFile(coopWin, ExpectedPatchedLen, ExpectedPatchedSha);
                if (hasValidCoop)
                {
                    detailText = "✔ 免覆盖就绪：原版文件完好无损，联机缓存包已生成（可直接秒进联机）";
                    return GameDirState.VanillaWithCoopCache;
                }
                detailText = "✔ 检测通过：Steam 原版 Wuppo v1.0.65（点击下方按钮即可免覆盖启动联机版）";
                return GameDirState.VanillaClean;
            }

            bool hasValidBak = MatchesExpectedFile(bakWin, ExpectedVanillaLen, ExpectedVanillaSha);

            if (dataIsPatched)
            {
                if (hasValidBak)
                {
                    detailText = "✔ 已设为 Steam 默认联机模式（已妥善备份原版，可随时从 Steam 直启或一键还原）";
                    return GameDirState.SteamDefaultCoopWithBackup;
                }
                detailText = "✔ 当前游戏目录已是最新联机版 data.win（可直接启动联机）";
                return GameDirState.SteamDefaultCoopNoBackup;
            }

            if (hasValidBak)
            {
                detailText = "✔ 检测到旧版联机补丁与原版备份（点击启动将自动升级至当前联机版）";
                return GameDirState.SteamDefaultCoopWithBackup;
            }

            detailText = "⚠ data.win 版本不匹配（非 Steam v1.0.65 原版或已被其他 MOD 修改，建议在 Steam 验证完整性）";
            return GameDirState.UnknownModified;
        }

        public bool IsWuppoRunningInDir(string dir)
        {
            string fullDir = Path.GetFullPath(dir).TrimEnd('\\', '/');
            Process[] procs = Process.GetProcessesByName("Wuppo");
            try
            {
                for (int i = 0; i < procs.Length; i++)
                {
                    try
                    {
                        string pFile = procs[i].MainModule.FileName;
                        string pDir = Path.GetDirectoryName(pFile).TrimEnd('\\', '/');
                        if (string.Equals(fullDir, pDir, StringComparison.OrdinalIgnoreCase))
                        {
                            return true;
                        }
                    }
                    catch
                    {
                        // If access denied or 32/64 boundary issue, conservatively treat running Wuppo as active
                        return true;
                    }
                }
                return false;
            }
            finally
            {
                if (procs != null)
                {
                    for (int i = 0; i < procs.Length; i++)
                    {
                        if (procs[i] != null)
                        {
                            try { procs[i].Dispose(); } catch { }
                        }
                    }
                }
            }
        }

        private byte[] SynthesizePatchedBytes(string dir)
        {
            string dataWin = Path.Combine(dir, "data.win");
            string bakWin  = Path.Combine(dir, "data.win.vanilla_bak");

            byte[] buf;
            if (TryReadBytesWithExpectedHash(dataWin, ExpectedPatchedLen, ExpectedPatchedSha, out buf))
            {
                return buf;
            }
            if (TryReadBytesWithExpectedHash(dataWin, ExpectedVanillaLen, ExpectedVanillaSha, out buf))
            {
                using (Stream ps = OpenEmbeddedPatchStream())
                {
                    return DeltaCodec.ApplyPatch(buf, ps);
                }
            }
            if (TryReadBytesWithExpectedHash(bakWin, ExpectedVanillaLen, ExpectedVanillaSha, out buf))
            {
                using (Stream ps = OpenEmbeddedPatchStream())
                {
                    return DeltaCodec.ApplyPatch(buf, ps);
                }
            }

            // Trigger descriptive validation error from ApplyPatch
            byte[] fallback = File.ReadAllBytes(dataWin);
            using (Stream ps2 = OpenEmbeddedPatchStream())
            {
                return DeltaCodec.ApplyPatch(fallback, ps2);
            }
        }

        private static void WriteFileAtomic(string targetPath, byte[] content)
        {
            string tmpPath = targetPath + ".tmp";
            File.WriteAllBytes(tmpPath, content);
            if (File.Exists(targetPath))
            {
                File.Delete(targetPath);
            }
            File.Move(tmpPath, targetPath);
        }

        public string EnsureCoopDataWin(string dir)
        {
            string coopWin = Path.Combine(dir, "data_coop.win");
            if (MatchesExpectedFile(coopWin, ExpectedPatchedLen, ExpectedPatchedSha))
            {
                return coopWin;
            }

            byte[] patchedBytes = SynthesizePatchedBytes(dir);
            WriteFileAtomic(coopWin, patchedBytes);
            RecordCachedSha(new FileInfo(coopWin), ExpectedPatchedSha);
            return coopWin;
        }

        public void EnsureSteamAppIdFile(string dir)
        {
            string appIdFile = Path.Combine(dir, "steam_appid.txt");
            if (!File.Exists(appIdFile))
            {
                try
                {
                    File.WriteAllText(appIdFile, "400630", Encoding.ASCII);
                }
                catch { }
            }
        }

        public void LaunchCoopInstance(string dir)
        {
            string exePath = Path.Combine(dir, "Wuppo.exe");
            if (!File.Exists(exePath))
            {
                throw new FileNotFoundException("未找到 Wuppo.exe: " + exePath);
            }

            EnsureCoopDataWin(dir);
            EnsureSteamAppIdFile(dir);

            ProcessStartInfo psi = new ProcessStartInfo();
            psi.FileName = exePath;
            psi.Arguments = "-nosteamrestart -game \".\\data_coop.win\"";
            psi.WorkingDirectory = dir;
            psi.UseShellExecute = false;
            using (Process launched = Process.Start(psi)) { }
        }

        public void InstallAsSteamDefault(string dir)
        {
            if (IsWuppoRunningInDir(dir))
            {
                throw new InvalidOperationException("检测到 Wuppo 正在运行中，请先关闭游戏窗口后再切换 Steam 默认启动模式。");
            }

            string dataWin = Path.Combine(dir, "data.win");
            string bakWin  = Path.Combine(dir, "data.win.vanilla_bak");

            if (MatchesExpectedFile(dataWin, ExpectedPatchedLen, ExpectedPatchedSha))
            {
                return;
            }

            byte[] vanillaBytes = null;
            if (TryReadBytesWithExpectedHash(dataWin, ExpectedVanillaLen, ExpectedVanillaSha, out vanillaBytes))
            {
                WriteFileAtomic(bakWin, vanillaBytes);
                RecordCachedSha(new FileInfo(bakWin), ExpectedVanillaSha);
            }
            else if (!TryReadBytesWithExpectedHash(bakWin, ExpectedVanillaLen, ExpectedVanillaSha, out vanillaBytes))
            {
                throw new InvalidOperationException("当前 data.win 不是标准 v1.0.65 原版且未找到有效原版备份，无法安全覆盖。建议先在 Steam 验证游戏文件完整性。");
            }

            byte[] patchedBytes;
            using (Stream ps = OpenEmbeddedPatchStream())
            {
                patchedBytes = DeltaCodec.ApplyPatch(vanillaBytes, ps);
            }
            WriteFileAtomic(dataWin, patchedBytes);
            RecordCachedSha(new FileInfo(dataWin), ExpectedPatchedSha);
        }

        public bool RestorePureVanillaAndClean(string dir, out string resultMsg)
        {
            if (IsWuppoRunningInDir(dir))
            {
                throw new InvalidOperationException("检测到 Wuppo 正在运行中，请先关闭游戏窗口后再执行还原与清理。");
            }

            string dataWin = Path.Combine(dir, "data.win");
            string bakWin  = Path.Combine(dir, "data.win.vanilla_bak");
            string coopWin = Path.Combine(dir, "data_coop.win");
            string coopTmp = Path.Combine(dir, "data_coop.win.tmp");

            bool restoredDataWin = false;
            bool deletedCoopCache = false;

            if (File.Exists(bakWin))
            {
                if (!MatchesExpectedFile(bakWin, ExpectedVanillaLen, ExpectedVanillaSha))
                {
                    throw new InvalidDataException("备份文件 data.win.vanilla_bak 校验异常，请通过 Steam【验证游戏文件的完整性】恢复原版。");
                }
                File.Copy(bakWin, dataWin, true);
                File.Delete(bakWin);
                _shaCache.Remove(Path.GetFullPath(bakWin));
                RecordCachedSha(new FileInfo(dataWin), ExpectedVanillaSha);
                restoredDataWin = true;
            }

            if (File.Exists(coopWin))
            {
                File.Delete(coopWin);
                _shaCache.Remove(Path.GetFullPath(coopWin));
                deletedCoopCache = true;
            }
            if (File.Exists(coopTmp))
            {
                try { File.Delete(coopTmp); } catch { }
            }

            bool isPureVanilla = MatchesExpectedFile(dataWin, ExpectedVanillaLen, ExpectedVanillaSha);

            if (restoredDataWin || deletedCoopCache)
            {
                resultMsg = isPureVanilla
                    ? "已成功恢复 100% 纯净原版 data.win，并清理了免覆盖联机缓存文件。"
                    : "已清理免覆盖联机缓存文件（当前 data.win 未附带本地备份，若需还原原版请在 Steam 验证游戏文件完整性）。";
                return true;
            }

            resultMsg = isPureVanilla
                ? "当前游戏目录已经是 100% 纯净原版状态，无需清理。"
                : "未找到本启动器生成的备份文件；若需恢复原版，请在 Steam 中右键 Wuppo -> 属性 -> 已安装文件 -> 验证游戏文件的完整性。";
            return isPureVanilla;
        }
    }

    internal static class WuppoLocator
    {
        private static string GetSavedPathFile()
        {
            string appData = Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData);
            return Path.Combine(appData, "Wuppo", "coop_launcher_path.txt");
        }

        public static void SaveManualDirectory(string dir)
        {
            try
            {
                string f = GetSavedPathFile();
                string parent = Path.GetDirectoryName(f);
                if (!Directory.Exists(parent)) Directory.CreateDirectory(parent);
                File.WriteAllText(f, dir, Encoding.UTF8);
            }
            catch { }
        }

        public static bool IsValidWuppoDir(string dir)
        {
            if (string.IsNullOrEmpty(dir) || !Directory.Exists(dir)) return false;
            return File.Exists(Path.Combine(dir, "Wuppo.exe")) && File.Exists(Path.Combine(dir, "data.win"));
        }

        public static string DetectWuppoDirectory()
        {
            List<string> candidates = new List<string>();

            // 1. Launcher current directory & parent directory
            string baseDir = AppDomain.CurrentDomain.BaseDirectory;
            if (!string.IsNullOrEmpty(baseDir))
            {
                candidates.Add(baseDir.TrimEnd('\\', '/'));
                DirectoryInfo parent = Directory.GetParent(baseDir.TrimEnd('\\', '/'));
                if (parent != null) candidates.Add(parent.FullName);
            }

            // 2. Previously remembered path
            try
            {
                string savedFile = GetSavedPathFile();
                if (File.Exists(savedFile))
                {
                    string saved = File.ReadAllText(savedFile, Encoding.UTF8).Trim();
                    if (!string.IsNullOrEmpty(saved)) candidates.Add(saved);
                }
            }
            catch { }

            // 3. Steam Registry + libraryfolders.vdf
            List<string> steamRoots = new List<string>();
            TryAddRegistrySteamPath(steamRoots, Registry.CurrentUser, @"Software\Valve\Steam", "SteamPath");
            TryAddRegistrySteamPath(steamRoots, Registry.LocalMachine, @"SOFTWARE\WOW6432Node\Valve\Steam", "InstallPath");
            TryAddRegistrySteamPath(steamRoots, Registry.LocalMachine, @"SOFTWARE\Valve\Steam", "InstallPath");

            for (int i = 0; i < steamRoots.Count; i++)
            {
                string root = steamRoots[i];
                candidates.Add(Path.Combine(root, @"steamapps\common\Wuppo"));
                string vdf = Path.Combine(root, @"steamapps\libraryfolders.vdf");
                if (File.Exists(vdf))
                {
                    try
                    {
                        string content = File.ReadAllText(vdf, Encoding.UTF8);
                        MatchCollection matches = Regex.Matches(content, "\"path\"\\s+\"([^\"]+)\"", RegexOptions.IgnoreCase);
                        foreach (Match m in matches)
                        {
                            string libPath = m.Groups[1].Value.Replace("\\\\", "\\");
                            candidates.Add(Path.Combine(libPath, @"steamapps\common\Wuppo"));
                        }
                    }
                    catch { }
                }
            }

            // 4. Common SteamLibrary locations across all local drives
            try
            {
                DriveInfo[] drives = DriveInfo.GetDrives();
                for (int i = 0; i < drives.Length; i++)
                {
                    if (!drives[i].IsReady) continue;
                    if (drives[i].DriveType != DriveType.Fixed && drives[i].DriveType != DriveType.Removable) continue;
                    string d = drives[i].RootDirectory.FullName;
                    candidates.Add(Path.Combine(d, @"SteamLibrary\steamapps\common\Wuppo"));
                    candidates.Add(Path.Combine(d, @"Steam\steamapps\common\Wuppo"));
                    candidates.Add(Path.Combine(d, @"Program Files (x86)\Steam\steamapps\common\Wuppo"));
                    candidates.Add(Path.Combine(d, @"Games\Wuppo"));
                }
            }
            catch { }

            for (int i = 0; i < candidates.Count; i++)
            {
                if (IsValidWuppoDir(candidates[i]))
                {
                    return Path.GetFullPath(candidates[i]);
                }
            }
            return "";
        }

        private static void TryAddRegistrySteamPath(List<string> list, RegistryKey rootKey, string subKey, string valueName)
        {
            try
            {
                using (RegistryKey k = rootKey.OpenSubKey(subKey))
                {
                    if (k != null)
                    {
                        object val = k.GetValue(valueName);
                        if (val != null)
                        {
                            string s = val.ToString().Replace('/', '\\').Trim();
                            if (!string.IsNullOrEmpty(s) && Directory.Exists(s))
                            {
                                list.Add(s);
                            }
                        }
                    }
                }
            }
            catch { }
        }
    }

    internal sealed class LauncherForm : Form
    {
        private readonly float _dpiScale;
        private readonly LauncherEngine _engine;

        private TextBox _txtDir;
        private Label _lblStatus;
        private Button _btnLaunch;
        private Button _btnDual;
        private Button _btnSteamDefault;
        private Button _btnRestore;
        private Button _btnOpenLogs;
        private Timer _dualTimer;

        private static readonly Color BgMain       = Color.FromArgb(20, 25, 35);
        private static readonly Color BgCard       = Color.FromArgb(30, 38, 52);
        private static readonly Color BgInput      = Color.FromArgb(16, 20, 28);
        private static readonly Color BorderSubtle = Color.FromArgb(52, 66, 88);
        private static readonly Color AccentGreen  = Color.FromArgb(46, 174, 123);
        private static readonly Color AccentBlue   = Color.FromArgb(56, 132, 212);
        private static readonly Color BtnNeutral   = Color.FromArgb(46, 57, 76);
        private static readonly Color TextPrimary  = Color.FromArgb(238, 243, 250);
        private static readonly Color TextMuted    = Color.FromArgb(165, 180, 202);
        private static readonly Color StatusOk     = Color.FromArgb(120, 240, 175);
        private static readonly Color StatusWarn   = Color.FromArgb(255, 205, 110);

        private int S(int px)
        {
            return (int)Math.Round(px * _dpiScale);
        }

        public LauncherForm()
        {
            using (Graphics g = Graphics.FromHwnd(IntPtr.Zero))
            {
                _dpiScale = g.DpiX / 96f;
                if (_dpiScale < 1f) _dpiScale = 1f;
            }

            _engine = new LauncherEngine();

            Text = "Wuppo: Definitive Edition 在线联机启动器 (免安装绿色版)";
            BackColor = BgMain;
            ForeColor = TextPrimary;
            Font = new Font("Microsoft YaHei UI", 9.5f, FontStyle.Regular);
            FormBorderStyle = FormBorderStyle.FixedSingle;
            MaximizeBox = false;
            StartPosition = FormStartPosition.CenterScreen;
            ClientSize = new Size(S(680), S(560));

            try
            {
                Icon selfIcon = Icon.ExtractAssociatedIcon(Application.ExecutablePath);
                if (selfIcon != null) Icon = selfIcon;
            }
            catch { }

            BuildUi();
            AutoDetectAndRefresh();
        }

        private void BuildUi()
        {
            int pad = S(20);
            int contentW = ClientSize.Width - pad * 2;

            // Header Banner
            Panel header = new Panel();
            header.Location = new Point(pad, S(16));
            header.Size = new Size(contentW, S(62));
            header.BackColor = BgCard;
            Controls.Add(header);

            Label lblTitle = new Label();
            lblTitle.Text = "Wuppo: Definitive Edition · 2~4人在线联机 MOD";
            lblTitle.Font = new Font("Microsoft YaHei UI", 13.5f, FontStyle.Bold);
            lblTitle.ForeColor = Color.FromArgb(135, 230, 255);
            lblTitle.Location = new Point(S(16), S(9));
            lblTitle.Size = new Size(contentW - S(32), S(28));
            header.Controls.Add(lblTitle);

            Label lblSub = new Label();
            lblSub.Text = "免安装绿色启动器 · 默认免覆盖原版文件（不破坏 Steam 完整性，直接用 Steam 启动仍为原版）";
            lblSub.Font = new Font("Microsoft YaHei UI", 8.8f, FontStyle.Regular);
            lblSub.ForeColor = TextMuted;
            lblSub.Location = new Point(S(17), S(37));
            lblSub.Size = new Size(contentW - S(32), S(20));
            header.Controls.Add(lblSub);

            // Section 1: Game Directory Card
            Panel dirCard = new Panel();
            dirCard.Location = new Point(pad, S(90));
            dirCard.Size = new Size(contentW, S(96));
            dirCard.BackColor = BgCard;
            Controls.Add(dirCard);

            Label lblDirCap = new Label();
            lblDirCap.Text = "Steam 游戏安装目录（已自动搜索本机全部 Steam 库）：";
            lblDirCap.Font = new Font("Microsoft YaHei UI", 9.0f, FontStyle.Bold);
            lblDirCap.ForeColor = TextPrimary;
            lblDirCap.Location = new Point(S(16), S(10));
            lblDirCap.Size = new Size(S(460), S(20));
            dirCard.Controls.Add(lblDirCap);

            _txtDir = new TextBox();
            _txtDir.Location = new Point(S(16), S(35));
            _txtDir.Size = new Size(contentW - S(208), S(26));
            _txtDir.BackColor = BgInput;
            _txtDir.ForeColor = TextPrimary;
            _txtDir.BorderStyle = BorderStyle.FixedSingle;
            _txtDir.Font = new Font("Microsoft YaHei UI", 9.5f, FontStyle.Regular);
            _txtDir.TextChanged += OnDirTextChanged;
            dirCard.Controls.Add(_txtDir);

            Button btnBrowse = CreateFlatButton("浏览选择...", BtnNeutral, S(92), S(28));
            btnBrowse.Location = new Point(contentW - S(184), S(34));
            btnBrowse.Click += OnBrowseClick;
            dirCard.Controls.Add(btnBrowse);

            Button btnDetect = CreateFlatButton("自动定位", BtnNeutral, S(76), S(28));
            btnDetect.Location = new Point(contentW - S(86), S(34));
            btnDetect.Click += delegate { AutoDetectAndRefresh(); };
            dirCard.Controls.Add(btnDetect);

            _lblStatus = new Label();
            _lblStatus.Location = new Point(S(16), S(68));
            _lblStatus.Size = new Size(contentW - S(32), S(22));
            _lblStatus.Font = new Font("Microsoft YaHei UI", 8.8f, FontStyle.Regular);
            _lblStatus.ForeColor = StatusOk;
            dirCard.Controls.Add(_lblStatus);

            // Section 2: Primary Launch Buttons + Management Toolbar
            Panel actionCard = new Panel();
            actionCard.Location = new Point(pad, S(198));
            actionCard.Size = new Size(contentW, S(112));
            actionCard.BackColor = BgCard;
            Controls.Add(actionCard);

            int halfW = (contentW - S(44)) / 2;
            _btnLaunch = CreateFlatButton("▶ 启动联机版游戏（免覆盖原版）", AccentGreen, halfW + S(24), S(46));
            _btnLaunch.Font = new Font("Microsoft YaHei UI", 11.0f, FontStyle.Bold);
            _btnLaunch.Location = new Point(S(16), S(14));
            _btnLaunch.Click += OnLaunchSingleClick;
            actionCard.Controls.Add(_btnLaunch);

            _btnDual = CreateFlatButton("👥 本机双开测试 (1P + 2P)", AccentBlue, halfW - S(24), S(46));
            _btnDual.Font = new Font("Microsoft YaHei UI", 10.2f, FontStyle.Bold);
            _btnDual.Location = new Point(S(28) + halfW + S(24), S(14));
            _btnDual.Click += OnLaunchDualClick;
            actionCard.Controls.Add(_btnDual);

            int subW = (contentW - S(52)) / 3;
            _btnSteamDefault = CreateFlatButton("⚙ 写入 Steam 默认启动", BtnNeutral, subW, S(32));
            _btnSteamDefault.Location = new Point(S(16), S(69));
            _btnSteamDefault.Click += OnInstallSteamDefaultClick;
            actionCard.Controls.Add(_btnSteamDefault);

            _btnRestore = CreateFlatButton("🧹 还原纯原版并清理", BtnNeutral, subW, S(32));
            _btnRestore.Location = new Point(S(26) + subW, S(69));
            _btnRestore.Click += OnRestoreVanillaClick;
            actionCard.Controls.Add(_btnRestore);

            _btnOpenLogs = CreateFlatButton("📂 打开存档与日志目录", BtnNeutral, subW, S(32));
            _btnOpenLogs.Location = new Point(S(36) + subW * 2, S(69));
            _btnOpenLogs.Click += OnOpenLogsClick;
            actionCard.Controls.Add(_btnOpenLogs);

            // Section 3: Quick Co-op Guide & Hotkey Reference
            Panel guideCard = new Panel();
            guideCard.Location = new Point(pad, S(322));
            guideCard.Size = new Size(contentW, S(220));
            guideCard.BackColor = BgCard;
            Controls.Add(guideCard);

            Label lblGuideCap = new Label();
            lblGuideCap.Text = "联机指南与内置快捷键说明：";
            lblGuideCap.Font = new Font("Microsoft YaHei UI", 9.2f, FontStyle.Bold);
            lblGuideCap.ForeColor = Color.FromArgb(255, 220, 130);
            lblGuideCap.Location = new Point(S(16), S(10));
            lblGuideCap.Size = new Size(S(360), S(20));
            guideCard.Controls.Add(lblGuideCap);

            TextBox txtGuide = new TextBox();
            txtGuide.Multiline = true;
            txtGuide.ReadOnly = true;
            txtGuide.ScrollBars = ScrollBars.Vertical;
            txtGuide.BorderStyle = BorderStyle.FixedSingle;
            txtGuide.BackColor = BgInput;
            txtGuide.ForeColor = Color.FromArgb(215, 225, 238);
            txtGuide.Font = new Font("Microsoft YaHei UI", 8.9f, FontStyle.Regular);
            txtGuide.Location = new Point(S(16), S(34));
            txtGuide.Size = new Size(contentW - S(32), S(174));
            txtGuide.Text =
                "【1. 如何建房与加入联机】\r\n" +
                "  • 进入游戏主菜单点击【在线联机】，或在游戏内按 F8（或 Esc -> 在线联机）呼出联机面板。\r\n" +
                "  • 房主（1P）：点击【创建房间】（默认端口 25777；异地联机推荐使用 Radmin LAN / ZeroTier / Tailscale 等虚拟局域网，无需公网端口映射）。\r\n" +
                "  • 客机（2P~4P）：输入房主 IP 地址与端口，点击【加入房间】即可同步进入世界。\r\n\r\n" +
                "【2. 核心联机机制】\r\n" +
                "  • 小地图队友定位：按 Esc 打开区域小地图，可直接看到同一区域内队友所在的房间格子与专属颜色。\r\n" +
                "  • Boss 战观战与救援：Boss 战中阵亡不会直接回档，而是进入倒地观战；队友靠近可救援，或击败 Boss 后自动起身；团灭才统一回档。\r\n" +
                "  • 不断联返回标题：联机中途选择【返回标题画面】切换存档不会断开房间，仅手动断开或关闭游戏才退房。\r\n\r\n" +
                "【3. 联机快捷操作与特性】\r\n" +
                "  • F8（或 Esc -> 在线联机）：随时打开联机房间面板、切换 Boss 血量倍率与查看延迟\r\n" +
                "  • Esc 区域小地图：实时显示同区域队友位置与专属颜色标识\r\n" +
                "  • Boss 战倒地救援：队友存活时可靠近施救或击败 Boss 自动起身，全队阵亡统一回档";
            txtGuide.SelectionStart = 0;
            txtGuide.SelectionLength = 0;
            guideCard.Controls.Add(txtGuide);
        }

        private Button CreateFlatButton(string text, Color bg, int w, int h)
        {
            Button b = new Button();
            b.Text = text;
            b.Size = new Size(w, h);
            b.FlatStyle = FlatStyle.Flat;
            b.BackColor = bg;
            b.ForeColor = Color.White;
            b.Cursor = Cursors.Hand;
            b.FlatAppearance.BorderColor = BorderSubtle;
            b.FlatAppearance.BorderSize = 1;
            b.FlatAppearance.MouseOverBackColor = ControlPaint.Light(bg, 0.14f);
            b.FlatAppearance.MouseDownBackColor = ControlPaint.Dark(bg, 0.08f);
            return b;
        }

        private void AutoDetectAndRefresh()
        {
            string detected = WuppoLocator.DetectWuppoDirectory();
            if (!string.IsNullOrEmpty(detected))
            {
                _txtDir.Text = detected;
            }
            RefreshStatus();
        }

        private void OnDirTextChanged(object sender, EventArgs e)
        {
            RefreshStatus();
        }

        private void RefreshStatus()
        {
            string dir = _txtDir.Text.Trim();
            string detail;
            GameDirState st = _engine.InspectDirectory(dir, out detail);
            _lblStatus.Text = detail;

            bool ready = (st == GameDirState.VanillaClean ||
                          st == GameDirState.VanillaWithCoopCache ||
                          st == GameDirState.SteamDefaultCoopWithBackup ||
                          st == GameDirState.SteamDefaultCoopNoBackup);

            _lblStatus.ForeColor = ready ? StatusOk : StatusWarn;
            _btnLaunch.Enabled = ready;
            _btnDual.Enabled = ready;
            _btnSteamDefault.Enabled = ready;
            _btnRestore.Enabled = (st != GameDirState.Invalid);
        }

        private void OnBrowseClick(object sender, EventArgs e)
        {
            using (OpenFileDialog ofd = new OpenFileDialog())
            {
                ofd.Title = "请选择 Wuppo 安装目录下的 Wuppo.exe";
                ofd.Filter = "Wuppo 主程序 (Wuppo.exe)|Wuppo.exe|所有可执行文件 (*.exe)|*.exe";
                if (!string.IsNullOrEmpty(_txtDir.Text) && Directory.Exists(_txtDir.Text))
                {
                    ofd.InitialDirectory = _txtDir.Text;
                }
                if (ofd.ShowDialog(this) == DialogResult.OK)
                {
                    string pickedDir = Path.GetDirectoryName(ofd.FileName);
                    _txtDir.Text = pickedDir;
                    WuppoLocator.SaveManualDirectory(pickedDir);
                    RefreshStatus();
                }
            }
        }

        private void OnLaunchSingleClick(object sender, EventArgs e)
        {
            string dir = _txtDir.Text.Trim();
            try
            {
                Cursor = Cursors.WaitCursor;
                _btnLaunch.Enabled = false;
                _lblStatus.Text = "正在校验并合成联机数据包，即将启动游戏...";
                _lblStatus.ForeColor = StatusOk;
                Application.DoEvents();

                _engine.LaunchCoopInstance(dir);
                RefreshStatus();
                _lblStatus.Text = "✔ 联机版 Wuppo 已启动！（原版 data.win 保持未修改状态）";
            }
            catch (Exception ex)
            {
                MessageBox.Show(this, ex.Message, "启动联机版失败", MessageBoxButtons.OK, MessageBoxIcon.Error);
                RefreshStatus();
            }
            finally
            {
                Cursor = Cursors.Default;
                _btnLaunch.Enabled = true;
            }
        }

        private void OnLaunchDualClick(object sender, EventArgs e)
        {
            string dir = _txtDir.Text.Trim();
            try
            {
                Cursor = Cursors.WaitCursor;
                _btnDual.Enabled = false;
                _lblStatus.Text = "正在启动第 1 个游戏窗口 (1P 房主)...";
                Application.DoEvents();

                _engine.LaunchCoopInstance(dir);
                _lblStatus.Text = "第 1 个窗口已启动，2.5 秒后自动拉起第 2 个窗口 (2P 客机)...";

                if (_dualTimer != null)
                {
                    _dualTimer.Stop();
                    _dualTimer.Dispose();
                }
                _dualTimer = new Timer();
                _dualTimer.Interval = 2500;
                _dualTimer.Tick += delegate
                {
                    _dualTimer.Stop();
                    try
                    {
                        _engine.LaunchCoopInstance(dir);
                        RefreshStatus();
                        _lblStatus.Text = "✔ 双开启动完成！（建议 1P 与 2P 分别读取不同存档槽位测试联机）";
                    }
                    catch (Exception ex2)
                    {
                        MessageBox.Show(this, ex2.Message, "启动第 2 个窗口失败", MessageBoxButtons.OK, MessageBoxIcon.Error);
                        RefreshStatus();
                    }
                    finally
                    {
                        _btnDual.Enabled = true;
                    }
                };
                _dualTimer.Start();
            }
            catch (Exception ex)
            {
                _btnDual.Enabled = true;
                MessageBox.Show(this, ex.Message, "双开启动失败", MessageBoxButtons.OK, MessageBoxIcon.Error);
                RefreshStatus();
            }
            finally
            {
                Cursor = Cursors.Default;
            }
        }

        private void OnInstallSteamDefaultClick(object sender, EventArgs e)
        {
            string dir = _txtDir.Text.Trim();
            DialogResult dr = MessageBox.Show(
                this,
                "【可选功能】平时直接点击本启动器的“启动联机版游戏”即可免覆盖游玩，无需执行此步。\n\n" +
                "如果你希望直接从 Steam 库点击“开始游戏”（或使用 Steam 远程同乐 / Steam Deck）时也默认进入联机版，本操作将：\n" +
                "1. 自动备份原版 data.win 为 data.win.vanilla_bak（含 SHA-256 校验）；\n" +
                "2. 将联机版写入 data.win。\n\n" +
                "随时可点击【还原纯原版并清理】一键恢复。是否继续？",
                "设为 Steam 默认启动",
                MessageBoxButtons.YesNo,
                MessageBoxIcon.Question);

            if (dr != DialogResult.Yes) return;

            try
            {
                Cursor = Cursors.WaitCursor;
                _engine.InstallAsSteamDefault(dir);
                RefreshStatus();
                MessageBox.Show(this, "已成功设为 Steam 默认启动！现在直接从 Steam 启动游戏也会加载联机 MOD。", "设置成功", MessageBoxButtons.OK, MessageBoxIcon.Information);
            }
            catch (Exception ex)
            {
                MessageBox.Show(this, ex.Message, "设置失败", MessageBoxButtons.OK, MessageBoxIcon.Warning);
                RefreshStatus();
            }
            finally
            {
                Cursor = Cursors.Default;
            }
        }

        private void OnRestoreVanillaClick(object sender, EventArgs e)
        {
            string dir = _txtDir.Text.Trim();
            try
            {
                Cursor = Cursors.WaitCursor;
                string msg;
                _engine.RestorePureVanillaAndClean(dir, out msg);
                RefreshStatus();
                MessageBox.Show(this, msg, "还原与清理结果", MessageBoxButtons.OK, MessageBoxIcon.Information);
            }
            catch (Exception ex)
            {
                MessageBox.Show(this, ex.Message, "还原失败", MessageBoxButtons.OK, MessageBoxIcon.Warning);
                RefreshStatus();
            }
            finally
            {
                Cursor = Cursors.Default;
            }
        }

        private void OnOpenLogsClick(object sender, EventArgs e)
        {
            try
            {
                string saveDir = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Wuppo");
                if (!Directory.Exists(saveDir))
                {
                    Directory.CreateDirectory(saveDir);
                }
                Process.Start("explorer.exe", "\"" + saveDir + "\"");
            }
            catch (Exception ex)
            {
                MessageBox.Show(this, "无法打开存档目录: " + ex.Message, "提示", MessageBoxButtons.OK, MessageBoxIcon.Warning);
            }
        }
    }
}
