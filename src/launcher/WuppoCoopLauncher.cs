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
[assembly: AssemblyVersion("1.6.0.0")]
[assembly: AssemblyFileVersion("1.6.0.0")]

namespace WuppoCoop
{
    public static class LauncherProgram
    {
        [DllImport("user32.dll")]
        private static extern bool SetProcessDPIAware();

        public const string PatchResourceName = "WuppoCoop.Patch";
        public const string SteamDllResourceName = "WuppoCoop.SteamDll";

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
                        engine.EnsureSteamExtensionDll(dir);
                        byte[] actualSha = DeltaCodec.ComputeFileSha256(coopWin);
                        if (!DeltaCodec.BytesEqual(actualSha, engine.ExpectedPatchedSha))
                        {
                            Console.Error.WriteLine("[Verify] SHA256 mismatch on " + coopWin);
                            return 3;
                        }
                        string steamDll = Path.Combine(dir, "wuppo_steam.dll");
                        if (!File.Exists(steamDll))
                        {
                            Console.Error.WriteLine("[Verify] Missing extracted wuppo_steam.dll in " + dir);
                            return 4;
                        }
                        Console.WriteLine("[Verify] OK! Synthesized & verified: " + coopWin + " + wuppo_steam.dll (SHA256=" + DeltaCodec.BytesToHex(actualSha) + ")");
                        return 0;
                    }
                    catch (Exception ex)
                    {
                        Console.Error.WriteLine("[Verify] Error: " + ex.Message);
                        return 1;
                    }
                }
                else if (cmd == "--ensure-appid" && args.Length > 1)
                {
                    LauncherEngine engine = new LauncherEngine();
                    engine.EnsureSteamAppIdFile(args[1]);
                    return 0;
                }
                else if (cmd == "--clean-only" && args.Length > 1)
                {
                    string cleanMsg;
                    LauncherEngine engine = new LauncherEngine();
                    engine.RestorePureVanillaAndClean(args[1], out cleanMsg);
                    Console.WriteLine("[Clean] " + cleanMsg);
                    return 0;
                }

                for (int i = 0; i < args.Length; i++)
                {
                    if (string.Equals(args[i], "+connect_lobby", StringComparison.OrdinalIgnoreCase) && (i + 1) < args.Length)
                    {
                        string autoDir = WuppoLocator.DetectWuppoDirectory();
                        if (!string.IsNullOrEmpty(autoDir))
                        {
                            try
                            {
                                LauncherEngine autoEngine = new LauncherEngine();
                                autoEngine.LaunchCoopInstance(autoDir, "+connect_lobby " + args[i + 1]);
                                return 0;
                            }
                            catch { }
                        }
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
                    detailText = "✔ 免覆盖就绪：Wuppo v1.0.65 原版完好无损，联机缓存包已生成（可直接秒进联机）";
                    return GameDirState.VanillaWithCoopCache;
                }
                detailText = "✔ 检测通过：Wuppo v1.0.65 原版底包（点击下方按钮即可免覆盖启动联机版）";
                return GameDirState.VanillaClean;
            }

            bool hasValidBak = MatchesExpectedFile(bakWin, ExpectedVanillaLen, ExpectedVanillaSha);

            if (dataIsPatched)
            {
                if (hasValidBak)
                {
                    detailText = "✔ 已设为默认直启联机模式（已妥善备份原版，Steam 启动或双击 Wuppo.exe 均直进联机）";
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

            detailText = "⚠ data.win 与 v1.0.65 标准原版不匹配（Steam 版请验证完整性，免安装版请使用纯净 v1.0.65 底包）";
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

        public const string AppIdMarkerFileName = "wuppo_coop_appid.marker";

        public void EnsureSteamAppIdFile(string dir)
        {
            string appIdFile = Path.Combine(dir, "steam_appid.txt");
            string markerFile = Path.Combine(dir, AppIdMarkerFileName);
            if (!File.Exists(appIdFile))
            {
                try
                {
                    File.WriteAllText(appIdFile, "400630", Encoding.ASCII);
                    File.WriteAllText(markerFile, "400630", Encoding.ASCII);
                }
                catch { }
            }
        }

        public void EnsureSteamExtensionDll(string dir)
        {
            Stream s = Assembly.GetExecutingAssembly().GetManifestResourceStream(LauncherProgram.SteamDllResourceName);
            if (s == null)
            {
                throw new InvalidOperationException("启动器内置 Steam 联机扩展资源缺失 (" + LauncherProgram.SteamDllResourceName + ")。");
            }
            byte[] dllBytes;
            using (s)
            using (MemoryStream ms = new MemoryStream())
            {
                byte[] chunk = new byte[16384];
                int n;
                while ((n = s.Read(chunk, 0, chunk.Length)) > 0)
                {
                    ms.Write(chunk, 0, n);
                }
                dllBytes = ms.ToArray();
            }

            byte[] expectedDllSha = DeltaCodec.ComputeSha256(dllBytes);
            string dllPath = Path.Combine(dir, "wuppo_steam.dll");
            if (MatchesExpectedFile(dllPath, dllBytes.Length, expectedDllSha))
            {
                return;
            }
            try
            {
                WriteFileAtomic(dllPath, dllBytes);
                RecordCachedSha(new FileInfo(dllPath), expectedDllSha);
            }
            catch (Exception ex)
            {
                throw new IOException(
                    "无法更新 wuppo_steam.dll（文件可能正被运行中的 Wuppo.exe 占用），请先关闭所有游戏窗口后重试。\n详情: " + ex.Message,
                    ex);
            }
        }

        public void LaunchCoopInstance(string dir, string extraArgs = "")
        {
            string exePath = Path.Combine(dir, "Wuppo.exe");
            if (!File.Exists(exePath))
            {
                throw new FileNotFoundException("未找到 Wuppo.exe: " + exePath);
            }

            EnsureCoopDataWin(dir);
            EnsureSteamExtensionDll(dir);
            EnsureSteamAppIdFile(dir);

            string launchArgs = "-nosteamrestart -game \".\\data_coop.win\"";
            if (!string.IsNullOrEmpty(extraArgs))
            {
                launchArgs += " " + extraArgs.Trim();
            }

            ProcessStartInfo psi = new ProcessStartInfo();
            psi.FileName = exePath;
            psi.Arguments = launchArgs;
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
                EnsureSteamExtensionDll(dir);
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
            EnsureSteamExtensionDll(dir);
        }

        public bool RestorePureVanillaAndClean(string dir, out string resultMsg)
        {
            if (IsWuppoRunningInDir(dir))
            {
                throw new InvalidOperationException("检测到 Wuppo 正在运行中，请先关闭游戏窗口后再执行还原与清理。");
            }

            string dataWin     = Path.Combine(dir, "data.win");
            string bakWin      = Path.Combine(dir, "data.win.vanilla_bak");
            string coopWin     = Path.Combine(dir, "data_coop.win");
            string coopTmp     = Path.Combine(dir, "data_coop.win.tmp");
            string steamDll    = Path.Combine(dir, "wuppo_steam.dll");
            string steamTmp    = Path.Combine(dir, "wuppo_steam.dll.tmp");
            string appIdTxt    = Path.Combine(dir, "steam_appid.txt");
            string appIdMarker = Path.Combine(dir, AppIdMarkerFileName);

            bool restoredDataWin = false;
            bool deletedCoopCache = false;

            if (File.Exists(bakWin))
            {
                if (!MatchesExpectedFile(bakWin, ExpectedVanillaLen, ExpectedVanillaSha))
                {
                    throw new InvalidDataException("备份文件 data.win.vanilla_bak 校验异常；Steam 版请通过【验证游戏文件的完整性】恢复原版，免安装版请重新解压纯净 v1.0.65 data.win。");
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
            if (File.Exists(steamDll))
            {
                File.Delete(steamDll);
                _shaCache.Remove(Path.GetFullPath(steamDll));
                deletedCoopCache = true;
            }
            if (File.Exists(steamTmp))
            {
                try { File.Delete(steamTmp); } catch { }
            }
            if (File.Exists(appIdMarker))
            {
                if (File.Exists(appIdTxt))
                {
                    try
                    {
                        File.Delete(appIdTxt);
                        deletedCoopCache = true;
                    }
                    catch { }
                }
                try
                {
                    File.Delete(appIdMarker);
                    deletedCoopCache = true;
                }
                catch { }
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

            // 4. User Desktop & Downloads common portable unpack locations
            try
            {
                string desktopDir = Environment.GetFolderPath(Environment.SpecialFolder.DesktopDirectory);
                if (!string.IsNullOrEmpty(desktopDir))
                {
                    candidates.Add(Path.Combine(desktopDir, "Wuppo"));
                    candidates.Add(Path.Combine(desktopDir, "Wuppo Definitive Edition"));
                }
                string userProf = Environment.GetFolderPath(Environment.SpecialFolder.UserProfile);
                if (!string.IsNullOrEmpty(userProf))
                {
                    string dlDir = Path.Combine(userProf, "Downloads");
                    candidates.Add(Path.Combine(dlDir, "Wuppo"));
                    candidates.Add(Path.Combine(dlDir, "Wuppo Definitive Edition"));
                }
            }
            catch { }

            // 5. Common SteamLibrary & portable unpack locations across all local drives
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
                    candidates.Add(Path.Combine(d, @"Wuppo"));
                    candidates.Add(Path.Combine(d, @"Wuppo Definitive Edition"));
                    candidates.Add(Path.Combine(d, @"Games\Wuppo"));
                    candidates.Add(Path.Combine(d, @"Games\Wuppo Definitive Edition"));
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
            lblSub.Text = "免安装绿色启动器 · 支持正版与同版本 v1.0.65 免安装版混合联机（默认免覆盖原版文件）";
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
            lblDirCap.Text = "游戏安装目录（支持 Steam 正版及同版本 v1.0.65 免安装版）：";
            lblDirCap.Font = new Font("Microsoft YaHei UI", 9.0f, FontStyle.Bold);
            lblDirCap.ForeColor = TextPrimary;
            lblDirCap.Location = new Point(S(16), S(10));
            lblDirCap.Size = new Size(contentW - S(32), S(20));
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
            _btnSteamDefault = CreateFlatButton("⚙ 写入默认直启模式", BtnNeutral, subW, S(32));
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
            lblGuideCap.Text = "联机指南与内置快捷键说明（支持正版与同版本 v1.0.65 免 Steam 版混联）：";
            lblGuideCap.Font = new Font("Microsoft YaHei UI", 9.2f, FontStyle.Bold);
            lblGuideCap.ForeColor = Color.FromArgb(255, 220, 130);
            lblGuideCap.Location = new Point(S(16), S(10));
            lblGuideCap.Size = new Size(contentW - S(32), S(20));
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
                "★ 支持正版与同版本 (v1.0.65) 免 Steam 版混合联机！\r\n" +
                "【1. Steam 正版好友免组网穿透联机（推荐 · 无需虚拟局域网）】\r\n" +
                "  • 房主（1P）：进入主菜单【在线联机】或局内按 F8 点【创建房间】；点【邀请好友】即可弹出 Shift+Tab 邀请。\r\n" +
                "  • 好友（2P~4P）：免覆盖模式下请先用本启动器打开联机版再接受邀请或点【搜 Steam 房】（若需未开游戏直接点邀请冷启动进房，可点上方【写入默认直启模式】）。\r\n\r\n" +
                "【2. 免 Steam 版 & 正版与免 Steam 版混合联机（默认端口 25777）】\r\n" +
                "  • 免 Steam 版建房自动启用 25777 端口直连；同局域网或虚拟局域网（Radmin LAN / Tailscale / ZeroTier）下输入房主 IP:25777 点【加入房间】即可进入同一房间（正版房主可同时接待 Steam 好友与 IP 直连好友）！\r\n\r\n" +
                "【3. 核心联机特性】\r\n" +
                "  • F8 管理房间/Boss 血量倍率/配色；Esc 暂停地图查看延迟与队友位置；Boss 战倒地自动移交控怪权、击败 Boss 自动起身，团灭统一回档。";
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
                "设为默认后，无论是从 Steam 直接点击开始游戏，还是免安装版直接双击 Wuppo.exe，均会默认进入联机版；随时可一键还原。\n\n" +
                "本操作将：\n" +
                "1. 自动备份原版 data.win 为 data.win.vanilla_bak（含 SHA-256 校验）；\n" +
                "2. 将联机版写入 data.win。\n\n" +
                "随时可点击【还原纯原版并清理】一键恢复。是否继续？",
                "写入默认直启模式",
                MessageBoxButtons.YesNo,
                MessageBoxIcon.Question);

            if (dr != DialogResult.Yes) return;

            try
            {
                Cursor = Cursors.WaitCursor;
                _engine.InstallAsSteamDefault(dir);
                RefreshStatus();
                MessageBox.Show(this, "已成功写入默认直启模式！现在无论是从 Steam 直接点击开始游戏，还是免安装版直接双击 Wuppo.exe，均会默认加载联机 MOD。", "设置成功", MessageBoxButtons.OK, MessageBoxIcon.Information);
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
