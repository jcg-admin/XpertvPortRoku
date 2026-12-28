using System;
using System.IO;

internal sealed partial class Replay
{
    internal sealed class NetworkStream : MemoryStream { }

    internal sealed class TcpClient : IDisposable
    {
        private readonly int failure;
        public int Disposals;
        public TcpClient(int failure) { this.failure = failure; }
        public int ReceiveTimeout { set { CheckSetup(1); } }
        public int SendTimeout { set { CheckSetup(2); } }
        public NetworkStream GetStream() { CheckSetup(3); return new NetworkStream(); }
        public void Dispose() { Disposals++; }
        private void CheckSetup(int stage)
        {
            if (stage == failure) throw new IOException("Synthetic socket setup failure");
        }
    }

    private static int Main()
    {
        string[] stages = { "normal setup", "receive timeout write", "send timeout write", "stream acquisition" };
        int failures = 0;
        var handler = new Replay();
        for (int i = 0; i < stages.Length; ++i)
        {
            var client = new TcpClient(i);
            handler.HandleClient(client);
            bool closedOnce = client.Disposals == 1;
            if (!closedOnce) failures++;
            Console.WriteLine((closedOnce ? "PASS " : "FAIL ") + stages[i] + " disposes the client once");
        }
        return failures == 0 ? 0 : 1;
    }
}
