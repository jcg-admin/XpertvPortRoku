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
            acceptThread = new Thread(AcceptLoop) { IsBackground = true };
            acceptThread.Start();
        }

        private void StopTcpListener()
        {
            running = false;
            try { if (listener != null) listener.Stop(); } catch { }
        }

        private void AcceptLoop()
        {
            while (running)
            {
                try
                {
                    TcpClient client = listener.AcceptTcpClient();
                    ThreadPool.QueueUserWorkItem(_ => HandleClient(client));
                }
                catch
                {
                    if (!running) break;
                }
            }
        }
    }
}
