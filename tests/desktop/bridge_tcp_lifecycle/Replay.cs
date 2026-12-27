using System;
using System.Collections.Generic;

internal sealed partial class Replay
{
    private const int DefaultPort = 8765;
    private int handled;
    private sealed class IPAddress
    {
        public static readonly IPAddress Any = new IPAddress();
    }

    private sealed class TcpClient
    {
        public int Disposals;
        public void Dispose() { Disposals++; }
    }

    private sealed class TcpListener
    {
        public readonly IPAddress Address;
        public readonly int Port;
        public int Backlog;
        public int Accepted;
        public int Stops;
        public readonly TcpClient Client = new TcpClient();
        public TcpListener(IPAddress address, int port) { Address = address; Port = port; }
        public void Start(int backlog) { Backlog = backlog; }
        public TcpClient AcceptTcpClient()
        {
            if (++Accepted != 1) throw new InvalidOperationException("Unexpected accept");
            return Client;
        }

        public void Stop() { Stops++; }
    }

    private sealed class Thread
    {
        private readonly Action entry;
        public bool IsBackground { get; set; }
        public bool Started { get; private set; }
        public Thread(Action entry) { this.entry = entry; }
        internal static bool FailStart;
        public void Start()
        {
            if (FailStart) throw new InvalidOperationException("Fixture worker start rejected");
            Started = true;
        }
        public void Run() { entry(); }
    }

    private static class ThreadPool
    {
        public static readonly List<object> Dispatches = new List<object>();
        public static Action BeforeDispatch;
        public static bool RejectDispatch;
        public static bool ThrowOnDispatch;

        public static bool QueueUserWorkItem(Action<object> callback)
        {
            Dispatches.Add(null);
            if (BeforeDispatch != null) BeforeDispatch();
            if (ThrowOnDispatch) throw new InvalidOperationException("Dispatch unavailable");
            if (RejectDispatch) return false;
            callback(null);
            return true;
        }
    }

    private void HandleClient(TcpClient client)
    {
        if (client == null) throw new InvalidOperationException();
        handled++;
        StopTcpListener();
    }

    private static void Check(bool valid, string label)
    {
        if (!valid) throw new InvalidOperationException(label);
        Console.WriteLine("PASS " + label);
    }

    private static int Main()
    {
        var fixture = new Replay();
        fixture.StartTcpListener();
        Check(fixture.listener.Address == IPAddress.Any && fixture.listener.Port == DefaultPort &&
            fixture.listener.Backlog == 32, "Listener binding and backlog");
        Check(fixture.running && fixture.acceptThread.IsBackground && fixture.acceptThread.Started,
            "Background accept startup");
        fixture.acceptThread.Run();
        Check(fixture.listener.Accepted == 1 && fixture.handled == 1 && ThreadPool.Dispatches.Count == 1 &&
            !fixture.running && fixture.listener.Stops == 1, "Dispatch and stop");

        fixture = new Replay();
        fixture.StartTcpListener();
        var retiredThread = fixture.acceptThread;
        fixture.StopTcpListener();
        fixture.StartTcpListener();
        retiredThread.Run();
        Check(fixture.running && fixture.listener.Accepted == 0 && fixture.handled == 0,
            "Delayed retired worker leaves restarted listener alone");
        fixture.acceptThread.Run();
        Check(!fixture.running && fixture.listener.Accepted == 1 && fixture.handled == 1,
            "Current worker owns the restarted listener");
        foreach (bool restart in new[] { false, true })
        {
            fixture = new Replay();
            fixture.StartTcpListener();
            TcpListener original = fixture.listener;
            ThreadPool.BeforeDispatch = () =>
            {
                fixture.StopTcpListener();
                if (restart) fixture.StartTcpListener();
            };
            fixture.acceptThread.Run();
            ThreadPool.BeforeDispatch = null;
            Check(original.Client.Disposals == 1 && fixture.handled == 0 &&
                fixture.running == restart && (!restart || fixture.listener.Accepted == 0),
                restart ? "Dispose queued client after restart" : "Dispose queued client after stop");
        }
        foreach (bool throws in new[] { false, true })
        {
            var unavailable = new Replay();
            unavailable.StartTcpListener();
            ThreadPool.BeforeDispatch = unavailable.StopTcpListener;
            ThreadPool.RejectDispatch = !throws;
            ThreadPool.ThrowOnDispatch = throws;
            try { unavailable.acceptThread.Run(); }
            finally
            {
                ThreadPool.BeforeDispatch = null;
                ThreadPool.RejectDispatch = false;
                ThreadPool.ThrowOnDispatch = false;
            }
            Check(unavailable.listener.Client.Disposals == 1 && unavailable.handled == 0,
                throws ? "Throwing dispatch disposes unassigned client" : "Rejected dispatch disposes unassigned client");
        }
        var failed = new Replay();
        Thread.FailStart = true;
        bool reported = false;
        try { failed.StartTcpListener(); }
        catch (InvalidOperationException error)
        {
            reported = error.Message == "Fixture worker start rejected";
        }
        finally { Thread.FailStart = false; }
        Check(reported && !failed.running && failed.listener.Stops == 1 && failed.acceptThread == null,
            "Failed accept worker rolls back listener startup");
        failed.StartTcpListener();
        Check(failed.running && failed.acceptThread.Started, "Listener can start after worker startup failure");
        failed.StopTcpListener();
        return 0;
    }
}
