using System;
using System.IO;
using System.Linq;
using System.Text;

internal static partial class Replay
{
    private static int Main()
    {
        int failed = 0;
        foreach (string value in new[] { "ready", "canci\u00f3n \U0001F3B5" })
        {
            string expected = "{\"message\":\"" + value + "\"}";
            byte[] body = Encoding.UTF8.GetBytes(expected);
            byte[] header = Encoding.ASCII.GetBytes(
                "HTTP/1.1 200 OK\r\nContent-Type: application/json; charset=utf-8\r\n" +
                "Content-Length: " + body.Length + "\r\nConnection: close\r\n\r\n");
            using (var stream = new MemoryStream())
            {
                bool sent = SendJson(stream, 200, expected);
                bool pass = sent && stream.ToArray().SequenceEqual(header.Concat(body));
                string label = value == "ready" ? "ASCII JSON" : "Multibyte JSON";
                Console.WriteLine((pass ? "PASS " : "FAIL ") + label + " has exact HTTP bytes");
                if (!pass) failed++;
            }
        }
        return failed == 0 ? 0 : 1;
    }
}
