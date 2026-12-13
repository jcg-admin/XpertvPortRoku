using System; using System.Collections.Generic; using System.IO;
using System.IO.Compression; using System.Security.Cryptography; using System.Threading;
using System.Net; using System.Text; using System.Text.RegularExpressions;
class InstallerUpdateDirected {
        private long packageEpoch;
        private string downloadedZip;

        // La autoridad de actualización debe ser suministrada por un mecanismo
        // independiente y autenticado. No existe una raíz de confianza admitida.
        private sealed class UpdateAuthority
        {
            internal readonly int Version;
            internal readonly int Size;
            internal readonly string Sha256, Revision, ManifestUrl, PackageUrl;

            internal UpdateAuthority(int version, int size, string sha256,
                string revision, string manifestUrl, string packageUrl)
            {
                Version = version;
                Size = size;
                Sha256 = sha256;
                Revision = revision;
                ManifestUrl = manifestUrl;
                PackageUrl = packageUrl;
            }
        }

        private sealed class AdmissionLimits
        {
            internal readonly int Archive, Expanded, Entries, Member, Ratio, Manifest;

            internal AdmissionLimits(int archive, int expanded, int entries,
                int member, int ratio, int manifest)
            {
                Archive = archive;
                Expanded = expanded;
                Entries = entries;
                Member = member;
                Ratio = ratio;
                Manifest = manifest;
            }
        }

        private static AdmissionLimits UpdateLimits = new AdmissionLimits(
            8 * 1024 * 1024, 8 * 1024 * 1024, 128, 2 * 1024 * 1024, 64, 64 * 1024);
        private volatile UpdateAuthority updateAuthority = null;
        private long updateEpoch;

        private static void RequireUpdate(bool condition, string reason)
        {
            if (!condition) throw new InvalidDataException(reason);
        }

        private static bool IsAdmittedUpdateSource(string source)
        {
            Uri uri;
            return Uri.TryCreate(source, UriKind.Absolute, out uri) &&
                uri.Scheme == Uri.UriSchemeHttp && uri.Host == "127.0.0.1" && uri.UserInfo.Length == 0 &&
                uri.Query.Length == 0 && uri.Fragment.Length == 0;
        }

        private bool HasUpdateAuthority(UpdateAuthority authority)
        {
            return authority != null && authority.Version > EmbeddedBuildVersion &&
                authority.Size > 0 && authority.Size <= UpdateLimits.Archive &&
                authority.Sha256 != null && Regex.IsMatch(authority.Sha256, "\\A[0-9a-f]{64}\\z") &&
                authority.Revision != null && Regex.IsMatch(authority.Revision, "\\A[0-9a-f]{40}\\z") &&
                authority.ManifestUrl == GitHubManifestUrl &&
                Array.IndexOf(GitHubZipUrls, authority.PackageUrl) >= 0 &&
                IsAdmittedUpdateSource(authority.ManifestUrl) &&
                IsAdmittedUpdateSource(authority.PackageUrl);
        }

        private static byte[] ReadUpdateBytes(Stream source, int limit)
        {
            using (MemoryStream output = new MemoryStream())
            {
                byte[] buffer = new byte[8192];
                int count;
                while ((count = source.Read(buffer, 0, buffer.Length)) != 0)
                {
                    RequireUpdate(output.Length + count <= limit, "Límite de descarga");
                    output.Write(buffer, 0, count);
                }
                return output.ToArray();
            }
        }

        private static byte[] DownloadUpdateBytes(string url, int limit, int timeout,
            string bust)
        {
            HttpWebRequest req = (HttpWebRequest)WebRequest.Create(url + "?_t=" + bust);
            req.UserAgent = "XuperTV-Installer-OTA/1.0";
            req.Timeout = timeout;
            req.ReadWriteTimeout = timeout;
            req.AllowAutoRedirect = false;
            using (HttpWebResponse resp = (HttpWebResponse)req.GetResponse())
            {
                RequireUpdate(resp.StatusCode == HttpStatusCode.OK &&
                    resp.ResponseUri == req.RequestUri, "Origen o estado HTTP no admitido");
                RequireUpdate(resp.ContentLength <= limit, "Límite de descarga");
                using (Stream stream = resp.GetResponseStream())
                {
                    byte[] bytes = ReadUpdateBytes(stream, limit);
                    RequireUpdate(resp.ContentLength < 0 || resp.ContentLength == bytes.Length,
                        "Longitud HTTP inconsistente");
                    return bytes;
                }
            }
        }

