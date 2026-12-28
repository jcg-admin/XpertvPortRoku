using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Text;
using System.Threading;

namespace XuperTvBridge
{
    public partial class BridgeForm
    {
        private string ProbeAudioTracks(string url, Dictionary<string, string> headers, string hints, long owner, Stopwatch budget)
        {
            const string fallback = "-map 0:a?";
            if (!CanStart(owner, budget)) return fallback;
            var options = new StringBuilder("-nostdin -hide_banner ");
            if (headers.Count > 0)
            {
                options.Append("-headers \"");
                foreach (var pair in headers)
                    options.Append(pair.Key).Append(": ").Append(pair.Value.Replace("\"", "\\\"")).Append("\r\n");
                options.Append("\" ");
            }
            options.Append("-i \"").Append(url.Replace("\"", "\\\"")).Append("\"");
            var report = new StringBuilder();
            bool complete = false, overflow = false;
            using (var probe = new Process())
            {
                probe.StartInfo = new ProcessStartInfo(ffmpegPath, options.ToString()) {
                    UseShellExecute = false, RedirectStandardError = true, CreateNoWindow = true
                };
                probe.ErrorDataReceived += (sender, e) =>
                {
                    lock (report)
                    {
                        if (e.Data == null) complete = true;
                        else if (e.Data.Length > 65536 - report.Length - Environment.NewLine.Length) overflow = true;
                        else report.AppendLine(e.Data);
                    }
                };
                try
                {
                    // El sondeo comparte el plazo del arranque y se cancela al cambiar la sesión.
                    long limit = budget.ElapsedMilliseconds + 2500;
                    probe.Start();
                    probe.BeginErrorReadLine();
                    while (CanStart(owner, budget) && budget.ElapsedMilliseconds < limit)
                    {
                        if (!probe.WaitForExit(50)) continue;
                        if (!CanStart(owner, budget) || budget.ElapsedMilliseconds >= limit) return fallback;
                        lock (report)
                        {
                            if (complete) return overflow ? fallback : BridgeAudioMapping.AudioMap(report.ToString(), hints);
                        }
                        Thread.Sleep(10);
                    }
                }
                catch (System.ComponentModel.Win32Exception) { }
                catch (InvalidOperationException) { }
                finally
                {
                    bool waitForExit = false;
                    try
                    {
                        waitForExit = !probe.HasExited;
                        if (waitForExit) probe.Kill();
                    }
                    catch (System.ComponentModel.Win32Exception) { }
                    catch (InvalidOperationException) { }
                    if (waitForExit)
                    {
                        try { probe.WaitForExit(250); }
                        catch (System.ComponentModel.Win32Exception) { }
                        catch (InvalidOperationException) { }
                    }
                }
            }
            return fallback;
        }
    }
}
