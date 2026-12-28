using System;
using System.Collections.Generic;
using System.Diagnostics;
using XuperTvBridge;

internal sealed partial class Replay
{
    private const string Fallback = "-map 0:a?";
    private static Replay active;
    private long epoch = 7L;
    private long finish;
    private bool retire, running = true;
    private int disposed, started, killed;
    private readonly string ffmpegPath = "synthetic-process";
    private sealed class Stopwatch { internal long ElapsedMilliseconds; }

    private bool CanStart(long owner, Stopwatch clock)
    {
        return BridgeSessionPolicy.CanAdvanceSession(running, epoch, owner, clock.ElapsedMilliseconds);
    }

    private sealed class Process : IDisposable
    {
        internal ProcessStartInfo StartInfo;
        internal bool HasExited { get; private set; }
        internal event Action<object, Notice> ErrorDataReceived;
        internal void Start() { active.started++; }
        internal void BeginErrorReadLine() { }
        internal bool WaitForExit(int milliseconds)
        {
            active.clock.ElapsedMilliseconds = active.finish;
            if (active.retire) active.epoch++;
            ErrorDataReceived(this, new Notice { Data = "Stream #0:2(spa): Audio: aac" });
            ErrorDataReceived(this, new Notice());
            HasExited = true;
            return true;
        }

        internal void Kill() { active.killed++; }
        public void Dispose() { active.disposed++; }
    }

    private sealed class Notice { internal string Data; }
    private Stopwatch clock;

    private static int Check(string name, long initial, long finish, bool retire, bool mapped)
    {
        active = new Replay { finish = finish, retire = retire,
            clock = new Stopwatch { ElapsedMilliseconds = initial } };
        string choice = active.ProbeAudioTracks("fixture-input", new Dictionary<string, string>(),
            "", 7L, active.clock);
        string expected = mapped ? "-map 0:a:0? -disposition:a:0 default -metadata:s:a:0 language=spa" : Fallback;
        bool ok = active.started == 1 && active.disposed == 1 && active.killed == 0 && choice == expected;
        Console.WriteLine((ok ? "PASS " : "FAIL ") + name);
        return ok ? 0 : 1;
    }

    private static int Main()
    {
        int failures = Check("Current completion at 2499 ms keeps actual mapping", 0, 2499, false, true)
            + Check("Completion at the local deadline returns fallback", 0, 2500, false, false)
            + Check("Completion at the global deadline returns fallback", 14000, 15500, false, false)
            + Check("Replaced owner cannot return a specific map", 0, 20, true, false);
        return failures == 0 ? 0 : 1;
    }
}
