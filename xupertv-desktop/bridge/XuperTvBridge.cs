using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Net;
using System.Net.NetworkInformation;
using System.Net.Sockets;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;
using System.Web.Script.Serialization;
using System.Windows.Forms;

namespace XuperTvBridge
{
    internal static class Program
    {
        [STAThread]
        private static void Main()
        {
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            Application.Run(new BridgeForm());
        }
    }

    public partial class BridgeForm : Form
    {
        private const int DefaultPort = 8787;

        private Label lblStatus;
        private Label lblIpPort;
        private Label lblEncoder;
        private Label lblStream;
        private Button btnToggle;
        private Button btnFirewall;
        private Button btnStopStream;
        private TextBox txtLog;

        private string ffmpegPath = null;
        private string encoderName = "libx264";
        private string localIp = "127.0.0.1";

        private readonly object procLock = new object();
        private Process activeFfmpeg = null;
        private string activeSid = null;
        private string activeDir = null;
        private string activeTitle = "";
        private long sessionEpoch;
        private volatile bool activeExited = false;
        private int activeExitCode = 0;

        private static readonly Color BgDark = Color.FromArgb(8, 14, 30);
        private static readonly Color CardBg = Color.FromArgb(15, 25, 48);
        private static readonly Color InputBg = Color.FromArgb(22, 36, 68);
        private static readonly Color AccentBlue = Color.FromArgb(14, 165, 233);
        private static readonly Color SuccessGreen = Color.FromArgb(52, 211, 153);
        private static readonly Color WarnGold = Color.FromArgb(255, 200, 61);
        private static readonly Color ErrorRed = Color.FromArgb(255, 90, 110);
        private static readonly Color TextLight = Color.FromArgb(248, 250, 252);
        private static readonly Color TextMuted = Color.FromArgb(148, 163, 184);

        public BridgeForm()
        {
            InitializeUi();
            this.Load += (s, e) => BeginSetup();
            this.FormClosing += (s, e) => ShutdownAll();
        }

