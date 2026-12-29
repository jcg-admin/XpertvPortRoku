using System;
using System.IO;
using System.Reflection;

internal static partial class Replay
{
    private static int failures;

    private static void Check(string label, string playlist, long bytes, bool expected)
    {
        bool result = IsHlsReady(playlist, bytes);
        if (result != expected) failures++;
        Console.WriteLine((result == expected ? "PASS " : "FAIL ") + label);
    }

    private static void VerifySegment(string label, string playlist, string path, bool expected)
    {
        bool passed = CheckSegment(playlist, path) == expected;
        if (!passed) failures++;
        Console.WriteLine((passed ? "PASS " : "FAIL ") + label);
    }

    private static void CheckCondition(string label, bool valid)
    {
        if (!valid) failures++;
        Console.WriteLine((valid ? "PASS " : "FAIL ") + label);
    }

    private static void CheckOwnedReadiness(string playlist, string path)
    {
        byte[] data = new byte[188 * 1024];
        for (int offset = 0; offset < data.Length; offset += 188) data[offset] = 0x47;
        File.WriteAllBytes(path, data);
        MethodInfo method = typeof(BridgeHlsReadiness).GetMethod("IsReadable", BindingFlags.NonPublic | BindingFlags.Static);
        Func<Func<bool>, bool> inspect = current => (bool)method.Invoke(null,
            method.GetParameters().Length == 2 ? new object[] { playlist, path } :
            new object[] { playlist, path, current });
        int checks = 0;
        CheckCondition("Retired readiness owner cannot read a complete segment", !inspect(() => { checks++; return false; }) && checks == 1);
        checks = 0;
        CheckCondition("Retirement during a large packet scan cannot publish readiness", !inspect(() => ++checks < 3) && checks == 3);
        checks = 0;
        CheckCondition("Current owner validates all packet blocks", inspect(() => { checks++; return true; }) && checks >= 6);
        data[188 * 900] = 0;
        File.WriteAllBytes(path, data);
        CheckCondition("Corruption in a later packet block is still rejected", !inspect(() => true));
        using (File.Open(path, FileMode.Open, FileAccess.ReadWrite, FileShare.None))
            CheckCondition("Retirement and framing checks release segment handles", true);
    }

    private static void CheckPublication(string playlist)
    {
        string path = Path.GetTempFileName();
        try
        {
            VerifySegment("Empty first segment is not ready", playlist, path, false);
            byte[] payload = new byte[2256];
            for (int i = 0; i < payload.Length; i += 188) payload[i] = 0x47;
            File.WriteAllBytes(path, payload);
            using (File.Open(path, FileMode.Open, FileAccess.ReadWrite, FileShare.None))
                VerifySegment("Locked nonempty segment is not ready", playlist, path, false);
            VerifySegment("Transient lock release allows admission", playlist, path, true);
            foreach (int offset in new[] { 0, 188 * 6, payload.Length - 188 })
            {
                payload[offset] = 0;
                File.WriteAllBytes(path, payload);
                VerifySegment("Reject large TS corrupt sync at offset " + offset, playlist, path, false);
                payload[offset] = 0x47;
            }
            File.WriteAllBytes(path, payload);
            using (var partial = File.OpenWrite(path)) partial.SetLength(payload.Length - 1);
            VerifySegment("Reject large TS with incomplete final packet", playlist, path, false);
            byte[] shortSegment = new byte[188 * 8];
            File.WriteAllBytes(path, shortSegment);
            VerifySegment("Short unframed data does not indicate readiness", playlist, path, false);
            for (int i = 0; i < shortSegment.Length; i += 188) shortSegment[i] = 0x47;
            File.WriteAllBytes(path, shortSegment);
            VerifySegment("Short open HLS retains its existing size floor", playlist, path, false);
            VerifySegment("A short packet-aligned finite TS can be ready",
                playlist + "#EXT-X-ENDLIST\n", path, true);
            VerifySegment("Reject duplicate ENDLIST after first entry",
                playlist + "#EXT-X-ENDLIST\n#EXT-X-ENDLIST\n", path, false);
            VerifySegment("Reject a tag after ENDLIST",
                playlist + "#EXT-X-ENDLIST\n#EXT-X-VERSION:3\n", path, false);
            VerifySegment("Allow blank lines after the single ENDLIST",
                playlist + "#EXT-X-ENDLIST\n \n", path, true);
            foreach (int offset in new[] { 188 * 3, shortSegment.Length - 188 })
            {
                shortSegment[offset] = 0;
                File.WriteAllBytes(path, shortSegment);
                VerifySegment("Reject corrupt sync at offset " + offset,
                    playlist + "#EXT-X-ENDLIST\n", path, false);
                shortSegment[offset] = 0x47;
            }
            File.WriteAllBytes(path, shortSegment);
            using (var partial = File.OpenWrite(path)) partial.SetLength(shortSegment.Length - 1);
            VerifySegment("Reject a short TS with a partial packet", playlist, path, false);
            CheckOwnedReadiness(playlist, path);
            File.Delete(path);
            VerifySegment("Missing segment is not ready", playlist, path, false);
        }
        finally { File.Delete(path); }
    }

