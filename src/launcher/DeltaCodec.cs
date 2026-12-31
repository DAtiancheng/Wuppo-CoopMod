using System;
using System.Collections.Generic;
using System.IO;
using System.IO.Compression;
using System.Security.Cryptography;
using System.Text;

namespace WuppoCoop
{
    internal struct IffChunkInfo
    {
        public string Name;
        public int Offset;
        public int TotalLen;
    }

    public static class DeltaCodec
    {
        private const string PatchMagic = "WCP1";
        private const byte OP_COPY = 1;
        private const byte OP_XOR  = 2;
        private const byte OP_LIT  = 3;

        public static byte[] ComputeSha256(byte[] data)
        {
            using (SHA256 sha = SHA256.Create())
            {
                return sha.ComputeHash(data);
            }
        }

        public static byte[] ComputeFileSha256(string filePath)
        {
            using (FileStream fs = File.OpenRead(filePath))
            using (SHA256 sha = SHA256.Create())
            {
                return sha.ComputeHash(fs);
            }
        }

        public static string BytesToHex(byte[] bytes)
        {
            StringBuilder sb = new StringBuilder(bytes.Length * 2);
            for (int i = 0; i < bytes.Length; i++)
            {
                sb.Append(bytes[i].ToString("X2"));
            }
            return sb.ToString();
        }

        public static bool BytesEqual(byte[] a, byte[] b)
        {
            if (a == null || b == null || a.Length != b.Length) return false;
            for (int i = 0; i < a.Length; i++)
            {
                if (a[i] != b[i]) return false;
            }
            return true;
        }

        public static void ReadPatchHeader(Stream gzPatchStream, out int vanillaLen, out int patchedLen, out byte[] vanillaSha, out byte[] patchedSha)
        {
            using (GZipStream gz = new GZipStream(gzPatchStream, CompressionMode.Decompress, true))
            using (BinaryReader br = new BinaryReader(gz, Encoding.ASCII))
            {
                string magic = Encoding.ASCII.GetString(br.ReadBytes(4));
                if (magic != PatchMagic)
                {
                    throw new InvalidDataException("无效的联机补丁包格式: " + magic);
                }
                vanillaLen = br.ReadInt32();
                patchedLen = br.ReadInt32();
                vanillaSha = br.ReadBytes(32);
                patchedSha = br.ReadBytes(32);
            }
        }

        private static List<IffChunkInfo> ParseIffChunks(byte[] buf)
        {
            List<IffChunkInfo> list = new List<IffChunkInfo>();
            if (buf.Length < 16) return list;
            string form = Encoding.ASCII.GetString(buf, 0, 4);
            if (form != "FORM") return list;

            int pos = 8;
            while (pos + 8 <= buf.Length)
            {
                string cname = Encoding.ASCII.GetString(buf, pos, 4);
                int clen = BitConverter.ToInt32(buf, pos + 4);
                if (clen < 0 || pos + 8 + clen > buf.Length)
                {
                    break;
                }
                int nextPos = pos + 8 + clen;
                // Account for any IFF alignment padding between chunks before EOF
                while (nextPos < buf.Length && nextPos + 8 <= buf.Length)
                {
                    byte b0 = buf[nextPos];
                    if (b0 >= (byte)'A' && b0 <= (byte)'Z') break;
                    nextPos++;
                }
                if (nextPos > buf.Length) nextPos = buf.Length;
                list.Add(new IffChunkInfo
                {
                    Name = cname,
                    Offset = pos,
                    TotalLen = nextPos - pos
                });
                pos = nextPos;
            }
            return list;
        }

