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
                if (!CanReplaceSession(running, sessionEpoch, admissionEpoch, activeSid, expectedSid))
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
            if (pToKill != null)
            {
                try { if (!pToKill.HasExited) pToKill.Kill(); } catch { }
                try { pToKill.WaitForExit(1000); } catch { }
                try { pToKill.Dispose(); } catch { }
            }
            if (!string.IsNullOrEmpty(dirToClean))
            {
                Action cleanup = () =>
                {
                    try { if (Directory.Exists(dirToClean)) Directory.Delete(dirToClean, true); } catch { }
                };
                if (queueCleanup != null) queueCleanup(cleanup);
                else ThreadPool.QueueUserWorkItem(_ => { Thread.Sleep(250); cleanup(); });
            }
            return epoch;
        }
    }
}
