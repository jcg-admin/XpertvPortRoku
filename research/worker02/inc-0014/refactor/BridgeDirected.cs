
using System;
using System.Collections;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Net;
using System.Net.Sockets;
using System.Text;
using System.Text.Json;
using System.Text.RegularExpressions;
using System.Threading;
using System.Threading.Tasks;
class LocalBridge {
    class JavaScriptSerializer {
        public string Serialize(object o) => JsonSerializer.Serialize(o);
        static object Convert(JsonElement e) {
            switch(e.ValueKind) {
                case JsonValueKind.Object:
                    var d=new Dictionary<string,object>();
                    foreach(var p in e.EnumerateObject()) d[p.Name]=Convert(p.Value);
                    return d;
                case JsonValueKind.Array:
                    var a=new ArrayList();
                    foreach(var x in e.EnumerateArray()) a.Add(Convert(x));
                    return a;
                case JsonValueKind.Null: return null;
                case JsonValueKind.String: return e.GetString();
                default: return e.ToString();
            }
        }
        public T Deserialize<T>(string s) {
            using var doc=JsonDocument.Parse(s);
            return (T)Convert(doc.RootElement);
        }
    }
    static string fixtureRoot;
    string encoderName="libx264", localIp="127.0.0.1";
    string activeSid, activeDir, activeTitle, ffmpegPath="ffmpeg";
    int DefaultPort, activeExitCode;
    long sessionEpoch;
    volatile bool running=true, activeExited;
    Process activeFfmpeg;
    readonly object procLock=new object();
    readonly ManualResetEventSlim accepted=new(false), release=new(false);
    void Log(string value) { Console.WriteLine(value); }
    void SetStreamLabel(string value) {}
        private sealed class AudioTrack
        {
            public int Index;
            public string Tag;
            public string Title = "";
            public string Language;
            public int Priority;
        }

        private static string SanitizeIsoLang(string raw)
        {
            string tag = (raw ?? "").Trim().ToLowerInvariant().Split('-', '_')[0];
            switch (tag)
            {
                case "es": case "spanish": case "español": case "latino": case "latam": case "castellano": return "spa";
                case "en": case "english": case "inglés": return "eng";
                case "fr": case "fre": case "french": return "fra";
                case "de": case "ger": return "deu";
                case "pt": case "portuguese": return "por";
                case "ja": case "jp": return "jpn";
                case "it": return "ita";
                default: return Regex.IsMatch(tag, "^[a-z]{3}$") ? tag : "und";
            }
        }

        private static void ClassifyAudioTrack(AudioTrack track, string hint)
        {
            string tag = track.Tag;
            if (SanitizeIsoLang(tag) == "und" && !string.IsNullOrWhiteSpace(hint)) tag = hint;
            string text = (tag + " " + track.Title).ToLowerInvariant().Replace('_', '-');
            string lang = SanitizeIsoLang(tag);
            bool latin = Regex.IsMatch(text, @"\b(latino|latam|es-419|es-mx|latinoam[eé]rica)\b");
            bool spain = Regex.IsMatch(text, @"\b(castellano|es-es)\b");
            if (lang == "und")
            {
                if (latin || spain || Regex.IsMatch(text, @"\b(espa[nñ]ol|spanish|spa)\b")) lang = "spa";
                else if (Regex.IsMatch(text, @"\b(english|ingl[eé]s)\b")) lang = "eng";
            }
            track.Language = lang;
            track.Priority = lang == "spa" ? (latin ? 0 : spain ? 2 : 1)
                : lang == "eng" ? 3 : lang == "por" ? 5 : 4;
        }

        private static string AudioMap(string report, string hints)
        {
            // Si una línea de audio es ambigua, conservar todas las pistas en su orden original.
            var tracks = new List<AudioTrack>();
            AudioTrack current = null;
            foreach (string raw in report.Split('\n'))
            {
                string line = raw.Trim();
                if (line.StartsWith("Stream #", StringComparison.Ordinal))
                {
                    current = null;
                    if (!line.Contains("Audio:")) continue;
                    Match stream = Regex.Match(line, @"^Stream #0:\d+(?:\[[^\]]+\])?(?:\(([^)]*)\))?:\s*Audio:");
                    if (!stream.Success || tracks.Count >= 32) return "-map 0:a?";
                    current = new AudioTrack { Index = tracks.Count, Tag = stream.Groups[1].Value };
                    tracks.Add(current);
                }
                else if (current != null)
                {
                    Match field = Regex.Match(line, @"^(language|title|handler_name)\s*:\s*(.+)$", RegexOptions.IgnoreCase);
                    if (!field.Success) continue;
                    if (field.Groups[1].Value.Equals("language", StringComparison.OrdinalIgnoreCase))
                        current.Tag = field.Groups[2].Value;
                    else current.Title += " " + field.Groups[2].Value;
                }
            }
            if (tracks.Count == 0) return "-map 0:a?";
            string[] labels = (hints ?? "").Split(',', ';', '|', '/');
            foreach (var t in tracks) ClassifyAudioTrack(t, t.Index < labels.Length ? labels[t.Index] : "");
            tracks.Sort((a, b) => a.Priority == b.Priority ? a.Index.CompareTo(b.Index) : a.Priority.CompareTo(b.Priority));
            var map = new StringBuilder();
            for (int i = 0; i < tracks.Count; i++)
            {
                var track = tracks[i];
                map.AppendFormat(" -map 0:a:{0}? -disposition:a:{1} {2}", track.Index, i, i == 0 ? "default" : "0");
                if (track.Language != "und") map.AppendFormat(" -metadata:s:a:{0} language={1}", i, track.Language);
            }
            return map.ToString().Trim();
        }

