using System;
using System.IO;
using System.Text;
using System.Threading;

namespace XuperTvBridge
{
    public partial class BridgeForm
    {
        private static string ReadSharedText(string path)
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

        private static byte[] ReadSharedBytes(string path, Func<bool> current = null)
        {
            for (int i = 0; i < 6; i++)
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
                catch { Thread.Sleep(35); }
            }
            return null;
        }
    }
}
