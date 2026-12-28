using System;
using System.IO;
using System.Text;
using System.Threading;

internal sealed partial class Replay
{
    private readonly object procLock = new object();
    private long sessionEpoch = 7;
    private bool running = true;
    private string activeSid = null;

    private sealed class TestOperations
    {
        internal Action<string, Func<bool>> Label;
    }

    private sealed class ObservedStream : MemoryStream
    {
        internal object SessionLock;
        internal Action AfterHeader;
        private bool wrote;

        public override void Write(byte[] buffer, int offset, int count)
        {
            if (Monitor.IsEntered(SessionLock))
                throw new InvalidOperationException("Transport must not hold the session lock");
            base.Write(buffer, offset, count);
            if (wrote) return;
            wrote = true;
            if (AfterHeader != null) AfterHeader();
        }
    }

    private static string RunCase(Action<Replay> afterLabel, Action<Replay> afterHeader)
    {
        var state = new Replay();
        using (var response = new ObservedStream { SessionLock = state.procLock })
        {
            if (afterHeader != null) response.AfterHeader = () => afterHeader(state);
            var operations = new TestOperations { Label = (_, current) => afterLabel(state) };
            state.SendFailure(response, 7, operations);
            return Encoding.UTF8.GetString(response.ToArray());
        }
    }

    private static int Main()
    {
        var current = RunCase(_ => { }, null);
        var replaced = RunCase(state => state.sessionEpoch++, null);
        var stopped = RunCase(state => state.running = false, null);
        var interleaved = RunCase(_ => { }, state => state.sessionEpoch++);
        var cases = new[] {
            current.StartsWith("HTTP/1.1 502 Error\r\n") &&
                current.EndsWith("{\"ok\":false,\"error\":\"transcode_fallo\"}"),
            replaced.Length == 0,
            stopped.Length == 0,
            interleaved.StartsWith("HTTP/1.1 502 Error\r\n") && interleaved.EndsWith("\r\n\r\n")
        };
        var labels = new[] {
            "Owned failure sends its original 502 outside the lock",
            "Replacement during status presentation suppresses stale failure",
            "Stop during status presentation suppresses stale failure",
            "Replacement during header does not send the retired body"
        };
        int failures = 0;
        for (int i = 0; i < cases.Length; ++i)
        {
            if (!cases[i]) failures++;
            Console.WriteLine((cases[i] ? "PASS " : "FAIL ") + labels[i]);
        }
        return failures == 0 ? 0 : 1;
    }
}
