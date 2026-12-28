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
            try { Log("FFmpeg informó un error de transcodificación."); }
            catch (ObjectDisposedException) { } // La interfaz puede cerrarse después de verificar al productor.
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
        private bool CanPublishReadyProducer(Process producer, long owner)
        {
            lock (procLock)
            {
                if (!running || sessionEpoch != owner ||
                    !ReferenceEquals(activeFfmpeg, producer)) return false;
                if (activeExited) return activeExitCode == 0;
                // El callback puede estar en cola aunque el proceso ya haya salido.
                try { return !producer.HasExited || producer.ExitCode == 0; }
                catch (InvalidOperationException) { return false; }
                catch (System.ComponentModel.Win32Exception) { return false; }
            }
        }

        private bool TryReadOwnedProducerExit(Process producer, long owner, out int exitCode)
        {
            lock (procLock)
            {
                exitCode = 0;
                if (!running || sessionEpoch != owner ||
                    !ReferenceEquals(activeFfmpeg, producer) || !activeExited) return false;
                exitCode = activeExitCode;
                return true;
            }
        }

    }
}
