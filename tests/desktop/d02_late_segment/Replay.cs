using System;
using System.IO;
using System.Text;
using System.Diagnostics;

internal sealed partial class Replay
{
    private readonly object procLock = new object();
    private bool running = true, activeExited = false;
    private long sessionEpoch = 7;
    private string activeSid = "same", activeDir;
    private Process activeFfmpeg = null; // La prueba nunca inicia un productor.

    private sealed class FirstWrite : MemoryStream
    {
        internal Action AfterHeader;
        private bool seen;
        public override void Write(byte[] buffer, int offset, int count)
        {
            base.Write(buffer, offset, count);
            if (!seen)
            {
                seen = true;
                AfterHeader();
            }
        }
    }

    private static void Check(bool ok, string label)
    {
        if (!ok) throw new InvalidOperationException(label);
        Console.WriteLine("PASS " + label);
    }

    private static int Main()
    {
        string root = Path.Combine(Path.GetTempPath(), "xpr-late-segment-" + Guid.NewGuid().ToString("N"));
        string former = Path.Combine(root, "retired"), successor = Path.Combine(root, "successor");
        Directory.CreateDirectory(former);
        Directory.CreateDirectory(successor);
        try
        {
            File.WriteAllText(Path.Combine(former, "seg.ts"), "retired-fixture");
            File.WriteAllText(Path.Combine(successor, "seg.ts"), "successor-fixture");
            var bridge = new Replay { activeDir = former };
            Action delayedCleanup = null;
            using (var transport = new FirstWrite())
            {
                transport.AfterHeader = () =>
                {
                    // Dispara STOP real mientras el doble entrega el encabezado.
                    long epoch = bridge.KillActiveStream(null, "same", 7L, action => delayedCleanup = action);
                    if (epoch != 8L || bridge.activeSid != null || delayedCleanup == null)
                        throw new InvalidOperationException("STOP did not detach the retired session");
                    bridge.activeSid = "same";
                    bridge.activeDir = successor;
                };
                bridge.HandleHlsFile(transport, "/hls/same/seg.ts");
                string stale = Encoding.ASCII.GetString(transport.ToArray());
                Check(stale.StartsWith("HTTP/1.1 200") && stale.EndsWith("\r\n\r\n")
                    && stale.IndexOf("retired-fixture", StringComparison.Ordinal) < 0,
                    "STOP during segment header suppresses retired bytes");
            }
            delayedCleanup();
            Check(!Directory.Exists(former) && Directory.Exists(successor),
                "Delayed STOP cleanup preserves successor directory");
            using (var transport = new MemoryStream())
            {
                bridge.HandleHlsFile(transport, "/hls/same/seg.ts");
                string current = Encoding.ASCII.GetString(transport.ToArray());
                Check(current.StartsWith("HTTP/1.1 200") && current.EndsWith("successor-fixture"),
                    "Reused SID delivers only successor segment");
            }
            return 0;
        }
        finally { Directory.Delete(root, true); }
    }
}
