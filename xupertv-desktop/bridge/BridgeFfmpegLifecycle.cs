using System;
using System.Diagnostics;

namespace XuperTvBridge
{
    public partial class BridgeForm
    {
        private static ProcessStartInfo BuildTranscodeStartInfo(string executable, string args)
        {
            return new ProcessStartInfo
            {
                FileName = executable,
                Arguments = args,
                UseShellExecute = false,
                RedirectStandardError = true,
                RedirectStandardOutput = false,
                CreateNoWindow = true
            };
        }

        private void ObserveTranscodeDiagnostic(Process producer, string data)
        {
            if (data == null || data.IndexOf("Error", StringComparison.OrdinalIgnoreCase) < 0) return;
            lock (procLock)
            {
                if (!ReferenceEquals(activeFfmpeg, producer)) return;
            }
            Log("FFmpeg informó un error de transcodificación.");
        }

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
