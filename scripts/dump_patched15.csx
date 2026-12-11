using System;
using System.IO;
using UndertaleModLib;
using UndertaleModLib.Decompiler;

EnsureDataLoaded();
GlobalDecompileContext globalCtx = new(Data);
var settings = Data.ToolInfo.DecompilerSettings;

string[] checkCodes = {
    "gml_Object_objSYSTEM_Step_0",
    "gml_Object_objPause_Create_0",
    "gml_Object_objPause_Step_0",
    "gml_Object_objPause_Alarm_0",
    "gml_Object_objController_Step_0",
    "gml_Object_objController_Step_2",
    "gml_Object_objMenuWindow_Create_0",
    "gml_GlobalScript_scrTitleScreenAction",
    "gml_Object_objPauseGameWindow_Create_0",
    "gml_Object_objPauseGameWindow_Step_0",
    "gml_GlobalScript_scrDrawChoiceWindow",
    "gml_GlobalScript_scrDrawGui",
    "gml_GlobalScript_scrGetItemPosition",
    "gml_GlobalScript_scrBoboDraw",
    "gml_Object_objBobo_Draw_0"
};

string verifyDir = @"c:\Antigravity\Wuppo-CoopMod\decompiled\verified_phase2";
Directory.CreateDirectory(verifyDir);
foreach (var cn in checkCodes)
{
    var code = Data.Code.ByName(cn);
    string gml = new Underanalyzer.Decompiler.DecompileContext(globalCtx, code, settings).DecompileToString();
    File.WriteAllText(Path.Combine(verifyDir, cn + ".gml"), gml);
}
Console.WriteLine("Dumped all 15 patched vanilla entries.");
