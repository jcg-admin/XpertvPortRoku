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
                int? exitCode;
                return TryInspectProducerExit(producer, out exitCode) &&
                    (!exitCode.HasValue || exitCode.Value == 0);
            }
        }

        private bool TryReadOwnedProducerExit(Process producer, long owner, out int exitCode)
        {
            lock (procLock)
            {
                exitCode = 0;
                if (!running || sessionEpoch != owner ||
                    !ReferenceEquals(activeFfmpeg, producer)) return false;
                int? observed;
                if (!TryInspectProducerExit(producer, out observed) || !observed.HasValue)
                    return false;
                exitCode = observed.Value;
                return true;
            }
        }

        // Invocar bajo procLock después de verificar al propietario. Un código
        // nulo significa que el proceso sigue vivo, no un resultado desconocido.
        private bool TryInspectProducerExit(Process producer, out int? exitCode)
        {
            exitCode = null;
            if (activeExited)
            {
                exitCode = activeExitCode;
                return true;
            }
            try
            {
                if (producer.HasExited) exitCode = producer.ExitCode;
                return true;
            }
            catch (InvalidOperationException) { return false; }
            catch (System.ComponentModel.Win32Exception) { return false; }
        }

    }
}
