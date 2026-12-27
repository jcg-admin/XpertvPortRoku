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
            listener = new TcpListener(IPAddress.Any, DefaultPort);
            listener.Start(32);
            running = true;
            TcpListener owner = listener;
            try
            {
                acceptThread = new Thread(() => AcceptLoop(owner)) { IsBackground = true };
                acceptThread.Start();
            }
            catch
            {
                StopTcpListener();
                acceptThread = null;
                throw;
            }
        }

        private void StopTcpListener()
        {
            running = false;
            try { if (listener != null) listener.Stop(); } catch { }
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
