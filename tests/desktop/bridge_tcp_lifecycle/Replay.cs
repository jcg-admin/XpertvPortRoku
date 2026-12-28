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
        internal static TcpListener LastCreated;
        internal static bool FailBind;
        public TcpListener(IPAddress address, int port)
        {
            Address = address;
            Port = port;
            LastCreated = this;
        }
        public void Start(int backlog)
        {
            if (FailBind) throw new InvalidOperationException("Fixture binding rejected");
            Backlog = backlog;
        }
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
        client.Dispose();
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
        var acceptedListener = fixture.listener;
        fixture.acceptThread.Run();
        Check(acceptedListener.Accepted == 1 && fixture.handled == 1 && ThreadPool.Dispatches.Count == 1 &&
            !fixture.running && acceptedListener.Stops == 1, "Dispatch and stop");
        Check(acceptedListener.Client.Disposals == 1,
            "Successful dispatch transfers disposal to the client handler");

        fixture = new Replay();
        fixture.StartTcpListener();
        var retiredThread = fixture.acceptThread;
        fixture.StopTcpListener();
        fixture.StartTcpListener();
        retiredThread.Run();
        Check(fixture.running && fixture.listener.Accepted == 0 && fixture.handled == 0,
            "Delayed retired worker leaves restarted listener alone");
        var restartedListener = fixture.listener;
        fixture.acceptThread.Run();
        Check(!fixture.running && restartedListener.Accepted == 1 && fixture.handled == 1,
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
            var unavailableListener = unavailable.listener;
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
            Check(unavailableListener.Client.Disposals == 1 && unavailable.handled == 0,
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
        Check(reported && !failed.running && TcpListener.LastCreated.Stops == 1 && failed.acceptThread == null,
            "Failed accept worker rolls back listener startup");
        failed.StartTcpListener();
        Check(failed.running && failed.acceptThread.Started, "Listener can start after worker startup failure");
        failed.StopTcpListener();
        var failedBind = new Replay();
        TcpListener.FailBind = true;
        reported = false;
        try { failedBind.StartTcpListener(); }
        catch (InvalidOperationException error)
        {
            reported = error.Message == "Fixture binding rejected";
        }
        finally { TcpListener.FailBind = false; }
        var unbound = TcpListener.LastCreated;
        Check(reported && !failedBind.running && failedBind.listener == null &&
            failedBind.acceptThread == null && unbound.Stops == 1,
            "Failed bind disposes its unpublished listener candidate");
        failedBind.StartTcpListener();
        var owner = failedBind.listener;
        failedBind.StopTcpListener();
        failedBind.StopTcpListener();
        Check(!failedBind.running && failedBind.listener == null &&
            failedBind.acceptThread == null && owner.Stops == 1 && unbound.Stops == 1,
            "Repeated stop does not revisit a retired listener");
        return 0;
    }
}
