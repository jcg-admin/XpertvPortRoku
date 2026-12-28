using System;
using System.Collections.Generic;

internal sealed partial class Replay
{
    private sealed class ProcessStartInfo
    {
        public bool UseShellExecute, RedirectStandardError, CreateNoWindow;
        public string FileName, Arguments;
    }

    private sealed class Process : IDisposable
    {
        private readonly int candidate;
        private readonly string codec;
        internal static readonly List<string> Encoders = new List<string>();
        internal static string AvailableCodec;
        internal static readonly List<string> Steps = new List<string>();
        internal static bool RejectKill, RejectLiveness;
        internal static int Started;
        private Process(int candidate, string codec)
        {
            this.candidate = candidate;
            this.codec = codec;
        }
        internal static Process Start(ProcessStartInfo info)
        {
            Steps.Add("start:" + ++Started);
            const string option = " -c:v ";
            int start = info.Arguments.IndexOf(option, StringComparison.Ordinal) + option.Length;
            string codec = info.Arguments.Substring(start).Split(' ')[0];
            Encoders.Add(codec);
            return new Process(Started, codec);
        }
        internal void BeginErrorReadLine() { }
        private bool Exited { get { return AvailableCodec != null || candidate == 2; } }
        internal bool HasExited
        {
            get
            {
                if (RejectLiveness && candidate == 1)
                    throw new InvalidOperationException("Synthetic unavailable process state");
                return Exited;
            }
        }
        internal int ExitCode { get { return AvailableCodec == null || codec == AvailableCodec ? 0 : 1; } }
        internal bool WaitForExit(int timeout)
        {
            Steps.Add("wait:" + candidate + ":" + timeout);
            return Exited;
        }
        internal void Kill()
        {
            Steps.Add("kill:" + candidate);
            if (RejectKill) throw new InvalidOperationException("synthetic process exit");
        }
        public void Dispose() { Steps.Add("dispose:" + candidate); }
    }

    private static bool Verify(bool rejectKill, string label)
    {
        Process.Steps.Clear();
        Process.Started = 0;
        Process.RejectKill = rejectKill;
        string selected = DetectEncoder("fixture");
        bool passed = selected == "h264_nvenc" && string.Join(";", Process.Steps) ==
            "start:1;wait:1:3500;kill:1;wait:1:500;dispose:1;start:2;wait:2:3500;dispose:2";
        Console.WriteLine((passed ? "PASS " : "FAIL ") + label + " [" + string.Join(";", Process.Steps) + "]");
        return passed;
    }

    private static bool VerifyAdvertisedEncoder(string available, string wanted, string probes)
    {
        Process.Started = 0;
        Process.AvailableCodec = available;
        Process.Encoders.Clear();
        string selected = DetectEncoder("fixture");
        string args = BuildVideoEncoderArguments(selected);
        bool passed = selected == wanted && args.Contains("-c:v " + selected + " ") &&
            string.Join(",", Process.Encoders) == probes;
        Console.WriteLine((passed ? "PASS " : "FAIL ") + available +
            " selects " + selected + " after " + string.Join(",", Process.Encoders) +
            " and requests " + args.Split(new[] { "-c:v " }, StringSplitOptions.None)[1].Split(' ')[0]);
        return passed;
    }

    private static bool VerifyUnknownLiveness()
    {
        Process.Steps.Clear();
        Process.Started = 0;
        Process.AvailableCodec = null;
        Process.RejectKill = false;
        Process.RejectLiveness = true;
        string selected = DetectEncoder("fixture");
        Process.RejectLiveness = false;
        string trace = string.Join(";", Process.Steps);
        bool passed = selected == "h264_nvenc" &&
            trace == "start:1;wait:1:3500;wait:1:500;dispose:1;start:2;wait:2:3500;dispose:2";
        Console.WriteLine((passed ? "PASS " : "FAIL ") +
            "Unknown liveness waits once without killing [" + trace + "]");
        return passed;
    }

    private static int Main()
    {
        bool normal = Verify(false, "A timed-out encoder waits before the next candidate");
        bool failedKill = Verify(true, "A termination race retains the bounded wait before the next candidate");
        bool qsv = VerifyAdvertisedEncoder("h264_qsv", "h264_qsv", "h264_qsv");
        bool nvenc = VerifyAdvertisedEncoder("h264_nvenc", "h264_nvenc", "h264_qsv,h264_nvenc");
        bool amf = VerifyAdvertisedEncoder("h264_amf", "libx264", "h264_qsv,h264_nvenc");
        bool none = VerifyAdvertisedEncoder("", "libx264", "h264_qsv,h264_nvenc");
        bool unknown = VerifyUnknownLiveness();
        return unknown && normal && failedKill && qsv && nvenc && amf && none ? 0 : 1;
    }
}
