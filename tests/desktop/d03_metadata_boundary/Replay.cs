using System;

internal static partial class Replay
{
    private static void Check(bool ok, string name)
    {
        if (!ok) throw new InvalidOperationException(name);
        Console.WriteLine("PASS " + name);
    }

    private static int Main()
    {
        const string english = "Stream #0:7[0x110](eng): Audio: aac\n";
        const string spanish = "Stream #0:42[0x111](spa): Audio: aac\n  title : Espanol latino\n";
        const string video = "Stream #0:9: Video: h264\n  language : es-419\n";
        const string subtitle = "Stream #0:11: Subtitle: subrip\n  language : por\n";
        string baseline = AudioMap(english + spanish, "");
        Check(baseline == "-map 0:a:1? -disposition:a:0 default -metadata:s:a:0 language=spa" +
            " -map 0:a:0? -disposition:a:1 0 -metadata:s:a:1 language=eng",
            "Sparse indices map physical audio ordinals and keep declared priority");
        const string tied = "Stream #0:2(eng): Audio: aac\nStream #0:4(es-MX): Audio: aac\n" +
            "Stream #0:9(eng): Audio: aac\n";
        Check(AudioMap(tied, "") == "-map 0:a:1? -disposition:a:0 default -metadata:s:a:0 language=spa" +
            " -map 0:a:0? -disposition:a:1 0 -metadata:s:a:1 language=eng" +
            " -map 0:a:2? -disposition:a:2 0 -metadata:s:a:2 language=eng",
            "Tied tracks retain their original audio ordinal order");
        Check(AudioMap(english + video + spanish, "") == baseline,
            "Video language metadata cannot relabel the previous audio stream");
        Check(AudioMap(english + spanish + subtitle, "") == baseline,
            "Trailing subtitle metadata cannot relabel the last audio stream");
        Check(AudioMap(english + "  language : es-419\n" + spanish, "").StartsWith("-map 0:a:0?"),
            "Metadata attached to an audio stream remains effective");
        return 0;
    }
}
