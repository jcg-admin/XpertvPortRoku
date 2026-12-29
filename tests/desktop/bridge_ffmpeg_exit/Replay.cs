using System;

internal sealed partial class Replay
{
    private readonly object procLock = new object();
    private Process activeFfmpeg;
    private int activeExitCode;
    private bool activeExited;
    private bool running = true;
    private long sessionEpoch = 8L;
    private string message;
    private void Log(string text) { message = text; }

    private sealed class Process
    {
        public event EventHandler Exited;
        public int Code;
        public int ReadCount;
        public bool Unavailable;
        public bool HasExited;

        public int ExitCode
        {
            get
            {
                ReadCount++;
                if (Unavailable) throw new InvalidOperationException();
                return Code;
            }
        }

        public void RaiseExit()
        {
            Exited(this, EventArgs.Empty);
        }
    }

    private static void Check(bool valid, string label)
    {
        if (!valid) throw new InvalidOperationException(label);
        Console.WriteLine("PASS " + label);
    }

    private static int Main()
    {
        var fixture = new Replay();
        var retired = new Process { Code = 17 };
        var current = new Process { Code = 42 };
        fixture.Bind(retired);
        fixture.Bind(current);
        fixture.activeFfmpeg = current;
        retired.RaiseExit();
        Check(!fixture.activeExited && fixture.activeExitCode == 0 && retired.ReadCount == 0,
            "Retired process event does not modify the active lifecycle");
        current.RaiseExit();
        Check(fixture.activeExited && fixture.activeExitCode == 42 && current.ReadCount == 1,
            "Current process event records the real exit code");
        retired.RaiseExit();
        Check(fixture.activeExited && fixture.activeExitCode == 42 && retired.ReadCount == 0,
            "Late retired exit leaves the successor completion intact");
        fixture.activeFfmpeg = null;
        current.RaiseExit();
        Check(fixture.activeExitCode == 42 && current.ReadCount == 1,
            "Exit arriving after detach does not inspect the retired process");
        fixture.activeFfmpeg = current;
        fixture.activeExited = false;
        current.Unavailable = true;
        current.RaiseExit();
        Check(fixture.activeExited && fixture.activeExitCode == -1 && current.ReadCount == 2,
            "Unavailable exit code still reports current process completion");
        fixture.message = null;
        Check(fixture.ReadStartupExit(retired, 7L, "retired") && fixture.message == null,
            "Retired startup cannot report its successor's exit code");
        Check(!fixture.ReadStartupExit(current, fixture.sessionEpoch, "current") &&
            fixture.message != null && fixture.message.Contains("code=-1, enc=current") && fixture.running,
            "Current startup reports its own exit code");
        return CheckStartupPolling() & CheckReadyPublication() ? 0 : 1;
    }

    private static bool CheckStartupPolling()
    {
        var fixture = new Replay();
        var producer = new Process { Code = 29 };
        fixture.activeFfmpeg = producer;
        Check(fixture.ReadStartupExit(producer, 8L, "current") && producer.ReadCount == 0,
            "A running producer needs no exit code and keeps polling");
        producer.HasExited = true;
        Check(fixture.ReadStartupExit(producer, 7L, "retired") && producer.ReadCount == 0,
            "A retired owner cannot inspect an exited process");
        bool ended = !fixture.ReadStartupExit(producer, 8L, "current") &&
            producer.ReadCount == 1 && fixture.message != null &&
            fixture.message.Contains("code=29, enc=current");
        Console.WriteLine((ended ? "PASS " : "FAIL ") + "Startup recognizes exit before callback");
        producer.Code = 0;
        fixture.message = null;
        bool clean = !fixture.ReadStartupExit(producer, 8L, "current") &&
            fixture.message != null && fixture.message.Contains("code=0, enc=current");
        Console.WriteLine((clean ? "PASS " : "FAIL ") + "Clean exit without ready files also stops polling");
        return ended && clean;
    }

    private static bool CheckReadyPublication()
    {
        var fixture = new Replay();
        var proc = new Process();
        fixture.activeFfmpeg = proc;
        bool passed = fixture.PublishReady(proc, 8L);
        Check(fixture.PublishReady(proc, 8L, 9L, 10L),
            "Current ready producer before the deadline is admitted");
        int priorReads = proc.ReadCount;
        Check(!fixture.PublishReady(proc, 8L, 10L, 10L) && proc.ReadCount == priorReads,
            "Ready files at the startup deadline cannot publish");
        proc.HasExited = true;
        passed &= fixture.PublishReady(proc, 8L);
        proc.Code = 1;
        bool rejectsFailure = !fixture.PublishReady(proc, 8L);
        Console.WriteLine((rejectsFailure ? "PASS " : "FAIL ") + "Ready files cannot mask a failure before callback");
        bool rejectsRetired = !fixture.PublishReady(proc, 7L);
        Console.WriteLine((rejectsRetired ? "PASS " : "FAIL ") + "Ready files cannot revive a retired owner");
        passed &= rejectsFailure && rejectsRetired;
        bool rejectsReplacement = !fixture.PublishReady(new Process(), 8L);
        Console.WriteLine((rejectsReplacement ? "PASS " : "FAIL ") + "Replaced producer cannot publish ready files");
        passed &= rejectsReplacement;
        return passed;
    }
}
