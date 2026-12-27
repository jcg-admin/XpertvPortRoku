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
        Check("known legacy comment-only acceptance", "#EXTM3U\n# fixture.ts\n", 2049, true);
        return failures == 0 ? 0 : 1;
    }
}