        private string ProbeAudioTracks(string url, Dictionary<string, string> headers, string hints, long owner, Stopwatch budget)
        {
            const string fallback = "-map 0:a?";
            if (!CanStart(owner, budget)) return fallback;
            var options = new StringBuilder("-nostdin -hide_banner ");
            if (headers.Count > 0)
            {
                options.Append("-headers \"");
                foreach (var pair in headers)
                    options.Append(pair.Key).Append(": ").Append(pair.Value.Replace("\"", "\\\"")).Append("\r\n");
                options.Append("\" ");
            }
            options.Append("-i \"").Append(url.Replace("\"", "\\\"")).Append("\"");
            var report = new StringBuilder();
            bool complete = false, overflow = false;
            using (var probe = new Process())
            {
                probe.StartInfo = new ProcessStartInfo(ffmpegPath, options.ToString()) {
                    UseShellExecute = false, RedirectStandardError = true, CreateNoWindow = true
                };
                probe.ErrorDataReceived += (sender, e) =>
                {
                    lock (report)
                    {
                        if (e.Data == null) complete = true;
                        else if (report.Length + e.Data.Length > 65536) overflow = true;
                        else report.AppendLine(e.Data);
                    }
                };
                try
                {
                    // El sondeo comparte el plazo del arranque y se cancela al cambiar la sesión.
                    long limit = budget.ElapsedMilliseconds + 2500;
                    probe.Start();
                    probe.BeginErrorReadLine();
                    while (CanStart(owner, budget) && budget.ElapsedMilliseconds < limit)
                    {
                        if (!probe.WaitForExit(50)) continue;
                        lock (report)
                        {
                            if (complete) return overflow ? fallback : AudioMap(report.ToString(), hints);
                        }
                        Thread.Sleep(10);
                    }
                }
                catch (System.ComponentModel.Win32Exception) { }
                catch (InvalidOperationException) { }
                finally
                {
                    try { if (!probe.HasExited) { probe.Kill(); probe.WaitForExit(250); } }
                    catch (System.ComponentModel.Win32Exception) { }
                    catch (InvalidOperationException) { }
                }
            }
            return fallback;
        }

        private void HandleClient(TcpClient client)
        {
            try
            {
                client.ReceiveTimeout = 10000;
                client.SendTimeout = 15000;
                using (client)
                using (NetworkStream ns = client.GetStream())
                {
                    string method;
                    string path;
                    Dictionary<string, string> hdrs;
                    byte[] body;
                    if (!ReadHttpRequest(ns, out method, out path, out hdrs, out body)) return;

                    int qIdx = path.IndexOf('?');
                    if (qIdx >= 0) path = path.Substring(0, qIdx);

                    if (method == "GET" && path == "/ping")
                    {
                        string json = new JavaScriptSerializer().Serialize(new
                        {
                            ok = true,
                            name = "XuperTV-Puente-PC",
                            encoder = encoderName,
                            ip = localIp,
                            port = DefaultPort
                        });
                        SendJson(ns, 200, json);
                        return;
                    }

                    if (method == "POST" && path == "/stop")
                    {
                        string expectedSid;
                        hdrs.TryGetValue("X-XuperTV-Sid", out expectedSid);
                        if (KillActiveStream(null, expectedSid) < 0)
                        {
                            SendJson(ns, 409, "{\"ok\":false,\"error\":\"session_expired\"}");
                            return;
                        }
                        SetStreamLabel("Transmisión activa: en espera de conexión desde el Roku");
                        SendJson(ns, 200, "{\"ok\":true}");
                        return;
                    }

                    if (method == "POST" && path == "/session")
                    {
                        string rawJson = Encoding.UTF8.GetString(body ?? new byte[0]);
                        string reqHost = hdrs.ContainsKey("Host") ? hdrs["Host"] : (localIp + ":" + DefaultPort);
                        HandleSession(ns, rawJson, reqHost);
                        return;
                    }

                    if (method == "GET" && path.StartsWith("/hls/", StringComparison.OrdinalIgnoreCase))
                    {
                        HandleHlsFile(ns, path);
                        return;
                    }

                    SendText(ns, 404, "text/plain", "Not Found");
                }
            }
            catch { }
        }

        private void HandleSession(NetworkStream ns, string rawJson, string reqHost)
        {
            // La época observada pertenece a esta admisión local. Una operación
            // retenida no puede reemplazar una sesión admitida después de ella.
            long admissionEpoch;
            lock (procLock) admissionEpoch = sessionEpoch;
            if (string.IsNullOrEmpty(ffmpegPath))
            {
                SendJson(ns, 500, "{\"ok\":false,\"error\":\"ffmpeg_no_encontrado\"}");
                return;
            }
            JavaScriptSerializer ser = new JavaScriptSerializer();
            Dictionary<string, object> reqObj = ser.Deserialize<Dictionary<string, object>>(rawJson);
            if (reqObj == null)
            {
                SendJson(ns, 400, "{\"ok\":false,\"error\":\"json_invalido\"}");
                return;
            }

            string title = reqObj.ContainsKey("title") && reqObj["title"] != null ? reqObj["title"].ToString() : "Video HEVC";
            int startSec = 0;
            if (reqObj.ContainsKey("startSec") && reqObj["startSec"] != null)
            {
                int.TryParse(reqObj["startSec"].ToString(), out startSec);
            }

            List<string> urls = new List<string>();
            if (reqObj.ContainsKey("urls") && reqObj["urls"] is System.Collections.ArrayList)
            {
                foreach (object u in (System.Collections.ArrayList)reqObj["urls"])
                {
                    if (u != null && !string.IsNullOrWhiteSpace(u.ToString())) urls.Add(u.ToString().Trim());
                }
            }
            if (urls.Count == 0 && reqObj.ContainsKey("url") && reqObj["url"] != null)
            {
                urls.Add(reqObj["url"].ToString().Trim());
            }
            if (urls.Count == 0)
            {
                SendJson(ns, 400, "{\"ok\":false,\"error\":\"sin_url\"}");
                return;
            }

            List<Dictionary<string, string>> headerList = new List<Dictionary<string, string>>();
            if (reqObj.ContainsKey("headerList") && reqObj["headerList"] is System.Collections.ArrayList)
            {
                foreach (object hObj in (System.Collections.ArrayList)reqObj["headerList"])
                {
                    headerList.Add(ToStrDict(hObj));
                }
            }
            Dictionary<string, string> defaultHeaders = reqObj.ContainsKey("headers") ? ToStrDict(reqObj["headers"]) : new Dictionary<string, string>();

            string audioHints = reqObj.ContainsKey("audioInfo") ? reqObj["audioInfo"] as string : null;
            Stopwatch budget = Stopwatch.StartNew();
            BeforeAdmission(title); long owner = KillActiveStream(null, null, admissionEpoch);
            if (owner < 0 || !CanStart(owner, budget))
            {
                SendJson(ns, 409, "{\"ok\":false,\"error\":\"session_expired\"}");
                return;
            }
            Log(string.Format("Solicitud Roku ({0} fuentes)", urls.Count));
            SetStreamLabel(string.Format("Transmisión activa: preparando {0}...", title));
            string[] encodersToTry = encoderName == "libx264" ? new[] { "libx264" } : new[] { encoderName, "libx264" };
            int maxUrls = Math.Min(urls.Count, 3);

            for (int ui = 0; ui < maxUrls; ui++)
            {
                string srcUrl = urls[ui];
                Dictionary<string, string> hdrs = (ui < headerList.Count && headerList[ui].Count > 0) ? headerList[ui] : defaultHeaders;

                string audioMap = ProbeAudioTracks(srcUrl, hdrs, audioHints, owner, budget);
                foreach (string enc in encodersToTry)
                {
                    string sid = Guid.NewGuid().ToString("N").Substring(0, 12);
                    string dir = Path.Combine(GetBridgeTempRoot(), sid);
                    if (!CanStart(owner, budget)) break;

                    if (LaunchTranscode(sid, dir, title, srcUrl, hdrs, enc, startSec, owner, budget, audioMap) && CanStart(owner, budget))
                    {
                        string hostHeader = !string.IsNullOrWhiteSpace(reqHost) ? reqHost : (localIp + ":" + DefaultPort);
                        string playUrl = "http://" + hostHeader + "/hls/" + sid + "/index.m3u8";
                        Log(string.Format("Listo [{0}]", enc));
                        SetStreamLabel(string.Format("Transmitiendo ({0}): {1}", enc, title));
                        string okJson = ser.Serialize(new { ok = true, sid = sid, playUrl = playUrl, encoder = enc });
                        BeforeResponse(title); SendJson(ns, 200, okJson);
                        return;
                    }
                    else
                    {
                        KillActiveStream(owner);
                    }
                }
            }

            lock (procLock)
            {
                if (owner != sessionEpoch || !running) return;
            }
            SetStreamLabel("Transmisión activa: error al iniciar fuente");
            SendJson(ns, 502, "{\"ok\":false,\"error\":\"transcode_fallo\"}");
        }

