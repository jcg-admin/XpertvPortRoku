using System;
using System.IO;
using System.Text;
using System.Threading;

internal sealed partial class Replay
{
    private readonly object procLock = new object();
    private bool running = true, activeExited = false;
    private long sessionEpoch = 7;
    private string activeSid = "same", activeDir;
    private Process activeFfmpeg = null; // La prueba nunca inicia un productor.

    private sealed class Process
    {
        internal bool Exited, FailKill;
        internal Action<string> Observe;
        internal bool HasExited { get { Observe("has-exited"); return Exited; } }
        internal void Kill()
        {
            Observe("kill");
            if (FailKill) throw new InvalidOperationException();
        }
        internal bool WaitForExit(int timeout) { Observe("wait:" + timeout); return Exited; }
        internal void Dispose() { Observe("dispose"); }
    }

    private static class ThreadPool
    {
        internal static Func<bool> Accept = () => true;
        internal static bool QueueUserWorkItem(Action<object> callback)
        {
            return Accept();
        }
    }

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

    private static void CheckRetirement(bool exited)
    {
        var bridge = new Replay();
        var steps = new StringBuilder();
        bool detachedAndUnlocked = true;
        bridge.activeFfmpeg = new Process {
            Exited = exited,
            FailKill = !exited,
            Observe = step =>
            {
                steps.Append(step).Append(';');
                detachedAndUnlocked &= !Monitor.IsEntered(bridge.procLock) &&
                    bridge.activeFfmpeg == null && bridge.activeSid == null;
            }
        };
        long epoch = bridge.KillActiveStream(null, "same", 7L);
        Check(epoch == 8L && detachedAndUnlocked &&
            steps.ToString() == (exited ? "has-exited;wait:1000;dispose;" : "has-exited;kill;wait:1000;dispose;"),
            exited ? "Exited producer is disposed without termination" :
                "Termination failure still waits and disposes outside the session lock");
    }

    private static void CheckRetiredSessionCannotStopSuccessor(string successor)
    {
        var bridge = new Replay { sessionEpoch = 8L, activeDir = successor };
        int processCalls = 0, cleanups = 0;
        var producer = new Process { Exited = true, Observe = _ => processCalls++ };
        bridge.activeFfmpeg = producer;
        Action<Action> countCleanup = _ => cleanups++;
        Func<bool> successorIntact = () => bridge.activeFfmpeg == producer &&
            bridge.activeDir == successor && bridge.activeSid == "same" &&
            bridge.sessionEpoch == 8L && processCalls == 0 && cleanups == 0;
        long epoch = bridge.KillActiveStream(null, "same", 7L, countCleanup);
        Check(epoch == -1 && successorIntact(),
            "Stale STOP admission preserves successor with reused SID");
        epoch = bridge.KillActiveStream(7L, queueCleanup: countCleanup);
        Check(epoch == 8L && successorIntact(), "Retired producer owner cannot detach successor");
    }

    private static void CheckFailedProducerReplacement(string root)
    {
        string incomplete = Path.Combine(root, "failed-before-segment");
        string replacement = Path.Combine(root, "replacement-after-failure");
        Directory.CreateDirectory(incomplete);
        Directory.CreateDirectory(replacement);
        File.WriteAllText(Path.Combine(incomplete, "index.m3u8.tmp"), "partial");
        string first = Path.Combine(replacement, "seg.ts");
        File.WriteAllText(first, "replacement");
        var bridge = new Replay { activeDir = incomplete };
        int successorEffects = 0, staleJobs = 0;
        Action cleanup = null;
        var next = new Process { Observe = _ => successorEffects++ };
        var retiredSteps = new StringBuilder();
        bridge.activeFfmpeg = new Process
        {
            FailKill = true,
            Observe = step =>
            {
                retiredSteps.Append(step).Append(';');
                // La nueva sesión toma propiedad durante el retiro del productor anterior.
                if (step != "kill") return;
                Check(!Monitor.IsEntered(bridge.procLock) &&
                    bridge.KillActiveStream(null, null, 7L) == 8L,
                    "Replacement acquires ownership during failed producer retirement");
                bridge.activeSid = "same";
                bridge.activeDir = replacement;
                bridge.activeFfmpeg = next;
            }
        };
        bridge.KillActiveStream(7L, queueCleanup: job => cleanup = job);
        bridge.KillActiveStream(7L, queueCleanup: _ => staleJobs++);
        Check(retiredSteps.ToString() == "has-exited;kill;wait:1000;dispose;" && cleanup != null &&
            Directory.Exists(incomplete) && bridge.activeFfmpeg == next &&
            bridge.activeDir == replacement && staleJobs == 0 && successorEffects == 0,
            "Failed startup releases only the old producer and late retry cannot queue successor cleanup");
        cleanup();
        Check(!Directory.Exists(incomplete) && File.ReadAllText(first) == "replacement" &&
            bridge.sessionEpoch == 8L && successorEffects == 0,
            "Delayed cleanup removes the partial workspace and leaves successor bytes intact");
    }

