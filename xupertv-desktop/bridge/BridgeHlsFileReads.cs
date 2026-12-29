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
                        if (current == null)
                        {
                            fs.CopyTo(ms);
                            return ms.ToArray();
                        }
                        // Sondea la propiedad entre bloques sin retener el bloqueo
                        // de sesión durante la lectura o mantener un archivo retirado.
                        var buffer = new byte[81920];
                        while (true)
                        {
                            int count = fs.Read(buffer, 0, buffer.Length);
                            if (!current()) return null;
                            if (count == 0) return ms.ToArray();
                            ms.Write(buffer, 0, count);
                        }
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