        public static void CreatePatch(byte[] vanilla, byte[] patched, Stream outStream, out int opCopyCount, out int opXorCount, out int opLitCount)
        {
            byte[] vSha = ComputeSha256(vanilla);
            byte[] pSha = ComputeSha256(patched);

            int copyCnt = 0;
            int xorCnt = 0;
            int litCnt = 0;

            using (GZipStream gz = new GZipStream(outStream, CompressionLevel.Optimal, true))
            using (BinaryWriter bw = new BinaryWriter(gz, Encoding.ASCII))
            {
                bw.Write(Encoding.ASCII.GetBytes(PatchMagic));
                bw.Write(vanilla.Length);
                bw.Write(patched.Length);
                bw.Write(vSha);
                bw.Write(pSha);

                List<IffChunkInfo> vChunks = ParseIffChunks(vanilla);
                List<IffChunkInfo> pChunks = ParseIffChunks(patched);

                Dictionary<string, IffChunkInfo> vMap = new Dictionary<string, IffChunkInfo>();
                for (int i = 0; i < vChunks.Count; i++)
                {
                    if (!vMap.ContainsKey(vChunks[i].Name))
                    {
                        vMap[vChunks[i].Name] = vChunks[i];
                    }
                }

                if (pChunks.Count > 0 && pChunks[0].Offset == 8)
                {
                    // Emit 8-byte FORM header
                    EmitLiteral(bw, patched, 0, 8, ref litCnt);
                    int coveredUntil = 8;

                    for (int idx = 0; idx < pChunks.Count; idx++)
                    {
                        IffChunkInfo pc = pChunks[idx];
                        if (pc.Offset > coveredUntil)
                        {
                            EmitLiteral(bw, patched, coveredUntil, pc.Offset - coveredUntil, ref litCnt);
                        }

                        IffChunkInfo vc;
                        if (vMap.TryGetValue(pc.Name, out vc))
                        {
                            if (vc.TotalLen == pc.TotalLen)
                            {
                                EmitAlignedEqualLengthChunk(bw, vanilla, vc.Offset, patched, pc.Offset, pc.TotalLen, ref copyCnt, ref xorCnt);
                            }
                            else
                            {
                                EmitVariableLengthChunk(bw, vanilla, vc.Offset, vc.TotalLen, patched, pc.Offset, pc.TotalLen, ref copyCnt, ref xorCnt, ref litCnt);
                            }
                        }
                        else
                        {
                            EmitLiteral(bw, patched, pc.Offset, pc.TotalLen, ref litCnt);
                        }

                        coveredUntil = pc.Offset + pc.TotalLen;
                    }

                    if (coveredUntil < patched.Length)
                    {
                        EmitLiteral(bw, patched, coveredUntil, patched.Length - coveredUntil, ref litCnt);
                    }
                }
                else
                {
                    // Fallback generic block matcher over whole file
                    EmitVariableLengthChunk(bw, vanilla, 0, vanilla.Length, patched, 0, patched.Length, ref copyCnt, ref xorCnt, ref litCnt);
                }
            }

            opCopyCount = copyCnt;
            opXorCount = xorCnt;
            opLitCount = litCnt;
        }

        private static void EmitCopy(BinaryWriter bw, int srcOff, int len, ref int copyCnt)
        {
            if (len <= 0) return;
            bw.Write(OP_COPY);
            bw.Write(srcOff);
            bw.Write(len);
            copyCnt++;
        }

        private static void EmitXor(BinaryWriter bw, byte[] vanilla, int srcOff, byte[] patched, int dstOff, int len, ref int xorCnt)
        {
            if (len <= 0) return;
            bw.Write(OP_XOR);
            bw.Write(srcOff);
            bw.Write(len);
            byte[] diff = new byte[len];
            for (int i = 0; i < len; i++)
            {
                diff[i] = (byte)(patched[dstOff + i] ^ vanilla[srcOff + i]);
            }
            bw.Write(diff);
            xorCnt++;
        }

        private static void EmitLiteral(BinaryWriter bw, byte[] patched, int dstOff, int len, ref int litCnt)
        {
            if (len <= 0) return;
            bw.Write(OP_LIT);
            bw.Write(len);
            bw.Write(patched, dstOff, len);
            litCnt++;
        }

        private static void EmitAlignedEqualLengthChunk(BinaryWriter bw, byte[] vanilla, int vOff, byte[] patched, int pOff, int len, ref int copyCnt, ref int xorCnt)
        {
            const int MinZeroRunForCopy = 128;
            int pos = 0;
            int xorStart = 0;

            while (pos < len)
            {
                if (vanilla[vOff + pos] == patched[pOff + pos])
                {
                    int runStart = pos;
                    while (pos < len && vanilla[vOff + pos] == patched[pOff + pos])
                    {
                        pos++;
                    }
                    int runLen = pos - runStart;
                    if (runLen >= MinZeroRunForCopy)
                    {
                        if (runStart > xorStart)
                        {
                            EmitXor(bw, vanilla, vOff + xorStart, patched, pOff + xorStart, runStart - xorStart, ref xorCnt);
                        }
                        EmitCopy(bw, vOff + runStart, runLen, ref copyCnt);
                        xorStart = pos;
                    }
                }
                else
                {
                    pos++;
                }
            }

            if (xorStart < len)
            {
                EmitXor(bw, vanilla, vOff + xorStart, patched, pOff + xorStart, len - xorStart, ref xorCnt);
            }
        }

