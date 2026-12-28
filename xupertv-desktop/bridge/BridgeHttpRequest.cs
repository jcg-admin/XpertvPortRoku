using System;
using System.Collections.Generic;
using System.Net.Sockets;
using System.Text;

namespace XuperTvBridge
{
    public partial class BridgeForm
    {
        private static bool ReadHttpRequest(NetworkStream ns, out string method, out string path, out Dictionary<string, string> headers, out byte[] body)
        {
            method = "";
            path = "";
            headers = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
            body = null;

            List<byte> headerBuf = new List<byte>();
            byte[] one = new byte[1];
            int match = 0;
            while (headerBuf.Count < 32768)
            {
                int r = ns.Read(one, 0, 1);
                if (r <= 0) return false;
                byte b = one[0];
                headerBuf.Add(b);
                if ((match == 0 && b == '\r') || (match == 1 && b == '\n') || (match == 2 && b == '\r') || (match == 3 && b == '\n'))
                {
                    match++;
                    if (match == 4) break;
                }
                else
                {
                    match = (b == '\r') ? 1 : 0;
                }
            }

            if (match != 4) return false;
            string headText = Encoding.ASCII.GetString(headerBuf.ToArray());
            string[] lines = headText.Split(new[] { "\r\n" }, StringSplitOptions.RemoveEmptyEntries);
            if (lines.Length == 0) return false;
            string[] reqLine = lines[0].Split(' ');
            if (reqLine.Length < 2) return false;
            method = reqLine[0].ToUpperInvariant();
            path = reqLine[1];

            int contentLen = 0;
            for (int i = 1; i < lines.Length; i++)
            {
                int colon = lines[i].IndexOf(':');
                if (colon > 0)
                {
                    string k = lines[i].Substring(0, colon).Trim();
                    string v = lines[i].Substring(colon + 1).Trim();
                    headers[k] = v;
                    if (k.Equals("Content-Length", StringComparison.OrdinalIgnoreCase))
                    {
                        if (!int.TryParse(v, System.Globalization.NumberStyles.None,
                            System.Globalization.CultureInfo.InvariantCulture, out contentLen)
                            || contentLen >= 2097152) return false;
                    }
                }
            }

            if (contentLen > 0)
            {
                body = new byte[contentLen];
                int off = 0;
                while (off < contentLen)
                {
                    int n = ns.Read(body, off, contentLen - off);
                    if (n <= 0) return false;
                    off += n;
                }
            }
            return true;
        }
    }
}
