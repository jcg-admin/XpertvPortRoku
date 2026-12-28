using System;
using System.Net.Sockets;

namespace XuperTvBridge
{
    internal static class BridgeClientConnection
    {
        internal static void Run(TcpClient client, Action<NetworkStream> handle)
        {
            try
            {
                using (client)
                {
                    client.ReceiveTimeout = 10000;
                    client.SendTimeout = 15000;
                    using (NetworkStream stream = client.GetStream())
                        handle(stream);
                }
            }
            catch { }
        }
    }
}
