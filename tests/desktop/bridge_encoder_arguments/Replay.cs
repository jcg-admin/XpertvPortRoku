using System;
using System.Collections.Generic;
using System.IO;

internal sealed partial class Replay
{
    private static void Verify(string codec, int seek, string audioMap, string expectedCodec)
    {
        var headers = new Dictionary<string, string> { { "X-Local-Fixture", "quoted\"value" } };
        string arguments = BuildTranscodeArguments("fixture", "source.ts", headers, codec, seek, audioMap);
        if (!arguments.Contains("-c:v " + expectedCodec + " ") ||
            (seek > 0) != arguments.Contains("-ss " + seek + " ") ||
            !arguments.Contains("-map 0:v:0 " + audioMap + " ") ||
            !arguments.Contains("X-Local-Fixture: quoted\\\"value\r\n") ||
            !arguments.EndsWith("\"" + Path.Combine("fixture", "index.m3u8") + "\""))
            throw new InvalidOperationException("Unexpected arguments for " + codec);
        Console.WriteLine("PASS " + codec + " " + Convert.ToBase64String(System.Text.Encoding.UTF8.GetBytes(arguments)));
    }

    private static int Main()
    {
        Verify("h264_qsv", 17, "-map 0:a:1", "h264_qsv");
        Verify("h264_nvenc", 0, "-map 0:a?", "h264_nvenc");
        Verify("unknown", 0, "-map 0:a?", "libx264");
        return 0;
    }
}