    private sealed class AbandonedWrite : MemoryStream
    {
        internal Action BeforeFailure;
        public override void Write(byte[] buffer, int offset, int count)
        {
            if (BeforeFailure != null) BeforeFailure();
            throw new IOException("synthetic disconnect");
        }
    }

    private static void CheckAbandonedStartup(bool replaced)
    {
        var bridge = new Replay();
        int retired = 0, successorEffects = 0;
        bridge.activeFfmpeg = new Process { Exited = true, Observe = _ => retired++ };
        var successor = new Process { Exited = true, Observe = _ => successorEffects++ };
        bool ioFailed = false;
        using (var transport = new AbandonedWrite())
        {
            if (replaced) transport.BeforeFailure = () =>
            {
                bridge.KillActiveStream(null, null, 7L);
                bridge.activeSid = "same";
                bridge.activeFfmpeg = successor;
            };
            try { bridge.SendStartup(transport, 7L, "same"); }
            catch (IOException) { ioFailed = true; }
        }
        Check(ioFailed && retired == 3 &&
            (replaced ? bridge.activeFfmpeg == successor && successorEffects == 0 : bridge.activeFfmpeg == null),
            replaced ? "Abandoned response cannot retire successor with reused SID" :
                "Failed response write retires the startup producer");
    }

    private sealed class StartupPresentation
    {
        public Action<string, Func<bool>> Label;
        public Func<System.Diagnostics.Stopwatch, long> ResponseElapsedMilliseconds;
        public void Log(string label) { }
    }

    private sealed class StartupSerializer
    {
        public string Serialize(object data) { return "{}"; }
    }

    private static void CheckStartupPresentationFailure()
    {
        var bridge = new Replay();
        int disposals = 0;
        bridge.activeFfmpeg = new Process { Exited = true, Observe = step =>
        {
            if (step == "dispose") disposals++;
        } };
        using (var transport = new MemoryStream())
        {
            bool failed = false;
            try
            {
                bridge.SendStartup(transport, 7L, "same", _ => { throw new InvalidOperationException("presentation closed"); });
            }
            catch (InvalidOperationException e) { failed = e.Message == "presentation closed"; }
            Check(failed && transport.Length == 0 && disposals == 1 && bridge.activeFfmpeg == null,
                "Failure before the first write releases the owned producer");
        }
    }

    private static void CheckExceptionalLaunch(bool replaced)
    {
        var bridge = new Replay();
        int disposed = 0, successorEffects = 0;
        var successor = new Process { Exited = true, Observe = _ => successorEffects++ };
        bool thrown = false;
        try
        {
            bridge.LaunchForTest(() =>
            {
                bridge.activeFfmpeg = new Process { Exited = true, Observe = step =>
                {
                    if (step == "dispose") disposed++;
                } };
                if (replaced)
                {
                    bridge.KillActiveStream(null, null, 7L);
                    bridge.activeSid = "same";
                    bridge.activeFfmpeg = successor;
                }
                throw new InvalidOperationException("synthetic launch failure");
            }, 7L, "same");
        }
        catch (InvalidOperationException ex) { thrown = ex.Message == "synthetic launch failure"; }
        Check(thrown && disposed == 1 &&
            (replaced ? bridge.activeFfmpeg == successor && successorEffects == 0 : bridge.activeFfmpeg == null),
            replaced ? "Exceptional retired launch preserves the successor with reused SID" :
                "Exceptional launch retires a partially installed producer");
    }

