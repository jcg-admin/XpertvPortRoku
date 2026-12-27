using System;
using System.Collections.Generic;

internal sealed partial class Replay
{
    private sealed class ProcessStartInfo
    {
        public bool UseShellExecute, RedirectStandardError, CreateNoWindow;
        public string FileName, Arguments;
    }

    private sealed class Process : IDisposable
    {
        private readonly int candidate;
        internal static readonly List<string> Steps = new List<string>();
        internal static bool RejectKill;
        internal static int Started;
        private Process(int candidate) { this.candidate = candidate; }
        internal static Process Start(ProcessStartInfo info)
        {
            Steps.Add("start:" + ++Started);
            return new Process(Started);
        }
        internal void BeginErrorReadLine() { }
        internal bool HasExited { get { return candidate == 2; } }
        internal int ExitCode { get { return 0; } }
        internal bool WaitForExit(int timeout)
        {
            Steps.Add("wait:" + candidate + ":" + timeout);
            return candidate == 2;
        }
        internal void Kill()
        {
            Steps.Add("kill:" + candidate);
            if (RejectKill) throw new InvalidOperationException("synthetic process exit");
        }
        public void Dispose() { Steps.Add("dispose:" + candidate); }
    }

    private static bool Verify(bool rejectKill, string label)
    {
        Process.Steps.Clear();
        Process.Started = 0;
        Process.RejectKill = rejectKill;
        string selected = DetectEncoder("fixture");
        bool passed = selected == "h264_nvenc" && string.Join(";", Process.Steps) ==
            "start:1;wait:1:3500;kill:1;wait:1:500;dispose:1;start:2;wait:2:3500;dispose:2";
        Console.WriteLine((passed ? "PASS " : "FAIL ") + label + " [" + string.Join(";", Process.Steps) + "]");
        return passed;
    }

    private static int Main()
    {
        bool normal = Verify(false, "A timed-out encoder waits before the next candidate");
        bool failedKill = Verify(true, "A termination race retains the bounded wait before the next candidate");
        return normal && failedKill ? 0 : 1;
    }
}
