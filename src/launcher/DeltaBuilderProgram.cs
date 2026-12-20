using System;
using System.Diagnostics;
using System.IO;

namespace WuppoCoop
{
    public static class DeltaBuilderProgram
    {
        public static int Main(string[] args)
        {
            if (args.Length < 3)
            {
                Console.Error.WriteLine("Usage: DeltaBuilder.exe <vanillaDataWin> <patchedDataWin> <outPatchFile>");
                return 1;
            }

            string vanillaPath = args[0];
            string patchedPath = args[1];
            string outPatchPath = args[2];

            Console.WriteLine("[DeltaBuilder] Reading vanilla: " + vanillaPath);
            byte[] vanilla = File.ReadAllBytes(vanillaPath);
            Console.WriteLine("[DeltaBuilder] Reading patched: " + patchedPath);
            byte[] patched = File.ReadAllBytes(patchedPath);

            string vShaHex = DeltaCodec.BytesToHex(DeltaCodec.ComputeSha256(vanilla));
            string pShaHex = DeltaCodec.BytesToHex(DeltaCodec.ComputeSha256(patched));
            Console.WriteLine("[DeltaBuilder] Vanilla SHA256: " + vShaHex + " (" + vanilla.Length + " bytes)");
            Console.WriteLine("[DeltaBuilder] Patched SHA256: " + pShaHex + " (" + patched.Length + " bytes)");

            Directory.CreateDirectory(Path.GetDirectoryName(Path.GetFullPath(outPatchPath)));

            Stopwatch sw = Stopwatch.StartNew();
            int copyCnt, xorCnt, litCnt;
            using (FileStream fs = File.Create(outPatchPath))
            {
                DeltaCodec.CreatePatch(vanilla, patched, fs, out copyCnt, out xorCnt, out litCnt);
            }
            sw.Stop();

            long patchBytes = new FileInfo(outPatchPath).Length;
            Console.WriteLine(string.Format(
                "[DeltaBuilder] Created patch '{0}' ({1:N0} bytes / {2:F2} KB) in {3} ms [COPY={4}, XOR={5}, LIT={6}]",
                outPatchPath, patchBytes, patchBytes / 1024.0, sw.ElapsedMilliseconds, copyCnt, xorCnt, litCnt));

            // Mandatory round-trip bit-exact verification
            sw.Restart();
            byte[] reconstructed;
            using (FileStream fs = File.OpenRead(outPatchPath))
            {
                reconstructed = DeltaCodec.ApplyPatch(vanilla, fs);
            }
            sw.Stop();

            if (!DeltaCodec.BytesEqual(patched, reconstructed))
            {
                Console.Error.WriteLine("[DeltaBuilder] FATAL: Reconstructed bytes do NOT match patched data.win!");
                return 2;
            }

            Console.WriteLine(string.Format(
                "[DeltaBuilder] Self-test PASSED! 100% bit-exact reconstruction ({0:N0} bytes) verified in {1} ms.",
                reconstructed.Length, sw.ElapsedMilliseconds));
            return 0;
        }
    }
}
