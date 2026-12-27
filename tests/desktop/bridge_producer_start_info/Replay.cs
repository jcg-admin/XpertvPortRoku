using System;

internal sealed partial class Replay
{
    private static int Main()
    {
        const string executable = "fixture ffmpeg";
        const string arguments = "-i fixture.mp4 -f hls out.m3u8";
        var configuration = Build(executable, arguments);
        bool passes = configuration.FileName == executable &&
            configuration.Arguments == arguments && !configuration.UseShellExecute &&
            configuration.RedirectStandardError && !configuration.RedirectStandardOutput &&
            configuration.CreateNoWindow;
        Console.WriteLine((passes ? "PASS " : "FAIL ") + "Preserve producer command and diagnostic routing");
        return passes ? 0 : 1;
    }
}