        private static int UpdateManifestVersion(byte[] bytes, int limit)
        {
            RequireUpdate(bytes.Length <= limit, "Límite de manifest");
            string text = new UTF8Encoding(false, true).GetString(bytes);
            int version = 0, count = 0;
            foreach (string line in text.Split('\n'))
            {
                int separator = line.IndexOf('=');
                string key = (separator < 0 ? line : line.Substring(0, separator)).Trim();
                if (!key.Equals("build_version", StringComparison.OrdinalIgnoreCase)) continue;
                count++;
                string value = separator < 0 ? "" : line.Substring(separator + 1).Trim();
                RequireUpdate(key == "build_version" && Regex.IsMatch(value, "\\A[0-9]+\\z") &&
                    int.TryParse(value, out version) && version > 0, "build_version inválido");
            }
            RequireUpdate(count == 1, "build_version ausente o ambiguo");
            return version;
        }

        private sealed class UpdateMember
        {
            internal string Name;
            internal int Local, End, Length, Compressed;
            internal uint Crc;
        }

        private static int ZipRange(byte[] bytes, long start, long length, long end)
        {
            RequireUpdate(start >= 0 && length >= 0 && end <= bytes.Length &&
                start <= end && length <= end - start, "Rango ZIP inválido");
            return (int)(start + length);
        }

        private static ushort ZipU16(byte[] bytes, int offset)
        {
            ZipRange(bytes, offset, 2, bytes.Length);
            return (ushort)(bytes[offset] | bytes[offset + 1] << 8);
        }

        private static uint ZipU32(byte[] bytes, int offset)
        {
            ZipRange(bytes, offset, 4, bytes.Length);
            return (uint)bytes[offset] | (uint)bytes[offset + 1] << 8 |
                (uint)bytes[offset + 2] << 16 | (uint)bytes[offset + 3] << 24;
        }

        private static string ZipName(byte[] bytes, int start, int length, int flags)
        {
            ZipRange(bytes, start, length, bytes.Length);
            RequireUpdate(length > 0, "Nombre ZIP vacío");
            if ((flags & 0x800) == 0)
                for (int i = start; i < start + length; i++)
                    RequireUpdate(bytes[i] < 128, "Codificación ZIP no admitida");
            string name = new UTF8Encoding(false, true).GetString(bytes, start, length);
            RequireUpdate(name == name.Normalize(NormalizationForm.FormC) &&
                !name.StartsWith("/", StringComparison.Ordinal) && name.IndexOf('\\') < 0,
                "Ruta ZIP inválida");
            string path = name.EndsWith("/", StringComparison.Ordinal)
                ? name.Substring(0, name.Length - 1) : name;
            foreach (string part in path.Split('/'))
            {
                RequireUpdate(part.Length > 0 && part != "." && part != ".." &&
                    !part.EndsWith(".", StringComparison.Ordinal) &&
                    !part.EndsWith(" ", StringComparison.Ordinal) &&
                    !Regex.IsMatch(part, "[\\x00-\\x1f\\x7f:<>\"|?*]") &&
                    !Regex.IsMatch(part, @"\A(?:CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(?:\.|\z)",
                        RegexOptions.IgnoreCase | RegexOptions.CultureInvariant), "Ruta ZIP inválida");
            }
            return name;
        }

