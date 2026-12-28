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
        const string header = "HTTP/1.1 404 Not Found\r\nContent-Type: text/plain\r\n" +
            "Content-Length: 2\r\nX-Fixture: synthetic\r\nConnection: close\r\n\r\n";
        const string extra = "X-Fixture: synthetic\r\n";
        var body = Encoding.UTF8.GetBytes("\u00e1");
        using (var bytes = new MemoryStream())
        {
            bool sent = SendBytes(bytes, 404, "text/plain", body, extra);
            Check(sent && Convert.ToBase64String(bytes.ToArray()) ==
                Convert.ToBase64String(Encoding.UTF8.GetBytes(header + "\u00e1")),
                "UTF-8 response preserves exact framing and byte length");
        }
        using (var bytes = new MemoryStream())
        {
            bool sent = SendBytes(bytes, 404, "text/plain", body, extra, omitBody: true);
            Check(sent && Convert.ToBase64String(bytes.ToArray()) ==
                Convert.ToBase64String(Encoding.ASCII.GetBytes(header)),
                "HEAD preserves full response headers without writing a body");
        }
        using (var bytes = new MemoryStream())
        {
            int checks = 0;
            bool sent = SendBytes(bytes, 404, "text/plain", body, extra, () => ++checks == 1);
            Check(!sent && checks == 2 && Convert.ToBase64String(bytes.ToArray()) ==
                Convert.ToBase64String(Encoding.ASCII.GetBytes(header)),
                "Revocation between header and body sends only the exact header");
        }
        return 0;
    }
}
