using System;

internal static partial class Replay
{
    private static int Main()
    {
        const string input = "Stream #0:2(eng): Audio: aac\nStream #0:4(es-MX): Audio: aac\n";
        const string preferred = "-map 0:a:1? -disposition:a:0 default -metadata:s:a:0 language=spa -map 0:a:0? -disposition:a:1 0 -metadata:s:a:1 language=eng";
        bool distinct = AudioMap(input, "") == preferred;
        bool duplicate = AudioMap(input.Replace("#0:4", "#0:2"), "") == "-map 0:a?";
        Console.WriteLine((distinct ? "PASS" : "FAIL") + " distinct indices prioritize Spanish");
        Console.WriteLine((duplicate ? "PASS" : "FAIL") + " duplicate index preserves unqualified audio mapping");
        return distinct && duplicate ? 0 : 1;
    }
}
