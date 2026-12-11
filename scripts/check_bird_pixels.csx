using System;
using UndertaleModLib;
using UndertaleModLib.Util;

EnsureDataLoaded();
var spr = Data.Sprites.ByName("sprBirdukusWehaBody");
using var worker = new TextureWorker();
var img = worker.GetSpriteGraphic(spr, 0);
int rSum = 0, gSum = 0, bSum = 0, cnt = 0;
for (int y = 0; y < img.Height; y++)
{
    for (int x = 0; x < img.Width; x++)
    {
        var p = img[x, y];
        if (p.A > 200)
        {
            Console.WriteLine($"Pixel({x},{y}) = RGB({p.R},{p.G},{p.B})");
            rSum += p.R; gSum += p.G; bSum += p.B; cnt++;
            if (cnt >= 12) break;
        }
    }
    if (cnt >= 12) break;
}
