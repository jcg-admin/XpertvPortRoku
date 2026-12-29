using System;
using System.Diagnostics;
using System.IO;
using System.Threading;

namespace XuperTvBridge
{
    public partial class BridgeForm
    {
        private long KillActiveStream(long? owner = null, string expectedSid = null,
            long? admissionEpoch = null, Action<Action> queueCleanup = null)
        {
            long epoch;
            Process pToKill = null;
            string dirToClean = null;
            lock (procLock)
            {
                // La comprobación y el cambio de propietario son atómicos.
                if (!BridgeSessionPolicy.CanReplaceSession(running, sessionEpoch, admissionEpoch, activeSid, expectedSid))
                    return -1;
                if (owner.HasValue && owner.Value != sessionEpoch) return sessionEpoch;
                if (!owner.HasValue) sessionEpoch++;
                epoch = sessionEpoch;
                pToKill = activeFfmpeg;
                dirToClean = activeDir;
                activeFfmpeg = null;
                activeSid = null;
                activeDir = null;
            }
            DisposeRetiredProducer(pToKill);
            ScheduleRetiredDirectoryCleanup(dirToClean, queueCleanup);
            return epoch;
        }

        private bool StartSessionProducer(Func<bool> launch, long owner, string sid)
        {
            try
            {
                return launch();
            }
            catch
            {
                KillActiveStream(owner, sid);
                throw;
            }
        }

        private static void ScheduleRetiredDirectoryCleanup(string directory, Action<Action> queueCleanup)
        {
            if (!string.IsNullOrEmpty(directory))
            {
                Action cleanup = () =>
                {
                    try { if (Directory.Exists(directory)) Directory.Delete(directory, true); } catch { }
                };
                if (queueCleanup != null) queueCleanup(cleanup);
                else
                {
                    bool queued = false;
                    try { queued = ThreadPool.QueueUserWorkItem(_ => { Thread.Sleep(250); cleanup(); }); }
                    catch (NotSupportedException) { }
                    if (!queued) cleanup();
                }
            }
        }

        private static void DisposeRetiredProducer(Process producer)
        {
            if (producer != null)
            {
                try { if (!producer.HasExited) producer.Kill(); } catch { }
                try { producer.WaitForExit(1000); } catch { }
                try { producer.Dispose(); } catch { }
            }
        }
    }
}