        private void InitializeUi()
        {
            this.Text = "XuperTV Bridge · Puente PC (HEVC → H.264) · versión " + typeof(BridgeForm).Assembly.GetName().Version;
            this.Size = new Size(640, 520);
            this.StartPosition = FormStartPosition.CenterScreen;
            this.BackColor = BgDark;
            this.ForeColor = TextLight;
            this.Font = new Font("Segoe UI", 9.5f);
            this.FormBorderStyle = FormBorderStyle.FixedSingle;
            this.MaximizeBox = false;

            Panel header = new Panel { Dock = DockStyle.Top, Height = 72, BackColor = Color.FromArgb(6, 11, 24) };
            header.Controls.Add(new Panel { Dock = DockStyle.Bottom, Height = 2, BackColor = AccentBlue });
            header.Controls.Add(new Label
            {
                Text = "XuperTV Bridge · Puente PC para películas y series HEVC",
                Font = new Font("Segoe UI", 13.5f, FontStyle.Bold),
                ForeColor = TextLight,
                Location = new Point(20, 11),
                AutoSize = true
            });
            header.Controls.Add(new Label
            {
                Text = "Convierte H.265 a H.264 al vuelo para tu Roku · Crédito histórico: wastrike",
                Font = new Font("Segoe UI", 9.2f),
                ForeColor = AccentBlue,
                Location = new Point(22, 40),
                AutoSize = true
            });
            this.Controls.Add(header);

            Panel card = new Panel { Location = new Point(20, 88), Size = new Size(584, 152), BackColor = CardBg };
            lblStatus = new Label
            {
                Text = "Iniciando puente...",
                Font = new Font("Segoe UI", 11f, FontStyle.Bold),
                ForeColor = WarnGold,
                Location = new Point(16, 14),
                Size = new Size(550, 26)
            };
            lblIpPort = new Label
            {
                Text = "Dirección para el Roku: detectando...",
                ForeColor = TextLight,
                Location = new Point(16, 46),
                Size = new Size(550, 22)
            };
            lblEncoder = new Label
            {
                Text = "Codificador FFmpeg: detectando...",
                ForeColor = TextMuted,
                Location = new Point(16, 72),
                Size = new Size(550, 22)
            };
            lblStream = new Label
            {
                Text = "Transmisión activa: en espera de conexión desde el Roku",
                ForeColor = TextMuted,
                Location = new Point(16, 98),
                Size = new Size(550, 22)
            };
            card.Controls.Add(lblStatus);
            card.Controls.Add(lblIpPort);
            card.Controls.Add(lblEncoder);
            card.Controls.Add(lblStream);
            this.Controls.Add(card);

            btnToggle = MakeBtn("Detener Puente", 20, 252, 165, 36, AccentBlue);
            btnToggle.Click += (s, e) => { if (running) StopServer(); else StartServer(); };
            this.Controls.Add(btnToggle);

            btnStopStream = MakeBtn("Cortar video actual", 196, 252, 165, 36, InputBg);
            btnStopStream.Click += (s, e) => { KillActiveStream(); SetStreamLabel("Transmisión activa: detenida"); };
            this.Controls.Add(btnStopStream);

            btnFirewall = MakeBtn("Abrir puerto 8787 (Firewall)", 372, 252, 232, 36, InputBg);
            btnFirewall.Click += BtnFirewall_Click;
            this.Controls.Add(btnFirewall);

            txtLog = new TextBox
            {
                Location = new Point(20, 300),
                Size = new Size(584, 166),
                Multiline = true,
                ReadOnly = true,
                ScrollBars = ScrollBars.Vertical,
                BackColor = Color.FromArgb(6, 10, 20),
                ForeColor = Color.FromArgb(203, 213, 225),
                BorderStyle = BorderStyle.FixedSingle,
                Font = new Font("Consolas", 8.8f)
            };
            this.Controls.Add(txtLog);
        }

        private Button MakeBtn(string text, int x, int y, int w, int h, Color bg)
        {
            Button b = new Button
            {
                Text = text,
                Location = new Point(x, y),
                Size = new Size(w, h),
                FlatStyle = FlatStyle.Flat,
                BackColor = bg,
                ForeColor = TextLight,
                Font = new Font("Segoe UI", 9.3f, FontStyle.Bold),
                Cursor = Cursors.Hand
            };
            b.FlatAppearance.BorderSize = 0;
            return b;
        }

        private void BeginSetup()
        {
            ThreadPool.QueueUserWorkItem(_ =>
            {
                localIp = DetectLanIp();
                ffmpegPath = FindFfmpeg();
                if (!string.IsNullOrEmpty(ffmpegPath))
                {
                    encoderName = DetectEncoder(ffmpegPath);
                }
                // El arranque no posee los directorios de otras sesiones o instancias.
                BeginInvoke(new Action(() =>
                {
                    lblIpPort.Text = string.Format("Dirección para el Roku:  {0}:{1}", localIp, DefaultPort);
                    if (string.IsNullOrEmpty(ffmpegPath))
                    {
                        lblStatus.Text = "No se encontró ffmpeg.exe";
                        lblStatus.ForeColor = ErrorRed;
                        lblEncoder.Text = "Instala FFmpeg o coloca ffmpeg.exe junto a este programa.";
                        Log("ERROR: ffmpeg.exe no encontrado.");
                        return;
                    }
                    lblEncoder.Text = string.Format("Codificador activo: {0}  ({1})", encoderName, Path.GetFileName(ffmpegPath));
                    lblEncoder.ForeColor = encoderName == "h264_qsv" ? SuccessGreen : TextMuted;
                    StartServer();
                }));
            });
        }