        private static List<UpdateMember> ReadZipDirectory(byte[] bytes, AdmissionLimits limits)
        {
            RequireUpdate(bytes.Length >= 22 && bytes.Length <= limits.Archive, "Límite de contenedor");
            // Subconjunto acotado: sin ZIP64, múltiples discos, descriptor de datos,
            // cifrado ni campos extra que puedan redefinir nombre o tamaño.
            int end = -1;
            for (int p = bytes.Length - 22; p >= Math.Max(0, bytes.Length - 65557); p--)
                if (ZipU32(bytes, p) == 0x06054b50 && p + 22 + ZipU16(bytes, p + 20) == bytes.Length)
                {
                    RequireUpdate(end < 0, "Fin ZIP ambiguo");
                    end = p;
                }
            RequireUpdate(end >= 0 && ZipU16(bytes, end + 4) == 0 && ZipU16(bytes, end + 6) == 0,
                "Fin ZIP ausente o múltiples discos");
            int count = ZipU16(bytes, end + 10);
            RequireUpdate(count > 0 && count <= limits.Entries && ZipU16(bytes, end + 8) == count,
                "Límite o cardinalidad de entradas ZIP");
            long start = ZipU32(bytes, end + 16), size = ZipU32(bytes, end + 12);
            RequireUpdate(ZipRange(bytes, start, size, end) == end, "Directorio ZIP inconsistente");
            int pos = (int)start;
            long total = 0;
            var members = new List<UpdateMember>();
            var paths = new Dictionary<string, bool>(StringComparer.OrdinalIgnoreCase);
            var spellings = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
            for (int i = 0; i < count; i++)
            {
                ZipRange(bytes, pos, 46, end);
                RequireUpdate(ZipU32(bytes, pos) == 0x02014b50, "Directorio ZIP malformado");
                int flags = ZipU16(bytes, pos + 8), method = ZipU16(bytes, pos + 10);
                int nameLength = ZipU16(bytes, pos + 28), extra = ZipU16(bytes, pos + 30);
                int comment = ZipU16(bytes, pos + 32);
                long compressed = ZipU32(bytes, pos + 20), expanded = ZipU32(bytes, pos + 24);
                uint crc = ZipU32(bytes, pos + 16), attrs = ZipU32(bytes, pos + 38);
                long local = ZipU32(bytes, pos + 42);
                int next = ZipRange(bytes, pos, 46L + nameLength + extra + comment, end);
                RequireUpdate((flags & ~0x800) == 0 && (method == 0 || method == 8) &&
                    ZipU16(bytes, pos + 6) <= 20 && extra == 0 && ZipU16(bytes, pos + 34) == 0,
                    "Entrada ZIP no admitida");
                int kind = (int)((attrs >> 16) & 0xf000);
                RequireUpdate((kind == 0 || kind == 0x8000 || kind == 0x4000) &&
                    (attrs & 0x400) == 0, "Tipo de entrada ZIP no admitido");
                RequireUpdate(expanded <= limits.Member && compressed <= limits.Archive &&
                    (method != 0 || compressed == expanded), "Límite o tamaño de entrada ZIP");
                RequireUpdate(expanded <= compressed * limits.Ratio, "Relación de expansión ZIP");
                total += expanded;
                RequireUpdate(total <= limits.Expanded, "Límite de expansión total ZIP");
                string name = ZipName(bytes, pos + 46, nameLength, flags);
                bool dir = name.EndsWith("/", StringComparison.Ordinal);
                RequireUpdate((kind != 0x4000 || dir) && (kind != 0x8000 || !dir) &&
                    (!dir || (expanded == 0 && compressed == 0)), "Tipo de entrada ZIP inconsistente");
                string path = dir ? name.Substring(0, name.Length - 1) : name;
                RequireUpdate(!paths.ContainsKey(path), "Colisión ZIP");
                paths.Add(path, dir);
                // Incluye los directorios implícitos para detectar colisiones de escritura.
                string current = path;
                while (current.Length > 0)
                {
                    string known;
                    RequireUpdate(!spellings.TryGetValue(current, out known) || known == current,
                        "Colisión de nombres ZIP");
                    spellings[current] = current;
                    int slash = current.LastIndexOf('/');
                    current = slash < 0 ? "" : current.Substring(0, slash);
                }
                ZipRange(bytes, local, 30, start);
                int lp = (int)local;
                RequireUpdate(ZipU32(bytes, lp) == 0x04034b50 &&
                    ZipU16(bytes, lp + 4) == ZipU16(bytes, pos + 6) &&
                    ZipU16(bytes, lp + 6) == flags && ZipU16(bytes, lp + 8) == method &&
                    ZipU32(bytes, lp + 14) == crc && ZipU32(bytes, lp + 18) == compressed &&
                    ZipU32(bytes, lp + 22) == expanded && ZipU16(bytes, lp + 26) == nameLength &&
                    ZipU16(bytes, lp + 28) == 0, "Encabezado local ZIP inconsistente");
                int dataStart = ZipRange(bytes, local, 30L + nameLength, start);
                for (int j = 0; j < nameLength; j++)
                    RequireUpdate(bytes[lp + 30 + j] == bytes[pos + 46 + j], "Nombre local ZIP inconsistente");
                int dataEnd = ZipRange(bytes, dataStart, compressed, start);
                if (name == "manifest") RequireUpdate(!dir && expanded <= limits.Manifest,
                    "Límite de manifest");
                members.Add(new UpdateMember { Name = name, Local = lp, End = dataEnd,
                    Length = (int)expanded, Compressed = (int)compressed, Crc = crc });
                pos = next;
            }
            RequireUpdate(pos == end && total <= (long)bytes.Length * limits.Ratio,
                "Directorio o expansión ZIP inconsistente");
            bool manifest;
            RequireUpdate(paths.TryGetValue("manifest", out manifest) && !manifest &&
                spellings["manifest"] == "manifest", "Manifest raíz ausente o ambiguo");
            foreach (string path in paths.Keys)
            {
                int slash = path.LastIndexOf('/');
                while (slash >= 0)
                {
                    string parent = path.Substring(0, slash);
                    bool isDir;
                    RequireUpdate(!paths.TryGetValue(parent, out isDir) || isDir, "Archivo utilizado como directorio");
                    slash = parent.LastIndexOf('/');
                }
            }
            var ordered = new List<UpdateMember>(members);
            ordered.Sort((a, b) => a.Local.CompareTo(b.Local));
            int cursor = 0;
            foreach (UpdateMember member in ordered)
            {
                RequireUpdate(member.Local == cursor, "Entradas ZIP superpuestas o discontinuas");
                cursor = member.End;
            }
            RequireUpdate(cursor == start, "Bytes ZIP sin entrada");
            return members;
        }

