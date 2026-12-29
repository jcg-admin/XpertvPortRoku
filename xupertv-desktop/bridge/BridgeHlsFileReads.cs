using System;
using System.IO;
using System.Text;
using System.Threading;

namespace XuperTvBridge
{
    internal static class BridgeHlsFileReads
    {
        internal static string ReadSharedText(string path, Func<bool> current = null)
        {
            if (current != null && !current()) return "";
            try
            {
                using (FileStream fs = new FileStream(path, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete))
                using (StreamReader sr = new StreamReader(fs, Encoding.UTF8))
                {
                    if (current == null) return sr.ReadToEnd();
                    // Conserva la decodificación UTF-8 y comprueba el dueño
                    // entre bloques, sin mantener procLock durante disco.
                    var result = new StringBuilder();
                    var buffer = new char[8192];
                    while (true)
                    {
                        int count = sr.Read(buffer, 0, buffer.Length);
                        if (!current()) return "";
                        if (count == 0) return result.ToString();
                        result.Append(buffer, 0, count);
                    }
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
