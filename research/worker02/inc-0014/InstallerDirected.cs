using System; using System.IO; using System.Net; using System.Text;
using System.Text.RegularExpressions; using System.Security.Cryptography;
class LocalInstaller {
        private string PostPluginInstall(string ip, string user, string pass, string challenge, string fileName, byte[] fileBytes, out string statusLine)
        {
            string boundary = "----XuperBoundary" + Guid.NewGuid().ToString("N");
            byte[] headerBytes = Encoding.UTF8.GetBytes(
                "--" + boundary + "\r\n" +
                "Content-Disposition: form-data; name=\"mysubmit\"\r\n\r\n" +
                "Install\r\n" +
                "--" + boundary + "\r\n" +
                "Content-Disposition: form-data; name=\"archive\"; filename=\"" + fileName + "\"\r\n" +
                "Content-Type: application/zip\r\n\r\n");
            byte[] footerBytes = Encoding.UTF8.GetBytes("\r\n--" + boundary + "--\r\n");

            HttpWebRequest req = (HttpWebRequest)WebRequest.Create(string.Format("http://{0}/plugin_install", ip));
            req.Method = "POST";
            req.Timeout = 45000;
            req.ContentType = "multipart/form-data; boundary=" + boundary;
            req.ContentLength = headerBytes.Length + fileBytes.Length + footerBytes.Length;
            req.Headers["Authorization"] = BuildDigestHeader("POST", "/plugin_install", user, pass, challenge);

            using (Stream reqStream = req.GetRequestStream())
            {
                reqStream.Write(headerBytes, 0, headerBytes.Length);
                reqStream.Write(fileBytes, 0, fileBytes.Length);
                reqStream.Write(footerBytes, 0, footerBytes.Length);
            }

            try
            {
                using (HttpWebResponse resp = (HttpWebResponse)req.GetResponse())
                using (StreamReader sr = new StreamReader(resp.GetResponseStream(), Encoding.UTF8))
                {
                    statusLine = ((int)resp.StatusCode) + " " + resp.StatusDescription;
                    return sr.ReadToEnd();
                }
            }
            catch (WebException wex)
            {
                HttpWebResponse r = wex.Response as HttpWebResponse;
                if (r != null)
                {
                    statusLine = ((int)r.StatusCode) + " " + r.StatusDescription;
                    using (StreamReader sr = new StreamReader(r.GetResponseStream(), Encoding.UTF8))
                    {
                        return sr.ReadToEnd();
                    }
                }
                throw;
            }
        }
        private string BuildDigestHeader(string method, string uri, string user, string pass, string challenge)
        {
            string realm = ParseDigestParam(challenge, "realm");
            string nonce = ParseDigestParam(challenge, "nonce");
            string qop = ParseDigestParam(challenge, "qop");
            string opaque = ParseDigestParam(challenge, "opaque");
            string nc = "00000001";
            string cnonce = Guid.NewGuid().ToString("N").Substring(0, 16);

            string ha1 = Md5Hex(user + ":" + realm + ":" + pass);
            string ha2 = Md5Hex(method + ":" + uri);
            string response;

            StringBuilder sb = new StringBuilder();
            sb.AppendFormat("Digest username=\"{0}\", realm=\"{1}\", nonce=\"{2}\", uri=\"{3}\"", user, realm, nonce, uri);
            if (!string.IsNullOrEmpty(qop))
            {
                string qopVal = qop.Contains("auth") ? "auth" : qop.Split(',')[0].Trim();
                response = Md5Hex(ha1 + ":" + nonce + ":" + nc + ":" + cnonce + ":" + qopVal + ":" + ha2);
                sb.AppendFormat(", qop={0}, nc={1}, cnonce=\"{2}\"", qopVal, nc, cnonce);
            }
            else
            {
                response = Md5Hex(ha1 + ":" + nonce + ":" + ha2);
            }
            sb.AppendFormat(", response=\"{0}\"", response);
            if (!string.IsNullOrEmpty(opaque))
            {
                sb.AppendFormat(", opaque=\"{0}\"", opaque);
            }
            return sb.ToString();
        }
        private string ParseDigestParam(string challenge, string key)
        {
            Match m = Regex.Match(challenge, key + "=\"([^\"]*)\"");
            if (m.Success) return m.Groups[1].Value;
            Match m2 = Regex.Match(challenge, key + "=([^,\\s]+)");
            return m2.Success ? m2.Groups[1].Value : "";
        }
        private string Md5Hex(string input)
        {
            using (MD5 md5 = MD5.Create())
            {
                byte[] hash = md5.ComputeHash(Encoding.UTF8.GetBytes(input));
                StringBuilder sb = new StringBuilder(hash.Length * 2);
                foreach (byte b in hash) sb.Append(b.ToString("x2"));
                return sb.ToString();
            }
        }
    static void Main(string[] args) {
        // Solo transporte loopback, no Roku ni instalación real.
        var fixture = new LocalInstaller();
        string status = "unset";
        try {
            string result = fixture.PostPluginInstall(args[0], "fixture", "fixture",
                "Digest realm=\"fixture\", nonce=\"nonce\", qop=\"auth\"",
                "synthetic.zip", new byte[]{80,75,5,6}, out status);
            Console.WriteLine("OBS INSTALL status=" + status +
                " body=" + Convert.ToBase64String(Encoding.UTF8.GetBytes(result)));
        } catch(Exception e) {
            Console.WriteLine("OBS INSTALL exception=" + e.GetType().FullName +
                " status=" + status);
        }
    }
}
