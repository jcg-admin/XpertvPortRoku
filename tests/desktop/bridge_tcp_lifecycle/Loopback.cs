using System;
using System.Net;
using System.Net.Sockets;
using System.Threading;

internal sealed partial class Replay
{
    private const int DefaultPort = 0;
    private readonly AutoResetEvent received = new AutoResetEvent(false);
    private int observedByte = -1;

    private void HandleClient(TcpClient client)
    {
        try
        {
            using (client)
            {
                client.ReceiveTimeout = 2000;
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
                var connecting = client.BeginConnect(IPAddress.Loopback, endpoint.Port, null, null);
                using (connecting.AsyncWaitHandle)
                {
                    if (!connecting.AsyncWaitHandle.WaitOne(3000)) throw new TimeoutException("Loopback connect");
                    client.EndConnect(connecting);
                }
                client.GetStream().WriteByte(expected);
            }
            Check(received.WaitOne(3000) && observedByte == expected,
                "Round " + round + " accepted and dispatched the local connection");
        }
        finally
        {
            StopTcpListener();
            Check(acceptThread != null && acceptThread.Join(3000) && !running,
                "Round " + round + " stopped and released its accept thread");
        }
    }

    private static int Main()
    {
        var fixture = new Replay();
        using (fixture.received)
        {
            fixture.RoundTrip(1, 42);
            fixture.RoundTrip(2, 43);
        }
        return 0;
    }
}