        private static uint Hash16(byte[] buf, int off)
        {
            uint h = 2166136261u;
            for (int i = 0; i < 16; i += 4)
            {
                uint v = BitConverter.ToUInt32(buf, off + i);
                h = (h ^ v) * 16777619u;
            }
            return h;
        }

        private static void EmitVariableLengthChunk(BinaryWriter bw, byte[] vanilla, int vOff, int vLen, byte[] patched, int pOff, int pLen, ref int copyCnt, ref int xorCnt, ref int litCnt)
        {
            const int BucketBits = 16;
            const int BucketMask = (1 << BucketBits) - 1;
            const int Step = 4;
            const int MinMatch = 20;

            if (vLen < 32 || pLen < 32)
            {
                EmitLiteral(bw, patched, pOff, pLen, ref litCnt);
                return;
            }

            int numSlots = (vLen - 16) / Step + 1;
            int[] head = new int[1 << BucketBits];
            for (int i = 0; i < head.Length; i++) head[i] = -1;
            int[] prev = new int[numSlots];

            for (int slot = 0; slot < numSlots; slot++)
            {
                int off = vOff + slot * Step;
                int b = (int)(Hash16(vanilla, off) & BucketMask);
                prev[slot] = head[b];
                head[b] = slot;
            }

            int vEnd = vOff + vLen;
            int pEnd = pOff + pLen;
            int dPos = pOff;
            int litStart = pOff;

            while (dPos + 16 <= pEnd)
            {
                int bestSrc = -1;
                int bestLen = 0;

                int b = (int)(Hash16(patched, dPos) & BucketMask);
                int slot = head[b];
                int probes = 0;
                int maxLenPossible = pEnd - dPos;

                while (slot >= 0 && probes < 32)
                {
                    probes++;
                    int sPos = vOff + slot * Step;
                    int limit = Math.Min(maxLenPossible, vEnd - sPos);
                    if (limit > bestLen && patched[dPos + bestLen] == vanilla[sPos + bestLen])
                    {
                        int m = 0;
                        while (m < limit && patched[dPos + m] == vanilla[sPos + m])
                        {
                            m++;
                        }
                        if (m > bestLen)
                        {
                            bestLen = m;
                            bestSrc = sPos;
                            if (bestLen >= 4096) break;
                        }
                    }
                    slot = prev[slot];
                }

                if (bestLen >= MinMatch)
                {
                    if (dPos > litStart)
                    {
                        EmitLiteral(bw, patched, litStart, dPos - litStart, ref litCnt);
                    }
                    EmitCopy(bw, bestSrc, bestLen, ref copyCnt);
                    dPos += bestLen;
                    litStart = dPos;
                    continue;
                }

                // Check aligned sparse-XOR match for pointer tables at the start of chunks (e.g. STRG, CODE, OBJT)
                int relOff = dPos - pOff;
                if (relOff + 64 <= vLen)
                {
                    int sAligned = vOff + relOff;
                    int checkLim = Math.Min(Math.Min(4096, pEnd - dPos), vEnd - sAligned);
                    int eqCount = 0;
                    int scanLen = 0;
                    while (scanLen + 4 <= checkLim)
                    {
                        int wEq = 0;
                        if (patched[dPos + scanLen] == vanilla[sAligned + scanLen]) wEq++;
                        if (patched[dPos + scanLen + 1] == vanilla[sAligned + scanLen + 1]) wEq++;
                        if (patched[dPos + scanLen + 2] == vanilla[sAligned + scanLen + 2]) wEq++;
                        if (patched[dPos + scanLen + 3] == vanilla[sAligned + scanLen + 3]) wEq++;
                        if (wEq < 2) break;
                        eqCount += wEq;
                        scanLen += 4;
                    }
                    if (scanLen >= 64 && eqCount * 4 >= scanLen * 3)
                    {
                        if (dPos > litStart)
                        {
                            EmitLiteral(bw, patched, litStart, dPos - litStart, ref litCnt);
                        }
                        EmitXor(bw, vanilla, sAligned, patched, dPos, scanLen, ref xorCnt);
                        dPos += scanLen;
                        litStart = dPos;
                        continue;
                    }
                }

                dPos++;
            }

            if (litStart < pEnd)
            {
                EmitLiteral(bw, patched, litStart, pEnd - litStart, ref litCnt);
            }
        }

