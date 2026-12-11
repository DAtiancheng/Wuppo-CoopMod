using System;
using UndertaleModLib;

EnsureDataLoaded();
for (int i = 455; i <= 485; i++)
{
    if (i < Data.Sprites.Count)
    {
        Console.WriteLine($"Sprite[{i}] = {Data.Sprites[i].Name.Content} ({Data.Sprites[i].Width}x{Data.Sprites[i].Height}, frames={Data.Sprites[i].Textures.Count})");
    }
}
