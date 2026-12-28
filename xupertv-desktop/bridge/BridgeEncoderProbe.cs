using System.Diagnostics;

namespace XuperTvBridge
{
    internal static class BridgeEncoderProbe
    {
        internal static string DetectEncoder(string exe)
        {
            // Sondea sólo codificadores con argumentos productivos propios.
            foreach (string cand in new[] { "h264_qsv", "h264_nvenc" })
            {
                try
                {
                    ProcessStartInfo psi = new ProcessStartInfo
                    {
                        FileName = exe,
                        Arguments = "-hide_banner -y -f lavfi -i color=c=black:s=128x72:r=24:d=0.2 -c:v " + cand + " -f null -",
                        UseShellExecute = false,
                        RedirectStandardError = true,
                        CreateNoWindow = true
                    };
                    using (Process p = Process.Start(psi))
                    {
                        try
                        {
                            // Drain diagnostics while the probe runs so a full pipe cannot stall it.
                            p.BeginErrorReadLine();
                            if (p.WaitForExit(3500) && p.ExitCode == 0) return cand;
                        }
                        finally
                        {
                            bool waitForCleanup = true;
                            try
                            {
                                // No terminar un proceso cuyo estado no se pudo consultar.
                                if (p.HasExited) waitForCleanup = false;
                                else p.Kill();
                            }
                            finally
                            {
                                if (waitForCleanup) p.WaitForExit(500);
                            }
                        }
                    }
                }
                catch { }
            }
            return "libx264";
        }
    }
}
