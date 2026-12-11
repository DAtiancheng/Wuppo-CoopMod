using System;
using System.Linq;
using UndertaleModLib;

EnsureDataLoaded();

string[] rms = { "rm_20_12", "rm_21_12", "rm_22_12", "rm_23_12" };
foreach (var rn in rms)
{
    var r = Data.Rooms.ByName(rn);
    if (r == null) continue;
    Console.WriteLine($"=== {rn} ({r.Width}x{r.Height}) ===");
    foreach (var go in r.GameObjects)
    {
        Console.WriteLine($"  {go.ObjectDefinition?.Name?.Content} at ({go.X},{go.Y}) scale=({go.ScaleX},{go.ScaleY})");
    }
}
