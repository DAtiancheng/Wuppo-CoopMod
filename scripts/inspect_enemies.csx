using System;
using System.IO;
using System.Linq;
using System.Collections.Generic;
using UndertaleModLib;
using UndertaleModLib.Models;

EnsureDataLoaded();

var parEnemy = Data.GameObjects.ByName("parEnemy");
if (parEnemy is null) throw new Exception("parEnemy not found");

bool IsDescendantOf(UndertaleGameObject obj, UndertaleGameObject targetParent)
{
    var cur = obj.ParentId;
    int guard = 0;
    while (cur != null && guard++ < 32)
    {
        if (cur == targetParent) return true;
        cur = cur.ParentId;
    }
    return false;
}

var lines = new List<string>();
lines.Add($"parEnemy ID={Data.GameObjects.IndexOf(parEnemy)}");

for (int i = 0; i < Data.GameObjects.Count; i++)
{
    var o = Data.GameObjects[i];
    if (o == parEnemy || IsDescendantOf(o, parEnemy))
    {
        var evSummary = new List<string>();
        for (int et = 0; et < o.Events.Count; et++)
        {
            foreach (var ev in o.Events[et])
            {
                evSummary.Add($"{(EventType)et}_{ev.EventSubtype}");
            }
        }
        string chain = o.Name.Content;
        var p = o.ParentId;
        while (p != null)
        {
            chain += " -> " + p.Name.Content;
            p = p.ParentId;
        }
        lines.Add($"[{i}] {chain} | Vis={o.Visible} Persist={o.Persistent} Spr={o.Sprite?.Name?.Content ?? "none"} | Events: {string.Join(", ", evSummary)}");
    }
}

File.WriteAllLines(@"c:\Antigravity\Wuppo-CoopMod\decompiled\enemies_hierarchy.txt", lines);
Console.WriteLine($"Dumped {lines.Count - 1} parEnemy objects.");
