using System;
using System.IO;
using System.Linq;
using UndertaleModLib;
using UndertaleModLib.Models;

EnsureDataLoaded();

int[] bossIds = { 888, 492, 552, 502, 505, 561, 520, 523, 672, 576, 529, 584, 742, 738, 740, 667, 725, 613, 663, 657, 674, 688, 743 };
foreach (int id in bossIds)
{
    if (id >= 0 && id < Data.GameObjects.Count)
    {
        var o = Data.GameObjects[id];
        Console.WriteLine($"[{id}] {o.Name.Content} | Spr={o.Sprite?.Name?.Content ?? "none"} | Parent={o.ParentId?.Name?.Content ?? "none"}");
    }
}
