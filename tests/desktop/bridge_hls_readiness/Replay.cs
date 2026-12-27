using System;

internal static partial class Replay
{
    private static int failures;

    private static void Check(string label, string playlist, long bytes, bool expected)
    {
        bool result = IsHlsReady(playlist, bytes);
        if (result != expected) failures++;
        Console.WriteLine((result == expected ? "PASS " : "FAIL ") + label);
    }

    private static int Main()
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
        return failures == 0 ? 0 : 1;
    }
}
