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
    private string ffmpegPath = "fixture";
    private static bool occupiedPort, inventoryUnavailable, readLocalInventory;
    private static System.Net.IPEndPoint[] FixtureListeners()
    {
        if (readLocalInventory) return System.Net.NetworkInformation.IPGlobalProperties.GetIPGlobalProperties().GetActiveTcpListeners();
        if (inventoryUnavailable) throw new System.Net.NetworkInformation.NetworkInformationException();
        return occupiedPort ? new[] { new System.Net.IPEndPoint(System.Net.IPAddress.Loopback, DefaultPort) }
            : new System.Net.IPEndPoint[0];
    }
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
    private bool IsDisposed, Disposing;
    private Action BeforePost;
    private void BeginInvoke(Action callback)
    {
        if (BeforePost != null) BeforePost();
        posted.Enqueue(callback);
    }

    private static void Check(bool valid, string label)
    {
        if (!valid) throw new InvalidOperationException(label);
        Console.WriteLine("PASS " + label);
    }

    private static void CheckLoopbackPort()
    {
        var owner = new System.Net.Sockets.TcpListener(System.Net.IPAddress.Loopback, 0);
        owner.ExclusiveAddressUse = true;
        owner.Start();
        try
        {
            int port = ((System.Net.IPEndPoint)owner.LocalEndpoint).Port;
            var competitor = new System.Net.Sockets.TcpListener(System.Net.IPAddress.Loopback, port);
            competitor.ExclusiveAddressUse = true;
            bool collision = false;
            try { competitor.Start(); }
            catch (System.Net.Sockets.SocketException) { collision = true; }
            finally { competitor.Stop(); }
            readLocalInventory = true;
            Check(collision && ((System.Net.IPEndPoint)owner.LocalEndpoint).Port == port &&
                BridgePortStatus.Read(false, port) == BridgePortState.Occupied,
                "Bound loopback port is detected after a competing bind fails");
        }
        finally { readLocalInventory = false; owner.Stop(); }
    }

    private static int CheckDisposedStreamLabel()
    {
        int failures = 0;
        var queued = new Replay { InvokeRequired = true };
        queued.SetStreamLabel("queued");
        queued.IsDisposed = true;
        queued.posted.Dequeue()();
        bool ignored = queued.lblStream.Text == "";
        Console.WriteLine((ignored ? "PASS " : "FAIL ") + "Queued presentation cannot write after disposal");
        if (!ignored) failures++;

        var closing = new Replay { InvokeRequired = true };
        closing.BeforePost = () =>
        {
            closing.Disposing = true;
            throw new InvalidOperationException("Fixture invocation handle closed");
        };
        bool escaped = false;
        try { closing.SetStreamLabel("closing"); }
        catch (InvalidOperationException) { escaped = true; }
        bool suppressed = !escaped && closing.posted.Count == 0 && closing.lblStream.Text == "";
        Console.WriteLine((suppressed ? "PASS " : "FAIL ") + "Presentation closing race does not interrupt worker");
        if (!suppressed) failures++;

        var active = new Replay { InvokeRequired = true };
        active.BeforePost = () => { throw new InvalidOperationException("Fixture unrelated dispatcher error"); };
        escaped = false;
        try { active.SetStreamLabel("active"); }
        catch (InvalidOperationException) { escaped = true; }
        Check(escaped && active.posted.Count == 0, "An unrelated active dispatcher error still propagates");
        return failures;
    }

    private static int CheckDisposedLog()
    {
        int failures = 0;
        var disposed = new Replay { IsDisposed = true };
        disposed.Log("disposed");
        bool ignored = disposed.txtLog.TextLength == 0;
        Console.WriteLine((ignored ? "PASS " : "FAIL ") + "Disposed form ignores direct log");
        if (!ignored) failures++;

        var queued = new Replay { InvokeRequired = true };
        queued.Log("queued");
        queued.IsDisposed = true;
        queued.posted.Dequeue()();
        ignored = queued.txtLog.TextLength == 0;
        Console.WriteLine((ignored ? "PASS " : "FAIL ") + "Queued diagnostic cannot write after disposal");
        if (!ignored) failures++;

        var closing = new Replay { InvokeRequired = true };
        closing.BeforePost = () =>
        {
            closing.Disposing = true;
            throw new InvalidOperationException("Fixture invocation handle closed");
        };
        bool escaped = false;
        try { closing.Log("closing"); }
        catch (InvalidOperationException) { escaped = true; }
        bool suppressed = !escaped && closing.posted.Count == 0 && closing.txtLog.TextLength == 0;
        Console.WriteLine((suppressed ? "PASS " : "FAIL ") + "Diagnostic closing race does not interrupt worker");
        if (!suppressed) failures++;

        var active = new Replay { InvokeRequired = true };
        active.BeforePost = () => { throw new InvalidOperationException("Fixture unrelated dispatcher error"); };
        escaped = false;
        try { active.Log("active"); }
        catch (InvalidOperationException) { escaped = true; }
        Check(escaped && active.posted.Count == 0, "An unrelated active diagnostic error still propagates");
        return failures;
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
            fixture.btnToggle.Text == "Abrir puerto local" && fixture.btnToggle.BackColor == AccentBlue &&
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
            startup.lblStatus.ForeColor == ErrorRed && startup.btnToggle.Text == "Abrir puerto local",
            "Failed startup presentation rolls back the listener and session");
        startup.StartServer();
        Check(startup.running && startup.starts == 2 && startup.btnToggle.Text == "Cerrar puerto local",
            "Fresh start succeeds after presentation rollback");
        var unavailable = new Replay { failBeforeBinding = true };
        unavailable.StartServer();
        Check(!unavailable.running && unavailable.starts == 1 && unavailable.stopOrder.Count == 0 &&
            unavailable.lblStatus.Text == "No se pudo abrir el puerto " + DefaultPort &&
            unavailable.btnToggle.Text == "Abrir puerto local",
            "Failure before binding reports the port and skips rollback of unowned resources");
        unavailable.failBeforeBinding = false;
        unavailable.StartServer();
        Check(unavailable.running && unavailable.starts == 2 && unavailable.stopOrder.Count == 0 &&
            unavailable.btnToggle.Text == "Cerrar puerto local",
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
        occupiedPort = true;
        var other = new Replay { failBeforeBinding = true };
        other.StartServer();
        Check(other.lblPortStatus.Text == "Puerto TCP local 8787: otro listener local detectado" &&
            !other.running && other.stopOrder.Count == 0,
            "Port occupied by another listener is distinct and never closes it");
        other.ToggleLocalPort();
        Check(other.stopOrder.Count == 0 && !other.running, "Port control never stops a foreign listener");

        var own = new Replay { running = true };
        own.RefreshPortStatus();
        Check(own.lblPortStatus.Text.EndsWith("abierto por Bridge"),
            "Owned listener takes precedence in local status");
        occupiedPort = false;
        own.ToggleLocalPort();
        Check(!own.running && string.Join(";", own.stopOrder) == "listener;stream" &&
            own.lblPortStatus.Text.EndsWith("cerrado"),
            "Close port stops only Bridge and refreshes TCP state");
        own.ToggleLocalPort();
        Check(own.running && own.lblPortStatus.Text.EndsWith("abierto por Bridge"),
            "Open port restarts the Bridge listener");

        var missingFfmpeg = new Replay { ffmpegPath = null };
        missingFfmpeg.ToggleLocalPort();
        Check(!missingFfmpeg.running && missingFfmpeg.starts == 0 &&
            missingFfmpeg.lblStatus.Text == "No se puede abrir el puerto sin FFmpeg" &&
            missingFfmpeg.lblPortStatus.Text.EndsWith("cerrado"),
            "Open does not start a listener until FFmpeg is found");

        inventoryUnavailable = true;
        other.RefreshPortStatus();
        Check(other.lblPortStatus.Text.EndsWith("estado no disponible"),
            "Unavailable inventory is not reported as closed");
        CheckLoopbackPort();
        return CheckDisposedStreamLabel() + CheckDisposedLog() == 0 ? 0 : 1;
    }
}