        private void StartServer()
        {
            if (running) return;
            try
            {
                StartTcpListener();
                lblStatus.Text = string.Format("✓ Puente activo en {0}:{1} — Deja esta ventana abierta", localIp, DefaultPort);
                lblStatus.ForeColor = SuccessGreen;
                btnToggle.Text = "Detener Puente";
                btnToggle.BackColor = Color.FromArgb(185, 28, 48);
                Log(string.Format("Servidor listo en http://{0}:{1}/ping (codec: {2})", localIp, DefaultPort, encoderName));
            }
            catch (Exception ex)
            {
                bool listenerStarted = running;
                if (listenerStarted) ShutdownAll();
                lblStatus.Text = listenerStarted
                    ? "No se pudo completar el inicio del Puente"
                    : "No se pudo abrir el puerto " + DefaultPort;
                lblStatus.ForeColor = ErrorRed;
                btnToggle.Text = "Iniciar Puente";
                btnToggle.BackColor = AccentBlue;
                Log("Error iniciando puerto " + DefaultPort + ": " + ex.Message);
            }
        }

        private void StopServer()
        {
            StopTcpListener();
            KillActiveStream();
            PresentStoppedServer();
        }

        private void ShutdownAll()
        {
            StopTcpListener();
            KillActiveStream();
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
                        else if (e.Data.Length > 65536 - report.Length - Environment.NewLine.Length) overflow = true;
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
                    bool waitForExit = false;
                    try
                    {
                        waitForExit = !probe.HasExited;
                        if (waitForExit) probe.Kill();
                    }
                    catch (System.ComponentModel.Win32Exception) { }
                    catch (InvalidOperationException) { }
                    if (waitForExit)
                    {
                        try { probe.WaitForExit(250); }
                        catch (System.ComponentModel.Win32Exception) { }
                        catch (InvalidOperationException) { }
                    }
                }
            }
            return fallback;
        }

        private void HandleClient(TcpClient client)
        {
            try
            {
                using (client)
                {
                    client.ReceiveTimeout = 10000;
                    client.SendTimeout = 15000;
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
                            string json = new JavaScriptSerializer().Serialize(
                                BuildPingStatus(encoderName, localIp, DefaultPort));
                            SendJson(ns, 200, json);
                            return;
                        }

                        if (method == "POST" && path == "/stop")
                        {
                            string expectedSid;
                            hdrs.TryGetValue("X-XuperTV-Sid", out expectedSid);
                            long stoppedEpoch = KillActiveStream(null, expectedSid);
                            if (stoppedEpoch < 0)
                            {
                                SendJson(ns, 409, "{\"ok\":false,\"error\":\"session_expired\"}");
                                return;
                            }
                            PresentIdleAfterStop(stoppedEpoch);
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

                        if (method == "HEAD")
                            SendBytes(ns, 404, "text/plain", Encoding.UTF8.GetBytes("Not Found"), omitBody: true);
                        else
                            SendText(ns, 404, "text/plain", "Not Found");
                    }
                }
            }
            catch { }
        }

        private static object BuildPingStatus(string encoder, string ip, int port)
        {
            return new { ok = true, name = "XuperTV-Puente-PC", encoder, ip, port };
        }

        // Permite controlar las fronteras de proceso y presentación sin sustituir
        // la admisión, el propietario ni el orden de los efectos del coordinador.
        internal sealed class SessionOperations
        {
            internal Func<string, Dictionary<string, string>, string, long, Stopwatch, string> Probe;
            internal Func<string, string, string, string, Dictionary<string, string>, string, int, long, Stopwatch, string, bool> Launch;
            internal Func<string> TempRoot;
            internal Action<string> Log;
            internal Action<string> Label;
            internal Func<Stopwatch, long> ResponseElapsedMilliseconds;
        }

        private void HandleSession(Stream ns, string rawJson, string reqHost,
            SessionOperations operations = null)
        {
            if (operations == null)
                operations = new SessionOperations
                {
                    Probe = ProbeAudioTracks, Launch = LaunchTranscode,
                    TempRoot = GetBridgeTempRoot, Log = Log, Label = SetStreamLabel
                };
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
            long owner = KillActiveStream(null, null, admissionEpoch);
            if (owner < 0 || !CanStart(owner, budget))
            {
                SendJson(ns, 409, "{\"ok\":false,\"error\":\"session_expired\"}");
                return;
            }
            operations.Log(string.Format("Solicitud Roku ({0} fuentes)", urls.Count));
            operations.Label(string.Format("Transmisión activa: preparando {0}...", title));
            string[] encodersToTry = encoderName == "libx264" ? new[] { "libx264" } : new[] { encoderName, "libx264" };
            int maxUrls = Math.Min(urls.Count, 3);

            for (int ui = 0; ui < maxUrls; ui++)
            {
                if (!CanStart(owner, budget)) break;
                string srcUrl = urls[ui];
                Dictionary<string, string> hdrs = (ui < headerList.Count && headerList[ui].Count > 0) ? headerList[ui] : defaultHeaders;

                string audioMap = operations.Probe(srcUrl, hdrs, audioHints, owner, budget);
                foreach (string enc in encodersToTry)
                {
                    if (!CanStart(owner, budget)) break;
                    string sid = Guid.NewGuid().ToString("N").Substring(0, 12);
                    string dir = Path.Combine(operations.TempRoot(), NextSessionWorkspaceName());
                    if (!CanStart(owner, budget)) break;

                    if (StartSessionProducer(() => operations.Launch(sid, dir, title, srcUrl, hdrs, enc, startSec, owner, budget, audioMap), owner, sid) && CanStart(owner, budget))
                    {
                        string hostHeader = !string.IsNullOrWhiteSpace(reqHost) ? reqHost : (localIp + ":" + DefaultPort);
                        string playUrl = "http://" + hostHeader + "/hls/" + sid + "/index.m3u8";
                        bool sent = false;
                        try
                        {
                            operations.Log(string.Format("Listo [{0}]", enc));
                            operations.Label(string.Format("Transmitiendo ({0}): {1}", enc, title));
                            string okJson = ser.Serialize(new { ok = true, sid = sid, playUrl = playUrl, encoder = enc });
                            // La presentación y la serialización pueden ceder el propietario.
                            Func<bool> current = () =>
                            {
                                long? observed = operations.ResponseElapsedMilliseconds == null
                                    ? (long?)null : operations.ResponseElapsedMilliseconds(budget);
                                lock (procLock)
                                {
                                    return CanSendSessionResponse(running, sessionEpoch,
                                        owner, activeSid, sid, observed ?? budget.ElapsedMilliseconds);
                                }
                            };
                            // No bloquear la sustitución de sesión durante I/O de transporte.
                            sent = SendJson(ns, 200, okJson, current);
                        }
                        finally
                        {
                            if (!sent) KillActiveStream(owner, sid);
                        }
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
            operations.Label("Transmisión activa: error al iniciar fuente");
            SendJson(ns, 502, "{\"ok\":false,\"error\":\"transcode_fallo\"}", () =>
            {
                lock (procLock)
                {
                    return IsCurrentOwner(running, sessionEpoch, owner);
                }
            });
        }

        private bool CanStart(long owner, Stopwatch budget)
        {
            lock (procLock)
            {
                return IsCurrentOwner(running, sessionEpoch, owner) &&
                    IsSessionBudgetAvailable(budget.ElapsedMilliseconds);
            }
        }

        // Predicados sin transporte: se invocan bajo el bloqueo existente.
        private bool LaunchTranscode(string sid, string dir, string title, string srcUrl, Dictionary<string, string> hdrs, string enc, int startSec, long owner, Stopwatch budget, string audioMap)
        {
            string args = BuildTranscodeArguments(dir, srcUrl, hdrs, enc, startSec, audioMap);
            string m3u8Path = Path.Combine(dir, "index.m3u8");
            ProcessStartInfo psi = BuildTranscodeStartInfo(ffmpegPath, args);

            Process proc = new Process { StartInfo = psi, EnableRaisingEvents = true };
            proc.ErrorDataReceived += (s, ev) => ObserveTranscodeDiagnostic(proc, ev.Data);
            proc.Exited += (s, ev) => ObserveTranscodeExit(proc);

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

            string firstSegPath = Path.Combine(dir, BridgeHlsReadiness.FirstSegmentName);
            long deadline = budget.ElapsedMilliseconds + 14000;
            while (budget.ElapsedMilliseconds < deadline && CanStart(owner, budget))
            {
                if (File.Exists(m3u8Path) && File.Exists(firstSegPath))
                {
                    string txt = ReadSharedText(m3u8Path);
                    long segLen = 0;
                    try { segLen = new FileInfo(firstSegPath).Length; } catch { }
                    if (IsHlsReady(txt, segLen))
                    {
                        return true;
                    }
                }
                int exitCode;
                if (TryReadOwnedProducerExit(proc, owner, out exitCode))
                {
                    Log(string.Format("ffmpeg salió prematuramente (code={0}, enc={1})", exitCode, enc));
                    return false;
                }
                Thread.Sleep(120);
            }

            lock (procLock)
            {
                if (!IsCurrentOwner(running, sessionEpoch, owner)) return false;
            }
            Log(string.Format("Timeout esperando primer segmento ({0})", enc));
            return false;
        }

        private static bool IsHlsReady(string playlist, long segmentLength)
        {
            return BridgeHlsReadiness.IsReady(playlist, segmentLength);
        }

        private static bool IsHlsSessionCurrent(string currentSid, string currentDir,
            string requestedSid, string requestedDir)
        {
            return currentSid == requestedSid && currentDir == requestedDir;
        }

        private void HandleHlsFile(Stream ns, string path,
            Func<string, byte[]> readBytes = null, Func<string, string> readText = null)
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
            bool playlist = file.EndsWith(".m3u8", StringComparison.OrdinalIgnoreCase);
            if (!playlist && !file.EndsWith(".ts", StringComparison.OrdinalIgnoreCase))
            {
                SendText(ns, 404, "text/plain", "File not found");
                return;
            }

            string dirNow;
            long owner;
            lock (procLock)
            {
                owner = sessionEpoch;
                dirNow = running && activeSid == sid ? activeDir : null;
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
                    if (!IsCurrentOwner(running, sessionEpoch, owner) ||
                        !IsHlsSessionCurrent(activeSid, activeDir, sid, dirNow)) break;
                }
                Thread.Sleep(40);
            }
            bool expired;
            lock (procLock)
            {
                expired = !IsCurrentOwner(running, sessionEpoch, owner) ||
                    !IsHlsSessionCurrent(activeSid, activeDir, sid, dirNow);
            }
            if (expired || !File.Exists(full))
            {
                SendText(ns, 404, "text/plain", "File not found");
                return;
            }

            string body = "";
            byte[] data = null;
            if (playlist)
            {
                for (int k = 0; k < 8; k++)
                {
                    if (!IsCurrentHlsOwner(owner, sid, dirNow)) break;
                    if (readText == null)
                    {
                        body = ReadSharedText(full);
                    }
                    else
                    {
                        body = readText(full);
                    }
                    if (!string.IsNullOrEmpty(body)) break;
                    Thread.Sleep(30);
                }
            }
            else
            {
                data = readBytes == null
                    ? ReadSharedBytes(full, () => IsCurrentHlsOwner(owner, sid, dirNow))
                    : readBytes(full);
            }

            // A replacement may have completed during disk I/O. Never hold
            // procLock across a network write to a potentially slow client.
            lock (procLock)
            {
                expired = !IsCurrentOwner(running, sessionEpoch, owner) ||
                    !IsHlsSessionCurrent(activeSid, activeDir, sid, dirNow);
            }
            if (expired)
            {
                SendText(ns, 404, "text/plain", "Session expired");
            }
            else if (playlist && !string.IsNullOrEmpty(body))
            {
                SendText(ns, 200, "application/vnd.apple.mpegurl", body, "Cache-Control: no-cache\r\n",
                    () => IsCurrentHlsOwner(owner, sid, dirNow));
            }
            else if (!playlist && data != null && data.Length > 0)
            {
                SendBytes(ns, 200, "video/mp2t", data, "Cache-Control: public, max-age=3600\r\n",
                    () => IsCurrentHlsOwner(owner, sid, dirNow));
            }
            else
            {
                SendText(ns, 503, "text/plain", playlist ? "Playlist busy" : "Segment busy");
            }
        }

        private bool IsCurrentHlsOwner(long owner, string sid, string directory)
        {
            lock (procLock)
            {
                return IsCurrentOwner(running, sessionEpoch, owner) &&
                    IsHlsSessionCurrent(activeSid, activeDir, sid, directory);
            }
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

        private void BtnFirewall_Click(object sender, EventArgs e)
        {
            try
            {
                ProcessStartInfo psi = new ProcessStartInfo
                {
                    FileName = "netsh",
                    Arguments = string.Format("advfirewall firewall add rule name=\"XuperTV Puente PC {0}\" dir=in action=allow protocol=TCP localport={0}", DefaultPort),
                    Verb = "runas",
                    UseShellExecute = true,
                    WindowStyle = ProcessWindowStyle.Hidden
                };
                Process p = Process.Start(psi);
                if (p != null) p.WaitForExit();
                Log("Regla de Firewall añadida para TCP " + DefaultPort);
                MessageBox.Show("Puerto " + DefaultPort + " habilitado en el Firewall de Windows.", "Firewall listo", MessageBoxButtons.OK, MessageBoxIcon.Information);
            }
            catch (Exception ex)
            {
                Log("Firewall cancelado o falló: " + ex.Message);
            }
        }

        private static string DetectLanIp()
        {
            try
            {
                foreach (NetworkInterface ni in NetworkInterface.GetAllNetworkInterfaces())
                {
                    if (ni.OperationalStatus != OperationalStatus.Up) continue;
                    if (ni.NetworkInterfaceType == NetworkInterfaceType.Loopback) continue;
                    if (ni.Description.IndexOf("Virtual", StringComparison.OrdinalIgnoreCase) >= 0) continue;
                    foreach (UnicastIPAddressInformation ua in ni.GetIPProperties().UnicastAddresses)
                    {
                        if (ua.Address.AddressFamily == AddressFamily.InterNetwork)
                        {
                            string ip = ua.Address.ToString();
                            if (ip.StartsWith("192.168.") || ip.StartsWith("10.") || ip.StartsWith("172."))
                                return ip;
                        }
                    }
                }
            }
            catch { }
            return "127.0.0.1";
        }

        private static string DetectEncoder(string exe)
        {
            foreach (string cand in new[] { "h264_qsv", "h264_nvenc", "h264_amf" })
            {
                try
                {
                    ProcessStartInfo psi = new ProcessStartInfo
                    {
                        FileName = exe,
                        Arguments = "-hide_banner -y -f lavfi -i color=c=black:s=128x72:r=24:d=0.2 -c:v " + cand + " -f null -",
                        UseShellExecute = false,
                        RedirectStandardError = true,
                        CreateNoWindow = true
                    };
                    using (Process p = Process.Start(psi))
                    {
                        try
                        {
                            // Drain diagnostics while the probe runs so a full pipe cannot stall it.
                            p.BeginErrorReadLine();
                            if (p.WaitForExit(3500) && p.ExitCode == 0) return cand;
                        }
                        finally
                        {
                            if (!p.HasExited)
                            {
                                try { p.Kill(); }
                                finally { p.WaitForExit(500); }
                            }
                        }
                    }
                }
                catch { }
            }
            return "libx264";
        }

    }
}
