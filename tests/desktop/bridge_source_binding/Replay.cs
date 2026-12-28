using System;
using System.Collections;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;

namespace XuperTvBridge
{
    public partial class BridgeForm
    {
        private readonly object procLock = new object();
        private long sessionEpoch = 7;
        private bool running = true;
        private string activeSid;
        private string ffmpegPath = "synthetic";
        private string localIp = "synthetic";
        private const int DefaultPort = 8787;
        private string encoderName = "libx264";
        private readonly List<string> seen = new List<string>();
        private int status;

        private sealed class JavaScriptSerializer
        {
            internal static Dictionary<string, object> Data;
            internal T Deserialize<T>(string unused) { return (T)(object)Data; }
            internal string Serialize(object unused) { return ""; }
        }

        private static class BridgeTempWorkspace
        {
            internal static string GetBridgeTempRoot() { return "."; }
            internal static string NextSessionWorkspaceName() { return "synthetic"; }
            internal static string NextSessionWorkspacePath(string root) { return Path.Combine(root, NextSessionWorkspaceName()); }
        }

        private long KillActiveStream(long? owner = null, string sid = null, long? admission = null)
        {
            return sessionEpoch;
        }

        private bool CanStart(long owner, Stopwatch budget) { return true; }

        private bool StartSessionProducer(Func<bool> launch, long owner, string sid)
        {
            activeSid = sid;
            return launch();
        }

        private string ProbeAudioTracks(string url, Dictionary<string, string> headers,
            string hints, long owner, Stopwatch budget)
        {
            string marker;
            headers.TryGetValue("X-Source", out marker);
            seen.Add("probe:" + url + ":" + marker);
            return "audio";
        }

        private bool LaunchTranscode(string sid, string dir, string title, string url,
            Dictionary<string, string> headers, string enc, int startSec, long owner,
            Stopwatch budget, string audioMap)
        {
            string marker;
            headers.TryGetValue("X-Source", out marker);
            seen.Add("launch:" + url + ":" + marker);
            return launchReady;
        }

        private void Log(string text) { }
        private sealed class FixtureLabel { internal string Text; }
        private readonly FixtureLabel lblStream = new FixtureLabel();
        private readonly Queue<Action> posted = new Queue<Action>();
        private bool InvokeRequired;
        private bool IsDisposed { get { return false; } }
        private bool Disposing { get { return false; } }
        private bool launchReady;
        private void BeginInvoke(Action action) { posted.Enqueue(action); }

        private bool SendJson(Stream stream, int code, string body, Func<bool> current = null)
        {
            if (current != null && !current()) return false;
            status = code;
            return true;
        }

        private static Dictionary<string, object> Header(string value)
        {
            return new Dictionary<string, object> { { "X-Source", value } };
        }

        private static bool Check(string name, ArrayList urls, ArrayList headers,
            string fallback, int expectedStatus, params string[] expected)
        {
            var state = new BridgeForm();
            JavaScriptSerializer.Data = new Dictionary<string, object> {
                { "urls", urls }, { "headerList", headers }, { "headers", Header("default") },
                { "url", fallback }
            };
            using (var output = new MemoryStream()) state.HandleSession(output, "", "");
            var expectedCalls = expected.SelectMany(entry => new[] { "probe:" + entry, "launch:" + entry });
            bool pass = state.status == expectedStatus && state.seen.SequenceEqual(expectedCalls);
            Console.WriteLine((pass ? "PASS " : "FAIL ") + name);
            if (!pass) Console.WriteLine("Observed " + state.status + " " + string.Join(", ", state.seen));
            return pass;
        }

        private static bool CheckDeferredStatus(string name, bool ready, Action<BridgeForm> change,
            string expectedStatus, int response)
        {
            var state = new BridgeForm { InvokeRequired = true, launchReady = ready };
            JavaScriptSerializer.Data = new Dictionary<string, object> { { "url", "synthetic" } };
            using (var output = new MemoryStream()) state.HandleSession(output, "", "");
            var finalStatus = new List<string>();
            while (state.posted.Count > 0)
            {
                change(state);
                state.posted.Dequeue()();
                finalStatus.Add(state.lblStream.Text ?? "");
            }
            bool pass = state.status == response && finalStatus.Count == 2 &&
                finalStatus.All(text => text == expectedStatus);
            Console.WriteLine((pass ? "PASS " : "FAIL ") + name);
            return pass;
        }

        private static int Main()
        {
            var checks = new[] {
                CheckDeferredStatus("Replacement suppresses queued preparing and playing", true,
                    state => { state.sessionEpoch++; state.activeSid = "new"; state.lblStream.Text = "new"; },
                    "new", 200),
                CheckDeferredStatus("STOP suppresses queued preparing and error", false,
                    state => { state.running = false; state.lblStream.Text = "stopped"; }, "stopped", 502),
                Check("Skipped entries keep original header positions",
                    new ArrayList { null, " B ", " ", "C" },
                    new ArrayList { Header("A"), Header("B"), Header("unused"), Header("C") },
                    null, 502, "B:B", "C:C"),
                Check("Malformed and absent headers use common fallback",
                    new ArrayList { "A", "B", "C" }, new ArrayList { "malformed", Header("B") },
                    null, 502, "A:default", "B:B", "C:default"),
                Check("Identical URLs retain distinct headers and the three-source cap",
                    new ArrayList { "A", "A", null, "B", "C" },
                    new ArrayList { Header("first"), Header("second"), null, Header("B"), Header("C") },
                    null, 502, "A:first", "A:second", "B:B"),
                Check("Legacy singular fallback does not inherit discarded array headers",
                    new ArrayList { null }, new ArrayList { Header("discarded") },
                    " legacy ", 502, "legacy:default"),
                Check("Blank singular fallback never enters producer admission",
                    new ArrayList { null }, null, "  ", 400),
                Check("Legacy singular source accepts common headers",
                    null, null, "legacy", 502, "legacy:default")
            };
            return checks.All(pass => pass) ? 0 : 1;
        }
    }
}