        private bool CanStart(long owner, Stopwatch budget)
        {
            lock (procLock)
            {
                return running && sessionEpoch == owner && budget.ElapsedMilliseconds < 15500;
            }
        }

        private bool LaunchTranscode(string sid, string dir, string title, string srcUrl, Dictionary<string, string> hdrs, string enc, int startSec, long owner, Stopwatch budget, string audioMap)
        {

            StringBuilder hdrArg = new StringBuilder();
            foreach (var kv in hdrs)
            {
                hdrArg.Append(kv.Key).Append(": ").Append(kv.Value).Append("\r\n");
            }

            string vEncArgs;
            if (enc == "h264_qsv")
            {
                vEncArgs = "-vf \"scale=-2:min(1080\\,ih),format=nv12\" -c:v h264_qsv -profile:v high -level 4.1 -preset veryfast -b:v 4500k -maxrate 6000k -bufsize 9000k -g 48";
            }
            else if (enc == "h264_nvenc")
            {
                vEncArgs = "-vf \"scale=-2:min(1080\\,ih),format=yuv420p\" -c:v h264_nvenc -profile:v high -level 4.1 -preset p3 -b:v 4500k -maxrate 6000k -bufsize 9000k -g 48";
            }
            else
            {
                vEncArgs = "-vf \"scale=-2:min(1080\\,ih),format=yuv420p\" -c:v libx264 -profile:v high -level 4.1 -preset veryfast -crf 22 -maxrate 5500k -bufsize 9000k -g 48";
            }

            string seekArg = startSec > 0 ? string.Format("-ss {0} ", startSec) : "";
            string segTpl = Path.Combine(dir, "seg_%05d.ts");
            string m3u8Path = Path.Combine(dir, "index.m3u8");
            string escapedHdr = hdrArg.ToString().Replace("\"", "\\\"");

            string args = string.Format(
                "-hide_banner -y -reconnect 1 -reconnect_streamed 1 -reconnect_delay_max 2 -headers \"{0}\" {1}-i \"{2}\" " +
                "-map 0:v:0 {6} {3} -c:a aac -ac 2 -b:a 192k " +
                "-f hls -hls_time 2 -hls_list_size 0 -hls_playlist_type event -hls_segment_filename \"{4}\" \"{5}\"",
                escapedHdr, seekArg, srcUrl, vEncArgs, segTpl, m3u8Path, audioMap);

            ProcessStartInfo psi = new ProcessStartInfo
            {
                FileName = ffmpegPath,
                Arguments = args,
                UseShellExecute = false,
                RedirectStandardError = true,
                RedirectStandardOutput = false,
                CreateNoWindow = true
            };

            Process proc = new Process { StartInfo = psi, EnableRaisingEvents = true };
            proc.ErrorDataReceived += (s, ev) =>
            {
                if (ev.Data != null && ev.Data.IndexOf("Error", StringComparison.OrdinalIgnoreCase) >= 0)
                    Log("FFmpeg informó un error de transcodificación.");
            };
            proc.Exited += (s, ev) =>
            {
                lock (procLock)
                {
                    if (activeFfmpeg != proc) return;
                    try { activeExitCode = proc.ExitCode; } catch { activeExitCode = -1; }
                    activeExited = true;
                }
            };

            lock (procLock)
            {
                if (!CanStart(owner, budget))
                {
                    proc.Dispose();
                    return false;
                }
                activeFfmpeg = proc;
                activeSid = sid;
                activeDir = dir;
                activeTitle = title;
                activeExited = false;
                activeExitCode = 0;
                try
                {
                    Directory.CreateDirectory(dir);
                    proc.Start();
                    proc.BeginErrorReadLine();
                }
                catch (Exception ex)
                {
                    Log("Error al iniciar FFmpeg: " + ex.GetType().Name);
                    return false;
                }
            }

            string firstSegPath = Path.Combine(dir, "seg_00000.ts");
            long deadline = budget.ElapsedMilliseconds + 14000;
            while (budget.ElapsedMilliseconds < deadline && CanStart(owner, budget))
            {
                if (File.Exists(m3u8Path) && File.Exists(firstSegPath))
                {
                    string txt = ReadSharedText(m3u8Path);
                    long segLen = 0;
                    try { segLen = new FileInfo(firstSegPath).Length; } catch { }
                    if (!string.IsNullOrEmpty(txt) && txt.IndexOf(".ts", StringComparison.OrdinalIgnoreCase) >= 0 && segLen > 2048 && txt.IndexOf("#EXTINF:0.000000", StringComparison.OrdinalIgnoreCase) < 0)
                    {
                        return true;
                    }
                }
                if (activeExited)
                {
                    Log(string.Format("ffmpeg salió prematuramente (code={0}, enc={1})", activeExitCode, enc));
                    return false;
                }
                Thread.Sleep(120);
            }

            Log(string.Format("Timeout esperando primer segmento ({0})", enc));
            return false;
        }