        private static void ReadExact(Stream s, byte[] buf, int offset, int count)
        {
            int readTotal = 0;
            while (readTotal < count)
            {
                int n = s.Read(buf, offset + readTotal, count - readTotal);
                if (n <= 0)
                {
                    throw new EndOfStreamException("补丁数据包读取意外结束。");
                }
                readTotal += n;
            }
        }

        public static byte[] ApplyPatch(byte[] vanilla, Stream gzPatchStream)
        {
            using (GZipStream gz = new GZipStream(gzPatchStream, CompressionMode.Decompress, true))
            using (BinaryReader br = new BinaryReader(gz, Encoding.ASCII))
            {
                string magic = Encoding.ASCII.GetString(br.ReadBytes(4));
                if (magic != PatchMagic)
                {
                    throw new InvalidDataException("无效的联机补丁包标识: " + magic);
                }

                int expectedVanillaLen = br.ReadInt32();
                int expectedPatchedLen = br.ReadInt32();
                byte[] expectedVanillaSha = br.ReadBytes(32);
                byte[] expectedPatchedSha = br.ReadBytes(32);

                if (vanilla.Length != expectedVanillaLen)
                {
                    throw new InvalidOperationException(
                        string.Format("当前 data.win 与 Wuppo: Definitive Edition (v1.0.65) 标准原版不匹配（当前 {0} 字节，期望 {1} 字节；可能版本过旧或已被其他补丁/汉化修改了 data.win）。Steam 版请执行【验证游戏文件的完整性】，免安装版请确保底包为纯净 v1.0.65。",
                        vanilla.Length, expectedVanillaLen));
                }

                byte[] actualVanillaSha = ComputeSha256(vanilla);
                if (!BytesEqual(actualVanillaSha, expectedVanillaSha))
                {
                    throw new InvalidOperationException(
                        "当前 data.win 与 Wuppo: Definitive Edition (v1.0.65) 标准原版不匹配（可能版本过旧或已被其他补丁/汉化修改了 data.win）。Steam 版请执行【验证游戏文件的完整性】，免安装版请确保底包为纯净 v1.0.65。");
                }

                byte[] patched = new byte[expectedPatchedLen];
                int dstPos = 0;

                while (dstPos < expectedPatchedLen)
                {
                    byte op = br.ReadByte();
                    if (op == OP_COPY)
                    {
                        int srcOff = br.ReadInt32();
                        int len = br.ReadInt32();
                        Buffer.BlockCopy(vanilla, srcOff, patched, dstPos, len);
                        dstPos += len;
                    }
                    else if (op == OP_XOR)
                    {
                        int srcOff = br.ReadInt32();
                        int len = br.ReadInt32();
                        ReadExact(gz, patched, dstPos, len);
                        for (int i = 0; i < len; i++)
                        {
                            patched[dstPos + i] ^= vanilla[srcOff + i];
                        }
                        dstPos += len;
                    }
                    else if (op == OP_LIT)
                    {
                        int len = br.ReadInt32();
                        ReadExact(gz, patched, dstPos, len);
                        dstPos += len;
                    }
                    else
                    {
                        throw new InvalidDataException("未知的补丁指令码: " + op);
                    }
                }

                byte[] actualPatchedSha = ComputeSha256(patched);
                if (!BytesEqual(actualPatchedSha, expectedPatchedSha))
                {
                    throw new InvalidDataException(
                        "联机数据合成后的 SHA-256 校验未通过（期望 " + BytesToHex(expectedPatchedSha) + "，实际 " + BytesToHex(actualPatchedSha) + "）。");
                }

                return patched;
            }
        }
    }
}
