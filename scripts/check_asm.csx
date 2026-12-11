using System;
using System.IO;
using UndertaleModLib;
using UndertaleModLib.Decompiler;

EnsureDataLoaded();

string[] targets = {
    "gml_GlobalScript_scrCoopCore",
    "gml_Object_objController_Step_2",
    "gml_Object_objMenuWindow_Create_0",
    "gml_Object_objCoopManager_Step_0"
};

string outDir = @"c:\Antigravity\Wuppo-CoopMod\decompiled\asm_check";
Directory.CreateDirectory(outDir);

foreach (var t in targets)
{
    var c = Data.Code.ByName(t);
    string asm = c.Disassemble(Data.Variables, Data.CodeLocals.For(c));
    File.WriteAllText(Path.Combine(outDir, t + ".asm"), asm);
    Console.WriteLine($"Disassembled {t}: {asm.Length} chars");
}
