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
    private readonly TextControl btnToggle = new TextControl();
    private readonly List<string> stopOrder = new List<string>();

    private void StopTcpListener() { stopOrder.Add("listener"); }
    private void KillActiveStream() { stopOrder.Add("stream"); }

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
        return 0;
    }
}