    private void StopTcpListener() { running = false; }

    private static void CheckFormShutdown()
    {
        var bridge = new Replay();
        int effects = 0;
        bridge.activeFfmpeg = new Process
        {
            Exited = true,
            Observe = _ =>
            {
                if (!bridge.running && bridge.activeFfmpeg == null &&
                    !Monitor.IsEntered(bridge.procLock)) effects++;
            }
        };
        bridge.ShutdownAll();
        Check(effects == 3 && bridge.activeFfmpeg == null && bridge.activeSid == null &&
            bridge.sessionEpoch == 8L,
            "Form shutdown stops listening before detached producer disposal");
    }

    private int fixtureElapsed;
    private Action<int> onFixtureWait;

    private DateTime FixtureUtcNow
    {
        get { return onFixtureWait == null ? DateTime.UtcNow :
            new DateTime(2020, 1, 1).AddMilliseconds(-fixtureElapsed); }
    }

    private void WaitForFixtureFile(int delay)
    {
        if (onFixtureWait == null) Thread.Sleep(delay);
        else
        {
            fixtureElapsed += delay;
            onFixtureWait(fixtureElapsed);
        }
    }

    private void CheckFileWaitBudget()
    {
        onFixtureWait = elapsed => { if (elapsed >= 6000) activeExited = true; };
        using (var response = new MemoryStream())
        {
            HandleHlsFile(response, "/hls/same/missing.ts");
            Check(fixtureElapsed == 4000 &&
                Encoding.ASCII.GetString(response.ToArray()).StartsWith("HTTP/1.1 404 "),
                "Backward wall clock does not extend the four-second HLS wait");
        }
    }

    private static int segmentRetryWaits;

    private static void WaitForSegmentRetryFixture(int milliseconds)
    {
        if (milliseconds != 35) throw new InvalidOperationException("Unexpected retry interval");
        segmentRetryWaits++;
    }

