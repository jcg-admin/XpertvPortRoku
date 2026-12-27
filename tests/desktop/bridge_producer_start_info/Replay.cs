using System;

internal sealed partial class Replay
{
    private sealed class ProducerMessage
    {
        internal string Data;
    }

    private sealed class FakeProducer
    {
        internal event Action<object, ProducerMessage> ErrorDataReceived;

        internal void Emit(string data)
        {
            ErrorDataReceived(this, new ProducerMessage { Data = data });
        }
    }

    private int diagnosticCount;
    private string diagnostic;

    private void Log(string message)
    {
        diagnosticCount++;
        diagnostic = message;
    }

    private static int Main()
    {
        const string executable = "fixture ffmpeg";
        const string arguments = "-i fixture.mp4 -f hls out.m3u8";
        var configuration = Build(executable, arguments);
        bool passes = configuration.FileName == executable &&
            configuration.Arguments == arguments && !configuration.UseShellExecute &&
            configuration.RedirectStandardError && !configuration.RedirectStandardOutput &&
            configuration.CreateNoWindow;
        Console.WriteLine((passes ? "PASS " : "FAIL ") + "Preserve producer command and diagnostic routing");
        var replay = new Replay();
        var producer = new FakeProducer();
        replay.Bind(producer);
        producer.Emit("frame=24");
        producer.Emit(null);
        bool quiet = replay.diagnosticCount == 0;
        Console.WriteLine((quiet ? "PASS " : "FAIL ") + "Ignore progress and end of diagnostics");
        producer.Emit("eRrOr: synthetic producer report");
        bool error = replay.diagnosticCount == 1 &&
            replay.diagnostic == "FFmpeg informó un error de transcodificación.";
        Console.WriteLine((error ? "PASS " : "FAIL ") + "Report producer errors once without raw lines");
        return passes && quiet && error ? 0 : 1;
    }
}
