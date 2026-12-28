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

    private readonly object procLock = new object();
    private FakeProducer activeFfmpeg;
    private int diagnosticCount;
    private string diagnostic;
    private bool disposedUi;

    private void Log(string message)
    {
        if (System.Threading.Monitor.IsEntered(procLock)) throw new InvalidOperationException("Log holds producer lock");
        if (disposedUi) throw new ObjectDisposedException("synthetic log sink");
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
        replay.activeFfmpeg = producer;
        producer.Emit("frame=24");
        producer.Emit(null);
        bool quiet = replay.diagnosticCount == 0;
        Console.WriteLine((quiet ? "PASS " : "FAIL ") + "Ignore progress and end of diagnostics");
        producer.Emit("eRrOr: synthetic producer report");
        bool error = replay.diagnosticCount == 1 &&
            replay.diagnostic == "FFmpeg informó un error de transcodificación.";
        Console.WriteLine((error ? "PASS " : "FAIL ") + "Report producer errors once without raw lines");
        var successor = new FakeProducer();
        replay.Bind(successor);
        replay.activeFfmpeg = successor;
        producer.Emit("Error from retired fixture");
        bool oldQuiet = replay.diagnosticCount == 1;
        Console.WriteLine((oldQuiet ? "PASS " : "FAIL ") + "Retired producer cannot log for its successor");
        int before = replay.diagnosticCount;
        successor.Emit("Error from current fixture");
        bool current = replay.diagnosticCount == before + 1;
        Console.WriteLine((current ? "PASS " : "FAIL ") + "Current producer reports without holding the lock");
        replay.disposedUi = true;
        bool disposed = false;
        try
        {
            successor.Emit("Error while closing");
            disposed = replay.diagnosticCount == before + 1 && replay.activeFfmpeg == successor;
        }
        catch (ObjectDisposedException) { }
        Console.WriteLine((disposed ? "PASS " : "FAIL ") + "Disposed diagnostic sink does not escape the producer callback");
        return passes && quiet && error && oldQuiet && current && disposed ? 0 : 1;
    }
}