        private void HandleHlsFile(NetworkStream ns, string path)
        {
            // /hls/<sid>/<file>
            string[] parts = path.Split(new[] { '/' }, StringSplitOptions.RemoveEmptyEntries);
            if (parts.Length != 3)
            {
                SendText(ns, 404, "text/plain", "Bad path");
                return;
            }
            string sid = parts[1];
            string file = Path.GetFileName(parts[2]);

            string dirNow;
            lock (procLock)
            {
                dirNow = activeSid == sid ? activeDir : null;
            }
            if (string.IsNullOrEmpty(dirNow))
            {
                SendText(ns, 404, "text/plain", "Session expired");
                return;
            }

            string full = Path.Combine(dirNow, file);
            DateTime waitUntil = DateTime.UtcNow.AddSeconds(4);
            while (!File.Exists(full) && DateTime.UtcNow < waitUntil && running && !activeExited)
            {
                lock (procLock)
                {
                    if (activeSid != sid || activeDir != dirNow) break;
                }
                Thread.Sleep(40);
            }
            bool expired;
            lock (procLock)
            {
                expired = activeSid != sid || activeDir != dirNow;
            }
            if (expired || !File.Exists(full))
            {
                SendText(ns, 404, "text/plain", "File not found");
                return;
            }

            bool playlist = file.EndsWith(".m3u8", StringComparison.OrdinalIgnoreCase);
            string body = "";
            byte[] data = null;
            if (playlist)
            {
                for (int k = 0; k < 8; k++)
                {
                    body = ReadSharedText(full);
                    if (!string.IsNullOrEmpty(body)) break;
                    Thread.Sleep(30);
                }
            }
            else
            {
                data = ReadSharedBytes(full);
            }

            // A replacement may have completed during disk I/O. Never hold
            // procLock across a network write to a potentially slow client.
            lock (procLock)
            {
                expired = activeSid != sid || activeDir != dirNow;
            }
            if (expired)
            {
                SendText(ns, 404, "text/plain", "Session expired");
            }
            else if (playlist && !string.IsNullOrEmpty(body))
            {
                SendText(ns, 200, "application/vnd.apple.mpegurl", body, "Cache-Control: no-cache\r\n");
            }
            else if (!playlist && data != null && data.Length > 0)
            {
                SendBytes(ns, 200, "video/mp2t", data, "Cache-Control: public, max-age=3600\r\n");
            }
            else
            {
                SendText(ns, 503, "text/plain", playlist ? "Playlist busy" : "Segment busy");
            }
        }

        private long KillActiveStream(long? owner = null, string expectedSid = null,
            long? admissionEpoch = null)
        {
            long epoch;
            Process pToKill = null;
            string dirToClean = null;
            lock (procLock)
            {
                // La comprobación y el cambio de propietario son atómicos.
                if (admissionEpoch.HasValue && (!running || admissionEpoch.Value != sessionEpoch)) return -1;
                // A late stop must not detach the replacement. Legacy stops have no SID.
                if (expectedSid != null && expectedSid != activeSid) return -1;
                if (owner.HasValue && owner.Value != sessionEpoch) return sessionEpoch;
                if (!owner.HasValue) sessionEpoch++;
                epoch = sessionEpoch;
                pToKill = activeFfmpeg;
                dirToClean = activeDir;
                activeFfmpeg = null;
                activeSid = null;
                activeDir = null;
            }
            if (pToKill != null)
            {
                try { if (!pToKill.HasExited) pToKill.Kill(); } catch { }
                try { pToKill.WaitForExit(1000); } catch { }
                try { pToKill.Dispose(); } catch { }
            }
            if (!string.IsNullOrEmpty(dirToClean))
            {
                ThreadPool.QueueUserWorkItem(_ =>
                {
                    Thread.Sleep(250);
                    try { if (Directory.Exists(dirToClean)) Directory.Delete(dirToClean, true); } catch { }
                });
            }
            return epoch;
        }

        private static string GetBridgeTempRoot()
        {
            string root = fixtureRoot;
            Directory.CreateDirectory(root);
            return root;
        }

        private static void CleanupOldTempDirs()
        {
            try
            {
                string root = GetBridgeTempRoot();
                foreach (string d in Directory.GetDirectories(root))
                {
                    try { Directory.Delete(d, true); } catch { }
                }
            }
            catch { }
        }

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

