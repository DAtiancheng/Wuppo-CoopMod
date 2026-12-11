using System;
using System.IO;
using System.Linq;
using UndertaleModLib;
using UndertaleModLib.Models;
using UndertaleModLib.Decompiler;

EnsureDataLoaded();

GlobalDecompileContext globalCtx = new(Data);
var settings = Data.ToolInfo.DecompilerSettings;

string[] checkObjects = { "objCoopManager", "objCoopMenu", "obj_remote_wum", "obj_coop_atk_dummy" };
foreach (var oname in checkObjects)
{
    var obj = Data.GameObjects.ByName(oname);
    if (obj is null) throw new Exception("Missing object: " + oname);
    int totalEvents = obj.Events.Sum(evList => evList.Count);
    string parentName = obj.ParentId?.Name?.Content ?? "none";
    Console.WriteLine($"[Verify-P3] Object {oname} (ID={Data.GameObjects.IndexOf(obj)}, Persist={obj.Persistent}, Vis={obj.Visible}, Parent={parentName}, Spr={obj.Sprite?.Name?.Content ?? "none"}) -> {totalEvents} events");
}

string[] checkCodes = {
    "gml_GlobalScript_scrCoopCore",
    "gml_GlobalScript_scrCoopMenuDraw",
    "gml_GlobalScript_scrCoopCombat",
    "gml_GlobalScript_scrBossInitialize",
    "gml_GlobalScript_scrEnemyGetHit",
    "gml_GlobalScript_scrEnemyGotHit",
    "gml_Object_objPause_Create_0",
    "gml_Object_objSYSTEM_Step_0",
    "gml_Object_objBoboGumball_Alarm_0",
    "gml_Object_objBoboBazGumball_Alarm_0",
    "gml_Object_objBoboBazGumball_Destroy_0",
    "gml_Object_objBoboBluswaterShot3_Alarm_0",
    "gml_Object_objBoboKrantShot_Alarm_0",
    "gml_Object_objBoboPopoATK_Create_0",
    "gml_Object_objBobo_Alarm_1",
    "gml_GlobalScript_scrBoboHurt",
    "gml_GlobalScript_scrBoboHurtSmall",
    "gml_Object_objBobo_Alarm_0"
};

string verifyDir = @"c:\Antigravity\Wuppo-CoopMod\decompiled\verified_phase3";
Directory.CreateDirectory(verifyDir);

foreach (var cn in checkCodes)
{
    var code = Data.Code.ByName(cn);
    if (code is null) throw new Exception("Missing code: " + cn);
    string gml = new Underanalyzer.Decompiler.DecompileContext(globalCtx, code, settings).DecompileToString();
    File.WriteAllText(Path.Combine(verifyDir, cn + ".gml"), gml);
    Console.WriteLine($"[Verify-P3] Decompiled {cn} OK ({gml.Length} chars)");
}
Console.WriteLine("[Verify-P3] ALL PHASE 3 CHECKS PASSED!");
