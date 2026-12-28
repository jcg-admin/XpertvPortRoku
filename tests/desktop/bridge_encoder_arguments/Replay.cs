using System;
using System.Collections.Generic;
using System.IO;

internal sealed partial class Replay
{
    private static void Verify(string codec, int seek, string audioMap, string expectedCodec, string pixelFormat)
    {
        var headers = new Dictionary<string, string> { { "X-Local-Fixture", "quoted\"value" } };
        string arguments = BuildTranscodeArguments("fixture", "source.ts", headers, codec, seek, audioMap);
        string boundedScale = "-vf \"scale=min(1920\\,iw):min(1080\\,ih)" +
            ":force_original_aspect_ratio=decrease:force_divisible_by=2,fps='if(gt(source_fps,0),min(source_fps,30),30)':eof_action=pass,format=" + pixelFormat + "\" ";
        if (!arguments.Contains(boundedScale))
            throw new InvalidOperationException("Missing bounded aspect-preserving scale for " + codec);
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
        Verify("h264_qsv", 17, "-map 0:a:1", "h264_qsv", "nv12");
        Verify("h264_nvenc", 0, "-map 0:a?", "h264_nvenc", "yuv420p");
        Verify("unknown", 0, "-map 0:a?", "libx264", "yuv420p");
        Verify("libx264", -4, "-map 0:a:0", "libx264", "yuv420p");
        return 0;
    }
}
