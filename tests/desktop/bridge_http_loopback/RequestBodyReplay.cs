using System;
using System.Collections.Generic;
using System.IO;
using System.Text;

internal partial class Replay
{
    private sealed class FragmentedRequest : MemoryStream
    {
        internal int BodyReads;
        private readonly long boundary;

        internal FragmentedRequest(string header, string body)
            : base(Encoding.ASCII.GetBytes(header + body))
        {
            boundary = Encoding.ASCII.GetByteCount(header);
        }

        public override int Read(byte[] buffer, int offset, int count)
        {
            if (Position >= boundary) BodyReads++;
            return base.Read(buffer, offset, Math.Min(count, 2));
        }
    }

    private static void Verify(string name, int length, string payload, bool expected, int reads)
    {
        string framing = "POST /session HTTP/1.1\r\nContent-Length: " + length + "\r\n\r\n";
        using (var request = new FragmentedRequest(framing, payload))
        {
            string method, path;
            Dictionary<string, string> headers;
            byte[] body;
            bool ok = ReadHttpRequest(request, out method, out path, out headers, out body);
            if (ok != expected || request.BodyReads != reads || method != "POST" || path != "/session" ||
                (expected && (length == 0 ? body != null : Encoding.ASCII.GetString(body) != payload)))
                throw new InvalidOperationException(name);
            Console.WriteLine("PASS " + name);
        }
    }

    private static int Main()
    {
        Verify("Zero length leaves the body unread", 0, "", true, 0);
        Verify("Fragmented complete body preserves declared bytes", 5, "abcde", true, 3);
        Verify("Early EOF prevents dispatching an incomplete body", 5, "abc", false, 3);
        return 0;
    }
}
