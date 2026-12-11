using System;
using System.IO;
using System.Linq;
using UndertaleModLib;
using UndertaleModLib.Models;
using UndertaleModLib.Decompiler;

EnsureDataLoaded();

GlobalDecompileContext globalCtx = new(Data);
var settings = Data.ToolInfo.DecompilerSettings;

string[] checkObjects = { "objCoopManager", "objCoopMenu", "obj_remote_wum" };
foreach (var oname in checkObjects)
{
    var obj = Data.GameObjects.ByName(oname);
    if (obj is null) throw new Exception("Missing object: " + oname);
    int totalEvents = obj.Events.Sum(evList => evList.Count);
    Console.WriteLine($"[Verify] Object {oname} (ID={Data.GameObjects.IndexOf(obj)}, Persist={obj.Persistent}, Vis={obj.Visible}, Spr={obj.Sprite?.Name?.Content ?? "none"}) -> {totalEvents} events:");
    for (int et = 0; et < obj.Events.Count; et++)
    {
        foreach (var ev in obj.Events[et])
        {
            string cname = ev.Actions.FirstOrDefault()?.CodeId?.Name?.Content ?? "null";
            Console.WriteLine($"    EventType={(EventType)et}, Subtype={ev.EventSubtype} -> {cname}");
        }
    }
}

string[] checkCodes = {
    "gml_GlobalScript_scrCoopCore",
    "gml_GlobalScript_scrCoopMenuDraw",
    "gml_Object_objSYSTEM_Step_0",
    "gml_Object_objPause_Create_0",
    "gml_Object_objMenuWindow_Create_0",
    "gml_GlobalScript_scrTitleScreenAction",
    "gml_Object_objPauseGameWindow_Create_0",
    "gml_Object_objPauseGameWindow_Step_0",
    "gml_GlobalScript_scrDrawChoiceWindow",
    "gml_GlobalScript_scrDrawGui",
    "gml_GlobalScript_scrGetItemPosition",
    "gml_Object_objBobo_Draw_0"
};

string verifyDir = @"c:\Antigravity\Wuppo-CoopMod\decompiled\verified_phase2";
Directory.CreateDirectory(verifyDir);

foreach (var cn in checkCodes)
{
    var code = Data.Code.ByName(cn);
    if (code is null) throw new Exception("Missing code: " + cn);
    string gml = new Underanalyzer.Decompiler.DecompileContext(globalCtx, code, settings).DecompileToString();
    File.WriteAllText(Path.Combine(verifyDir, cn + ".gml"), gml);
    Console.WriteLine($"[Verify] Decompiled {cn} OK ({gml.Length} chars)");
}
Console.WriteLine("[Verify] ALL PHASE 2 CHECKS PASSED!");