        private static byte[] ReadSharedBytes(string path)
        {
            for (int i = 0; i < 6; i++)
            {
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

        private static void SendJson(NetworkStream ns, int code, string json)
        {
            SendText(ns, code, "application/json; charset=utf-8", json);
        }

        private static void SendText(NetworkStream ns, int code, string contentType, string text, string extraHeaders = "")
        {
            SendBytes(ns, code, contentType, Encoding.UTF8.GetBytes(text ?? ""), extraHeaders);
        }

        private static void SendBytes(NetworkStream ns, int code, string contentType, byte[] data, string extraHeaders = "")
        {
            string statusText = code == 200 ? "OK" : (code == 404 ? "Not Found" : (code == 503 ? "Service Unavailable" : "Error"));
            string head = string.Format(
                "HTTP/1.1 {0} {1}\r\nContent-Type: {2}\r\nContent-Length: {3}\r\n{4}Connection: close\r\n\r\n",
                code, statusText, contentType, data.Length, extraHeaders);
            byte[] hb = Encoding.ASCII.GetBytes(head);
            ns.Write(hb, 0, hb.Length);
            if (data.Length > 0) ns.Write(data, 0, data.Length);
        }

        private static Dictionary<string, string> ToStrDict(object obj)
        {
            Dictionary<string, string> res = new Dictionary<string, string>();
            Dictionary<string, object> d = obj as Dictionary<string, object>;
            if (d == null) return res;
            foreach (var kv in d)
            {
                if (kv.Value != null) res[kv.Key] = kv.Value.ToString();
            }
            return res;
        }

    // Barreras del arnés: nunca equivalen a autorización del protocolo.
    readonly ManualResetEventSlim admission = new(false), admit = new(false);
    void BeforeAdmission(string title) {
        if(title != "predecessor") return;
        admission.Set();
        if(!admit.Wait(30000)) throw new Exception("FIXTURE: admisión");
    }
    void BeforeResponse(string title) {
        if(title != "loss") return;
        accepted.Set();
        if(!release.Wait(30000)) throw new Exception("FIXTURE: respuesta");
    }
    static void Check(bool condition, string message) {
        if(!condition) throw new Exception(message);
    }
    static void Pass(string name) { Console.WriteLine("PASS " + name); }
    (TcpClient, Task) Begin(TcpListener listener, string path, string body,
                            string sid = null) {
        var client = new TcpClient();
        client.ReceiveTimeout = 35000; client.SendTimeout = 35000;
        client.Connect(IPAddress.Loopback, DefaultPort);
        var server = listener.AcceptTcpClient();
        var task = Task.Run(() => HandleClient(server));
        byte[] data = Encoding.UTF8.GetBytes(body);
        string h = "POST " + path + " HTTP/1.1\r\nHost: 127.0.0.1:" +
                   DefaultPort + "\r\nContent-Length: " + data.Length + "\r\n";
        if(sid != null) h += "X-XuperTV-Sid: " + sid + "\r\n";
        var stream = client.GetStream();
        byte[] head = Encoding.ASCII.GetBytes(h + "\r\n");
        stream.Write(head, 0, head.Length); stream.Write(data, 0, data.Length);
        return (client, task);
    }
    string Finish((TcpClient, Task) exchange) {
        using(var client = exchange.Item1)
        using(var reader = new StreamReader(client.GetStream())) {
            string response = reader.ReadToEnd();
            Check(exchange.Item2.Wait(35000), "FIXTURE: handler pendiente");
            return response;
        }
    }
    static int Status(string response) {
        var m = Regex.Match(response, @"^HTTP/1\.1 (\d{3}) ");
        Check(m.Success, "FIXTURE: respuesta HTTP ausente");
        return int.Parse(m.Groups[1].Value);
    }
    static string Body(string url, string title) =>
        JsonSerializer.Serialize(new {url, title});
    (string sid, string dir, int pid) Snapshot() {
        lock(procLock) {
            Check(activeFfmpeg != null && activeSid != null && activeDir != null,
                  "FIXTURE: no hay productor asociado");
            return (activeSid, activeDir, activeFfmpeg.Id);
        }
    }
    void Retired((string sid, string dir, int pid) old) {
        Check(SpinWait.SpinUntil(() => !Directory.Exists(old.dir), 5000),
              "CONTRACT: directorio no retirado");
        Check(SpinWait.SpinUntil(() => !Directory.Exists("/proc/" + old.pid), 5000),
              "CONTRACT: hijo no retirado");
    }
    // Extensión dirigida: transporte real extraído y oráculo léxico del arnés.
    // No se llama HandleSession ni se habilita X01. No es un codec productivo.
    static void UniqueKeys(JsonElement value) {
        if (value.ValueKind == JsonValueKind.Object) {
            var keys = new HashSet<string>(StringComparer.Ordinal);
            foreach (var p in value.EnumerateObject()) {
                if (!keys.Add(p.Name)) throw new FormatException("duplicate_key");
                UniqueKeys(p.Value);
            }
        } else if (value.ValueKind == JsonValueKind.Array) {
            foreach (var e in value.EnumerateArray()) UniqueKeys(e);
        }
    }
    static int RawStartSec(byte[] raw) {
        // Conserva el token antes de convertirlo a un entero.
        string text = new UTF8Encoding(false, true).GetString(raw);
        using var doc = JsonDocument.Parse(text);
        UniqueKeys(doc.RootElement);
        var value = doc.RootElement.GetProperty("startSec");
        if (value.ValueKind != JsonValueKind.Number) throw new FormatException("payload_types");
        string token = value.GetRawText();
        if (!Regex.IsMatch(token, @"\A(?:0|[1-9][0-9]*)\z"))
            throw new FormatException("integer_token");
        if (!int.TryParse(token, System.Globalization.NumberStyles.None,
                          System.Globalization.CultureInfo.InvariantCulture, out int result))
            throw new FormatException("integer_range");
        return result;
    }
    void RawProbe(string id, string base64, string expected) {
        byte[] raw = Convert.FromBase64String(base64);
        using var listener = new TcpListener(IPAddress.Loopback, 0);
        listener.Start();
        using var client = new TcpClient();
        client.Connect(IPAddress.Loopback, ((IPEndPoint)listener.LocalEndpoint).Port);
        using var acceptedClient = listener.AcceptTcpClient();
        acceptedClient.ReceiveTimeout = 5000;
        var sender = client.GetStream();
        byte[] head = Encoding.ASCII.GetBytes("POST /session HTTP/1.1\r\nHost: localhost\r\nContent-Length: " + raw.Length + "\r\n\r\n");
        sender.Write(head,0,head.Length); sender.Write(raw,0,raw.Length);
        Check(ReadHttpRequest(acceptedClient.GetStream(), out string method, out string path,
                             out var headers, out byte[] actual), "FIXTURE raw transport");
        Check(method == "POST" && path == "/session" && Convert.ToBase64String(actual) == base64,
              "CONTRACT raw bytes changed");
        string observed;
        try { observed = "accept:" + RawStartSec(actual); }
        catch (DecoderFallbackException) { observed = "reject:invalid_utf8"; }
        catch (FormatException e) { observed = "reject:" + e.Message; }
        Check(observed == expected, "ORACLE " + id + " expected=" + expected + " observed=" + observed);
        Pass("RAW-" + id);
    }

    void DirectRaw() {
        RawProbe("LX-01", "eyJ1cmxzIjpbImh0dHBzOi8vbWVkaWEuZXhhbXBsZS5pbnZhbGlkL2EiLCJodHRwczovL21lZGlhLmV4YW1wbGUuaW52YWxpZC9iIl0sImhlYWRlckxpc3QiOlt7IlgtQiI6IjIiLCJYLUEiOiIxIn0se31dLCJoZWFkZXJzIjp7IlgtQiI6IjIiLCJYLUEiOiIxIn0sInRpdGxlIjoiQ2Fmw6kg8J+YgFxuXHUwMDBmXCJcXC8iLCJhdWRpb0luZm8iOiJlcy1NWCIsInN0YXJ0U2VjIjowfQ==", "accept:0");
        RawProbe("LX-02", "eyJ1cmxzIjpbImh0dHBzOi8vbWVkaWEuZXhhbXBsZS5pbnZhbGlkL2EiLCJodHRwczovL21lZGlhLmV4YW1wbGUuaW52YWxpZC9iIl0sImhlYWRlckxpc3QiOlt7IlgtQiI6IjIiLCJYLUEiOiIxIn0se31dLCJoZWFkZXJzIjp7IlgtQiI6IjIiLCJYLUEiOiIxIn0sInRpdGxlIjoiQ2Fmw6kg8J+YgFxuXHUwMDBmXCJcXC8iLCJhdWRpb0luZm8iOiJlcy1NWCIsInN0YXJ0U2VjIjoxfQ==", "accept:1");
        RawProbe("LX-03", "eyJ1cmxzIjpbImh0dHBzOi8vbWVkaWEuZXhhbXBsZS5pbnZhbGlkL2EiLCJodHRwczovL21lZGlhLmV4YW1wbGUuaW52YWxpZC9iIl0sImhlYWRlckxpc3QiOlt7IlgtQiI6IjIiLCJYLUEiOiIxIn0se31dLCJoZWFkZXJzIjp7IlgtQiI6IjIiLCJYLUEiOiIxIn0sInRpdGxlIjoiQ2Fmw6kg8J+YgFxuXHUwMDBmXCJcXC8iLCJhdWRpb0luZm8iOiJlcy1NWCIsInN0YXJ0U2VjIjozfQ==", "accept:3");
        RawProbe("LX-04", "eyJ1cmxzIjpbImh0dHBzOi8vbWVkaWEuZXhhbXBsZS5pbnZhbGlkL2EiLCJodHRwczovL21lZGlhLmV4YW1wbGUuaW52YWxpZC9iIl0sImhlYWRlckxpc3QiOlt7IlgtQiI6IjIiLCJYLUEiOiIxIn0se31dLCJoZWFkZXJzIjp7IlgtQiI6IjIiLCJYLUEiOiIxIn0sInRpdGxlIjoiQ2Fmw6kg8J+YgFxuXHUwMDBmXCJcXC8iLCJhdWRpb0luZm8iOiJlcy1NWCIsInN0YXJ0U2VjIjo0fQ==", "accept:4");
        RawProbe("LX-05", "eyJ1cmxzIjpbImh0dHBzOi8vbWVkaWEuZXhhbXBsZS5pbnZhbGlkL2EiLCJodHRwczovL21lZGlhLmV4YW1wbGUuaW52YWxpZC9iIl0sImhlYWRlckxpc3QiOlt7IlgtQiI6IjIiLCJYLUEiOiIxIn0se31dLCJoZWFkZXJzIjp7IlgtQiI6IjIiLCJYLUEiOiIxIn0sInRpdGxlIjoiQ2Fmw6kg8J+YgFxuXHUwMDBmXCJcXC8iLCJhdWRpb0luZm8iOiJlcy1NWCIsInN0YXJ0U2VjIjoyMTQ3NDgzNjQ3fQ==", "accept:2147483647");
        RawProbe("LX-06", "eyJ1cmxzIjpbImh0dHBzOi8vbWVkaWEuZXhhbXBsZS5pbnZhbGlkL2EiLCJodHRwczovL21lZGlhLmV4YW1wbGUuaW52YWxpZC9iIl0sImhlYWRlckxpc3QiOlt7IlgtQiI6IjIiLCJYLUEiOiIxIn0se31dLCJoZWFkZXJzIjp7IlgtQiI6IjIiLCJYLUEiOiIxIn0sInRpdGxlIjoiQ2Fmw6kg8J+YgFxuXHUwMDBmXCJcXC8iLCJhdWRpb0luZm8iOiJlcy1NWCIsInN0YXJ0U2VjIjoyMTQ3NDgzNjQ4fQ==", "reject:integer_range");
        RawProbe("LX-07", "eyJ1cmxzIjpbImh0dHBzOi8vbWVkaWEuZXhhbXBsZS5pbnZhbGlkL2EiLCJodHRwczovL21lZGlhLmV4YW1wbGUuaW52YWxpZC9iIl0sImhlYWRlckxpc3QiOlt7IlgtQiI6IjIiLCJYLUEiOiIxIn0se31dLCJoZWFkZXJzIjp7IlgtQiI6IjIiLCJYLUEiOiIxIn0sInRpdGxlIjoiQ2Fmw6kg8J+YgFxuXHUwMDBmXCJcXC8iLCJhdWRpb0luZm8iOiJlcy1NWCIsInN0YXJ0U2VjIjoxLjB9", "reject:integer_token");
        RawProbe("LX-08", "eyJ1cmxzIjpbImh0dHBzOi8vbWVkaWEuZXhhbXBsZS5pbnZhbGlkL2EiLCJodHRwczovL21lZGlhLmV4YW1wbGUuaW52YWxpZC9iIl0sImhlYWRlckxpc3QiOlt7IlgtQiI6IjIiLCJYLUEiOiIxIn0se31dLCJoZWFkZXJzIjp7IlgtQiI6IjIiLCJYLUEiOiIxIn0sInRpdGxlIjoiQ2Fmw6kg8J+YgFxuXHUwMDBmXCJcXC8iLCJhdWRpb0luZm8iOiJlcy1NWCIsInN0YXJ0U2VjIjoxZTB9", "reject:integer_token");
        RawProbe("LX-09", "eyJ1cmxzIjpbImh0dHBzOi8vbWVkaWEuZXhhbXBsZS5pbnZhbGlkL2EiLCJodHRwczovL21lZGlhLmV4YW1wbGUuaW52YWxpZC9iIl0sImhlYWRlckxpc3QiOlt7IlgtQiI6IjIiLCJYLUEiOiIxIn0se31dLCJoZWFkZXJzIjp7IlgtQiI6IjIiLCJYLUEiOiIxIn0sInRpdGxlIjoiQ2Fmw6kg8J+YgFxuXHUwMDBmXCJcXC8iLCJhdWRpb0luZm8iOiJlcy1NWCIsInN0YXJ0U2VjIjotMH0=", "reject:integer_token");
        RawProbe("LX-10", "eyJ1cmxzIjpbImh0dHBzOi8vbWVkaWEuZXhhbXBsZS5pbnZhbGlkL2EiLCJodHRwczovL21lZGlhLmV4YW1wbGUuaW52YWxpZC9iIl0sImhlYWRlckxpc3QiOlt7IlgtQiI6IjIiLCJYLUEiOiIxIn0se31dLCJoZWFkZXJzIjp7IlgtQiI6IjIiLCJYLUEiOiIxIn0sInRpdGxlIjoiQ2Fmw6kg8J+YgFxuXHUwMDBmXCJcXC8iLCJhdWRpb0luZm8iOiJlcy1NWCIsInN0YXJ0U2VjIjotMX0=", "reject:integer_token");
        RawProbe("LX-11", "eyJ1cmxzIjpbImh0dHBzOi8vbWVkaWEuZXhhbXBsZS5pbnZhbGlkL2EiLCJodHRwczovL21lZGlhLmV4YW1wbGUuaW52YWxpZC9iIl0sImhlYWRlckxpc3QiOlt7IlgtQiI6IjIiLCJYLUEiOiIxIn0se31dLCJoZWFkZXJzIjp7IlgtQiI6IjIiLCJYLUEiOiIxIn0sInRpdGxlIjoiQ2Fmw6kg8J+YgFxuXHUwMDBmXCJcXC8iLCJhdWRpb0luZm8iOiJlcy1NWCIsInN0YXJ0U2VjIjoxLjV9", "reject:integer_token");
        RawProbe("LX-12", "eyJ1cmxzIjpbImh0dHBzOi8vbWVkaWEuZXhhbXBsZS5pbnZhbGlkL2EiLCJodHRwczovL21lZGlhLmV4YW1wbGUuaW52YWxpZC9iIl0sImhlYWRlckxpc3QiOlt7IlgtQiI6IjIiLCJYLUEiOiIxIn0se31dLCJoZWFkZXJzIjp7IlgtQiI6IjIiLCJYLUEiOiIxIn0sInRpdGxlIjoiQ2Fmw6kg8J+YgFxuXHUwMDBmXCJcXC8iLCJhdWRpb0luZm8iOiJlcy1NWCIsInN0YXJ0U2VjIjp0cnVlfQ==", "reject:payload_types");
        RawProbe("LX-13", "eyJ1cmxzIjpbImh0dHBzOi8vbWVkaWEuZXhhbXBsZS5pbnZhbGlkL2EiLCJodHRwczovL21lZGlhLmV4YW1wbGUuaW52YWxpZC9iIl0sImhlYWRlckxpc3QiOlt7IlgtQiI6IjIiLCJYLUEiOiIxIn0se31dLCJoZWFkZXJzIjp7IlgtQiI6IjIiLCJYLUEiOiIxIn0sInRpdGxlIjoi/2Fmw6kg8J+YgFxuXHUwMDBmXCJcXC8iLCJhdWRpb0luZm8iOiJlcy1NWCIsInN0YXJ0U2VjIjowfQ==", "reject:invalid_utf8");
        RawProbe("DUP-STARTSEC", "eyJ1cmxzIjpbImh0dHBzOi8vbWVkaWEuZXhhbXBsZS5pbnZhbGlkL2EiLCJodHRwczovL21lZGlhLmV4YW1wbGUuaW52YWxpZC9iIl0sImhlYWRlckxpc3QiOlt7IlgtQiI6IjIiLCJYLUEiOiIxIn0se31dLCJoZWFkZXJzIjp7IlgtQiI6IjIiLCJYLUEiOiIxIn0sInRpdGxlIjoiQ2Fmw6kg8J+YgFxuXHUwMDBmXCJcXC8iLCJhdWRpb0luZm8iOiJlcy1NWCIsInN0YXJ0U2VjIjowLCJzdGFydFNlYyI6MX0=", "reject:duplicate_key");
    }
    void DirectAudio(string fixture, string audioFixture) {
        var d = ToStrDict(new Dictionary<string, object>{{"a", 5}, {"b", null}});
        Check(d.Count == 1 && d["a"] == "5" && ToStrDict(null).Count == 0,
              "CONTRACT: ToStrDict");
        Pass("BR-DICT");
        var a = new AudioTrack { Tag = "es-MX", Title = "Latino", Index = 0 };
        ClassifyAudioTrack(a, "");
        Check(a.Language == "spa" && a.Priority == 0, "CONTRACT: audio latino");
        var b = new AudioTrack { Tag = "es-ES", Title = "Castellano", Index = 1 };
        ClassifyAudioTrack(b, "");
        Check(b.Language == "spa" && b.Priority == 2, "CONTRACT: audio España");
        var c = new AudioTrack { Tag = "und", Title = "English", Index = 2 };
        ClassifyAudioTrack(c, "");
        Check(c.Language == "eng" && c.Priority == 3, "CONTRACT: audio inglés");
        string report = "Stream #0:1(por): Audio: aac\n" +
                        "Stream #0:2(eng): Audio: aac\n" +
                        "Stream #0:3(spa): Audio: aac\n  title : Latino\n" +
                        "Stream #0:4(und): Audio: aac\n" +
                        "Stream #0:5(spa): Audio: aac\n" +
                        "Stream #0:6(fra): Audio: aac\n";
        string map = AudioMap(report, "");
        var matches = Regex.Matches(map, @"-map 0:a:(\d+)\?");
        var order = new List<string>();
        foreach(Match m in matches) order.Add(m.Groups[1].Value);
        Check(String.Join(",", order) == "2,4,1,3,5,0", "CONTRACT: AudioMap orden");
        Pass("BR-AUDIO");
        long owner = KillActiveStream();
        string actual = ProbeAudioTracks(audioFixture, new Dictionary<string,string>(), "", owner, Stopwatch.StartNew());
        var actualOrder = new List<string>();
        foreach(Match m in Regex.Matches(actual, @"-map 0:a:(\d+)\?"))
            actualOrder.Add(m.Groups[1].Value);
        Check(String.Join(",", actualOrder) == "2,4,1,3,5,0", "CONTRACT_OR_FIXTURE: ProbeAudioTracks seis pistas: " + actual);
        Check(ProbeAudioTracks(fixture, new Dictionary<string,string>(), "", owner-1, Stopwatch.StartNew()) == "-map 0:a?", "CONTRACT: fencing sondeo");
        Pass("BR-PROBE");
    }
    void Run(string fixture, string audioFixture) {
        using var listener = new TcpListener(IPAddress.Loopback, 0);
        listener.Start(); DefaultPort = ((IPEndPoint)listener.LocalEndpoint).Port;
        Task lostTask = null, oldTask = null;
        TcpClient oldClient = null;
        try {
            DirectRaw();
            DirectAudio(fixture, audioFixture);
            // La respuesta perdida no constituye una orden de cancelación.
            var lost = Begin(listener, "/session", Body(fixture, "loss"));
            lostTask = lost.Item2;
            Check(accepted.Wait(30000), "FIXTURE: barrera de respuesta");
            var first = Snapshot();
            lost.Item1.LingerState = new LingerOption(true, 0);
            lost.Item1.Dispose(); release.Set();
            Check(lostTask.Wait(35000), "FIXTURE: handler perdido");
            Console.WriteLine("OBS BR-LOSS owner_preserved=" + (Snapshot().sid == first.sid));
            // La ruta propuesta aún no pertenece al protocolo vigente.
            int unsupported = Status(Finish(Begin(listener, "/cancel", "{}")));
            Check(unsupported == 404 && Snapshot().sid == first.sid,
                  "CONTRACT: capacidad no aprobada alteró productor");
            Pass("BR-CANCEL-ABSENT");
            Check(Status(Finish(Begin(listener, "/stop", "", "not-current"))) == 409,
                  "CONTRACT: SID ajeno no rechazado");
            Check(Snapshot().sid == first.sid, "CONTRACT: SID ajeno retiró productor");
            Check(Status(Finish(Begin(listener, "/stop", "", first.sid))) == 200,
                  "CONTRACT: parada SID actual");
            Retired(first); Pass("BR-SID");
            // Admisión retrasada: se caracteriza el orden actual, no un fallo
            // del nuevo contrato (no existe aún fence autorizado en el wire).
            var old = Begin(listener, "/session", Body(fixture, "predecessor"));
            oldClient = old.Item1; oldTask = old.Item2;
            Check(admission.Wait(30000), "FIXTURE: barrera admisión");
            Check(Status(Finish(Begin(listener, "/session", Body(fixture,"successor")))) == 200,
                  "FIXTURE: sucesor no publicado");
            var successor = Snapshot(); long successorEpoch; lock(procLock) successorEpoch = sessionEpoch; admit.Set();
            int delayed = Status(Finish(old)); oldClient = null;
            var current = Snapshot(); long currentEpoch; lock(procLock) currentEpoch = sessionEpoch;
            Console.WriteLine("OBS BR-OLD-ACCEPT status=" + delayed +
                              " successor_preserved=" + (current.sid == successor.sid));
            if(current.sid != successor.sid) Retired(successor);
            Check(Status(Finish(Begin(listener,"/stop","",current.sid))) == 200,
                  "CONTRACT: parada final");
            Retired(current);
            Check(delayed == 409 && current.sid == successor.sid && current.dir == successor.dir &&
                  current.pid == successor.pid && currentEpoch == successorEpoch,
                  "CONTRACT F04: predecesor alteró sucesor o época");
            Pass("BR-F04");
            // Una cancelación explícita del productor vigente invalida la admisión retenida.
            admission.Reset(); admit.Reset();
            Check(Status(Finish(Begin(listener, "/session", Body(fixture,"base")))) == 200,
                  "FIXTURE: productor base");
            var baseOwner = Snapshot();
            var pending = Begin(listener, "/session", Body(fixture,"predecessor"));
            oldClient = pending.Item1; oldTask = pending.Item2;
            Check(admission.Wait(30000), "FIXTURE: barrera después de base");
            Check(Status(Finish(Begin(listener,"/stop","",baseOwner.sid))) == 200,
                  "CONTRACT: cancelación de propietario base");
            Retired(baseOwner);
            long stoppedEpoch; lock(procLock) stoppedEpoch = sessionEpoch;
            admit.Set(); int stoppedStatus = Status(Finish(pending)); oldClient = null;
            lock(procLock) Check(stoppedStatus == 409 && activeSid == null && activeDir == null &&
                activeFfmpeg == null && sessionEpoch == stoppedEpoch,
                "CONTRACT: admisión retenida revivió productor cancelado");
            Pass("BR-F04-STOP");
        } finally {
            admit.Set(); release.Set(); oldClient?.Dispose();
            if(lostTask != null) lostTask.Wait(35000);
            if(oldTask != null) oldTask.Wait(35000);
            KillActiveStream(); listener.Stop();
        }
    }
    static void Main(string[] args) {
        fixtureRoot = args[1]; new LocalBridge().Run(args[0], args[2]);
    }
}
