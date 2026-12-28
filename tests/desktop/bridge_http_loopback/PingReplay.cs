using System;
using System.IO;
using System.Net;
using System.Net.Sockets;
using System.Text;
using System.Threading.Tasks;

internal partial class Replay
{
    private const int DefaultPort = 8787;
    private readonly string encoderName = "libx264", localIp = "127.0.0.1";

    // Las rutas fuera de este alcance no se simulan como exitosas.
    private long KillActiveStream(long? owner, string sid) { throw new InvalidOperationException(); }
    private void PresentIdleAfterStop(long stoppedEpoch) { throw new InvalidOperationException(); }
    private void HandleSession(Stream stream, string body, string host) { throw new InvalidOperationException(); }
    private void HandleHlsFile(Stream stream, string route) { throw new InvalidOperationException(); }

    // El serializador de net48 no está disponible en la prueba portable.
#if !NET48
    private sealed class JavaScriptSerializer
    {
        public string Serialize(object value)
        {
            return System.Text.Json.JsonSerializer.Serialize(value, value.GetType());
        }
    }

#endif

    private static int Main(string[] args)
    {
        const string body = "{\"ok\":true,\"name\":\"XuperTV-Puente-PC\",\"encoder\":\"libx264\"," +
            "\"ip\":\"127.0.0.1\",\"port\":8787}";
        bool head = args.Length == 1 && args[0] == "head";
        bool disconnect = args.Length == 1 && args[0] == "disconnect";
        var listener = new TcpListener(IPAddress.Loopback, 0);
        listener.Start(1);
        try
        {
            var writer = Task.Run(() =>
            {
                // Sólo HandleClient es dueño del cierre, no el arnés.
                new Replay().HandleClient(listener.AcceptTcpClient());
                if (disconnect) new Replay().HandleClient(listener.AcceptTcpClient());
            });
            if (disconnect)
            {
                using (var idle = new TcpClient(AddressFamily.InterNetwork))
                {
                    idle.Connect(IPAddress.Loopback, ((IPEndPoint)listener.LocalEndpoint).Port);
                    idle.ReceiveTimeout = 3000;
                    NetworkStream idleStream = idle.GetStream();
                    idle.Client.Shutdown(SocketShutdown.Send);
                    if (idleStream.ReadByte() != -1)
                    {
                        Console.WriteLine("FAIL Empty client sees EOF without a response");
                        return 1;
                    }
                    Console.WriteLine("PASS Empty client sees EOF without a response");
                }
            }
            using (var peer = new TcpClient(AddressFamily.InterNetwork))
            {
                peer.Connect(IPAddress.Loopback, ((IPEndPoint)listener.LocalEndpoint).Port);
                using (var stream = peer.GetStream())
                using (var response = new MemoryStream())
                {
                    stream.ReadTimeout = 3000;
                    byte[] request = Encoding.ASCII.GetBytes((head ? "HEAD /fixture-missing" : "GET /ping?source=fixture") +
                        " HTTP/1.1\r\nHost: localhost\r\n\r\n");
                    stream.Write(request, 0, request.Length);
                    stream.CopyTo(response);
                    string expected = "HTTP/1.1 200 OK\r\nContent-Type: application/json; charset=utf-8\r\n" +
                        "Content-Length: " + Encoding.UTF8.GetByteCount(body) + "\r\nConnection: close\r\n\r\n" + body;
                    if (head) expected = "HTTP/1.1 404 Not Found\r\nContent-Type: text/plain\r\n" +
                        "Content-Length: 9\r\nConnection: close\r\n\r\n";
                    writer.GetAwaiter().GetResult();
                    bool passed = Encoding.UTF8.GetString(response.ToArray()) == expected;
                    Console.WriteLine((passed ? "PASS " : "FAIL ") +
                        (head ? "HEAD missing resource sends headers only and EOF" : "GET /ping dispatch, JSON and EOF"));
                    return passed ? 0 : 1;
                }
            }
        }
        finally { listener.Stop(); }
    }
}
