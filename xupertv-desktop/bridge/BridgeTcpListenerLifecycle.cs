using System.Net;
using System.Net.Sockets;
using System.Threading;

namespace XuperTvBridge
{
    public partial class BridgeForm
    {
        private TcpListener listener;
        private volatile bool running = false;
        private Thread acceptThread;

        private void StartTcpListener()
        {
            var candidate = new TcpListener(IPAddress.Any, DefaultPort);
            try
            {
                candidate.Start(32);
                listener = candidate;
                running = true;
                acceptThread = new Thread(() => AcceptLoop(candidate)) { IsBackground = true };
                acceptThread.Start();
            }
            catch
            {
                if (ReferenceEquals(listener, candidate)) StopTcpListener();
                else ReleaseListener(candidate);
                throw;
            }
        }

        private void StopTcpListener()
        {
            var retired = listener;
            running = false;
            listener = null;
            acceptThread = null;
            ReleaseListener(retired);
        }

        private static void ReleaseListener(TcpListener retired)
        {
            try { if (retired != null) retired.Stop(); } catch { }
        }

        private void AcceptLoop(TcpListener owner)
        {
            while (running && ReferenceEquals(listener, owner))
            {
                try
                {
                    TcpClient client = owner.AcceptTcpClient();
                    bool handedOff = false;
                    try
                    {
                        handedOff = ThreadPool.QueueUserWorkItem(_ =>
                        {
                            if (running && ReferenceEquals(listener, owner))
                                HandleClient(client);
                            else
                                client.Dispose();
                        });
                    }
                    finally
                    {
                        if (!handedOff) client.Dispose();
                    }
                }
                catch
                {
                    if (!running || !ReferenceEquals(listener, owner)) break;
                }
            }
        }
    }
}
