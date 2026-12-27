using System;
using System.Collections.Generic;
using System.Globalization;
using System.Threading;

internal sealed partial class Replay
{
    private sealed class TextControl
    {
        public string Text = "";
        public int TextLength { get { return Text.Length; } }
        public void AppendText(string value) { Text += value; }
    }

    private readonly TextControl lblStream = new TextControl();
    private readonly TextControl txtLog = new TextControl();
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
        return 0;
    }
}