        private static readonly uint[] UpdateCrcTable = CreateUpdateCrcTable();

        private static uint[] CreateUpdateCrcTable()
        {
            var table = new uint[256];
            for (uint value = 0; value < table.Length; value++)
            {
                uint crc = value;
                for (int bit = 0; bit < 8; bit++)
                    crc = (crc >> 1) ^ ((crc & 1) != 0 ? 0xedb88320u : 0u);
                table[value] = crc;
            }
            return table;
        }

        private static uint UpdateCrc(uint crc, byte[] buffer, int count)
        {
            for (int i = 0; i < count; i++)
                crc = (crc >> 8) ^ UpdateCrcTable[(crc ^ buffer[i]) & 255];
            return crc;
        }

        private static void ValidateUpdatePackage(byte[] bytes, int version, AdmissionLimits limits)
        {
            List<UpdateMember> members = ReadZipDirectory(bytes, limits);
            using (var stream = new MemoryStream(bytes, false))
            using (var archive = new ZipArchive(stream, ZipArchiveMode.Read))
            {
                RequireUpdate(archive.Entries.Count == members.Count, "Cardinalidad ZIP inconsistente");
                byte[] buffer = new byte[8192];
                for (int i = 0; i < members.Count; i++)
                {
                    UpdateMember member = members[i];
                    ZipArchiveEntry entry = archive.Entries[i];
                    RequireUpdate(entry.FullName == member.Name && entry.Length == member.Length &&
                        entry.CompressedLength == member.Compressed, "Interpretación ZIP inconsistente");
                    uint crc = 0xffffffffu;
                    int length = 0;
                    using (Stream input = entry.Open())
                    using (MemoryStream manifest = new MemoryStream())
                    {
                        int n;
                        while ((n = input.Read(buffer, 0, buffer.Length)) != 0)
                        {
                            RequireUpdate(n <= member.Length - length, "Tamaño expandido ZIP inconsistente");
                            length += n;
                            crc = UpdateCrc(crc, buffer, n);
                            if (member.Name == "manifest") manifest.Write(buffer, 0, n);
                        }
                        RequireUpdate(length == member.Length && (crc ^ 0xffffffffu) == member.Crc,
                            "CRC o longitud ZIP incorrectos");
                        if (member.Name == "manifest")
                            RequireUpdate(UpdateManifestVersion(manifest.ToArray(), limits.Manifest) == version,
                                "Versión ZIP incorrecta");
                    }
                }
            }
        }

