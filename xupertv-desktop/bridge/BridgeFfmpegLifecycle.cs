using System.Diagnostics;

namespace XuperTvBridge
{
    public partial class BridgeForm
    {
        private void ObserveTranscodeExit(Process proc)
        {
            lock (procLock)
            {
                if (activeFfmpeg != proc) return;
                try { activeExitCode = proc.ExitCode; } catch { activeExitCode = -1; }
                activeExited = true;
            }
        }
    }
}
