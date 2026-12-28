using System;
using System.Net;
using System.Net.Sockets;
using System.Threading;

internal sealed partial class Replay
{
    private const int DefaultPort = 0;
    private readonly AutoResetEvent received = new AutoResetEvent(false);
    private readonly AutoResetEvent entered = new AutoResetEvent(false);
    private volatile bool observeEntry;
    private int observedByte = -1;

    private void HandleClient(TcpClient client)
    {
        try
        {
            using (client)
            {
                client.ReceiveTimeout = observeEntry ? 5000 : 2000;
                if (observeEntry) entered.Set();
                observedByte = client.GetStream().ReadByte();
            }
        }
        finally { received.Set(); }
    }

    private static void Check(bool valid, string label)
    {
        if (!valid) throw new InvalidOperationException(label);
        Console.WriteLine("PASS " + label);
    }

    private static void Connect(TcpClient client, IPEndPoint endpoint)
    {
        var connecting = client.BeginConnect(IPAddress.Loopback, endpoint.Port, null, null);
        using (connecting.AsyncWaitHandle)
        {
            if (!connecting.AsyncWaitHandle.WaitOne(3000)) throw new TimeoutException("Loopback connect");
            client.EndConnect(connecting);
        }
    }

    private void RoundTrip(int round, byte expected)
    {
        try
        {
            StartTcpListener();
            var endpoint = (IPEndPoint)listener.LocalEndpoint;
            Check(IPAddress.Loopback.Equals(endpoint.Address) && endpoint.Port > 0,
                "Round " + round + " bound only to loopback on an ephemeral port");
            using (var client = new TcpClient())
            {
                Connect(client, endpoint);
                client.GetStream().WriteByte(expected);
            }
            Check(received.WaitOne(3000) && observedByte == expected,
                "Round " + round + " accepted and dispatched the local connection");
        }
        finally
        {
            var retiredWorker = acceptThread;
            StopTcpListener();
            Check(retiredWorker != null && retiredWorker.Join(3000) && !running &&
                listener == null && acceptThread == null,
                "Round " + round + " stopped and released its accept thread");
        }
    }

    private void StopWithActiveClient()
    {
        observeEntry = true;
        StartTcpListener();
        try
        {
            using (var client = new TcpClient())
            {
                Connect(client, (IPEndPoint)listener.LocalEndpoint);
                Check(entered.WaitOne(3000), "Handler entered before stopping listener");
                var retiredWorker = acceptThread;
                StopTcpListener();
                Check(retiredWorker.Join(3000) && !running && listener == null && acceptThread == null,
                    "Stop returns and accept thread ends");
                client.GetStream().WriteByte(44);
                Check(received.WaitOne(3000) && observedByte == 44,
                    "Handler can read its accepted client after listener stop");
            }
        }
        finally { StopTcpListener(); }
    }

    private static int Main()
    {
        var fixture = new Replay();
        using (fixture.received)
        using (fixture.entered)
        {
            fixture.RoundTrip(1, 42);
            fixture.RoundTrip(2, 43);
            fixture.StopWithActiveClient();
        }
        return 0;
    }
}
