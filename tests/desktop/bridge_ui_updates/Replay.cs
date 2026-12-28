using System;
using System.Collections.Generic;
using System.Globalization;
using System.Threading;

internal sealed partial class Replay
{
    private sealed class TextControl
    {
        private string text = "";
        public Action OnChanged;
        public int ForeColor = 0;
        public int BackColor = 0;
        public string Text
        {
            get { return text; }
            set { text = value; if (OnChanged != null) OnChanged(); }
        }
        public int TextLength { get { return Text.Length; } }
        public void AppendText(string value) { Text += value; }
    }

    private readonly TextControl lblStream = new TextControl();
    private readonly TextControl txtLog = new TextControl();
    private const int WarnGold = 1;
    private const int AccentBlue = 2;
    private readonly TextControl lblStatus = new TextControl();
    private readonly TextControl lblPortStatus = new TextControl();
    private readonly TextControl btnToggle = new TextControl();
    private readonly List<string> stopOrder = new List<string>();

    private static class Color { public static int FromArgb(int r, int g, int b) { return r; } }
    private const int DefaultPort = 8787, SuccessGreen = 3, ErrorRed = 4;
    private readonly string localIp = "127.0.0.1", encoderName = "fixture";
    private bool running;
    private int starts;
    private bool failBeforeBinding;
    private void StartTcpListener()
    {
        starts++;
        if (failBeforeBinding) throw new InvalidOperationException("synthetic bind failure");
        running = true;
    }
    private void StopTcpListener() { running = false; stopOrder.Add("listener"); }
    private void KillActiveStream() { stopOrder.Add("stream"); }

    private readonly object procLock = new object();
    private long sessionEpoch = 7;
    private string activeSid = "retiring";
    private bool replaceDuringStop;
    private int responseCode;
    private long KillActiveStream(long? owner, string expectedSid)
    {
        if (expectedSid != activeSid) return -1;
        long stoppedEpoch = ++sessionEpoch;
        activeSid = null;
        if (replaceDuringStop) InstallSuccessor();
        return stoppedEpoch;
    }
    private void InstallSuccessor()
    {
        sessionEpoch++;
        activeSid = "successor";
        lblStream.Text = "Successor";
    }
    private void SendJson(object stream, int code, string body) { responseCode = code; }
    private void RequestStop(string sid)
    {
        DispatchStop(null, new Dictionary<string, string> { { "X-XuperTV-Sid", sid } });
    }

    private readonly Queue<Action> posted = new Queue<Action>();
    private bool InvokeRequired;
    private void BeginInvoke(Action callback) { posted.Enqueue(callback); }

    private static void Check(bool valid, string label)
    {
        if (!valid) throw new InvalidOperationException(label);
        Console.WriteLine("PASS " + label);
    }

    private static int Main()
    {
        Thread.CurrentThread.CurrentCulture = CultureInfo.InvariantCulture;
        var fixture = new Replay();
        fixture.SetStreamLabel("Ready");
        Check(fixture.lblStream.Text == "Ready" && fixture.posted.Count == 0, "Direct label");
        fixture.InvokeRequired = true;
        fixture.SetStreamLabel("Playing");
        fixture.Log("first");
        fixture.Log("second");
        Check(fixture.lblStream.Text == "Ready" && fixture.txtLog.TextLength == 0 &&
            fixture.posted.Count == 3, "Deferred label and log");
        while (fixture.posted.Count > 0) fixture.posted.Dequeue()();
        var lines = fixture.txtLog.Text.Split(new[] { "\r\n" }, StringSplitOptions.None);
        Check(fixture.lblStream.Text == "Playing" && lines.Length == 2 &&
            lines[0].EndsWith("] first") && lines[1].EndsWith("] second"),
            "Ordered UI callbacks and CRLF");
        fixture.InvokeRequired = false;
        fixture.Log("direct");
        Check(fixture.posted.Count == 0 && fixture.txtLog.Text.EndsWith("] direct"), "Direct log");
        fixture.lblStatus.OnChanged = () => fixture.stopOrder.Add("status");
        fixture.StopServer();
        Check(string.Join(";", fixture.stopOrder) == "listener;stream;status" &&
            fixture.lblStatus.Text == "Puente detenido" && fixture.lblStatus.ForeColor == WarnGold &&
            fixture.btnToggle.Text == "Iniciar Puente" && fixture.btnToggle.BackColor == AccentBlue &&
            fixture.lblStream.Text == "Transmisión activa: detenida" &&
            fixture.txtLog.Text.EndsWith("] Puente detenido."),
            "Stop retires resources before publishing stopped presentation");
        var startup = new Replay();
        startup.txtLog.OnChanged = () =>
        {
            startup.txtLog.OnChanged = null;
            throw new InvalidOperationException("synthetic presentation failure");
        };
        startup.StartServer();
        Check(!startup.running && startup.starts == 1 &&
            string.Join(";", startup.stopOrder) == "listener;stream" &&
            startup.lblStatus.ForeColor == ErrorRed && startup.btnToggle.Text == "Iniciar Puente",
            "Failed startup presentation rolls back the listener and session");
        startup.StartServer();
        Check(startup.running && startup.starts == 2 && startup.btnToggle.Text == "Detener Puente",
            "Fresh start succeeds after presentation rollback");
        var unavailable = new Replay { failBeforeBinding = true };
        unavailable.StartServer();
        Check(!unavailable.running && unavailable.starts == 1 && unavailable.stopOrder.Count == 0 &&
            unavailable.lblStatus.Text == "No se pudo abrir el puerto " + DefaultPort &&
            unavailable.btnToggle.Text == "Iniciar Puente",
            "Failure before binding reports the port and skips rollback of unowned resources");
        unavailable.failBeforeBinding = false;
        unavailable.StartServer();
        Check(unavailable.running && unavailable.starts == 2 && unavailable.stopOrder.Count == 0 &&
            unavailable.btnToggle.Text == "Detener Puente",
            "A later bind can start without inheriting the earlier failure");
        var staleStop = new Replay { running = true, replaceDuringStop = true };
        staleStop.RequestStop("retiring");
        Check(staleStop.responseCode == 200 && staleStop.lblStream.Text == "Successor",
            "STOP completed before replacement does not overwrite successor status");

        var queuedStop = new Replay { running = true, InvokeRequired = true };
        queuedStop.RequestStop("retiring");
        queuedStop.InstallSuccessor();
        queuedStop.posted.Dequeue()();
        Check(queuedStop.responseCode == 200 && queuedStop.lblStream.Text == "Successor",
            "Queued STOP presentation does not overwrite successor status");

        var currentStop = new Replay { running = true, InvokeRequired = true };
        currentStop.RequestStop("retiring");
        currentStop.posted.Dequeue()();
        Check(currentStop.responseCode == 200 && currentStop.lblStream.Text.Contains("en espera"),
            "Current STOP still shows idle status");
        currentStop.RequestStop("retiring");
        Check(currentStop.responseCode == 409 && currentStop.posted.Count == 0,
            "Rejected STOP does not post a presentation");
        var other = new Replay { failBeforeBinding = true };
        other.StartServer();
        Check(other.lblPortStatus.Text == "Puerto TCP local 8787: ocupado por otro servicio" &&
            !other.running && other.stopOrder.Count == 0,
            "Port occupied by another listener is distinct and never closes it");
        return 0;
    }
}