        private static void VerifyUpdateIdentity(byte[] bytes, UpdateAuthority authority)
        {
            RequireUpdate(bytes.Length == authority.Size, "Tamaño autorizado incorrecto");
            using (SHA256 sha = SHA256.Create())
            {
                string digest = BitConverter.ToString(sha.ComputeHash(bytes)).Replace("-", "").ToLowerInvariant();
                RequireUpdate(digest == authority.Sha256, "SHA-256 autorizado incorrecto");
            }
        }

        private bool CurrentUpdate(long request, long selection, UpdateAuthority authority)
        {
            return Interlocked.Read(ref updateEpoch) == request &&
                Interlocked.Read(ref packageEpoch) == selection &&
                object.ReferenceEquals(updateAuthority, authority);
        }


        private void RetireDownload()
        {
            if (downloadedZip == null) return;
            try { File.Delete(downloadedZip); }
            catch (IOException) { }
            catch (UnauthorizedAccessException) { }
            downloadedZip = null;
        }

        private void PostPackage(long request, long selection, UpdateAuthority authority, Action apply)
        {
            try
            {
                BeginInvoke(new Action(() =>
                {
                    if (CurrentUpdate(request, selection, authority)) apply();
                }));
            }
            catch (InvalidOperationException) { } // El formulario ya no admite mensajes.
        }

        private void CheckGitHubUpdate(bool manual)
        {
            UpdateAuthority authority = updateAuthority;
            if (!HasUpdateAuthority(authority))
            {
                if (manual) Log("No existe una identidad de actualización autorizada. Se conserva el paquete seleccionado.");
                return;
            }
            long selection = Interlocked.Read(ref packageEpoch);
            long request = Interlocked.Increment(ref updateEpoch);
            RunWorker(() =>
            {
                try
                {
                    if (!CurrentUpdate(request, selection, authority)) return;
                    string bust = DateTimeOffset.UtcNow.ToUnixTimeSeconds().ToString();
                    byte[] manifest = DownloadUpdateBytes(authority.ManifestUrl,
                        UpdateLimits.Manifest, 8000, bust);
                    RequireUpdate(UpdateManifestVersion(manifest, UpdateLimits.Manifest) == authority.Version,
                        "Versión remota no autorizada");
                    if (!CurrentUpdate(request, selection, authority)) return;
                    byte[] zipBytes = DownloadUpdateBytes(authority.PackageUrl, authority.Size, 25000, bust);
                    VerifyUpdateIdentity(zipBytes, authority);
                    ValidateUpdatePackage(zipBytes, authority.Version, UpdateLimits);
                    if (!CurrentUpdate(request, selection, authority)) return;
                    PostPackage(request, selection, authority, new Action(() =>
                    {
                        // El callback propietario vuelve a comprobar época y autoridad.
                        string outZip = Path.Combine(fixtureRoot, "XuperTV-GitHub-v" + authority.Version + "-" + Guid.NewGuid().ToString("N") + ".zip");
                        bool created = false;
                        try
                        {
                            using (var output = new FileStream(outZip, FileMode.CreateNew, FileAccess.Write, FileShare.None))
                            {
                                created = true;
                                output.Write(zipBytes, 0, zipBytes.Length);
                            }
                        }
                        catch (Exception error)
                        {
                            if (created)
                            {
                                try { File.Delete(outZip); }
                                catch (IOException) { }
                                catch (UnauthorizedAccessException) { }
                            }
                            Log("No se pudo guardar el paquete: " + error.Message);
                            return;
                        }
                        RetireDownload();
                        downloadedZip = outZip;
                        customZipPath = outZip;
                        Interlocked.Increment(ref packageEpoch);
                        lblZipInfo.Text = string.Format("GitHub OTA listo: v{0} (actualizado desde GitHub)", authority.Version);
                        lblZipInfo.ForeColor = SuccessGreen;
                        Log(string.Format("Actualización v{0} validada ({1:N0} bytes).", authority.Version, zipBytes.Length));
                    }));
                }
                catch (Exception ex)
                {
                    WebException webError = ex as WebException;
                    if (webError != null && webError.Response != null) webError.Response.Dispose();
                    if (manual)
                        PostPackage(request, selection, authority, new Action(() =>
                            Log("Actualización rechazada; se conserva el paquete: " + ex.Message)));
                }
            });
        }

