using System;
using System.IO;
using System.Text;

internal static partial class Replay
{
    private static void Check(bool ok, string label)
    {
        if (!ok) throw new InvalidOperationException(label);
        Console.WriteLine("PASS " + label);
    }

    private static int Main()
    {
        // Un reloj falso y una nueva época representan la barrera lógica de STOP.
        const string sid = "test-reused";
        const long retiredEpoch = 17L, currentEpoch = 18L;
        Check(!CanReplaceSession(true, currentEpoch, retiredEpoch, sid, sid),
            "STOP fence rejects queued admission even when SID is reused");
        Check(CanReplaceSession(true, currentEpoch, currentEpoch, sid, sid),
            "Current admission with reused SID is still allowed");
        Check(CanSendSessionResponse(true, currentEpoch, currentEpoch, sid, sid, 15499),
            "Response is allowed just before the elapsed limit");
        Check(!CanSendSessionResponse(true, currentEpoch, currentEpoch, sid, sid, 15500),
            "Response is rejected at the elapsed limit");
        Check(!CanSendSessionResponse(true, currentEpoch, currentEpoch, sid, "other", 20),
            "A different SID cannot receive the response");
        Check(!CanSendSessionResponse(false, currentEpoch, currentEpoch, sid, sid, 20),
            "A stopped session cannot receive the response");
        using (var bytes = new MemoryStream())
        {
            bool sent = SendJson(bytes, 200, "{\"state\":\"late\"}", () =>
                CanSendSessionResponse(true, currentEpoch, retiredEpoch, sid, sid, 20));
            Check(!sent && bytes.Length == 0, "Old owner produces no bytes despite reused SID");
            sent = SendJson(bytes, 200, "{\"state\":\"current\"}", () =>
                CanSendSessionResponse(true, currentEpoch, currentEpoch, sid, sid, 20));
            Check(sent && Encoding.UTF8.GetString(bytes.ToArray()).EndsWith("{\"state\":\"current\"}"),
                "Current owner delivers its own response");
        }
        return 0;
    }
}
