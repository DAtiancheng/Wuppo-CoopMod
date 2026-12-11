using System;
using System.Linq;
using UndertaleModLib;
using UndertaleModLib.Models;

EnsureDataLoaded();

Console.WriteLine($"GlobalInitScripts count: {Data.GlobalInitScripts.Count}");
for (int i = Math.Max(0, Data.GlobalInitScripts.Count - 10); i < Data.GlobalInitScripts.Count; i++)
{
    Console.WriteLine($"  GlobalInit[{i}]: {Data.GlobalInitScripts[i].Code?.Name?.Content}");
}

string[] checkScripts = { "scrDrawGui", "scrDrawChoiceWindow", "scrTitleScreenAction", "scrGetItemPosition", "scrBoboDraw", "scrCoopIsChinese", "scrCoopMenuDraw", "scrCoopInsertMainMenu" };
foreach (var sn in checkScripts)
{
    var scpt = Data.Scripts.ByName(sn);
    var fn = Data.Functions.ByName(sn);
    var fnGml = Data.Functions.ByName("gml_Script_" + sn);
    var codeGs = Data.Code.ByName("gml_GlobalScript_" + sn);
    var codeS = Data.Code.ByName("gml_Script_" + sn);
    Console.WriteLine($"=== {sn} ===");
    Console.WriteLine($"  Script: {(scpt != null ? scpt.Code?.Name?.Content : "NULL")}");
    Console.WriteLine($"  Func({sn}): {(fn != null ? fn.Name.Content : "NULL")}, Func(gml_Script_{sn}): {(fnGml != null ? fnGml.Name.Content : "NULL")}");
    if (codeGs != null)
        Console.WriteLine($"  codeGs: Len={codeGs.Length}, Off={codeGs.Offset}, Locals={codeGs.LocalsCount}, Children={codeGs.ChildEntries.Count}");
    if (codeS != null)
        Console.WriteLine($"  codeS:  Len={codeS.Length}, Off={codeS.Offset}, Locals={codeS.LocalsCount}, Parent={codeS.ParentEntry?.Name?.Content ?? "NULL"}");
}
