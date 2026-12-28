using System;
using System.IO;
using System.Text;
using System.Threading;

namespace XuperTvBridge
{
    internal static class BridgeHlsFileReads
    {
        internal static string ReadSharedText(string path)
        {
            try
            {
                using (FileStream fs = new FileStream(path, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete))
                using (StreamReader sr = new StreamReader(fs, Encoding.UTF8))
                {
                    return sr.ReadToEnd();
                }
            }
            catch { return ""; }
        }

        internal static byte[] ReadSharedBytes(string path, Func<bool> current = null)
        {
            const int maxAttempts = 6;
            for (int i = 0; i < maxAttempts; i++)
            {
                if (current != null && !current()) return null;
                try
                {
                    using (FileStream fs = new FileStream(path, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete))
                    using (MemoryStream ms = new MemoryStream())
                    {
                        fs.CopyTo(ms);
                        return ms.ToArray();
                    }
                }
                catch
                {
                    if (i + 1 < maxAttempts) Thread.Sleep(35);
                }
            }
            return null;
        }
    }
}