    private static void CheckSegmentReadRetry(string directory)
    {
        string file = Path.Combine(directory, "retry-fixture.ts");
        segmentRetryWaits = 0;
        int ownershipChecks = 0;
        var missing = BridgeHlsFileReads.ReadSharedBytes(file, () => { ownershipChecks++; return true; });
        Check(missing == null && ownershipChecks == 6, "Missing segment retains six owned read attempts");
        Check(segmentRetryWaits == 5, "The final failed read does not wait for a nonexistent retry");
        segmentRetryWaits = 0;
        File.WriteAllText(file, "fixture");
        var skipped = BridgeHlsFileReads.ReadSharedBytes(file, () => false);
        Check(skipped == null && segmentRetryWaits == 0, "Retired read performs no retry wait");
        var current = BridgeHlsFileReads.ReadSharedBytes(file, () => true);
        Check(Encoding.ASCII.GetString(current) == "fixture" && segmentRetryWaits == 0,
            "Current readable segment returns without waiting");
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
            foreach (string temporary in new[] { "seg.ts.tmp", "index.m3u8.TMP" })
            {
                File.WriteAllText(Path.Combine(former, temporary), "unpublished-characters");
                using (var transport = new MemoryStream())
                {
                    bool read = false;
                    bridge.HandleHlsFile(transport, "/hls/same/" + temporary, _ =>
                    {
                        read = true;
                        return Encoding.ASCII.GetBytes("unpublished-characters");
                    });
                    string response = Encoding.ASCII.GetString(transport.ToArray());
                    Check(!read && response.StartsWith("HTTP/1.1 404") &&
                        response.IndexOf("unpublished-characters", StringComparison.Ordinal) < 0,
                        "Temporary HLS name is rejected before reading: " + temporary);
                }
            }
            using (var transport = new MemoryStream())
            {
                const string playlist = "#EXTM3U\n#EXTINF:2.0,\nseg.ts\n";
                File.WriteAllText(Path.Combine(former, "index.m3u8"), playlist);
                bridge.HandleHlsFile(transport, "/hls/same/index.m3u8");
                string response = Encoding.ASCII.GetString(transport.ToArray());
                Check(response.StartsWith("HTTP/1.1 200") &&
                    response.Contains("application/vnd.apple.mpegurl") && response.EndsWith(playlist),
                    "Published playlist remains available");
            }
            using (var transport = new MemoryStream())
            {
                bool readUnlocked = false;
                bridge.HandleHlsFile(transport, "/hls/same/seg.ts", path =>
                {
                    readUnlocked = !System.Threading.Monitor.IsEntered(bridge.procLock);
                    return ReadSharedBytes(path);
                });
                Check(readUnlocked && Encoding.ASCII.GetString(transport.ToArray()).EndsWith("retired-fixture"),
                    "Current segment read runs outside the session lock");
            }
            Action delayedCleanup = null;
            using (var transport = new FirstWrite())
            {
                transport.AfterHeader = () =>
                {
                    // Dispara STOP real mientras el doble entrega el encabezado.
                    long epoch = bridge.KillActiveStream(null, "same", 7L, action =>
                    {
                        Check(!System.Threading.Monitor.IsEntered(bridge.procLock) &&
                            bridge.activeSid == null && bridge.activeDir == null,
                            "STOP schedules cleanup after detach and lock release");
                        delayedCleanup = action;
                    });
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
            CheckRetirement(true);
            CheckRetirement(false);
            CheckRetiredSessionCannotStopSuccessor(successor);
            CheckFailedProducerReplacement(root);
            CheckAbandonedStartup(true);
            CheckAbandonedStartup(false);
            CheckStartupPresentationFailure();
            new Replay { activeDir = former }.CheckFileWaitBudget();
            CheckExceptionalLaunch(true);
            CheckExceptionalLaunch(false);

            var repeatedStop = new Replay { activeDir = successor };
            int queued = 0;
            long first = repeatedStop.KillActiveStream(null, "same", 7L, _ => queued++);
            long repeated = repeatedStop.KillActiveStream(null, "same", 8L, _ => queued++);
            Check(first == 8L && repeated == -1L && repeatedStop.sessionEpoch == 8L &&
                queued == 1 && repeatedStop.activeSid == null && repeatedStop.activeDir == null,
                "Repeated STOP for a retired session has no additional effects");
            var cleanupProbe = new Replay { activeDir = successor };
            var order = new StringBuilder();
            cleanupProbe.activeFfmpeg = new Process { Exited = true, Observe = step => order.Append(step).Append(";") };
            Action deferred = null;
            long cleanupEpoch = cleanupProbe.KillActiveStream(null, "same", 7L, action =>
            {
                Check(!System.Threading.Monitor.IsEntered(cleanupProbe.procLock) &&
                    cleanupProbe.activeDir == null && order.ToString() == "has-exited;wait:1000;dispose;",
                    "Directory cleanup is queued after producer disposal and lock release");
                deferred = action;
            });
            Check(cleanupEpoch == 8L && deferred != null && Directory.Exists(successor),
                "Queued directory remains available until cleanup runs");
            deferred();
            Check(!Directory.Exists(successor), "Deferred cleanup removes the retired directory");
            var shutdown = new Replay { running = false };
            int disposalSteps = 0;
            var process = new Process { Exited = true, Observe = _ => disposalSteps++ };
            shutdown.activeFfmpeg = process;
            long scopedStop = shutdown.KillActiveStream(null, "same", 7L);
            Check(scopedStop == -1L && shutdown.sessionEpoch == 7L &&
                ReferenceEquals(shutdown.activeFfmpeg, process) && disposalSteps == 0,
                "Scoped request cannot retire producer after listener stops");
            long internalShutdown = shutdown.KillActiveStream();
            Check(internalShutdown == 8L && shutdown.sessionEpoch == 8L &&
                shutdown.activeFfmpeg == null && shutdown.activeSid == null && disposalSteps == 3,
                "Internal shutdown still releases producer after listener stops");
            CheckFormShutdown();
            string unqueued = Path.Combine(root, "unqueued");
            Directory.CreateDirectory(unqueued);
            string retained = Path.Combine(root, "retained");
            Directory.CreateDirectory(retained);
            var unqueuedStop = new Replay { activeDir = unqueued };
            int schedulingAttempts = 0;
            ThreadPool.Accept = () =>
            {
                schedulingAttempts++;
                Check(!System.Threading.Monitor.IsEntered(unqueuedStop.procLock) &&
                    unqueuedStop.activeDir == null, "Retired cleanup scheduling is outside the lock");
                return false;
            };
            long unqueuedEpoch = unqueuedStop.KillActiveStream(null, "same", 7L);
            Check(unqueuedEpoch == 8L && schedulingAttempts == 1 &&
                !Directory.Exists(unqueued) && Directory.Exists(retained),
                "Rejected cleanup scheduling still removes only the retired workspace");
            string unsupported = Path.Combine(root, "scheduler-unavailable");
            Directory.CreateDirectory(unsupported);
            var unavailableStop = new Replay { activeDir = unsupported };
            var previousScheduler = ThreadPool.Accept;
            int attempts = 0;
            try
            {
                ThreadPool.Accept = () =>
                {
                    attempts++;
                    Check(!System.Threading.Monitor.IsEntered(unavailableStop.procLock) &&
                        unavailableStop.activeDir == null, "Unavailable scheduler is invoked after detach");
                    unavailableStop.activeDir = retained;
                    unavailableStop.activeSid = "same";
                    throw new NotSupportedException("Fixture queue unavailable");
                };
                long unavailableEpoch = unavailableStop.KillActiveStream(null, "same", 7L);
                Check(unavailableEpoch == 8L && attempts == 1 && !Directory.Exists(unsupported) &&
                    Directory.Exists(retained) && unavailableStop.activeDir == retained,
                    "Unavailable scheduler cleans only the retired workspace and preserves replacement");
            }
            finally { ThreadPool.Accept = previousScheduler; }
            Directory.CreateDirectory(successor);
            File.WriteAllText(Path.Combine(successor, "index.m3u8"), "");
            var reading = new Replay { activeDir = successor };
            using (var playlist = new MemoryStream())
            {
                int reads = 0;
                reading.HandleHlsFile(playlist, "/hls/same/index.m3u8", null, path =>
                {
                    reads++;
                    if (reads == 1) reading.KillActiveStream(null, "same", 7L, cleanup => {});
                    return "";
                });
                Check(reads == 1 && Encoding.ASCII.GetString(playlist.ToArray()).StartsWith("HTTP/1.1 404"),
                    "Retired playlist stops retrying disk reads");
            }
            var currentPlaylist = new Replay { activeDir = successor };
            using (var playlist = new MemoryStream())
            {
                int reads = 0;
                currentPlaylist.HandleHlsFile(playlist, "/hls/same/index.m3u8", null,
                    path => ++reads == 1 ? "" : "#EXTM3U");
                Check(reads == 2 && Encoding.ASCII.GetString(playlist.ToArray()).StartsWith("HTTP/1.1 200"),
                    "Current playlist can recover after an empty read");
            }
            var finite = new Replay { activeDir = successor, activeExited = true };
            File.WriteAllText(Path.Combine(successor, "index.m3u8"), "#EXTM3U");
            Check(!finite.CanWaitForHlsFile(7L, "same", successor),
                "An exited producer cannot wait for a new file");
            using (var playlist = new MemoryStream())
            {
                finite.HandleHlsFile(playlist, "/hls/same/index.m3u8");
                string response = Encoding.ASCII.GetString(playlist.ToArray());
                Check(response.StartsWith("HTTP/1.1 200") && response.EndsWith("#EXTM3U"),
                    "An exited current producer can still serve its existing playlist");
            }
            CheckSegmentReadRetry(root);
            return 0;
        }
        finally { Directory.Delete(root, true); }
    }
}
