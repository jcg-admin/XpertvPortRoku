using System; using System.IO; using System.Collections.Generic; using System.Runtime.InteropServices; using Microsoft.Win32.SafeHandles; using System.Text; using System.Security.Cryptography; namespace XuperTvInstaller {
    internal sealed class PackageSelection<TAuthority> : IDisposable where TAuthority : class
    {
        private readonly RetirementJournal journal;
        internal string Path { get; private set; }
        internal TAuthority Authority { get; private set; }
        internal string[] PendingRetirements
        {
            get { return journal.Pending(candidate => SamePath(candidate, Path)); }
        }

        internal static string PackageRoot
        {
            get
            {
                string local = Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData);
                return System.IO.Path.Combine(local, "XpertvPortRoku", "Installer", "Packages");
            }
        }

        internal PackageSelection() : this(new RetirementJournal(
            System.IO.Path.Combine(System.IO.Path.GetDirectoryName(PackageRoot), "Retirements"),
            PackageRoot, new WindowsRetirementIdentity())) { }

        internal PackageSelection(RetirementJournal journal)
        {
            this.journal = journal;
        }

        public void Dispose()
        {
            journal.Dispose();
        }

        private static bool SamePath(string first, string second)
        {
            return first != null && second != null && string.Equals(
                System.IO.Path.GetFullPath(first), System.IO.Path.GetFullPath(second),
                StringComparison.OrdinalIgnoreCase);
        }

        internal bool SelectManual(string path, Action<string> log)
        {
            // No permitir que una ruta administrada se vuelva manual por selección.
            string packagePath = System.IO.Path.GetFullPath(PackageRoot) + System.IO.Path.DirectorySeparatorChar;
            if ((Authority != null && SamePath(Path, path)) ||
                System.IO.Path.GetFullPath(path).StartsWith(packagePath, StringComparison.OrdinalIgnoreCase))
                return false;
            foreach (string candidate in PendingRetirements)
                if (SamePath(candidate, path)) return false;
            Replace(path, null, log);
            return true;
        }

        internal void SelectEmbedded(Action<string> log)
        {
            Replace(null, null, log);
        }

        private void Replace(string path, TAuthority authority, Action<string> log)
        {
            Path = path;
            Authority = authority;
            RetryRetirements(log);
        }

        internal void RetryRetirements(Action<string> log)
        {
            try
            {
                journal.Open();
                journal.Retry(candidate => SamePath(candidate, Path), log);
            }
            catch (IOException error) { log("Diario de retiro no disponible: " + error.Message); }
            catch (UnauthorizedAccessException error) { log("Diario de retiro no disponible: " + error.Message); }
        }

        internal bool Publish(string path, byte[] bytes, TAuthority authority,
            Func<bool> isCurrent, Action<string> log)
        {
            if (authority == null || !isCurrent()) return false;
            bool registered = false;
            bool written = false;
            try
            {
                journal.Open();
                path = journal.Normalize(path);
                Directory.CreateDirectory(System.IO.Path.GetDirectoryName(path));
                using (var output = new FileStream(path, FileMode.CreateNew, FileAccess.Write, FileShare.None))
                {
                    journal.Register(path, output);
                    registered = true;
                    output.Write(bytes, 0, bytes.Length);
                    output.Flush(true);
                }
                written = true;
            }
            catch (IOException error) { log("Publicación rechazada: " + error.Message); }
            catch (UnauthorizedAccessException error) { log("Publicación rechazada: " + error.Message); }
            if (written && isCurrent())
            {
                Replace(path, authority, log);
                return true;
            }
            if (registered) RetryRetirements(log);
            return false;
        }

        internal byte[] ReadSelected(Func<TAuthority> currentAuthority,
            Func<TAuthority, bool> isAdmitted, Func<string, TAuthority, byte[]> readAuthorized)
        {
            if (Path == null) return null;
            string path = Path;
            TAuthority authority = Authority;
            if (authority == null) return File.ReadAllBytes(path);
            if (!object.ReferenceEquals(currentAuthority(), authority) || !isAdmitted(authority))
                throw new InvalidDataException("Autoridad del paquete descargado no vigente");
            byte[] bytes = readAuthorized(path, authority);
            if (!SamePath(Path, path) || !object.ReferenceEquals(Authority, authority) ||
                !object.ReferenceEquals(currentAuthority(), authority) || !isAdmitted(authority))
                throw new InvalidDataException("Selección o autoridad reemplazada durante la lectura");
            return bytes;
        }

        internal static void VerifyIdentity(byte[] bytes, int size, string digest)
        {
            if (bytes.Length != size) throw new InvalidDataException("Tamaño autorizado incorrecto");
            using (SHA256 sha = SHA256.Create())
            {
                string actual = BitConverter.ToString(sha.ComputeHash(bytes)).Replace("-", "").ToLowerInvariant();
                if (actual != digest) throw new InvalidDataException("SHA-256 autorizado incorrecto");
            }
        }

        internal static byte[] ReadAuthorizedBytes(string path, int size, string digest)
        {
            byte[] bytes = new byte[size];
            using (var input = new FileStream(path, FileMode.Open, FileAccess.Read, FileShare.Read))
            {
                if (input.Length != size) throw new InvalidDataException("Tamaño autorizado incorrecto");
                int offset = 0;
                while (offset < bytes.Length)
                {
                    int count = input.Read(bytes, offset, bytes.Length - offset);
                    if (count == 0) throw new InvalidDataException("Paquete truncado");
                    offset += count;
                }
                if (input.ReadByte() != -1) throw new InvalidDataException("Tamaño autorizado incorrecto");
            }
            VerifyIdentity(bytes, size, digest);
            return bytes;
        }
    }

    internal enum RetirementOutcome { Deleted, Absent, Replaced }

    internal interface IRetirementIdentity
    {
        string Capture(string path, FileStream stream);
        RetirementOutcome Retire(string path, string identity);
        void Commit(string source, string destination);
    }

    internal sealed class WindowsRetirementIdentity : IRetirementIdentity
    {
        [StructLayout(LayoutKind.Sequential)]
        private struct FileInformation
        {
            public uint Attributes, CreatedLow, CreatedHigh, AccessLow, AccessHigh;
            public uint WriteLow, WriteHigh, Volume, SizeHigh, SizeLow, Links, IndexHigh, IndexLow;
        }

        [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
        private static extern SafeFileHandle CreateFile(string path, uint access, uint share,
            IntPtr security, uint mode, uint flags, IntPtr template);

        [DllImport("kernel32.dll", SetLastError = true)]
        private static extern bool GetFileInformationByHandle(SafeFileHandle handle, out FileInformation info);

        [DllImport("kernel32.dll", CharSet = CharSet.Unicode, ExactSpelling = true, SetLastError = true)]
        private static extern bool GetVolumeInformationByHandleW(SafeFileHandle handle,
            IntPtr name, uint nameSize, IntPtr serial, IntPtr componentSize, IntPtr flags,
            StringBuilder fileSystem, uint fileSystemSize);

        [DllImport("kernel32.dll", SetLastError = true)]
        private static extern bool SetFileInformationByHandle(SafeFileHandle handle, int kind,
            ref byte flag, uint size);

        [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
        private static extern bool MoveFileEx(string source, string destination, uint flags);

        private static IOException Failed(string operation, int error)
        {
            return new IOException(operation + ": " + new System.ComponentModel.Win32Exception(error).Message);
        }

        private static string Identify(SafeFileHandle handle)
        {
            var fileSystem = new StringBuilder(32);
            if (!GetVolumeInformationByHandleW(handle, IntPtr.Zero, 0, IntPtr.Zero,
                    IntPtr.Zero, IntPtr.Zero, fileSystem, (uint)fileSystem.Capacity))
                throw Failed("Consultar volumen", Marshal.GetLastWin32Error());
            if (!string.Equals(fileSystem.ToString(), "NTFS", StringComparison.OrdinalIgnoreCase))
                throw new IOException("El retiro administrado requiere NTFS");
            FileInformation info;
            if (!GetFileInformationByHandle(handle, out info))
                throw Failed("Consultar archivo", Marshal.GetLastWin32Error());
            if ((info.Attributes & 0x410) != 0 || info.Links != 1 ||
                (info.IndexHigh == 0 && info.IndexLow == 0) ||
                (info.CreatedHigh == 0 && info.CreatedLow == 0))
                throw new IOException("Identidad de archivo no admitida");
            return string.Format(System.Globalization.CultureInfo.InvariantCulture,
                "ntfs:{0:x8}:{1:x8}{2:x8}:{3:x8}{4:x8}", info.Volume, info.IndexHigh,
                info.IndexLow, info.CreatedHigh, info.CreatedLow);
        }

        public string Capture(string path, FileStream stream)
        {
            return Identify(stream.SafeFileHandle);
        }

        public RetirementOutcome Retire(string path, string identity)
        {
            // Se verifica y se ordena el retiro sobre el mismo handle.
            // No compartir escritura ni eliminación mientras se verifica.
            using (var handle = CreateFile(path, 0x10080, 1, IntPtr.Zero, 3, 0x00200000, IntPtr.Zero))
            {
                if (handle.IsInvalid)
                {
                    int code = Marshal.GetLastWin32Error();
                    if (code == 2 || code == 3) return RetirementOutcome.Absent;
                    throw Failed("Abrir para retiro", code);
                }
                if (!string.Equals(Identify(handle), identity, StringComparison.Ordinal))
                    return RetirementOutcome.Replaced;
                byte deleteFile = 1;
                if (!SetFileInformationByHandle(handle, 4, ref deleteFile, 1))
                    throw Failed("Marcar archivo por handle", Marshal.GetLastWin32Error());
                return RetirementOutcome.Deleted;
            }
        }

        public void Commit(string source, string destination)
        {
            if (!MoveFileEx(source, destination, 8))
                throw Failed("Confirmar diario", Marshal.GetLastWin32Error());
        }
    }

    internal sealed class RetirementJournal : IDisposable
    {
        private readonly string directory;
        private readonly string packageDirectory;
        private readonly IRetirementIdentity identity;
        private FileStream lease;

        internal RetirementJournal(string directory, string packageDirectory, IRetirementIdentity identity)
        {
            this.directory = directory;
            this.packageDirectory = System.IO.Path.GetFullPath(packageDirectory);
            this.identity = identity;
        }

        internal string Normalize(string path)
        {
            string full = System.IO.Path.GetFullPath(path);
            var comparison = Environment.OSVersion.Platform == PlatformID.Win32NT
                ? StringComparison.OrdinalIgnoreCase : StringComparison.Ordinal;
            if (!System.IO.Path.IsPathRooted(path) ||
                !string.Equals(System.IO.Path.GetDirectoryName(full), packageDirectory, comparison))
                throw new IOException("Ruta fuera del directorio administrado");
            return full;
        }

        internal void Open()
        {
            if (lease != null) return;
            Directory.CreateDirectory(directory);
            lease = new FileStream(System.IO.Path.Combine(directory, "retirement.lock"),
                FileMode.OpenOrCreate, FileAccess.ReadWrite, FileShare.None);
        }

        internal void Register(string path, FileStream stream)
        {
            string normalized = Normalize(path);
            string token = identity.Capture(normalized, stream);
            if (string.IsNullOrEmpty(token)) throw new IOException("Identidad ausente");
            string entry = System.IO.Path.Combine(directory, Guid.NewGuid().ToString("N") + ".retire");
            string pending = entry + ".pending";
            using (var file = new FileStream(pending, FileMode.CreateNew, FileAccess.Write, FileShare.None))
            using (var writer = new BinaryWriter(file, Encoding.UTF8))
            {
                writer.Write((byte)1);
                writer.Write(normalized);
                writer.Write(token);
                writer.Flush();
                file.Flush(true);
            }
            // Una intención sin confirmar no otorga autoridad de retiro.
            identity.Commit(pending, entry);
        }

        private string Read(string entry, out string token)
        {
            using (var file = File.OpenRead(entry))
            using (var reader = new BinaryReader(file, Encoding.UTF8))
            {
                if (file.Length > 32768 || reader.ReadByte() != 1)
                    throw new IOException("Versión de diario no admitida");
                string path = reader.ReadString();
                token = reader.ReadString();
                if (string.IsNullOrWhiteSpace(token) || file.Position != file.Length)
                    throw new IOException("Intención de retiro incompleta");
                return Normalize(path);
            }
        }

        internal string[] Pending(Func<string, bool> isActive)
        {
            var paths = new List<string>();
            foreach (string entry in Entries())
            {
                try
                {
                    string token;
                    string path = Read(entry, out token);
                    if (!isActive(path)) paths.Add(path);
                }
                catch (IOException) { }
                catch (UnauthorizedAccessException) { }
                catch (ArgumentException) { }
                catch (FormatException) { }
            }
            return paths.ToArray();
        }

        private string[] Entries()
        {
            return lease == null ? new string[0] : Directory.GetFiles(directory, "*.retire");
        }

        internal void Retry(Func<string, bool> isActive, Action<string> log)
        {
            foreach (string entry in Entries())
            {
                string target = entry;
                try
                {
                    string token;
                    string path = Read(entry, out token);
                    if (isActive(path)) continue;
                    target = path;
                    if (identity.Retire(path, token) == RetirementOutcome.Replaced)
                        log("Se conserva el archivo reemplazante: " + path);
                    File.Delete(entry);
                }
                catch (IOException error) { log("Retiro pendiente: " + target + ": " + error.Message); }
                catch (UnauthorizedAccessException error) { log("Retiro pendiente: " + target + ": " + error.Message); }
                catch (ArgumentException error) { log("Registro no admitido: " + error.Message); }
                catch (FormatException error) { log("Registro no admitido: " + error.Message); }
            }
        }

        public void Dispose()
        {
            if (lease != null) lease.Dispose();
            lease = null;
        }
    }

}
