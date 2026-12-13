using System; using System.Collections.Generic; using System.IO;
using System.IO.Compression; using System.Security.Cryptography; using System.Threading;
using System.Net; using System.Text; using System.Text.RegularExpressions;
class InstallerUpdateDirected {
        private long packageEpoch;
        private string downloadedZip;

        private void RetireDownload()
        {
            if (downloadedZip == null) return;
            try { File.Delete(downloadedZip); }
            catch (IOException) { }
            catch (UnauthorizedAccessException) { }
            downloadedZip = null;
        }

        private void PostPackage(long request, Action apply)
        {
            try
            {
                BeginInvoke(new Action(() =>
                {
                    if (request == packageEpoch) apply();
                }));
            }
            catch (InvalidOperationException) { } // El formulario ya no admite mensajes.
        }

        private void CheckGitHubUpdate(bool manual)
        {
            if (EmbeddedBuildVersion <= 0)
            {
                if (manual) Log("No se pudo leer la versión del paquete integrado. Se omite la comparación OTA.");
                return;
            }
            if (manual) Log("Buscando actualización en GitHub (XpertvPortRoku)...");
            long request = ++packageEpoch;
            RunWorker(() =>
            {
                try
                {
                    string bust = DateTimeOffset.UtcNow.ToUnixTimeSeconds().ToString();
                    HttpWebRequest req = (HttpWebRequest)WebRequest.Create(GitHubManifestUrl + "?_t=" + bust);
                    req.UserAgent = "XuperTV-Installer-OTA/1.0";
                    req.Timeout = 8000;
                    string man = "";
                    using (HttpWebResponse resp = (HttpWebResponse)req.GetResponse())
                    using (StreamReader sr = new StreamReader(resp.GetResponseStream(), Encoding.UTF8))
                    {
                        man = sr.ReadToEnd();
                    }
                    Match m = Regex.Match(man, @"build_version=(\d+)");
                    int remoteBuild = m.Success ? int.Parse(m.Groups[1].Value) : 0;
                    if (remoteBuild > EmbeddedBuildVersion)
                    {
                        byte[] zipBytes = null;
                        foreach (string zurl in GitHubZipUrls)
                        {
                            try
                            {
                                HttpWebRequest zreq = (HttpWebRequest)WebRequest.Create(zurl + "?_t=" + bust);
                                zreq.UserAgent = "XuperTV-Installer-OTA/1.0";
                                zreq.Timeout = 25000;
                                using (HttpWebResponse zresp = (HttpWebResponse)zreq.GetResponse())
                                using (Stream zs = zresp.GetResponseStream())
                                using (MemoryStream ms = new MemoryStream())
                                {
                                    zs.CopyTo(ms);
                                    byte[] tmp = ms.ToArray();
                                    if (tmp.Length > 100000 && tmp[0] == 0x50 && tmp[1] == 0x4B)
                                    {
                                        zipBytes = tmp;
                                        break;
                                    }
                                }
                            }
                            catch (WebException ex)
                            {
                                if (ex.Response != null) ex.Response.Dispose();
                            }
                            catch { }
                        }
                        if (zipBytes != null)
                        {
                            PostPackage(request, new Action(() =>
                            {
                                string outZip = Path.Combine(fixtureRoot, "XuperTV-GitHub-v" + remoteBuild + "-" + Guid.NewGuid().ToString("N") + ".zip");
                                try { File.WriteAllBytes(outZip, zipBytes); }
                                catch (Exception error)
                                {
                                    try { File.Delete(outZip); } catch (IOException) { }
                                    Log("No se pudo guardar el paquete: " + error.Message);
                                    return;
                                }
                                RetireDownload();
                                downloadedZip = outZip;
                                customZipPath = outZip;
                                lblZipInfo.Text = string.Format("GitHub OTA listo: v{0} (actualizado desde GitHub)", remoteBuild);
                                lblZipInfo.ForeColor = SuccessGreen;
                                Log(string.Format("Actualización v{0} descargada de GitHub ({1:N0} bytes).", remoteBuild, zipBytes.Length));
                            }));
                            return;
                        }
                        if (manual)
                        {
                            PostPackage(request, new Action(() =>
                                Log("No se pudo descargar la actualización v" + remoteBuild + ". Se conserva el paquete seleccionado.")));
                        }
                        return;
                    }
                    if (manual)
                    {
                        PostPackage(request, new Action(() =>
                        {
                            Log(remoteBuild > 0
                                ? string.Format("Tu paquete ya está al día (local v{0}, GitHub v{1}).", EmbeddedBuildVersion, remoteBuild)
                                : "No se pudo leer build_version en GitHub.");
                        }));
                    }
                }
                catch (Exception ex)
                {
                    WebException webError = ex as WebException;
                    if (webError != null && webError.Response != null) webError.Response.Dispose();
                    if (manual)
                    {
                        PostPackage(request, new Action(() => Log("Error consultando GitHub OTA: " + ex.Message)));
                    }
                }
            });
        }

    // Shim del propietario: retiene callbacks hasta que el fixture los despache.
    class Label { public string Text; public int ForeColor; }
    const int EmbeddedBuildVersion = 49, SuccessGreen = 1;
    string GitHubManifestUrl;
    string[] GitHubZipUrls;
    string customZipPath;
    Label lblZipInfo = new Label();
    string fixtureRoot;
    readonly Queue<Action> ownerQueue = new Queue<Action>();
    void BeginInvoke(Action action) { ownerQueue.Enqueue(action); }
    void Log(string message) { Console.WriteLine("OBS " + message); }
    void RunWorker(Action action) { action(); } // Solo planificador del arnés.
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
        probe.CheckGitHubUpdate(true);
        Check(probe.customZipPath == old && File.Exists(old),
              "publication before owner callback");
        if (args[3] == "stale") probe.packageEpoch++;
        probe.Pump();
        bool expected = args[2] == "accept" && args[3] != "stale";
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
