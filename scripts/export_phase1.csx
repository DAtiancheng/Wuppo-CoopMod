using System;
using System.IO;
using System.Text;
using System.Linq;
using System.Threading.Tasks;
using System.Collections.Generic;
using UndertaleModLib;
using UndertaleModLib.Models;
using UndertaleModLib.Decompiler;

EnsureDataLoaded();

string ResolveModRoot([System.Runtime.CompilerServices.CallerFilePath] string scriptFile = "")
{
    string envRoot = Environment.GetEnvironmentVariable("WUPPO_COOP_MOD_ROOT");
    if (!string.IsNullOrWhiteSpace(envRoot) && Directory.Exists(envRoot))
        return Path.GetFullPath(envRoot);
    if (!string.IsNullOrWhiteSpace(scriptFile))
    {
        string fullScript = Path.GetFullPath(scriptFile);
        string scriptDir = Path.GetDirectoryName(fullScript);
        if (!string.IsNullOrEmpty(scriptDir))
        {
            string parentDir = Directory.GetParent(scriptDir)?.FullName;
            if (!string.IsNullOrEmpty(parentDir) && Directory.Exists(Path.Combine(parentDir, "scripts")))
                return parentDir;
            return scriptDir;
        }
    }
    return Path.GetFullPath(Directory.GetCurrentDirectory());
}

string outRoot = Path.Combine(ResolveModRoot(), "decompiled");
string codeDir = Path.Combine(outRoot, "code");
Directory.CreateDirectory(codeDir);

Console.WriteLine($"[Phase1Export] Loaded {Data.GeneralInfo?.DisplayName?.Content}, Bytecode={Data.GeneralInfo?.BytecodeVersion}, YYC={Data.IsYYC()}");

// 1. Export rm_startgame object instances & room order summary
var roomSb = new StringBuilder();
roomSb.AppendLine($"Total Rooms: {Data.Rooms.Count}");
for (int i = 0; i < Data.Rooms.Count; i++)
{
    var r = Data.Rooms[i];
    string ccName = r.CreationCodeId != null ? r.CreationCodeId.Name.Content : "none";
    roomSb.AppendLine($"[{i}] {r.Name.Content} ({r.Width}x{r.Height}, objs={r.GameObjects.Count}, cc={ccName})");
    if (i == 0 || r.Name.Content == "rm_startgame")
    {
        foreach (var go in r.GameObjects)
        {
            string oname = go.ObjectDefinition != null ? go.ObjectDefinition.Name.Content : "null";
            roomSb.AppendLine($"    inst id={go.InstanceID}: {oname} at ({go.X}, {go.Y})");
        }
    }
}
File.WriteAllText(Path.Combine(outRoot, "rooms_summary.txt"), roomSb.ToString(), Encoding.UTF8);

// 2. Export all root Code entries (ParentEntry == null) in parallel
GlobalDecompileContext globalCtx = new(Data);
Underanalyzer.Decompiler.IDecompileSettings settings = Data.ToolInfo.DecompilerSettings;
List<UndertaleCode> toDump = Data.Code.Where(c => c.ParentEntry is null).ToList();
Console.WriteLine($"[Phase1Export] Decompiling {toDump.Count} root GML code entries...");

int failCount = 0;
Parallel.ForEach(toDump, code =>
{
    string safeName = code.Name.Content;
    foreach (char bad in Path.GetInvalidFileNameChars())
        safeName = safeName.Replace(bad, '_');
    string path = Path.Combine(codeDir, safeName + ".gml");
    try
    {
        string gml = new Underanalyzer.Decompiler.DecompileContext(globalCtx, code, settings).DecompileToString();
        File.WriteAllText(path, gml, Encoding.UTF8);
    }
    catch (Exception e)
    {
        System.Threading.Interlocked.Increment(ref failCount);
        File.WriteAllText(path, "/* DECOMPILE ERROR:\n" + e.ToString() + "\n*/", Encoding.UTF8);
    }
});

Console.WriteLine($"[Phase1Export] Finished! Decompiled {toDump.Count} entries (failures: {failCount}) to {codeDir}");
