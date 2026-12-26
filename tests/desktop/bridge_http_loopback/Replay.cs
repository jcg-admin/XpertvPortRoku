using System;
using System.IO;
using System.Net;
using System.Net.Sockets;
using System.Text;
using System.Threading.Tasks;

internal static partial class Replay
{
    private static int Main()
    {
        const string body = "{\"message\":\"Espa\u00f1ol\"}";
        var listener = new TcpListener(IPAddress.Loopback, 0);
        listener.Start(1);
        try
        {
            var writer = Task.Run(() =>
            {
                using (var peer = listener.AcceptTcpClient())
                using (var stream = peer.GetStream())
                {
                    stream.ReadTimeout = 3000;
                    byte[] expected = Encoding.ASCII.GetBytes("GET /test HTTP/1.1\r\nHost: localhost\r\n\r\n");
                    foreach (byte value in expected)
                        if (stream.ReadByte() != value) throw new IOException("Unexpected fixture request");
                    return SendJson(stream, 200, body);
                }
            });
            using (var peer = new TcpClient(AddressFamily.InterNetwork))
            {
                peer.Connect(IPAddress.Loopback, ((IPEndPoint)listener.LocalEndpoint).Port);
                using (var stream = peer.GetStream())
                using (var response = new MemoryStream())
                {
                    stream.ReadTimeout = 3000;
                    byte[] request = Encoding.ASCII.GetBytes("GET /test HTTP/1.1\r\nHost: localhost\r\n\r\n");
                    stream.Write(request, 0, request.Length);
                    stream.CopyTo(response);
                    string expected = "HTTP/1.1 200 OK\r\nContent-Type: application/json; charset=utf-8\r\n" +
                        "Content-Length: " + Encoding.UTF8.GetByteCount(body) + "\r\nConnection: close\r\n\r\n" + body;
                    bool passed = writer.GetAwaiter().GetResult() &&
                        Encoding.UTF8.GetString(response.ToArray()) == expected;
                    Console.WriteLine(passed ? "PASS loopback HTTP framing and EOF" : "FAIL loopback HTTP framing and EOF");
                    return passed ? 0 : 1;
                }
            }
        }
        finally { listener.Stop(); }
    }
}