    private static int Main(string[] args)
    {
        const string ready = "#EXTM3U\n#EXTINF:2.0,\nseg_00000.TS\n";
        Check("null playlist", null, 2049, false);
        Check("empty playlist", "", 2049, false);
        Check("no TS extension", "#EXTM3U\nsegment.mp4\n", 2049, false);
        Check("below threshold", ready, 2047, false);
        Check("at threshold", ready, 2048, false);
        Check("over threshold", ready, 2049, true);
        Check("zero duration", "#EXTM3U\n#EXTINF:0.000000,\nseg_00000.ts\n", 2049, false);
        Check("lowercase extension", ready.Replace(".TS", ".ts"), 2049, true);
        Check("reject TS named only in a comment", "#EXTM3U\n# seg_00000.ts\n", 2049, false);
        Check("reject URI without duration", "#EXTM3U\nseg_00000.ts\n", 2049, false);
        Check("reject alternate zero notation", "#EXTM3U\n#EXTINF:0.0,\nseg_00000.ts\n", 2049, false);
        Check("reject a different segment", "#EXTM3U\n#EXTINF:2.0,\nseg_00001.ts\n", 2049, false);
        Check("reject duration inherited across entries",
            "#EXTM3U\n#EXTINF:2.0,\nsegment.mp4\nseg_00000.ts\n", 2049, false);
        Check("reject unfinished playlist header", "#EXTINF:2.0,\nseg_00000.ts\n", 2049, false);
        Check("reject nonnumeric duration", "#EXTM3U\n#EXTINF:NaN,\nseg_00000.ts\n", 2049, false);
        Check("accept FFmpeg-style CRLF manifest",
            "#EXTM3U\r\n#EXT-X-VERSION:3\r\n#EXTINF:2.000000,\r\nseg_00000.ts\r\n", 2049, true);
        Check("allow playlist comments between a real entry",
            "#EXTM3U\n#EXTINF:1.5,\n# synthetic entry\nseg_00000.ts\n", 2049, true);
        Check("Accept a finite playlist with its available first segment", ready + "#EXT-X-ENDLIST\n", 2049, true);
        Check("End of an empty playlist does not indicate readiness", "#EXTM3U\n#EXT-X-ENDLIST\n", 2049, false);
        CheckPublication(ready);
        if (args.Length == 2)
            VerifySegment("FFmpeg emitted a ready short finite TS", File.ReadAllText(args[0]), args[1], true);
        bool legacy = false;
        try
        {
            MethodInfo method = typeof(Replay).GetMethod("IsHlsReady",
                BindingFlags.NonPublic | BindingFlags.Static);
            legacy = method != null && (bool)method.Invoke(null, new object[] { ready, 2049L });
        }
        catch (AmbiguousMatchException) { }
        if (!legacy) failures++;
        Console.WriteLine((legacy ? "PASS " : "FAIL ") + "Legacy name-only readiness lookup");
        return failures == 0 ? 0 : 1;
    }
}
