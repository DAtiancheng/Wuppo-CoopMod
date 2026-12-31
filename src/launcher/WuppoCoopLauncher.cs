using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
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
                detailText = "✔ 检测通过：Wuppo v1.0.65 原版底包（可解压到游戏根目录，或启动免解压覆盖版）";
                return GameDirState.VanillaClean;
            }

            bool hasValidBak = MatchesExpectedFile(bakWin, ExpectedVanillaLen, ExpectedVanillaSha);

            if (dataIsPatched)
            {
                if (hasValidBak)
                {
                    detailText = "✔ 已解压到游戏根目录（已妥善备份原版，Steam 启动或双击 Wuppo.exe 均直进联机）";
                    return GameDirState.SteamDefaultCoopWithBackup;
                }
                detailText = "✔ 当前游戏目录已是最新联机版 data.win（可直接启动联机）";
                return GameDirState.SteamDefaultCoopNoBackup;
            }

            if (hasValidBak)
            {
                detailText = "✔ 检测到旧版联机补丁与原版备份（点击启动或解压到根目录将自动升级至最新版）";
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

        public void UnpackToGameRoot(string dir)
        {
            if (IsWuppoRunningInDir(dir))
            {
                throw new InvalidOperationException("检测到 Wuppo 正在运行中，请先关闭游戏窗口后再解压联机补丁到游戏根目录。");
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
                    ? "已成功恢复 100% 纯净原版 data.win，并清理了联机补丁与缓存文件。"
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

            string baseDir = AppDomain.CurrentDomain.BaseDirectory;
            if (!string.IsNullOrEmpty(baseDir))
            {
                candidates.Add(baseDir.TrimEnd('\\', '/'));
                DirectoryInfo parent = Directory.GetParent(baseDir.TrimEnd('\\', '/'));
                if (parent != null) candidates.Add(parent.FullName);
            }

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

    internal static class WuppoUiPaint
    {
        public static GraphicsPath CreateRoundRect(Rectangle r, int radius)
        {
            GraphicsPath gp = new GraphicsPath();
            if (r.Width <= 0 || r.Height <= 0)
            {
                return gp;
            }
            int d = Math.Min(radius * 2, Math.Min(r.Width, r.Height));
            if (d <= 2)
            {
                gp.AddRectangle(r);
                return gp;
            }
            gp.AddArc(r.X, r.Y, d, d, 180, 90);
            gp.AddArc(r.Right - d, r.Y, d, d, 270, 90);
            gp.AddArc(r.Right - d, r.Bottom - d, d, d, 0, 90);
            gp.AddArc(r.X, r.Bottom - d, d, d, 90, 90);
            gp.CloseFigure();
            return gp;
        }

        public static void DrawNineSlice(Graphics g, Bitmap src, Rectangle dst, int srcCorner, int dstCorner, bool pixelArt)
        {
            if (src == null || dst.Width <= 0 || dst.Height <= 0) return;

            int sw = src.Width;
            int sh = src.Height;
            int scx = Math.Min(srcCorner, Math.Max(1, sw / 3));
            int scy = Math.Min(srcCorner, Math.Max(1, sh / 3));
            int dcx = Math.Min(dstCorner, dst.Width / 2);
            int dcy = Math.Min(dstCorner, dst.Height / 2);

            int[] sx = new int[] { 0, scx, sw - scx, sw };
            int[] sy = new int[] { 0, scy, sh - scy, sh };
            int[] dx = new int[] { dst.X, dst.X + dcx, dst.Right - dcx, dst.Right };
            int[] dy = new int[] { dst.Y, dst.Y + dcy, dst.Bottom - dcy, dst.Bottom };

            InterpolationMode oldInterp = g.InterpolationMode;
            PixelOffsetMode oldOffset = g.PixelOffsetMode;
            g.InterpolationMode = pixelArt ? InterpolationMode.NearestNeighbor : InterpolationMode.HighQualityBilinear;
            g.PixelOffsetMode = PixelOffsetMode.Half;

            using (ImageAttributes ia = new ImageAttributes())
            {
                ia.SetWrapMode(WrapMode.TileFlipXY);
                for (int ry = 0; ry < 3; ry++)
                {
                    int sH = sy[ry + 1] - sy[ry];
                    int dH = dy[ry + 1] - dy[ry];
                    if (sH <= 0 || dH <= 0) continue;

                    for (int rx = 0; rx < 3; rx++)
                    {
                        int sW = sx[rx + 1] - sx[rx];
                        int dW = dx[rx + 1] - dx[rx];
                        if (sW <= 0 || dW <= 0) continue;

                        Rectangle destTile = new Rectangle(dx[rx], dy[ry], dW, dH);
                        g.DrawImage(src, destTile, sx[rx], sy[ry], sW, sH, GraphicsUnit.Pixel, ia);
                    }
                }
            }

            g.InterpolationMode = oldInterp;
            g.PixelOffsetMode = oldOffset;
        }

        public static void DrawPixelSprite(Graphics g, Bitmap spr, Rectangle dst)
        {
            if (spr == null || dst.Width <= 0 || dst.Height <= 0) return;
            InterpolationMode oldInterp = g.InterpolationMode;
            PixelOffsetMode oldOffset = g.PixelOffsetMode;
            g.InterpolationMode = InterpolationMode.NearestNeighbor;
            g.PixelOffsetMode = PixelOffsetMode.Half;
            g.DrawImage(spr, dst);
            g.InterpolationMode = oldInterp;
            g.PixelOffsetMode = oldOffset;
        }

        public static void DrawShadowText(Graphics g, string text, Font font, Color color, Point pt)
        {
            TextFormatFlags flags = TextFormatFlags.NoPadding | TextFormatFlags.SingleLine | TextFormatFlags.NoPrefix;
            TextRenderer.DrawText(
                g,
                text,
                font,
                new Point(pt.X + 1, pt.Y + 2),
                Color.FromArgb(42, 6, 10),
                flags);
            TextRenderer.DrawText(
                g,
                text,
                font,
                pt,
                color,
                flags);
        }

        public static Bitmap TintMultiply(Bitmap src, Color tint)
        {
            if (src == null) return null;
            Bitmap dst = new Bitmap(src.Width, src.Height, PixelFormat.Format32bppArgb);
            for (int y = 0; y < src.Height; y++)
            {
                for (int x = 0; x < src.Width; x++)
                {
                    Color c = src.GetPixel(x, y);
                    if (c.A == 0) continue;
                    int r = (c.R * tint.R) / 255;
                    int gr = (c.G * tint.G) / 255;
                    int b = (c.B * tint.B) / 255;
                    dst.SetPixel(x, y, Color.FromArgb(c.A, r, gr, b));
                }
            }
            return dst;
        }

        public static Bitmap RemapCrimsonToEmerald(Bitmap src)
        {
            if (src == null) return null;
            Bitmap dst = new Bitmap(src.Width, src.Height, PixelFormat.Format32bppArgb);
            for (int y = 0; y < src.Height; y++)
            {
                for (int x = 0; x < src.Width; x++)
                {
                    Color c = src.GetPixel(x, y);
                    if (c.A == 0) continue;
                    double white = Math.Min((int)c.G, (int)c.B) / 255.0;
                    int r = ClampByte((int)(c.R * 0.16 + white * 92.0));
                    int gr = ClampByte((int)(c.R * 0.76 + c.G * 0.28 + white * 42.0));
                    int b = ClampByte((int)(c.R * 0.45 + c.B * 0.25 + white * 48.0));
                    dst.SetPixel(x, y, Color.FromArgb(c.A, r, gr, b));
                }
            }
            return dst;
        }

        private static int ClampByte(int v)
        {
            if (v < 0) return 0;
            if (v > 255) return 255;
            return v;
        }
    }

    internal sealed class WuppoSpriteBank : IDisposable
    {
        public string LoadedFromPath = "";
        public bool IsLoaded;

        public Bitmap WindowFrame;
        public Bitmap HeaderBar;
        public Bitmap HeaderBarHot;
        public Bitmap TileWell;
        public Bitmap BtnNormal;
        public Bitmap BtnHover;
        public Bitmap BtnMuted;
        public Bitmap BtnGreenNormal;
        public Bitmap BtnGreenHover;
        public Bitmap OptionsBadge;
        public Bitmap WindowTabTinted;
        public Bitmap Birdukus;
        public Bitmap SaveBucket;
        public Bitmap IceCream;
        public Bitmap FilmBottle;
        public Bitmap[] Wums = new Bitmap[4];
        public Bitmap HeroWum;

        public static WuppoSpriteBank TryLoadFromDirectory(string dir)
        {
            if (string.IsNullOrEmpty(dir) || !Directory.Exists(dir)) return null;

            string[] candidates = new string[]
            {
                Path.Combine(dir, "data.win.vanilla_bak"),
                Path.Combine(dir, "data.win"),
                Path.Combine(dir, "data_coop.win")
            };

            for (int i = 0; i < candidates.Length; i++)
            {
                if (File.Exists(candidates[i]))
                {
                    WuppoSpriteBank bank = TryLoadFromDataWin(candidates[i]);
                    if (bank != null && bank.IsLoaded)
                    {
                        return bank;
                    }
                }
            }
            return null;
        }

        private static WuppoSpriteBank TryLoadFromDataWin(string dataWinPath)
        {
            Dictionary<int, Bitmap> pageCache = new Dictionary<int, Bitmap>();
            WuppoSpriteBank bank = new WuppoSpriteBank();
            try
            {
                using (FileStream fs = new FileStream(dataWinPath, FileMode.Open, FileAccess.Read, FileShare.ReadWrite))
                using (BinaryReader br = new BinaryReader(fs))
                {
                    if (fs.Length < 64) return null;
                    string magic = Encoding.ASCII.GetString(br.ReadBytes(4));
                    if (magic != "FORM") return null;
                    br.ReadInt32();

                    long sprtOff = -1;
                    long tpagOff = -1;
                    long txtrOff = -1;

                    while (fs.Position + 8 <= fs.Length)
                    {
                        string ckName = Encoding.ASCII.GetString(br.ReadBytes(4));
                        int ckLen = br.ReadInt32();
                        long dataStart = fs.Position;
                        if (ckLen < 0 || dataStart + ckLen > fs.Length) break;

                        if (ckName == "SPRT") sprtOff = dataStart;
                        else if (ckName == "TPAG") tpagOff = dataStart;
                        else if (ckName == "TXTR") txtrOff = dataStart;

                        fs.Position = dataStart + ckLen;
                    }

                    if (sprtOff < 0 || tpagOff < 0 || txtrOff < 0) return null;

                    fs.Position = tpagOff;
                    int tpagCount = br.ReadInt32();
                    if (tpagCount <= 0 || tpagCount > 200000) return null;
                    int tpMin = br.ReadInt32();
                    fs.Position = tpagOff + 4L * tpagCount;
                    int tpMax = br.ReadInt32() + 64;

                    fs.Position = txtrOff;
                    int txtrCount = br.ReadInt32();
                    if (txtrCount <= 0 || txtrCount > 4096) return null;
                    int[] txtrEntryPtrs = new int[txtrCount];
                    for (int i = 0; i < txtrCount; i++)
                    {
                        txtrEntryPtrs[i] = br.ReadInt32();
                    }

                    fs.Position = sprtOff;
                    int sprtCount = br.ReadInt32();
                    if (sprtCount <= 0 || sprtCount > 100000) return null;
                    int[] sprtPtrs = new int[sprtCount];
                    for (int i = 0; i < sprtCount; i++)
                    {
                        sprtPtrs[i] = br.ReadInt32();
                    }

                    HashSet<string> wanted = new HashSet<string>(StringComparer.Ordinal)
                    {
                        "sprOpDE_window",
                        "sprOpDE_header",
                        "sprOpDE_tile",
                        "sprOpDE_button",
                        "sprOptionsBlock",
                        "sprWindowIcons",
                        "sprWumSpriteTemplate",
                        "sprBirdukus",
                        "sprSaveBucketGraphic",
                        "sprIcecreamfull",
                        "sprBottledFilmstrip"
                    };

                    Dictionary<string, int[]> spriteTpagLists = new Dictionary<string, int[]>(StringComparer.Ordinal);

                    for (int i = 0; i < sprtCount && spriteTpagLists.Count < wanted.Count; i++)
                    {
                        int sp = sprtPtrs[i];
                        if (sp <= 0 || sp + 96 > fs.Length) continue;

                        fs.Position = sp;
                        int namePtr = br.ReadInt32();
                        string spName = ReadGmString(fs, br, namePtr);
                        if (string.IsNullOrEmpty(spName) || !wanted.Contains(spName)) continue;

                        int listOff = FindTpagListOffset(fs, br, sp, tpMin, tpMax);
                        if (listOff < 0) continue;

                        fs.Position = sp + listOff;
                        int subCnt = br.ReadInt32();
                        int take = Math.Min(subCnt, 6);
                        int[] tpagPtrs = new int[take];
                        for (int s = 0; s < take; s++)
                        {
                            tpagPtrs[s] = br.ReadInt32();
                        }
                        spriteTpagLists[spName] = tpagPtrs;
                    }

                    bank.WindowFrame  = ExtractFrame(fs, br, txtrEntryPtrs, pageCache, spriteTpagLists, "sprOpDE_window", 0, true);
                    bank.HeaderBar    = ExtractFrame(fs, br, txtrEntryPtrs, pageCache, spriteTpagLists, "sprOpDE_header", 0, true);
                    bank.HeaderBarHot = ExtractFrame(fs, br, txtrEntryPtrs, pageCache, spriteTpagLists, "sprOpDE_header", 1, true);
                    bank.TileWell     = ExtractFrame(fs, br, txtrEntryPtrs, pageCache, spriteTpagLists, "sprOpDE_tile", 0, true);
                    bank.BtnNormal    = ExtractFrame(fs, br, txtrEntryPtrs, pageCache, spriteTpagLists, "sprOpDE_button", 0, true);
                    bank.BtnHover     = ExtractFrame(fs, br, txtrEntryPtrs, pageCache, spriteTpagLists, "sprOpDE_button", 1, true);
                    bank.BtnMuted     = ExtractFrame(fs, br, txtrEntryPtrs, pageCache, spriteTpagLists, "sprOpDE_button", 2, true);
                    bank.OptionsBadge = ExtractFrame(fs, br, txtrEntryPtrs, pageCache, spriteTpagLists, "sprOptionsBlock", 0, false);
                    bank.Birdukus     = ExtractFrame(fs, br, txtrEntryPtrs, pageCache, spriteTpagLists, "sprBirdukus", 1, false);
                    bank.SaveBucket   = ExtractFrame(fs, br, txtrEntryPtrs, pageCache, spriteTpagLists, "sprSaveBucketGraphic", 3, false);
                    bank.IceCream     = ExtractFrame(fs, br, txtrEntryPtrs, pageCache, spriteTpagLists, "sprIcecreamfull", 0, false);
                    bank.FilmBottle   = ExtractFrame(fs, br, txtrEntryPtrs, pageCache, spriteTpagLists, "sprBottledFilmstrip", 0, false);

                    using (Bitmap rawTab = ExtractFrame(fs, br, txtrEntryPtrs, pageCache, spriteTpagLists, "sprWindowIcons", 0, true))
                    {
                        if (rawTab != null)
                        {
                            bank.WindowTabTinted = WuppoUiPaint.TintMultiply(rawTab, Color.FromArgb(148, 22, 32));
                        }
                    }

                    if (bank.BtnNormal != null)
                    {
                        bank.BtnGreenNormal = WuppoUiPaint.RemapCrimsonToEmerald(bank.BtnNormal);
                    }
                    if (bank.BtnHover != null)
                    {
                        bank.BtnGreenHover = WuppoUiPaint.RemapCrimsonToEmerald(bank.BtnHover);
                    }

                    using (Bitmap wum1 = ExtractFrame(fs, br, txtrEntryPtrs, pageCache, spriteTpagLists, "sprWumSpriteTemplate", 2, false))
                    using (Bitmap wum2 = ExtractFrame(fs, br, txtrEntryPtrs, pageCache, spriteTpagLists, "sprWumSpriteTemplate", 1, false))
                    using (Bitmap wum3 = ExtractFrame(fs, br, txtrEntryPtrs, pageCache, spriteTpagLists, "sprWumSpriteTemplate", 3, false))
                    {
                        Bitmap baseA = wum1 ?? wum3;
                        Bitmap baseB = wum2 ?? baseA;
                        Bitmap baseC = wum3 ?? baseA;
                        if (baseA != null)
                        {
                            bank.Wums[0] = WuppoUiPaint.TintMultiply(baseC, Color.FromArgb(255, 245, 200));
                            bank.Wums[1] = WuppoUiPaint.TintMultiply(baseA, Color.FromArgb(135, 228, 255));
                            bank.Wums[2] = WuppoUiPaint.TintMultiply(baseB, Color.FromArgb(145, 250, 185));
                            bank.Wums[3] = WuppoUiPaint.TintMultiply(baseA, Color.FromArgb(255, 176, 198));
                            bank.HeroWum = WuppoUiPaint.TintMultiply(baseA, Color.FromArgb(255, 250, 220));
                        }
                    }

                    bank.IsLoaded = (bank.WindowFrame != null && bank.BtnNormal != null && bank.TileWell != null);
                    bank.LoadedFromPath = dataWinPath;
                }

                if (!bank.IsLoaded)
                {
                    bank.Dispose();
                    return null;
                }
                return bank;
            }
            catch
            {
                bank.Dispose();
                return null;
            }
            finally
            {
                foreach (KeyValuePair<int, Bitmap> kv in pageCache)
                {
                    if (kv.Value != null)
                    {
                        try { kv.Value.Dispose(); } catch { }
                    }
                }
            }
        }

        private static string ReadGmString(FileStream fs, BinaryReader br, int strPtr)
        {
            if (strPtr <= 4 || strPtr + 4 >= fs.Length) return "";
            long saved = fs.Position;
            try
            {
                fs.Position = strPtr - 4;
                int len = br.ReadInt32();
                if (len <= 0 || len > 256 || strPtr + len > fs.Length) return "";
                byte[] bytes = br.ReadBytes(len);
                return Encoding.UTF8.GetString(bytes);
            }
            finally
            {
                fs.Position = saved;
            }
        }

        private static int FindTpagListOffset(FileStream fs, BinaryReader br, int spOff, int tpMin, int tpMax)
        {
            int[] probeOrder = new int[] { 21, 20, 22, 19, 18, 17, 16, 15, 14 };
            for (int idx = 0; idx < probeOrder.Length; idx++)
            {
                int off = probeOrder[idx] * 4;
                if (spOff + off + 8 > fs.Length) continue;
                fs.Position = spOff + off;
                int cnt = br.ReadInt32();
                if (cnt >= 1 && cnt <= 128)
                {
                    int p0 = br.ReadInt32();
                    if (p0 >= tpMin && p0 <= tpMax)
                    {
                        return off;
                    }
                }
            }
            return -1;
        }

        private static Bitmap ExtractFrame(
            FileStream fs,
            BinaryReader br,
            int[] txtrEntryPtrs,
            Dictionary<int, Bitmap> pageCache,
            Dictionary<string, int[]> spriteTpagLists,
            string spriteName,
            int subIndex,
            bool tightCrop)
        {
            int[] tpagPtrs;
            if (!spriteTpagLists.TryGetValue(spriteName, out tpagPtrs) || tpagPtrs == null || tpagPtrs.Length == 0)
            {
                return null;
            }
            int idx = subIndex < tpagPtrs.Length ? subIndex : 0;
            int tpp = tpagPtrs[idx];
            if (tpp <= 0 || tpp + 22 > fs.Length) return null;

            fs.Position = tpp;
            int srcX = br.ReadUInt16();
            int srcY = br.ReadUInt16();
            int srcW = br.ReadUInt16();
            int srcH = br.ReadUInt16();
            int tgtX = br.ReadUInt16();
            int tgtY = br.ReadUInt16();
            int tgtW = br.ReadUInt16();
            int tgtH = br.ReadUInt16();
            int bndW = br.ReadUInt16();
            int bndH = br.ReadUInt16();
            int texId = br.ReadUInt16();

            if (srcW <= 0 || srcH <= 0 || texId < 0 || texId >= txtrEntryPtrs.Length) return null;

            Bitmap pageBmp = GetOrLoadTexturePage(fs, br, txtrEntryPtrs[texId], texId, pageCache);
            if (pageBmp == null) return null;
            if (srcX + srcW > pageBmp.Width || srcY + srcH > pageBmp.Height) return null;

            int outW = tightCrop ? srcW : Math.Max(bndW, tgtX + tgtW);
            int outH = tightCrop ? srcH : Math.Max(bndH, tgtY + tgtH);
            int dstX = tightCrop ? 0 : tgtX;
            int dstY = tightCrop ? 0 : tgtY;
            int dstW = tightCrop ? srcW : (tgtW > 0 ? tgtW : srcW);
            int dstH = tightCrop ? srcH : (tgtH > 0 ? tgtH : srcH);

            Bitmap frame = new Bitmap(outW, outH, PixelFormat.Format32bppArgb);
            using (Graphics g = Graphics.FromImage(frame))
            {
                g.Clear(Color.Transparent);
                g.InterpolationMode = InterpolationMode.NearestNeighbor;
                g.PixelOffsetMode = PixelOffsetMode.Half;
                g.DrawImage(
                    pageBmp,
                    new Rectangle(dstX, dstY, dstW, dstH),
                    new Rectangle(srcX, srcY, srcW, srcH),
                    GraphicsUnit.Pixel);
            }
            return frame;
        }

        private static Bitmap GetOrLoadTexturePage(
            FileStream fs,
            BinaryReader br,
            int entryOff,
            int texId,
            Dictionary<int, Bitmap> pageCache)
        {
            Bitmap cached;
            if (pageCache.TryGetValue(texId, out cached))
            {
                return cached;
            }

            if (entryOff <= 0 || entryOff + 16 > fs.Length) return null;
            int[] fieldOffsets = new int[] { 8, 12, 4, 16 };
            int pngStart = 0;

            for (int i = 0; i < fieldOffsets.Length; i++)
            {
                if (entryOff + fieldOffsets[i] + 4 > fs.Length) continue;
                fs.Position = entryOff + fieldOffsets[i];
                int cand = br.ReadInt32();
                if (cand > 1000 && cand + 16 < fs.Length)
                {
                    fs.Position = cand;
                    byte b0 = br.ReadByte();
                    byte b1 = br.ReadByte();
                    byte b2 = br.ReadByte();
                    byte b3 = br.ReadByte();
                    if (b0 == 0x89 && b1 == 0x50 && b2 == 0x4E && b3 == 0x47)
                    {
                        pngStart = cand;
                        break;
                    }
                }
            }

            if (pngStart <= 0) return null;

            long p = pngStart + 8L;
            while (p + 12 <= fs.Length)
            {
                fs.Position = p;
                byte[] hdr = br.ReadBytes(8);
                int chunkLen = ((int)hdr[0] << 24) | ((int)hdr[1] << 16) | ((int)hdr[2] << 8) | (int)hdr[3];
                if (chunkLen < 0 || p + 12L + chunkLen > fs.Length) return null;
                p += 12L + chunkLen;
                if (hdr[4] == (byte)'I' && hdr[5] == (byte)'E' && hdr[6] == (byte)'N' && hdr[7] == (byte)'D')
                {
                    break;
                }
            }

            int totalPngBytes = (int)(p - pngStart);
            if (totalPngBytes <= 32 || totalPngBytes > 32 * 1024 * 1024) return null;

            fs.Position = pngStart;
            byte[] pngBuf = br.ReadBytes(totalPngBytes);
            using (MemoryStream ms = new MemoryStream(pngBuf))
            using (Image decoded = Image.FromStream(ms))
            {
                Bitmap detached = new Bitmap(decoded.Width, decoded.Height, PixelFormat.Format32bppArgb);
                using (Graphics g = Graphics.FromImage(detached))
                {
                    g.DrawImage(decoded, new Rectangle(0, 0, decoded.Width, decoded.Height));
                }
                pageCache[texId] = detached;
                return detached;
            }
        }

        public void Dispose()
        {
            DisposeBmp(ref WindowFrame);
            DisposeBmp(ref HeaderBar);
            DisposeBmp(ref HeaderBarHot);
            DisposeBmp(ref TileWell);
            DisposeBmp(ref BtnNormal);
            DisposeBmp(ref BtnHover);
            DisposeBmp(ref BtnMuted);
            DisposeBmp(ref BtnGreenNormal);
            DisposeBmp(ref BtnGreenHover);
            DisposeBmp(ref OptionsBadge);
            DisposeBmp(ref WindowTabTinted);
            DisposeBmp(ref Birdukus);
            DisposeBmp(ref SaveBucket);
            DisposeBmp(ref IceCream);
            DisposeBmp(ref FilmBottle);
            DisposeBmp(ref HeroWum);
            if (Wums != null)
            {
                for (int i = 0; i < Wums.Length; i++)
                {
                    Bitmap w = Wums[i];
                    DisposeBmp(ref w);
                    Wums[i] = null;
                }
            }
        }

        private static void DisposeBmp(ref Bitmap bmp)
        {
            if (bmp != null)
            {
                try { bmp.Dispose(); } catch { }
                bmp = null;
            }
        }
    }

    internal enum WuppoButtonIcon
    {
        None,
        PlayHero,
        UnpackRoot,
        RestoreClean,
        OpenFolder
    }

    internal sealed class WuppoSpriteButton : Control
    {
        private readonly Func<WuppoSpriteBank> _bankProvider;
        private readonly float _dpiScale;
        private bool _hovered;
        private bool _pressed;

        public bool IsPrimaryEmerald;
        public WuppoButtonIcon IconKind;

        public WuppoSpriteButton(string text, Func<WuppoSpriteBank> bankProvider, float dpiScale, bool primaryEmerald, WuppoButtonIcon iconKind)
        {
            SetStyle(
                ControlStyles.AllPaintingInWmPaint |
                ControlStyles.UserPaint |
                ControlStyles.OptimizedDoubleBuffer |
                ControlStyles.ResizeRedraw |
                ControlStyles.SupportsTransparentBackColor |
                ControlStyles.StandardClick,
                true);
            DoubleBuffered = true;
            BackColor = Color.Transparent;
            ForeColor = Color.FromArgb(255, 248, 240);
            Cursor = Cursors.Hand;
            Text = text;
            _bankProvider = bankProvider;
            _dpiScale = dpiScale;
            IsPrimaryEmerald = primaryEmerald;
            IconKind = iconKind;
        }

        private int S(int px)
        {
            return (int)Math.Round(px * _dpiScale);
        }

        protected override void OnMouseEnter(EventArgs e)
        {
            base.OnMouseEnter(e);
            _hovered = true;
            Invalidate();
        }

        protected override void OnMouseLeave(EventArgs e)
        {
            base.OnMouseLeave(e);
            _hovered = false;
            _pressed = false;
            Invalidate();
        }

        protected override void OnMouseDown(MouseEventArgs e)
        {
            base.OnMouseDown(e);
            if (e.Button == MouseButtons.Left && Enabled)
            {
                _pressed = true;
                Invalidate();
            }
        }

        protected override void OnMouseUp(MouseEventArgs e)
        {
            base.OnMouseUp(e);
            if (_pressed)
            {
                _pressed = false;
                Invalidate();
            }
        }

        protected override void OnEnabledChanged(EventArgs e)
        {
            base.OnEnabledChanged(e);
            Invalidate();
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = e.Graphics;
            g.SmoothingMode = SmoothingMode.AntiAlias;
            g.TextRenderingHint = System.Drawing.Text.TextRenderingHint.ClearTypeGridFit;

            int pressOff = (_pressed && Enabled) ? Math.Max(1, S(1)) : 0;
            Rectangle box = new Rectangle(0, pressOff, Width, Height - pressOff);

            WuppoSpriteBank bank = _bankProvider != null ? _bankProvider() : null;
            Bitmap skin = null;
            if (bank != null && bank.IsLoaded)
            {
                if (!Enabled)
                {
                    skin = bank.BtnMuted;
                }
                else if (IsPrimaryEmerald)
                {
                    skin = _hovered ? (bank.BtnGreenHover ?? bank.BtnGreenNormal) : bank.BtnGreenNormal;
                }
                else
                {
                    skin = _hovered ? (bank.BtnHover ?? bank.BtnNormal) : bank.BtnNormal;
                }
            }

            if (skin != null)
            {
                WuppoUiPaint.DrawNineSlice(g, skin, box, 7, S(9), true);
            }
            else
            {
                Color fill = !Enabled
                    ? Color.FromArgb(105, 36, 40)
                    : (IsPrimaryEmerald
                        ? (_hovered ? Color.FromArgb(58, 198, 130) : Color.FromArgb(44, 158, 102))
                        : (_hovered ? Color.FromArgb(218, 52, 52) : Color.FromArgb(168, 36, 38)));
                Color border = IsPrimaryEmerald
                    ? Color.FromArgb(22, 82, 50)
                    : Color.FromArgb(78, 14, 18);

                Rectangle rFill = new Rectangle(box.X + 1, box.Y + 1, box.Width - 3, box.Height - 3);
                using (GraphicsPath gp = WuppoUiPaint.CreateRoundRect(rFill, S(8)))
                using (SolidBrush br = new SolidBrush(fill))
                using (Pen pen = new Pen(border, Math.Max(1.5f, _dpiScale * 1.6f)))
                {
                    g.FillPath(br, gp);
                    g.DrawPath(pen, gp);
                }
            }

            Color fg = Enabled ? Color.FromArgb(255, 250, 244) : Color.FromArgb(178, 145, 145);
            TextFormatFlags textFlags = TextFormatFlags.NoPadding | TextFormatFlags.SingleLine | TextFormatFlags.NoPrefix;
            Size textSz = TextRenderer.MeasureText(g, Text, Font, new Size(Width, Height), textFlags);

            int centerY = box.Y + box.Height / 2;

            if (IconKind == WuppoButtonIcon.PlayHero)
            {
                int playW = S(11);
                int playH = S(12);
                int gapL = S(6);
                bool hasWum = (bank != null && bank.HeroWum != null);
                int wumSz = hasWum ? S(20) : 0;
                int gapR = hasWum ? S(6) : 0;

                int totalHeroW = playW + gapL + textSz.Width + gapR + wumSz;
                int curX = Math.Max(S(6), (Width - totalHeroW) / 2);

                Point[] tri = new Point[]
                {
                    new Point(curX + 1, centerY - playH / 2 + 1),
                    new Point(curX + playW, centerY + 1),
                    new Point(curX + 1, centerY + playH / 2 + 1)
                };
                using (SolidBrush shBr = new SolidBrush(Color.FromArgb(52, 8, 12)))
                {
                    g.FillPolygon(shBr, tri);
                }
                Point[] triFg = new Point[]
                {
                    new Point(curX, centerY - playH / 2),
                    new Point(curX + playW - 1, centerY),
                    new Point(curX, centerY + playH / 2)
                };
                using (SolidBrush fgBr = new SolidBrush(fg))
                {
                    g.FillPolygon(fgBr, triFg);
                }
                curX += playW + gapL;

                Point heroTextPt = new Point(curX, centerY - textSz.Height / 2);
                TextRenderer.DrawText(
                    g,
                    Text,
                    Font,
                    new Point(heroTextPt.X + 1, heroTextPt.Y + 2),
                    IsPrimaryEmerald ? Color.FromArgb(14, 58, 34) : Color.FromArgb(52, 8, 12),
                    textFlags);
                TextRenderer.DrawText(
                    g,
                    Text,
                    Font,
                    heroTextPt,
                    fg,
                    textFlags);
                curX += textSz.Width + gapR;

                if (hasWum)
                {
                    WuppoUiPaint.DrawPixelSprite(g, bank.HeroWum, new Rectangle(curX, centerY - wumSz / 2 - S(1), wumSz, wumSz));
                }
                return;
            }

            int iconW = 0;
            int iconGap = S(7);
            if (IconKind != WuppoButtonIcon.None)
            {
                iconW = IsPrimaryEmerald ? S(20) : S(16);
                iconGap = IsPrimaryEmerald ? S(9) : S(7);
            }

            int totalW = textSz.Width + (iconW > 0 ? (iconW + iconGap) : 0);
            int startX = Math.Max(S(8), (Width - totalW) / 2);

            if (iconW > 0)
            {
                DrawVectorIcon(g, new Rectangle(startX, centerY - iconW / 2, iconW, iconW), fg);
                startX += iconW + iconGap;
            }

            Point textPt = new Point(startX, centerY - textSz.Height / 2);
            TextRenderer.DrawText(
                g,
                Text,
                Font,
                new Point(textPt.X + 1, textPt.Y + 2),
                IsPrimaryEmerald ? Color.FromArgb(14, 58, 34) : Color.FromArgb(52, 8, 12),
                textFlags);
            TextRenderer.DrawText(
                g,
                Text,
                Font,
                textPt,
                fg,
                textFlags);
        }

        private void DrawVectorIcon(Graphics g, Rectangle r, Color fg)
        {
            float pw = Math.Max(1.6f, (IsPrimaryEmerald ? 2.0f : 1.7f) * _dpiScale);
            using (Pen pen = new Pen(fg, pw))
            {
                pen.StartCap = LineCap.Round;
                pen.EndCap = LineCap.Round;
                pen.LineJoin = LineJoin.Round;

                if (IconKind == WuppoButtonIcon.UnpackRoot)
                {
                    int mx = r.X + r.Width / 2;
                    int arrowBot = r.Bottom - S(6);
                    int wing = Math.Max(S(4), r.Width / 4);
                    g.DrawLine(pen, mx, r.Y + S(2), mx, arrowBot);
                    g.DrawLine(pen, mx - wing, arrowBot - wing, mx, arrowBot);
                    g.DrawLine(pen, mx + wing, arrowBot - wing, mx, arrowBot);
                    g.DrawLine(pen, r.X + S(2), r.Bottom - S(6), r.X + S(2), r.Bottom - S(2));
                    g.DrawLine(pen, r.X + S(2), r.Bottom - S(2), r.Right - S(2), r.Bottom - S(2));
                    g.DrawLine(pen, r.Right - S(2), r.Bottom - S(6), r.Right - S(2), r.Bottom - S(2));
                }
                else if (IconKind == WuppoButtonIcon.RestoreClean)
                {
                    Rectangle arcR = new Rectangle(r.X + S(2), r.Y + S(2), r.Width - S(4), r.Height - S(4));
                    g.DrawArc(pen, arcR, -45, 280);
                    g.DrawLine(pen, r.X + S(4), r.Y + S(2), r.X + S(2), r.Y + S(6));
                    g.DrawLine(pen, r.X + S(2), r.Y + S(6), r.X + S(7), r.Y + S(6));
                }
                else if (IconKind == WuppoButtonIcon.OpenFolder)
                {
                    int x1 = r.X + S(1);
                    int x2 = r.Right - S(1);
                    int y1 = r.Y + S(3);
                    int y2 = r.Bottom - S(2);
                    Point[] folder = new Point[]
                    {
                        new Point(x1, y1 + S(2)),
                        new Point(x1, y1),
                        new Point(x1 + S(6), y1),
                        new Point(x1 + S(8), y1 + S(2)),
                        new Point(x2, y1 + S(2)),
                        new Point(x2, y2),
                        new Point(x1, y2)
                    };
                    g.DrawPolygon(pen, folder);
                }
            }
        }
    }

    internal sealed class WuppoScrollGuideBox : Control
    {
        private struct GuideSection
        {
            public string Header;
            public Color HeaderColor;
            public string Body;
        }

        private readonly Func<WuppoSpriteBank> _bankProvider;
        private readonly float _dpiScale;
        private readonly Font _fontHeader;
        private readonly Font _fontBody;
        private readonly List<GuideSection> _sections = new List<GuideSection>();

        private int _scrollY;
        private int _maxScrollY;
        private int _contentHeight;

        private Rectangle _upBtnRect;
        private Rectangle _dnBtnRect;
        private Rectangle _trackRect;
        private Rectangle _thumbRect;

        private bool _draggingThumb;
        private int _dragStartMouseY;
        private int _dragStartScrollY;
        private int _hoverPart; // 0=none, 1=up, 2=down, 3=thumb

        public WuppoScrollGuideBox(Func<WuppoSpriteBank> bankProvider, float dpiScale, Font fontHeader, Font fontBody)
        {
            SetStyle(
                ControlStyles.AllPaintingInWmPaint |
                ControlStyles.UserPaint |
                ControlStyles.OptimizedDoubleBuffer |
                ControlStyles.ResizeRedraw |
                ControlStyles.Selectable,
                true);
            DoubleBuffered = true;
            TabStop = false;
            BackColor = Color.FromArgb(58, 12, 16);
            _bankProvider = bankProvider;
            _dpiScale = dpiScale;
            _fontHeader = fontHeader;
            _fontBody = fontBody;
        }

        private int S(int px)
        {
            return (int)Math.Round(px * _dpiScale);
        }

        public void AddSection(string header, Color headerColor, string body)
        {
            GuideSection sec;
            sec.Header = header;
            sec.HeaderColor = headerColor;
            sec.Body = body;
            _sections.Add(sec);
            Invalidate();
        }

        public void ScrollByWheel(int wheelDelta)
        {
            if (_maxScrollY <= 0) return;
            int step = S(38);
            int next = _scrollY - (wheelDelta > 0 ? step : -step);
            SetScrollY(next);
        }

        private void SetScrollY(int value)
        {
            int clamped = value;
            if (clamped < 0) clamped = 0;
            if (clamped > _maxScrollY) clamped = _maxScrollY;
            if (clamped != _scrollY)
            {
                _scrollY = clamped;
                UpdateScrollbarGeometry();
                Invalidate();
            }
        }

        private void UpdateScrollbarGeometry()
        {
            int barW = S(16);
            int margin = S(6);
            int barX = Width - barW - margin;
            int topY = margin;
            int botY = Height - margin;
            int btnH = S(16);

            _upBtnRect = new Rectangle(barX, topY, barW, btnH);
            _dnBtnRect = new Rectangle(barX, botY - btnH, barW, btnH);

            int trackTop = _upBtnRect.Bottom + S(2);
            int trackH = Math.Max(S(16), _dnBtnRect.Top - S(2) - trackTop);
            _trackRect = new Rectangle(barX, trackTop, barW, trackH);

            int viewportH = Math.Max(1, Height - S(16));
            if (_contentHeight <= viewportH || _maxScrollY <= 0)
            {
                _thumbRect = new Rectangle(barX + S(2), trackTop, barW - S(4), trackH);
            }
            else
            {
                int thumbH = Math.Max(S(28), (int)Math.Round((double)trackH * viewportH / _contentHeight));
                if (thumbH > trackH) thumbH = trackH;
                int travel = trackH - thumbH;
                int thumbY = trackTop + (travel > 0 ? (int)Math.Round((double)travel * _scrollY / _maxScrollY) : 0);
                _thumbRect = new Rectangle(barX + S(2), thumbY, barW - S(4), thumbH);
            }
        }

        protected override void OnMouseWheel(MouseEventArgs e)
        {
            base.OnMouseWheel(e);
            ScrollByWheel(e.Delta);
        }

        protected override void OnMouseDown(MouseEventArgs e)
        {
            base.OnMouseDown(e);
            if (e.Button != MouseButtons.Left) return;

            if (_upBtnRect.Contains(e.Location))
            {
                SetScrollY(_scrollY - S(34));
                return;
            }
            if (_dnBtnRect.Contains(e.Location))
            {
                SetScrollY(_scrollY + S(34));
                return;
            }
            if (_thumbRect.Contains(e.Location) && _maxScrollY > 0)
            {
                _draggingThumb = true;
                _dragStartMouseY = e.Y;
                _dragStartScrollY = _scrollY;
                Capture = true;
                Invalidate();
                return;
            }
            if (_trackRect.Contains(e.Location) && _maxScrollY > 0)
            {
                int page = Math.Max(S(60), Height - S(40));
                if (e.Y < _thumbRect.Top)
                {
                    SetScrollY(_scrollY - page);
                }
                else if (e.Y > _thumbRect.Bottom)
                {
                    SetScrollY(_scrollY + page);
                }
            }
        }

        protected override void OnMouseMove(MouseEventArgs e)
        {
            base.OnMouseMove(e);
            if (_draggingThumb)
            {
                int travel = _trackRect.Height - _thumbRect.Height;
                if (travel > 0 && _maxScrollY > 0)
                {
                    int dy = e.Y - _dragStartMouseY;
                    int next = _dragStartScrollY + (int)Math.Round((double)dy * _maxScrollY / travel);
                    SetScrollY(next);
                }
                return;
            }

            int part = 0;
            if (_upBtnRect.Contains(e.Location)) part = 1;
            else if (_dnBtnRect.Contains(e.Location)) part = 2;
            else if (_thumbRect.Contains(e.Location)) part = 3;

            if (part != _hoverPart)
            {
                _hoverPart = part;
                Cursor = part != 0 ? Cursors.Hand : Cursors.Default;
                Invalidate();
            }
        }

        protected override void OnMouseUp(MouseEventArgs e)
        {
            base.OnMouseUp(e);
            if (_draggingThumb)
            {
                _draggingThumb = false;
                Capture = false;
                Invalidate();
            }
        }

        protected override void OnMouseLeave(EventArgs e)
        {
            base.OnMouseLeave(e);
            if (!_draggingThumb && _hoverPart != 0)
            {
                _hoverPart = 0;
                Cursor = Cursors.Default;
                Invalidate();
            }
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = e.Graphics;
            g.SmoothingMode = SmoothingMode.AntiAlias;
            g.TextRenderingHint = System.Drawing.Text.TextRenderingHint.ClearTypeGridFit;

            Rectangle outer = new Rectangle(0, 0, Width, Height);
            WuppoSpriteBank bank = _bankProvider != null ? _bankProvider() : null;
            if (bank != null && bank.IsLoaded && bank.TileWell != null)
            {
                WuppoUiPaint.DrawNineSlice(g, bank.TileWell, outer, 6, S(8), true);
                using (GraphicsPath gp = WuppoUiPaint.CreateRoundRect(outer, S(7)))
                using (SolidBrush overlay = new SolidBrush(Color.FromArgb(95, 16, 2, 4)))
                {
                    g.FillPath(overlay, gp);
                }
            }
            else
            {
                using (GraphicsPath gp = WuppoUiPaint.CreateRoundRect(outer, S(7)))
                using (SolidBrush br = new SolidBrush(Color.FromArgb(62, 12, 15)))
                using (Pen pen = new Pen(Color.FromArgb(46, 6, 9), 1.5f))
                {
                    g.FillPath(br, gp);
                    g.DrawPath(pen, gp);
                }
            }

            int barAreaW = S(26);
            int padL = S(12);
            int padT = S(8);
            int viewportW = Math.Max(S(100), Width - padL - barAreaW - S(6));
            int viewportH = Math.Max(S(40), Height - padT * 2);

            TextFormatFlags hdrFlags = TextFormatFlags.NoPadding | TextFormatFlags.WordBreak | TextFormatFlags.NoPrefix;
            TextFormatFlags bodyFlags = TextFormatFlags.NoPadding | TextFormatFlags.WordBreak | TextFormatFlags.TextBoxControl | TextFormatFlags.NoPrefix;

            int[] hdrHeights = new int[_sections.Count];
            int[] bodyHeights = new int[_sections.Count];
            int totalH = S(2);

            for (int i = 0; i < _sections.Count; i++)
            {
                Size hSz = TextRenderer.MeasureText(g, _sections[i].Header, _fontHeader, new Size(viewportW, 2000), hdrFlags);
                Size bSz = TextRenderer.MeasureText(g, _sections[i].Body, _fontBody, new Size(viewportW - S(4), 4000), bodyFlags);
                hdrHeights[i] = hSz.Height;
                bodyHeights[i] = bSz.Height;
                totalH += hSz.Height + S(3) + bSz.Height;
                if (i + 1 < _sections.Count)
                {
                    totalH += S(10);
                }
            }
            totalH += S(6);

            _contentHeight = totalH;
            _maxScrollY = Math.Max(0, _contentHeight - viewportH);
            if (_scrollY > _maxScrollY) _scrollY = _maxScrollY;
            UpdateScrollbarGeometry();

            Region oldClip = g.Clip;
            Rectangle clipRect = new Rectangle(padL - S(2), padT, viewportW + S(4), viewportH);
            g.SetClip(clipRect);

            int curY = padT - _scrollY;
            for (int i = 0; i < _sections.Count; i++)
            {
                int secH = hdrHeights[i] + S(3) + bodyHeights[i];
                if (curY + secH >= padT - S(4) && curY <= padT + viewportH + S(4))
                {
                    Rectangle hRect = new Rectangle(padL, curY, viewportW, hdrHeights[i] + S(2));
                    TextRenderer.DrawText(g, _sections[i].Header, _fontHeader, hRect, _sections[i].HeaderColor, hdrFlags);

                    Rectangle bRect = new Rectangle(padL + S(2), curY + hdrHeights[i] + S(3), viewportW - S(4), bodyHeights[i] + S(4));
                    TextRenderer.DrawText(g, _sections[i].Body, _fontBody, bRect, Color.FromArgb(246, 238, 232), bodyFlags);
                }
                curY += secH + S(10);
            }

            g.Clip = oldClip;

            // Draw Wuppo crimson custom scrollbar on the right
            Rectangle fullTrack = new Rectangle(_upBtnRect.X, _upBtnRect.Y, _upBtnRect.Width, _dnBtnRect.Bottom - _upBtnRect.Y);
            using (GraphicsPath gp = WuppoUiPaint.CreateRoundRect(fullTrack, S(4)))
            using (SolidBrush trackBr = new SolidBrush(Color.FromArgb(145, 34, 6, 10)))
            using (Pen trackPen = new Pen(Color.FromArgb(90, 195, 110, 110), 1f))
            {
                g.FillPath(trackBr, gp);
                g.DrawPath(trackPen, gp);
            }

            DrawScrollArrowButton(g, _upBtnRect, true, _hoverPart == 1 && _scrollY > 0, _scrollY > 0);
            DrawScrollArrowButton(g, _dnBtnRect, false, _hoverPart == 2 && _scrollY < _maxScrollY, _scrollY < _maxScrollY);

            Color thumbCol = (_draggingThumb || _hoverPart == 3)
                ? Color.FromArgb(196, 58, 62)
                : Color.FromArgb(146, 40, 44);
            using (GraphicsPath tgp = WuppoUiPaint.CreateRoundRect(_thumbRect, S(3)))
            using (SolidBrush tbr = new SolidBrush(thumbCol))
            using (Pen tpen = new Pen(Color.FromArgb(140, 255, 195, 185), 1f))
            {
                g.FillPath(tbr, tgp);
                g.DrawPath(tpen, tgp);
            }
        }

        private void DrawScrollArrowButton(Graphics g, Rectangle r, bool up, bool hovered, bool active)
        {
            if (hovered)
            {
                using (GraphicsPath gp = WuppoUiPaint.CreateRoundRect(new Rectangle(r.X + 1, r.Y + 1, r.Width - 2, r.Height - 2), S(3)))
                using (SolidBrush br = new SolidBrush(Color.FromArgb(150, 185, 48, 52)))
                {
                    g.FillPath(br, gp);
                }
            }

            int cx = r.X + r.Width / 2;
            int cy = r.Y + r.Height / 2;
            int hw = Math.Max(3, S(4));
            int hh = Math.Max(2, S(3));
            Point[] pts = up
                ? new Point[] { new Point(cx, cy - hh), new Point(cx - hw, cy + hh), new Point(cx + hw, cy + hh) }
                : new Point[] { new Point(cx, cy + hh), new Point(cx - hw, cy - hh), new Point(cx + hw, cy - hh) };

            Color arrowCol = active ? Color.FromArgb(240, 215, 205) : Color.FromArgb(120, 150, 115, 115);
            using (SolidBrush br = new SolidBrush(arrowCol))
            {
                g.FillPolygon(br, pts);
            }
        }
    }

    internal sealed class LauncherForm : Form
    {
        private readonly float _dpiScale;
        private readonly LauncherEngine _engine;
        private WuppoSpriteBank _sprites;
        private string _spriteDirLoaded = "";

        private TextBox _txtDir;
        private string _statusText = "";
        private bool _statusReady;

        private WuppoSpriteButton _btnBrowse;
        private WuppoSpriteButton _btnDetect;
        private WuppoSpriteButton _btnLaunch;
        private WuppoSpriteButton _btnUnpackRoot;
        private WuppoSpriteButton _btnRestore;
        private WuppoSpriteButton _btnOpenLogs;
        private WuppoScrollGuideBox _guideScrollBox;

        private Font _fontTitle;
        private Font _fontSubtitle;
        private Font _fontSection;
        private Font _fontStatus;
        private Font _fontGuideHdr;
        private Font _fontGuideBody;

        private static readonly Color SkyTop       = Color.FromArgb(22, 32, 48);
        private static readonly Color SkyBottom    = Color.FromArgb(38, 53, 74);
        private static readonly Color WellInputBg  = Color.FromArgb(80, 18, 20);
        private static readonly Color TextCream    = Color.FromArgb(255, 248, 240);
        private static readonly Color TextSoftGold = Color.FromArgb(255, 224, 182);
        private static readonly Color GoldHeader   = Color.FromArgb(255, 226, 130);
        private static readonly Color StatusOkCol  = Color.FromArgb(138, 255, 182);
        private static readonly Color StatusWarnCol = Color.FromArgb(255, 214, 118);

        private int S(int px)
        {
            return (int)Math.Round(px * _dpiScale);
        }

        public LauncherForm()
        {
            SetStyle(
                ControlStyles.AllPaintingInWmPaint |
                ControlStyles.UserPaint |
                ControlStyles.OptimizedDoubleBuffer |
                ControlStyles.ResizeRedraw,
                true);
            DoubleBuffered = true;

            using (Graphics g = Graphics.FromHwnd(IntPtr.Zero))
            {
                _dpiScale = g.DpiX / 96f;
                if (_dpiScale < 1f) _dpiScale = 1f;
            }

            _engine = new LauncherEngine();

            Text = "Wuppo: Definitive Edition 在线联机启动器 (免安装绿色版)";
            BackColor = SkyTop;
            ForeColor = TextCream;
            Font = new Font("Microsoft YaHei UI", 9.2f, FontStyle.Regular);
            FormBorderStyle = FormBorderStyle.FixedSingle;
            MaximizeBox = false;
            StartPosition = FormStartPosition.CenterScreen;
            ClientSize = new Size(S(720), S(608));

            _fontTitle     = new Font("Microsoft YaHei UI", 13.0f, FontStyle.Bold);
            _fontSubtitle  = new Font("Microsoft YaHei UI", 8.5f, FontStyle.Regular);
            _fontSection   = new Font("Microsoft YaHei UI", 9.2f, FontStyle.Bold);
            _fontStatus    = new Font("Microsoft YaHei UI", 8.8f, FontStyle.Bold);
            _fontGuideHdr  = new Font("Microsoft YaHei UI", 8.8f, FontStyle.Bold);
            _fontGuideBody = new Font("Microsoft YaHei UI", 8.4f, FontStyle.Regular);

            try
            {
                Icon selfIcon = Icon.ExtractAssociatedIcon(Application.ExecutablePath);
                if (selfIcon != null) Icon = selfIcon;
            }
            catch { }

            BuildUi();
            AutoDetectAndRefresh();
        }

        protected override void Dispose(bool disposing)
        {
            if (disposing)
            {
                if (_sprites != null) { _sprites.Dispose(); _sprites = null; }
                if (_fontTitle != null) _fontTitle.Dispose();
                if (_fontSubtitle != null) _fontSubtitle.Dispose();
                if (_fontSection != null) _fontSection.Dispose();
                if (_fontStatus != null) _fontStatus.Dispose();
                if (_fontGuideHdr != null) _fontGuideHdr.Dispose();
                if (_fontGuideBody != null) _fontGuideBody.Dispose();
            }
            base.Dispose(disposing);
        }

        private WuppoSpriteBank GetSpriteBank()
        {
            return _sprites;
        }

        private void EnsureSpritesForDir(string dir)
        {
            if (string.IsNullOrEmpty(dir) || !Directory.Exists(dir)) return;
            string full;
            try { full = Path.GetFullPath(dir).TrimEnd('\\', '/'); }
            catch { return; }

            if (_sprites != null && _sprites.IsLoaded &&
                string.Equals(_spriteDirLoaded, full, StringComparison.OrdinalIgnoreCase))
            {
                return;
            }

            WuppoSpriteBank loaded = WuppoSpriteBank.TryLoadFromDirectory(full);
            if (loaded != null && loaded.IsLoaded)
            {
                if (_sprites != null) _sprites.Dispose();
                _sprites = loaded;
                _spriteDirLoaded = full;
                Invalidate(true);
            }
        }

        private void BuildUi()
        {
            _txtDir = new TextBox();
            _txtDir.BorderStyle = BorderStyle.None;
            _txtDir.BackColor = WellInputBg;
            _txtDir.ForeColor = TextCream;
            _txtDir.Font = new Font("Microsoft YaHei UI", 9.5f, FontStyle.Regular);
            _txtDir.Location = new Point(S(46), S(150));
            _txtDir.Size = new Size(S(440), S(20));
            _txtDir.TextChanged += OnDirTextChanged;
            Controls.Add(_txtDir);

            _btnBrowse = new WuppoSpriteButton("浏览选择...", GetSpriteBank, _dpiScale, false, WuppoButtonIcon.None);
            _btnBrowse.Font = new Font("Microsoft YaHei UI", 9.0f, FontStyle.Bold);
            _btnBrowse.Location = new Point(S(506), S(142));
            _btnBrowse.Size = new Size(S(94), S(34));
            _btnBrowse.Click += OnBrowseClick;
            Controls.Add(_btnBrowse);

            _btnDetect = new WuppoSpriteButton("自动定位", GetSpriteBank, _dpiScale, false, WuppoButtonIcon.None);
            _btnDetect.Font = new Font("Microsoft YaHei UI", 9.0f, FontStyle.Bold);
            _btnDetect.Location = new Point(S(606), S(142));
            _btnDetect.Size = new Size(S(80), S(34));
            _btnDetect.Click += delegate { AutoDetectAndRefresh(); };
            Controls.Add(_btnDetect);

            _btnUnpackRoot = new WuppoSpriteButton("解压到游戏根目录", GetSpriteBank, _dpiScale, true, WuppoButtonIcon.UnpackRoot);
            _btnUnpackRoot.Font = new Font("Microsoft YaHei UI", 11.8f, FontStyle.Bold);
            _btnUnpackRoot.Location = new Point(S(34), S(220));
            _btnUnpackRoot.Size = new Size(S(652), S(50));
            _btnUnpackRoot.Click += OnUnpackToGameRootClick;
            Controls.Add(_btnUnpackRoot);

            _btnLaunch = new WuppoSpriteButton("启动免解压覆盖版", GetSpriteBank, _dpiScale, false, WuppoButtonIcon.PlayHero);
            _btnLaunch.Font = new Font("Microsoft YaHei UI", 9.3f, FontStyle.Bold);
            _btnLaunch.Location = new Point(S(34), S(278));
            _btnLaunch.Size = new Size(S(210), S(36));
            _btnLaunch.Click += OnLaunchSingleClick;
            Controls.Add(_btnLaunch);

            _btnRestore = new WuppoSpriteButton("还原纯原版并清理", GetSpriteBank, _dpiScale, false, WuppoButtonIcon.RestoreClean);
            _btnRestore.Font = new Font("Microsoft YaHei UI", 9.3f, FontStyle.Bold);
            _btnRestore.Location = new Point(S(255), S(278));
            _btnRestore.Size = new Size(S(210), S(36));
            _btnRestore.Click += OnRestoreVanillaClick;
            Controls.Add(_btnRestore);

            _btnOpenLogs = new WuppoSpriteButton("打开存档与日志目录", GetSpriteBank, _dpiScale, false, WuppoButtonIcon.OpenFolder);
            _btnOpenLogs.Font = new Font("Microsoft YaHei UI", 9.3f, FontStyle.Bold);
            _btnOpenLogs.Location = new Point(S(476), S(278));
            _btnOpenLogs.Size = new Size(S(210), S(36));
            _btnOpenLogs.Click += OnOpenLogsClick;
            Controls.Add(_btnOpenLogs);

            _guideScrollBox = new WuppoScrollGuideBox(GetSpriteBank, _dpiScale, _fontGuideHdr, _fontGuideBody);
            _guideScrollBox.Location = new Point(S(34), S(350));
            _guideScrollBox.Size = new Size(S(652), S(228));
            _guideScrollBox.AddSection(
                "【1. Steam 正版好友免组网穿透联机（推荐 · 无需虚拟局域网）】",
                Color.FromArgb(145, 255, 192),
                "• 房主 (1P)：进入主菜单【在线联机】或局内按 F8 点【创建房间】；点【邀请好友】即可呼出 Shift+Tab 发送邀请。\n" +
                "• 好友 (2P~4P)：免覆盖模式下请先点【启动免解压覆盖版】进游戏再接邀请或点【搜 Steam 房】（若想未开游戏直接点邀请冷启动进房，点上方【解压到游戏根目录】即可）。");
            _guideScrollBox.AddSection(
                "【2. 免 Steam 版 & 正版与免 Steam 版混合联机（默认端口 25777）】",
                Color.FromArgb(155, 226, 255),
                "• 免 Steam 版建房自动启用 25777 端口直连；同局域网或虚拟局域网（Radmin LAN / Tailscale / ZeroTier）下输入 房主IP:25777 点【加入房间】即可进同一房间（正版房主可同时接待 Steam 好友与 IP 直连好友）。");
            _guideScrollBox.AddSection(
                "【3. 局内快捷键与核心联机特性】",
                Color.FromArgb(255, 225, 138),
                "• F8 管理房间 / Boss 血量倍率 / 乌姆配色；Esc 暂停地图查看延迟与队友位置；Boss 战倒地自动移交控怪权、击败 Boss 自动 45% 血起身，全队阵亡统一回档；返回主菜单切换存档不断联。");
            _guideScrollBox.AddSection(
                "【4. 两种模式区别与一键纯净还原】",
                Color.FromArgb(255, 198, 176),
                "• 【解压到游戏根目录】：自动备份原版后将联机补丁解压进根目录，之后从 Steam 直接点开始游戏或双击 Wuppo.exe 均直进联机。\n" +
                "• 【启动免解压覆盖版】：不改动原有 data.win，通过独立缓存包 data_coop.win 免覆盖启动；随时点【还原纯原版并清理】即可一键恢复纯原版。");
            Controls.Add(_guideScrollBox);
        }

        protected override void OnMouseWheel(MouseEventArgs e)
        {
            base.OnMouseWheel(e);
            if (_guideScrollBox != null)
            {
                _guideScrollBox.ScrollByWheel(e.Delta);
            }
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = e.Graphics;
            g.SmoothingMode = SmoothingMode.AntiAlias;
            g.TextRenderingHint = System.Drawing.Text.TextRenderingHint.ClearTypeGridFit;

            // 1. Wuppo Twilight Sky Canvas Backdrop
            using (LinearGradientBrush skyBr = new LinearGradientBrush(ClientRectangle, SkyTop, SkyBottom, LinearGradientMode.Vertical))
            {
                g.FillRectangle(skyBr, ClientRectangle);
            }
            DrawSkyFireflies(g);

            Rectangle frameRect = new Rectangle(S(16), S(22), S(688), S(572));

            // Top-right Wuppo window tab + perched Birdukus above the frame rim
            if (_sprites != null && _sprites.IsLoaded)
            {
                if (_sprites.WindowTabTinted != null)
                {
                    WuppoUiPaint.DrawPixelSprite(g, _sprites.WindowTabTinted, new Rectangle(frameRect.Right - S(94), S(6), S(62), S(32)));
                }
                if (_sprites.Birdukus != null)
                {
                    WuppoUiPaint.DrawPixelSprite(g, _sprites.Birdukus, new Rectangle(frameRect.Right - S(77), S(2), S(26), S(24)));
                }
            }

            // 2. Main Wuppo Definitive Edition Dialog Window (sprOpDE_window 9-slice)
            if (_sprites != null && _sprites.IsLoaded && _sprites.WindowFrame != null)
            {
                WuppoUiPaint.DrawNineSlice(g, _sprites.WindowFrame, frameRect, 26, S(26), false);
            }
            else
            {
                using (GraphicsPath gp = WuppoUiPaint.CreateRoundRect(frameRect, S(18)))
                using (SolidBrush br = new SolidBrush(Color.FromArgb(109, 0, 18)))
                using (Pen pen = new Pen(Color.FromArgb(62, 6, 12), S(3)))
                {
                    g.FillPath(br, gp);
                    g.DrawPath(pen, gp);
                }
            }

            // 3. Header Banner (sprOpDE_header 9-slice, preserving text title + 4-Wum Co-op squad)
            Rectangle hdrRect = new Rectangle(S(34), S(36), S(652), S(68));
            if (_sprites != null && _sprites.IsLoaded && _sprites.HeaderBar != null)
            {
                WuppoUiPaint.DrawNineSlice(g, _sprites.HeaderBar, hdrRect, 10, S(12), true);
            }
            else
            {
                using (GraphicsPath gp = WuppoUiPaint.CreateRoundRect(hdrRect, S(10)))
                using (SolidBrush br = new SolidBrush(Color.FromArgb(148, 27, 27)))
                {
                    g.FillPath(br, gp);
                }
            }

            // Top-left Definitive Edition corner badge (sprOptionsBlock)
            if (_sprites != null && _sprites.IsLoaded && _sprites.OptionsBadge != null)
            {
                WuppoUiPaint.DrawPixelSprite(g, _sprites.OptionsBadge, new Rectangle(S(20), S(26), S(35), S(38)));
            }

            WuppoUiPaint.DrawShadowText(
                g,
                "Wuppo: Definitive Edition · 2~4人在线联机 MOD",
                _fontTitle,
                Color.FromArgb(255, 250, 236),
                new Point(S(56), S(44)));

            WuppoUiPaint.DrawShadowText(
                g,
                "免安装绿色启动器 · 支持正版与同版本 v1.0.65 免安装版混合联机（默认免覆盖原版文件）",
                _fontSubtitle,
                TextSoftGold,
                new Point(S(57), S(75)));

            // 4-Player Tinted Wum Squad + Ice Cream on right side of Header
            if (_sprites != null && _sprites.IsLoaded)
            {
                int wx = S(542);
                int[] bobOffsets = new int[] { 0, 2, 1, 3 };
                for (int i = 0; i < 4; i++)
                {
                    if (_sprites.Wums[i] != null)
                    {
                        WuppoUiPaint.DrawPixelSprite(
                            g,
                            _sprites.Wums[i],
                            new Rectangle(wx + i * S(27), S(43 + bobOffsets[i]), S(26), S(26)));
                    }
                }
                if (_sprites.IceCream != null)
                {
                    WuppoUiPaint.DrawPixelSprite(g, _sprites.IceCream, new Rectangle(wx + 4 * S(27) + S(2), S(47), S(25), S(20)));
                }
            }

            // 4. Section 1: Game Directory Slot (SaveBucket sprite + sprOpDE_tile recessed well)
            int dirLabelX = S(36);
            if (_sprites != null && _sprites.IsLoaded && _sprites.SaveBucket != null)
            {
                WuppoUiPaint.DrawPixelSprite(g, _sprites.SaveBucket, new Rectangle(S(35), S(113), S(22), S(22)));
                dirLabelX = S(62);
            }
            WuppoUiPaint.DrawShadowText(
                g,
                "游戏安装目录（支持 Steam 正版及同版本 v1.0.65 免安装版）：",
                _fontSection,
                TextCream,
                new Point(dirLabelX, S(116)));

            Rectangle dirSlotRect = new Rectangle(S(34), S(142), S(464), S(34));
            DrawTileWell(g, dirSlotRect, false);

            // Status Pill Bar
            Rectangle statusPill = new Rectangle(S(34), S(182), S(652), S(26));
            using (GraphicsPath gp = WuppoUiPaint.CreateRoundRect(statusPill, S(7)))
            using (SolidBrush br = new SolidBrush(Color.FromArgb(128, 30, 4, 8)))
            using (Pen pen = new Pen(Color.FromArgb(110, 255, 210, 190), 1f))
            {
                g.FillPath(br, gp);
                g.DrawPath(pen, gp);
            }
            TextRenderer.DrawText(
                g,
                _statusText,
                _fontStatus,
                new Rectangle(statusPill.X + S(12), statusPill.Y, statusPill.Width - S(24), statusPill.Height),
                _statusReady ? StatusOkCol : StatusWarnCol,
                TextFormatFlags.Left | TextFormatFlags.VerticalCenter | TextFormatFlags.EndEllipsis | TextFormatFlags.NoPadding | TextFormatFlags.NoPrefix);

            // 5. Section 3: Co-op Guide Header (scrollable box is rendered by _guideScrollBox)
            int guideLabelX = S(36);
            if (_sprites != null && _sprites.IsLoaded && _sprites.FilmBottle != null)
            {
                WuppoUiPaint.DrawPixelSprite(g, _sprites.FilmBottle, new Rectangle(S(35), S(325), S(27), S(18)));
                guideLabelX = S(67);
            }
            WuppoUiPaint.DrawShadowText(
                g,
                "联机指南与内置快捷键说明（支持正版与同版本 v1.0.65 免 Steam 版混联）：",
                _fontSection,
                GoldHeader,
                new Point(guideLabelX, S(325)));
        }

        private void DrawSkyFireflies(Graphics g)
        {
            int[,] stars = new int[,]
            {
                { 28, 10, 3 }, { 112, 13, 2 }, { 235, 9, 3 }, { 368, 12, 2 },
                { 485, 10, 3 }, { 576, 12, 2 }, { 698, 11, 3 }, { 8, 160, 2 },
                { 711, 225, 3 }, { 7, 410, 3 }, { 710, 495, 2 }, { 360, 600, 2 }
            };
            using (SolidBrush br = new SolidBrush(Color.FromArgb(75, 255, 238, 185)))
            {
                for (int i = 0; i < stars.GetLength(0); i++)
                {
                    int sz = Math.Max(2, S(stars[i, 2]));
                    g.FillEllipse(br, S(stars[i, 0]), S(stars[i, 1]), sz, sz);
                }
            }
        }

        private void DrawTileWell(Graphics g, Rectangle rect, bool darkenExtra)
        {
            if (_sprites != null && _sprites.IsLoaded && _sprites.TileWell != null)
            {
                WuppoUiPaint.DrawNineSlice(g, _sprites.TileWell, rect, 6, S(8), true);
                if (darkenExtra)
                {
                    using (GraphicsPath gp = WuppoUiPaint.CreateRoundRect(rect, S(7)))
                    using (SolidBrush overlay = new SolidBrush(Color.FromArgb(72, 18, 2, 5)))
                    {
                        g.FillPath(overlay, gp);
                    }
                }
            }
            else
            {
                using (GraphicsPath gp = WuppoUiPaint.CreateRoundRect(rect, S(7)))
                using (SolidBrush br = new SolidBrush(darkenExtra ? Color.FromArgb(66, 14, 16) : WellInputBg))
                using (Pen pen = new Pen(Color.FromArgb(52, 8, 10), 1.5f))
                {
                    g.FillPath(br, gp);
                    g.DrawPath(pen, gp);
                }
            }
        }

        private void DrawGuideSubCard(Graphics g, Rectangle cardRect, string header, Color headerCol, string body)
        {
            using (GraphicsPath gp = WuppoUiPaint.CreateRoundRect(cardRect, S(6)))
            using (SolidBrush br = new SolidBrush(Color.FromArgb(88, 22, 3, 6)))
            using (Pen pen = new Pen(Color.FromArgb(45, 255, 220, 205), 1f))
            {
                g.FillPath(br, gp);
                g.DrawPath(pen, gp);
            }

            TextRenderer.DrawText(
                g,
                header,
                _fontGuideHdr,
                new Point(cardRect.X + S(8), cardRect.Y + S(5)),
                headerCol,
                TextFormatFlags.NoPadding | TextFormatFlags.SingleLine);

            Rectangle bodyRect = new Rectangle(
                cardRect.X + S(10),
                cardRect.Y + S(24),
                cardRect.Width - S(18),
                cardRect.Height - S(27));

            TextRenderer.DrawText(
                g,
                body,
                _fontGuideBody,
                bodyRect,
                Color.FromArgb(245, 236, 230),
                TextFormatFlags.WordBreak | TextFormatFlags.NoPadding);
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
            EnsureSpritesForDir(dir);

            string detail;
            GameDirState st = _engine.InspectDirectory(dir, out detail);
            _statusText = detail;

            bool ready = (st == GameDirState.VanillaClean ||
                          st == GameDirState.VanillaWithCoopCache ||
                          st == GameDirState.SteamDefaultCoopWithBackup ||
                          st == GameDirState.SteamDefaultCoopNoBackup);

            _statusReady = ready;
            _btnLaunch.Enabled = ready;
            _btnUnpackRoot.Enabled = ready;
            _btnRestore.Enabled = (st != GameDirState.Invalid);
            Invalidate();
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
                _statusText = "正在校验并合成联机数据包，即将启动游戏...";
                _statusReady = true;
                Invalidate();
                Application.DoEvents();

                _engine.LaunchCoopInstance(dir);
                RefreshStatus();
                _statusText = "✔ 联机版 Wuppo 已启动！（原版 data.win 保持未修改状态）";
                Invalidate();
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

        private void OnUnpackToGameRootClick(object sender, EventArgs e)
        {
            string dir = _txtDir.Text.Trim();
            DialogResult dr = MessageBox.Show(
                this,
                "解压到游戏根目录后，无论是从 Steam 直接点击开始游戏、未开游戏接受好友 Steam 邀请冷启动，还是免安装版直接双击 Wuppo.exe，均会直接进入联机版。\n" +
                "（若不想改动原有的 data.win，也可点“否”并点击左下角【启动免解压覆盖版】游玩。）\n\n" +
                "本操作将：\n" +
                "1. 自动备份原版 data.win 为 data.win.vanilla_bak（含 SHA-256 校验）；\n" +
                "2. 将联机版 data.win 与 wuppo_steam.dll 解压写入游戏根目录。\n\n" +
                "随时可点击【还原纯原版并清理】一键恢复纯原版。是否继续？",
                "解压到游戏根目录",
                MessageBoxButtons.YesNo,
                MessageBoxIcon.Question);

            if (dr != DialogResult.Yes) return;

            try
            {
                Cursor = Cursors.WaitCursor;
                _engine.UnpackToGameRoot(dir);
                RefreshStatus();
                MessageBox.Show(
                    this,
                    "已成功解压联机补丁到游戏根目录！现在无论是从 Steam 直接点击开始游戏，还是免安装版直接双击 Wuppo.exe，均会默认加载联机 MOD。",
                    "解压成功",
                    MessageBoxButtons.OK,
                    MessageBoxIcon.Information);
            }
            catch (Exception ex)
            {
                MessageBox.Show(this, ex.Message, "解压失败", MessageBoxButtons.OK, MessageBoxIcon.Warning);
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