    // Shim del propietario: retiene callbacks hasta que el fixture los despache.
    class Label { public string Text; public int ForeColor; }
    static int EmbeddedBuildVersion = 49; const int SuccessGreen = 1;
    string GitHubManifestUrl;
    string[] GitHubZipUrls;
    string customZipPath;
    Label lblZipInfo = new Label();
    string fixtureRoot;
    readonly Queue<Action> ownerQueue = new Queue<Action>();
    void BeginInvoke(Action action) { ownerQueue.Enqueue(action); }
    void Log(string message) { Console.WriteLine("OBS " + message); }
    Action pendingWorker; bool holdWorker;
    void RunWorker(Action action) { if (holdWorker) pendingWorker=action; else action(); } // Solo planificador del arnés.
    void Pump() { while(ownerQueue.Count != 0) ownerQueue.Dequeue()(); }
    static void Check(bool value, string reason) {
        if (!value) throw new Exception("CONTRACT " + reason);
    }
    static void Main(string[] args) {
        // El ejecutor debe crear únicamente endpoints loopback y un directorio propio.
        Uri endpoint = new Uri(args[0]);
        if (endpoint.Scheme != "http" || endpoint.Host != "127.0.0.1")
            throw new ArgumentException("FIXTURE endpoint no local");
        var probe = new InstallerUpdateDirected();
        probe.fixtureRoot = Path.GetFullPath(args[1]);
        probe.GitHubManifestUrl = args[0] + "/manifest";
        probe.GitHubZipUrls = new [] { args[0] + "/package" };
        string old = Path.Combine(probe.fixtureRoot, "previous.zip");
        byte[] oldBytes = new byte[] { 1, 2, 3, 4 };
        File.WriteAllBytes(old, oldBytes);
        probe.customZipPath = probe.downloadedZip = old;
        probe.lblZipInfo.Text = "previous";
        EmbeddedBuildVersion = int.Parse(args[10]);
        if (args[4] == "fixture") UpdateLimits = new AdmissionLimits(250000,300000,16,180000,64,65536);
        if (args[5] != "missing") {
            probe.updateAuthority = new UpdateAuthority(int.Parse(args[6]),int.Parse(args[7]),args[8],
                args[9],probe.GitHubManifestUrl,args[5] == "source" ? args[0]+"/wrong" : probe.GitHubZipUrls[0]);
        }
        probe.holdWorker = args[3] == "pre-stale";
        long originalEpoch = probe.packageEpoch;
        probe.CheckGitHubUpdate(true);
        Check(probe.packageEpoch == originalEpoch, "request changed selection epoch");
        if (probe.holdWorker) { probe.packageEpoch++; if(probe.pendingWorker != null) probe.pendingWorker(); }
        if (args[5] == "revoked") probe.updateAuthority = null;
        Check(probe.customZipPath == old && File.Exists(old),
              "publication before owner callback");
        if (args[3] == "stale") probe.packageEpoch++;
        long beforePump = probe.packageEpoch;
        probe.Pump();
        bool expected = args[2] == "accept" && args[3] == "current";
        Check(probe.packageEpoch == beforePump + (expected ? 1 : 0), "selection epoch changed on rejection");
        if (expected) {
            Check(probe.customZipPath != old && !File.Exists(old), "valid publication");
            Check(probe.downloadedZip == probe.customZipPath && File.Exists(probe.customZipPath), "ownership");
        } else {
            Check(probe.customZipPath == old && probe.downloadedZip == old,
                  "invalid or stale replaced selected package");
            Check(File.Exists(old) && Convert.ToBase64String(File.ReadAllBytes(old)) ==
                  Convert.ToBase64String(oldBytes), "previous bytes lost");
            Check(probe.lblZipInfo.Text == "previous", "invalid publication label");
            Check(Directory.GetFiles(probe.fixtureRoot).Length == 1, "orphan package");
        }
        Console.WriteLine("PASS UPDATE " + args[2] + " " + args[3]);
    }
}
