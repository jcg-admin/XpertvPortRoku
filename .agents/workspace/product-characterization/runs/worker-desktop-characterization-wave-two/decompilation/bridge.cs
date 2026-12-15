using System;
using System.Collections;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Net;
using System.Net.NetworkInformation;
using System.Net.Sockets;
using System.Reflection;
using System.Runtime.CompilerServices;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;
using System.Web.Script.Serialization;
using System.Windows.Forms;

[assembly: CompilationRelaxations(8)]
[assembly: RuntimeCompatibility(WrapNonExceptionThrows = true)]
[assembly: AssemblyVersion("0.0.0.0")]
namespace XuperTvBridge;

internal static class Program
{
	[STAThread]
	private static void Main()
	{
		Application.EnableVisualStyles();
		Application.SetCompatibleTextRenderingDefault(defaultValue: false);
		Application.Run(new BridgeForm());
	}
}
public class BridgeForm : Form
{
	private class AudioTrackInfo
	{
		public int SrcAudioIndex;

		public string IsoLang;

		public string DisplayName;

		public int Priority;
	}

	private const int DefaultPort = 8787;

	private Label lblStatus;

	private Label lblIpPort;

	private Label lblEncoder;

	private Label lblStream;

	private Button btnToggle;

	private Button btnFirewall;

	private Button btnStopStream;

	private TextBox txtLog;

	private TcpListener listener;

	private volatile bool running;

	private Thread acceptThread;

	private string ffmpegPath;

	private string encoderName = "libx264";

	private string localIp = "127.0.0.1";

	private readonly object procLock = new object();

	private Process activeFfmpeg;

	private string activeSid;

	private string activeDir;

	private string activeTitle = "";

	private volatile bool activeExited;

	private int activeExitCode;

	private Dictionary<string, string> activeAudioNames = new Dictionary<string, string>();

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
		EventHandler value = delegate
		{
			BeginSetup();
		};
		base.Load += value;
		base.FormClosing += delegate
		{
			ShutdownAll();
		};
	}

	private void InitializeUi()
	{
		Text = "XuperTV · Puente PC (HEVC → H.264) · v49 Edición Manguangua";
		base.Size = new Size(640, 520);
		base.StartPosition = FormStartPosition.CenterScreen;
		BackColor = BgDark;
		ForeColor = TextLight;
		Font = new Font("Segoe UI", 9.5f);
		base.FormBorderStyle = FormBorderStyle.FixedSingle;
		base.MaximizeBox = false;
		Panel panel = new Panel();
		panel.Dock = DockStyle.Top;
		panel.Height = 72;
		panel.BackColor = Color.FromArgb(6, 11, 24);
		Panel panel2 = panel;
		panel2.Controls.Add(new Panel
		{
			Dock = DockStyle.Bottom,
			Height = 2,
			BackColor = AccentBlue
		});
		panel2.Controls.Add(new Label
		{
			Text = "XuperTV  ·  Puente PC para Películas y Series HEVC",
			Font = new Font("Segoe UI", 13.5f, FontStyle.Bold),
			ForeColor = TextLight,
			Location = new Point(20, 11),
			AutoSize = true
		});
		panel2.Controls.Add(new Label
		{
			Text = "Edición Manguangua (by wastrike)  ·  Convierte H.265 a H.264 al vuelo para tu Roku",
			Font = new Font("Segoe UI", 9.2f),
			ForeColor = AccentBlue,
			Location = new Point(22, 40),
			AutoSize = true
		});
		base.Controls.Add(panel2);
		Panel panel3 = new Panel();
		panel3.Location = new Point(20, 88);
		panel3.Size = new Size(584, 152);
		panel3.BackColor = CardBg;
		Panel panel4 = panel3;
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
		panel4.Controls.Add(lblStatus);
		panel4.Controls.Add(lblIpPort);
		panel4.Controls.Add(lblEncoder);
		panel4.Controls.Add(lblStream);
		base.Controls.Add(panel4);
		btnToggle = MakeBtn("Detener Puente", 20, 252, 165, 36, AccentBlue);
		btnToggle.Click += delegate
		{
			if (running)
			{
				StopServer();
			}
			else
			{
				StartServer();
			}
		};
		base.Controls.Add(btnToggle);
		btnStopStream = MakeBtn("Cortar video actual", 196, 252, 165, 36, InputBg);
		btnStopStream.Click += delegate
		{
			KillActiveStream();
			SetStreamLabel("Transmisión activa: detenida");
		};
		base.Controls.Add(btnStopStream);
		btnFirewall = MakeBtn("Abrir puerto 8787 (Firewall)", 372, 252, 232, 36, InputBg);
		btnFirewall.Click += BtnFirewall_Click;
		base.Controls.Add(btnFirewall);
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
		base.Controls.Add(txtLog);
	}

	private Button MakeBtn(string text, int x, int y, int w, int h, Color bg)
	{
		Button button = new Button();
		button.Text = text;
		button.Location = new Point(x, y);
		button.Size = new Size(w, h);
		button.FlatStyle = FlatStyle.Flat;
		button.BackColor = bg;
		button.ForeColor = TextLight;
		button.Font = new Font("Segoe UI", 9.3f, FontStyle.Bold);
		button.Cursor = Cursors.Hand;
		Button button2 = button;
		button2.FlatAppearance.BorderSize = 0;
		return button2;
	}

	private void BeginSetup()
	{
		ThreadPool.QueueUserWorkItem(delegate
		{
			localIp = DetectLanIp();
			ffmpegPath = FindFfmpeg();
			if (!string.IsNullOrEmpty(ffmpegPath))
			{
				encoderName = DetectEncoder(ffmpegPath);
			}
			CleanupOldTempDirs();
			BeginInvoke((Action)delegate
			{
				lblIpPort.Text = $"Dirección para el Roku:  {localIp}:{8787}";
				if (string.IsNullOrEmpty(ffmpegPath))
				{
					lblStatus.Text = "No se encontró ffmpeg.exe";
					lblStatus.ForeColor = ErrorRed;
					lblEncoder.Text = "Instala FFmpeg o coloca ffmpeg.exe junto a este programa.";
					Log("ERROR: ffmpeg.exe no encontrado.");
				}
				else
				{
					lblEncoder.Text = $"Codificador activo: {encoderName}  ({Path.GetFileName(ffmpegPath)})";
					lblEncoder.ForeColor = ((encoderName == "h264_qsv") ? SuccessGreen : TextMuted);
					StartServer();
				}
			});
		});
	}

	private void StartServer()
	{
		if (running)
		{
			return;
		}
		try
		{
			listener = new TcpListener(IPAddress.Any, 8787);
			listener.Start(32);
			running = true;
			acceptThread = new Thread(AcceptLoop)
			{
				IsBackground = true
			};
			acceptThread.Start();
			lblStatus.Text = $"✓ Puente activo en {localIp}:{8787} — Deja esta ventana abierta";
			lblStatus.ForeColor = SuccessGreen;
			btnToggle.Text = "Detener Puente";
			btnToggle.BackColor = Color.FromArgb(185, 28, 48);
			Log($"Servidor listo en http://{localIp}:{8787}/ping (codec: {encoderName})");
		}
		catch (Exception ex)
		{
			lblStatus.Text = "No se pudo abrir el puerto " + 8787;
			lblStatus.ForeColor = ErrorRed;
			Log("Error iniciando puerto " + 8787 + ": " + ex.Message);
		}
	}

	private void StopServer()
	{
		running = false;
		try
		{
			if (listener != null)
			{
				listener.Stop();
			}
		}
		catch
		{
		}
		KillActiveStream();
		lblStatus.Text = "Puente detenido";
		lblStatus.ForeColor = WarnGold;
		btnToggle.Text = "Iniciar Puente";
		btnToggle.BackColor = AccentBlue;
		SetStreamLabel("Transmisión activa: detenida");
		Log("Puente detenido.");
	}

	private void ShutdownAll()
	{
		running = false;
		try
		{
			if (listener != null)
			{
				listener.Stop();
			}
		}
		catch
		{
		}
		KillActiveStream();
	}

	private void AcceptLoop()
	{
		while (running)
		{
			try
			{
				TcpClient client = listener.AcceptTcpClient();
				ThreadPool.QueueUserWorkItem(delegate
				{
					HandleClient(client);
				});
			}
			catch
			{
				if (!running)
				{
					break;
				}
			}
		}
	}

	private void HandleClient(TcpClient client)
	{
		try
		{
			client.ReceiveTimeout = 10000;
			client.SendTimeout = 15000;
			using (client)
			{
				using NetworkStream ns = client.GetStream();
				if (ReadHttpRequest(ns, out var method, out var path, out var headers, out var body))
				{
					int num = path.IndexOf('?');
					if (num >= 0)
					{
						path = path.Substring(0, num);
					}
					if (method == "GET" && path == "/ping")
					{
						string json = new JavaScriptSerializer().Serialize(new
						{
							ok = true,
							name = "XuperTV-Puente-PC",
							encoder = encoderName,
							ip = localIp,
							port = 8787
						});
						SendJson(ns, 200, json);
					}
					else if (method == "POST" && path == "/stop")
					{
						KillActiveStream();
						SetStreamLabel("Transmisión activa: en espera de conexión desde el Roku");
						SendJson(ns, 200, "{\"ok\":true}");
					}
					else if (method == "POST" && path == "/session")
					{
						string rawJson = Encoding.UTF8.GetString(body ?? new byte[0]);
						string reqHost = (headers.ContainsKey("Host") ? headers["Host"] : (localIp + ":" + 8787));
						HandleSession(ns, rawJson, reqHost);
					}
					else if (method == "GET" && path.StartsWith("/hls/", StringComparison.OrdinalIgnoreCase))
					{
						HandleHlsFile(ns, path);
					}
					else
					{
						SendText(ns, 404, "text/plain", "Not Found");
					}
				}
			}
		}
		catch
		{
		}
	}

	private void HandleSession(NetworkStream ns, string rawJson, string reqHost)
	{
		if (string.IsNullOrEmpty(ffmpegPath))
		{
			SendJson(ns, 500, "{\"ok\":false,\"error\":\"ffmpeg_no_encontrado\"}");
			return;
		}
		JavaScriptSerializer javaScriptSerializer = new JavaScriptSerializer();
		Dictionary<string, object> dictionary = javaScriptSerializer.Deserialize<Dictionary<string, object>>(rawJson);
		if (dictionary == null)
		{
			SendJson(ns, 400, "{\"ok\":false,\"error\":\"json_invalido\"}");
			return;
		}
		string text = ((dictionary.ContainsKey("title") && dictionary["title"] != null) ? dictionary["title"].ToString() : "Video HEVC");
		int result = 0;
		if (dictionary.ContainsKey("startSec") && dictionary["startSec"] != null)
		{
			int.TryParse(dictionary["startSec"].ToString(), out result);
		}
		List<string> list = new List<string>();
		if (dictionary.ContainsKey("urls") && dictionary["urls"] is ArrayList)
		{
			foreach (object item in (ArrayList)dictionary["urls"])
			{
				if (item != null && !string.IsNullOrWhiteSpace(item.ToString()))
				{
					list.Add(item.ToString().Trim());
				}
			}
		}
		if (list.Count == 0 && dictionary.ContainsKey("url") && dictionary["url"] != null)
		{
			list.Add(dictionary["url"].ToString().Trim());
		}
		if (list.Count == 0)
		{
			SendJson(ns, 400, "{\"ok\":false,\"error\":\"sin_url\"}");
			return;
		}
		List<Dictionary<string, string>> list2 = new List<Dictionary<string, string>>();
		if (dictionary.ContainsKey("headerList") && dictionary["headerList"] is ArrayList)
		{
			foreach (object item2 in (ArrayList)dictionary["headerList"])
			{
				list2.Add(ToStrDict(item2));
			}
		}
		Dictionary<string, string> dictionary2 = (dictionary.ContainsKey("headers") ? ToStrDict(dictionary["headers"]) : new Dictionary<string, string>());
		string audioInfoCsv = ((dictionary.ContainsKey("audioInfo") && dictionary["audioInfo"] != null) ? dictionary["audioInfo"].ToString() : "");
		Log($"Solicitud Roku: {text} ({list.Count} fuentes)");
		SetStreamLabel($"Transmisión activa: preparando {text}...");
		string[] array = ((encoderName == "libx264") ? new string[1] { "libx264" } : new string[2] { encoderName, "libx264" });
		int num = Math.Min(list.Count, 3);
		for (int i = 0; i < num; i++)
		{
			string srcUrl = list[i];
			Dictionary<string, string> hdrs = ((i < list2.Count && list2[i].Count > 0) ? list2[i] : dictionary2);
			List<AudioTrackInfo> list3 = ProbeAudioTracks(srcUrl, hdrs, audioInfoCsv);
			if (list3.Count > 0)
			{
				StringBuilder stringBuilder = new StringBuilder();
				for (int j = 0; j < list3.Count; j++)
				{
					if (j > 0)
					{
						stringBuilder.Append(", ");
					}
					stringBuilder.Append(list3[j].SrcAudioIndex).Append(":").Append(list3[j].DisplayName);
				}
				Log("Pistas de audio detectadas (orden): " + stringBuilder.ToString());
			}
			object obj;
			if (list3.Count < 2)
			{
				bool[] array2 = new bool[1];
				obj = array2;
			}
			else
			{
				obj = new bool[2] { true, false };
			}
			bool[] array3 = (bool[])obj;
			bool[] array4 = array3;
			foreach (bool multiAudio in array4)
			{
				string[] array5 = array;
				foreach (string text2 in array5)
				{
					string text3 = Guid.NewGuid().ToString("N").Substring(0, 12);
					string text4 = Path.Combine(GetBridgeTempRoot(), text3);
					Directory.CreateDirectory(text4);
					if (LaunchTranscode(text3, text4, text, srcUrl, hdrs, text2, result, list3, multiAudio))
					{
						string text5 = ((!string.IsNullOrWhiteSpace(reqHost)) ? reqHost : (localIp + ":" + 8787));
						string text6 = "http://" + text5 + "/hls/" + text3 + "/index.m3u8";
						Log($"Listo [{text2}] -> {text6}");
						SetStreamLabel($"Transmitiendo ({text2}): {text}");
						string json = javaScriptSerializer.Serialize(new
						{
							ok = true,
							sid = text3,
							playUrl = text6,
							encoder = text2,
							audioCount = list3.Count
						});
						SendJson(ns, 200, json);
						return;
					}
					KillActiveStream();
				}
			}
		}
		SetStreamLabel("Transmisión activa: error al iniciar fuente");
		SendJson(ns, 502, "{\"ok\":false,\"error\":\"transcode_fallo\"}");
	}

	private static string SanitizeIsoLang(string raw)
	{
		if (string.IsNullOrEmpty(raw))
		{
			return "und";
		}
		StringBuilder stringBuilder = new StringBuilder();
		string text = raw.ToLowerInvariant();
		foreach (char c in text)
		{
			if (c >= 'a' && c <= 'z')
			{
				stringBuilder.Append(c);
			}
			if (stringBuilder.Length >= 3)
			{
				break;
			}
		}
		if (stringBuilder.Length == 2)
		{
			switch (stringBuilder.ToString())
			{
			case "es":
				return "spa";
			case "en":
				return "eng";
			case "pt":
				return "por";
			case "fr":
				return "fra";
			case "ja":
				return "jpn";
			case "it":
				return "ita";
			case "de":
				return "deu";
			}
		}
		if (stringBuilder.Length < 2)
		{
			return "und";
		}
		return stringBuilder.ToString();
	}

	private static void ClassifyAudioTrack(string rawTag, string titleTag, int fallbackNum, out string isoLang, out string displayName, out int priority)
	{
		string text = ((rawTag ?? "") + " " + (titleTag ?? "")).Trim().ToLowerInvariant();
		if (text.Contains("latino") || text.Contains("latam") || text.Contains("419") || text.Contains("america"))
		{
			isoLang = "spa";
			displayName = "Español Latino";
			priority = 0;
			return;
		}
		if (text.Contains("castellano") || text.Contains("espana") || text.Contains("españa") || text.Contains("es-es"))
		{
			isoLang = "spa";
			displayName = "Español (Castellano)";
			priority = 2;
			return;
		}
		switch (text)
		{
		default:
			if (!text.Contains("español") && !text.Contains("espanol") && !text.Contains("spanish") && !Regex.IsMatch(text, "\\b(es|spa|esp)\\b"))
			{
				if (text == "en" || text == "eng" || text.Contains("english") || text.Contains("ingles") || text.Contains("inglés") || Regex.IsMatch(text, "\\b(en|eng)\\b"))
				{
					isoLang = "eng";
					displayName = "English";
					priority = 3;
				}
				else if (text == "pt" || text == "por" || text.Contains("portug") || text.Contains("brasil") || text.Contains("brazil") || Regex.IsMatch(text, "\\b(pt|por|pt-br)\\b"))
				{
					isoLang = "por";
					displayName = "Português";
					priority = 5;
				}
				else if (text.Contains("fr") || text.Contains("fra") || text.Contains("fre") || text.Contains("french"))
				{
					isoLang = "fra";
					displayName = "Français";
					priority = 4;
				}
				else if (text.Contains("jpn") || text.Contains("jap") || text == "ja")
				{
					isoLang = "jpn";
					displayName = "Japonés";
					priority = 4;
				}
				else
				{
					isoLang = SanitizeIsoLang(rawTag);
					displayName = ((isoLang == "und") ? ("Audio " + fallbackNum) : isoLang.ToUpperInvariant());
					priority = 4;
				}
				break;
			}
			goto case "es";
		case "es":
		case "spa":
		case "esp":
			isoLang = "spa";
			displayName = "Español";
			priority = 1;
			break;
		}
	}

	private List<AudioTrackInfo> ProbeAudioTracks(string srcUrl, Dictionary<string, string> hdrs, string audioInfoCsv)
	{
		List<AudioTrackInfo> list = new List<AudioTrackInfo>();
		try
		{
			StringBuilder stringBuilder = new StringBuilder();
			foreach (KeyValuePair<string, string> hdr in hdrs)
			{
				stringBuilder.Append(hdr.Key).Append(": ").Append(hdr.Value)
					.Append("\r\n");
			}
			string text = stringBuilder.ToString().Replace("\"", "\\\"");
			string arg = (string.IsNullOrEmpty(text) ? "" : $"-headers \"{text}\" ");
			ProcessStartInfo processStartInfo = new ProcessStartInfo();
			processStartInfo.FileName = ffmpegPath;
			processStartInfo.Arguments = $"-hide_banner {arg}-i \"{srcUrl}\"";
			processStartInfo.UseShellExecute = false;
			processStartInfo.RedirectStandardError = true;
			processStartInfo.RedirectStandardOutput = false;
			processStartInfo.CreateNoWindow = true;
			ProcessStartInfo startInfo = processStartInfo;
			List<string> lines = new List<string>();
			ManualResetEvent errDone = new ManualResetEvent(initialState: false);
			try
			{
				Process process = new Process();
				process.StartInfo = startInfo;
				using Process process2 = process;
				process2.ErrorDataReceived += delegate(object s, DataReceivedEventArgs ev)
				{
					if (ev.Data != null)
					{
						lock (lines)
						{
							lines.Add(ev.Data);
							return;
						}
					}
					try
					{
						errDone.Set();
					}
					catch
					{
					}
				};
				process2.Start();
				process2.BeginErrorReadLine();
				if (!process2.WaitForExit(6000))
				{
					try
					{
						process2.Kill();
					}
					catch
					{
					}
				}
				else
				{
					process2.WaitForExit();
				}
				errDone.WaitOne(1000);
			}
			finally
			{
				if (errDone != null)
				{
					((IDisposable)errDone).Dispose();
				}
			}
			string[] hints = (string.IsNullOrWhiteSpace(audioInfoCsv) ? new string[0] : audioInfoCsv.Split(new char[1] { ',' }, StringSplitOptions.RemoveEmptyEntries));
			int num = 0;
			AudioTrackInfo current2 = null;
			string curRaw = "";
			string curTitle = "";
			Action action = delegate
			{
				if (current2 != null)
				{
					string text4 = ((current2.SrcAudioIndex < hints.Length) ? hints[current2.SrcAudioIndex].Trim() : "");
					string rawTag = ((!string.IsNullOrEmpty(curRaw) && curRaw != "und" && curRaw != "unk") ? curRaw : text4);
					ClassifyAudioTrack(rawTag, curTitle, current2.SrcAudioIndex + 1, out var isoLang, out var displayName, out var priority);
					current2.IsoLang = isoLang;
					current2.DisplayName = displayName;
					current2.Priority = priority;
					list.Add(current2);
					current2 = null;
				}
			};
			Regex regex = new Regex("^\\s*Stream\\s+#0:\\d+(?:\\[[^\\]]*\\])?(?:\\(([^)]*)\\))?:\\s*Audio:", RegexOptions.IgnoreCase);
			Regex regex2 = new Regex("^\\s*Stream\\s+#0:", RegexOptions.IgnoreCase);
			Regex regex3 = new Regex("^\\s*(language|title|handler_name)\\s*:\\s*(.+)$", RegexOptions.IgnoreCase);
			List<string> list2;
			lock (lines)
			{
				list2 = new List<string>(lines);
			}
			foreach (string item in list2)
			{
				Match match = regex.Match(item);
				if (match.Success)
				{
					action();
					current2 = new AudioTrackInfo
					{
						SrcAudioIndex = num
					};
					curRaw = (match.Groups[1].Success ? match.Groups[1].Value.Trim() : "");
					curTitle = "";
					num++;
				}
				else if (current2 != null && regex2.IsMatch(item))
				{
					action();
				}
				else
				{
					if (current2 == null)
					{
						continue;
					}
					Match match2 = regex3.Match(item);
					if (match2.Success)
					{
						string text2 = match2.Groups[1].Value.Trim().ToLowerInvariant();
						string text3 = match2.Groups[2].Value.Trim();
						if (text2 == "language" && (string.IsNullOrEmpty(curRaw) || curRaw == "und" || curRaw == "unk"))
						{
							curRaw = text3;
						}
						else if ((text2 == "title" || text2 == "handler_name") && string.IsNullOrEmpty(curTitle))
						{
							curTitle = text3;
						}
					}
				}
			}
			action();
		}
		catch
		{
		}
		list.Sort(delegate(AudioTrackInfo a, AudioTrackInfo b)
		{
			int num2 = a.Priority.CompareTo(b.Priority);
			return (num2 == 0) ? a.SrcAudioIndex.CompareTo(b.SrcAudioIndex) : num2;
		});
		if (list.Count > 4)
		{
			list.RemoveRange(4, list.Count - 4);
		}
		return list;
	}

	private bool LaunchTranscode(string sid, string dir, string title, string srcUrl, Dictionary<string, string> hdrs, string enc, int startSec, List<AudioTrackInfo> tracks, bool multiAudio)
	{
		KillActiveStream();
		StringBuilder stringBuilder = new StringBuilder();
		foreach (KeyValuePair<string, string> hdr in hdrs)
		{
			stringBuilder.Append(hdr.Key).Append(": ").Append(hdr.Value)
				.Append("\r\n");
		}
		string text = ((enc == "h264_qsv") ? "-vf \"scale=-2:min(1080\\,ih),format=nv12\" -c:v h264_qsv -profile:v high -level 4.1 -preset veryfast -b:v 4500k -maxrate 6000k -bufsize 9000k -g 48" : ((!(enc == "h264_nvenc")) ? "-vf \"scale=-2:min(1080\\,ih),format=yuv420p\" -c:v libx264 -profile:v high -level 4.1 -preset veryfast -crf 22 -maxrate 5500k -bufsize 9000k -g 48" : "-vf \"scale=-2:min(1080\\,ih),format=yuv420p\" -c:v h264_nvenc -profile:v high -level 4.1 -preset p3 -b:v 4500k -maxrate 6000k -bufsize 9000k -g 48"));
		string text2 = ((startSec > 0) ? $"-ss {startSec} " : "");
		string text3 = Path.Combine(dir, "index.m3u8");
		string text4 = stringBuilder.ToString().Replace("\"", "\\\"");
		string text5 = (string.IsNullOrEmpty(text4) ? "" : $"-headers \"{text4}\" ");
		Dictionary<string, string> dictionary = new Dictionary<string, string>();
		string text9;
		if (multiAudio && tracks != null && tracks.Count >= 2)
		{
			StringBuilder stringBuilder2 = new StringBuilder("-map 0:v:0 ");
			StringBuilder stringBuilder3 = new StringBuilder();
			Dictionary<string, int> dictionary2 = new Dictionary<string, int>();
			for (int i = 0; i < tracks.Count; i++)
			{
				AudioTrackInfo audioTrackInfo = tracks[i];
				stringBuilder2.Append($"-map 0:a:{audioTrackInfo.SrcAudioIndex} ");
				if (i > 0)
				{
					stringBuilder3.Append(" ");
				}
				stringBuilder3.Append(string.Format("a:{0},agroup:aud,language:{1},default:{2}", i, audioTrackInfo.IsoLang, (i == 0) ? "yes" : "no"));
				string text6 = audioTrackInfo.DisplayName;
				int value = 0;
				dictionary2.TryGetValue(text6, out value);
				value = (dictionary2[text6] = value + 1);
				if (value > 1)
				{
					text6 = text6 + " " + value;
				}
				dictionary["audio_" + i] = text6;
			}
			stringBuilder3.Append(" v:0,agroup:aud,name:video");
			string text7 = Path.Combine(dir, "seg_%v_%05d.ts");
			string text8 = Path.Combine(dir, "stream_%v.m3u8");
			text9 = $"-hide_banner -y -reconnect 1 -reconnect_streamed 1 -reconnect_delay_max 2 {text5}{text2}-i \"{srcUrl}\" {stringBuilder2.ToString()}{text} -c:a aac -ac 2 -ar 48000 -b:a 192k -f hls -hls_time 2 -hls_list_size 0 -hls_playlist_type event -master_pl_name index.m3u8 -var_stream_map \"{stringBuilder3.ToString()}\" -hls_segment_filename \"{text7}\" \"{text8}\"";
		}
		else
		{
			int num2 = ((tracks != null && tracks.Count > 0) ? tracks[0].SrcAudioIndex : 0);
			string text10 = Path.Combine(dir, "seg_%05d.ts");
			text9 = $"-hide_banner -y -reconnect 1 -reconnect_streamed 1 -reconnect_delay_max 2 {text5}{text2}-i \"{srcUrl}\" -map 0:v:0 -map 0:a:{num2}? {text} -c:a aac -ac 2 -ar 48000 -b:a 192k -f hls -hls_time 2 -hls_list_size 0 -hls_playlist_type event -hls_segment_filename \"{text10}\" \"{text3}\"";
		}
		ProcessStartInfo processStartInfo = new ProcessStartInfo();
		processStartInfo.FileName = ffmpegPath;
		processStartInfo.Arguments = text9;
		processStartInfo.UseShellExecute = false;
		processStartInfo.RedirectStandardError = true;
		processStartInfo.RedirectStandardOutput = false;
		processStartInfo.CreateNoWindow = true;
		ProcessStartInfo startInfo = processStartInfo;
		Process proc = new Process
		{
			StartInfo = startInfo,
			EnableRaisingEvents = true
		};
		lock (procLock)
		{
			activeFfmpeg = proc;
			activeSid = sid;
			activeDir = dir;
			activeTitle = title;
			activeExited = false;
			activeExitCode = 0;
			activeAudioNames = dictionary;
		}
		string path = Path.Combine(GetBridgeTempRoot(), "last_ffmpeg.log");
		StreamWriter ffLog = null;
		try
		{
			ffLog = new StreamWriter(path, append: false, Encoding.UTF8)
			{
				AutoFlush = true
			};
		}
		catch
		{
		}
		if (ffLog != null)
		{
			try
			{
				ffLog.WriteLine("ARGS: " + text9);
			}
			catch
			{
			}
		}
		proc.ErrorDataReceived += delegate(object s, DataReceivedEventArgs ev)
		{
			if (ev.Data != null)
			{
				if (ffLog != null)
				{
					try
					{
						ffLog.WriteLine(ev.Data);
					}
					catch
					{
					}
				}
				if (ev.Data.IndexOf("Error", StringComparison.OrdinalIgnoreCase) >= 0 || ev.Data.IndexOf("Invalid", StringComparison.OrdinalIgnoreCase) >= 0 || ev.Data.IndexOf("failed", StringComparison.OrdinalIgnoreCase) >= 0)
				{
					Log("[ffmpeg] " + ev.Data);
				}
			}
		};
		proc.Exited += delegate
		{
			activeExited = true;
			try
			{
				activeExitCode = proc.ExitCode;
			}
			catch
			{
			}
			if (ffLog != null)
			{
				try
				{
					ffLog.Dispose();
				}
				catch
				{
				}
				ffLog = null;
			}
		};
		proc.Start();
		proc.BeginErrorReadLine();
		string path2 = (multiAudio ? Path.Combine(dir, "stream_video.m3u8") : text3);
		string text11 = (multiAudio ? Path.Combine(dir, "seg_video_00000.ts") : Path.Combine(dir, "seg_00000.ts"));
		string text12 = (multiAudio ? Path.Combine(dir, "seg_0_00000.ts") : null);
		DateTime dateTime = DateTime.UtcNow.AddSeconds(14.0);
		while (DateTime.UtcNow < dateTime && running)
		{
			if (File.Exists(text3) && File.Exists(path2) && File.Exists(text11) && (text12 == null || File.Exists(text12)))
			{
				string text13 = ReadSharedText(path2);
				long num3 = 0L;
				try
				{
					num3 = new FileInfo(text11).Length;
				}
				catch
				{
				}
				if (!string.IsNullOrEmpty(text13) && text13.IndexOf(".ts", StringComparison.OrdinalIgnoreCase) >= 0 && num3 > 2048 && text13.IndexOf("#EXTINF:0.000000", StringComparison.OrdinalIgnoreCase) < 0)
				{
					return true;
				}
			}
			if (activeExited)
			{
				Log($"ffmpeg salió prematuramente (code={activeExitCode}, enc={enc}, multi={multiAudio})");
				return false;
			}
			Thread.Sleep(120);
		}
		Log($"Timeout esperando primer segmento ({enc}, multi={multiAudio})");
		return false;
	}

	private void HandleHlsFile(NetworkStream ns, string path)
	{
		string[] array = path.Split(new char[1] { '/' }, StringSplitOptions.RemoveEmptyEntries);
		if (array.Length != 3)
		{
			SendText(ns, 404, "text/plain", "Bad path");
			return;
		}
		string text = array[1];
		string fileName = Path.GetFileName(array[2]);
		string path2;
		Dictionary<string, string> dictionary;
		lock (procLock)
		{
			if (activeSid != text || string.IsNullOrEmpty(activeDir))
			{
				SendText(ns, 404, "text/plain", "Session expired");
				return;
			}
			path2 = activeDir;
			dictionary = activeAudioNames;
		}
		string path3 = Path.Combine(path2, fileName);
		DateTime dateTime = DateTime.UtcNow.AddSeconds(4.0);
		while (!File.Exists(path3) && DateTime.UtcNow < dateTime && running && !activeExited)
		{
			Thread.Sleep(40);
		}
		if (!File.Exists(path3))
		{
			SendText(ns, 404, "text/plain", "File not found");
		}
		else if (fileName.EndsWith(".m3u8", StringComparison.OrdinalIgnoreCase))
		{
			string text2 = "";
			for (int i = 0; i < 8; i++)
			{
				text2 = ReadSharedText(path3);
				if (!string.IsNullOrEmpty(text2))
				{
					break;
				}
				Thread.Sleep(30);
			}
			if (fileName.Equals("index.m3u8", StringComparison.OrdinalIgnoreCase) && dictionary != null && dictionary.Count > 0 && !string.IsNullOrEmpty(text2))
			{
				foreach (KeyValuePair<string, string> item in dictionary)
				{
					text2 = text2.Replace("NAME=\"" + item.Key + "\"", "NAME=\"" + item.Value + "\"");
				}
				if (!text2.Contains("AUTOSELECT="))
				{
					text2 = text2.Replace("DEFAULT=YES,", "DEFAULT=YES,AUTOSELECT=YES,");
					text2 = text2.Replace("DEFAULT=NO,", "DEFAULT=NO,AUTOSELECT=YES,");
				}
			}
			SendText(ns, 200, "application/vnd.apple.mpegurl", text2, "Cache-Control: no-cache\r\n");
		}
		else
		{
			byte[] array2 = ReadSharedBytes(path3);
			if (array2 == null || array2.Length == 0)
			{
				SendText(ns, 503, "text/plain", "Segment busy");
			}
			else
			{
				SendBytes(ns, 200, "video/mp2t", array2, "Cache-Control: public, max-age=3600\r\n");
			}
		}
	}

	private void KillActiveStream()
	{
		Process process = null;
		string dirToClean = null;
		lock (procLock)
		{
			process = activeFfmpeg;
			dirToClean = activeDir;
			activeFfmpeg = null;
			activeSid = null;
			activeDir = null;
		}
		if (process != null)
		{
			try
			{
				if (!process.HasExited)
				{
					process.Kill();
				}
			}
			catch
			{
			}
			try
			{
				process.WaitForExit(1000);
			}
			catch
			{
			}
			try
			{
				process.Dispose();
			}
			catch
			{
			}
		}
		if (string.IsNullOrEmpty(dirToClean))
		{
			return;
		}
		ThreadPool.QueueUserWorkItem(delegate
		{
			Thread.Sleep(250);
			try
			{
				if (Directory.Exists(dirToClean))
				{
					Directory.Delete(dirToClean, recursive: true);
				}
			}
			catch
			{
			}
		});
	}

	private static string GetBridgeTempRoot()
	{
		string text = Path.Combine(Path.GetTempPath(), "XuperTvBridge");
		Directory.CreateDirectory(text);
		return text;
	}

	private static void CleanupOldTempDirs()
	{
		try
		{
			string bridgeTempRoot = GetBridgeTempRoot();
			string[] directories = Directory.GetDirectories(bridgeTempRoot);
			foreach (string path in directories)
			{
				try
				{
					Directory.Delete(path, recursive: true);
				}
				catch
				{
				}
			}
		}
		catch
		{
		}
	}

	private static string ReadSharedText(string path)
	{
		try
		{
			using FileStream stream = new FileStream(path, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete);
			using StreamReader streamReader = new StreamReader(stream, Encoding.UTF8);
			return streamReader.ReadToEnd();
		}
		catch
		{
			return "";
		}
	}

	private static byte[] ReadSharedBytes(string path)
	{
		for (int i = 0; i < 6; i++)
		{
			try
			{
				using FileStream fileStream = new FileStream(path, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete);
				using MemoryStream memoryStream = new MemoryStream();
				fileStream.CopyTo(memoryStream);
				return memoryStream.ToArray();
			}
			catch
			{
				Thread.Sleep(35);
			}
		}
		return null;
	}

	private static bool ReadHttpRequest(NetworkStream ns, out string method, out string path, out Dictionary<string, string> headers, out byte[] body)
	{
		method = "";
		path = "";
		headers = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
		body = null;
		List<byte> list = new List<byte>();
		byte[] array = new byte[1];
		int num = 0;
		while (list.Count < 32768)
		{
			int num2 = ns.Read(array, 0, 1);
			if (num2 <= 0)
			{
				return false;
			}
			byte b = array[0];
			list.Add(b);
			if ((num == 0 && b == 13) || (num == 1 && b == 10) || (num == 2 && b == 13) || (num == 3 && b == 10))
			{
				num++;
				if (num == 4)
				{
					break;
				}
			}
			else
			{
				num = ((b == 13) ? 1 : 0);
			}
		}
		string text = Encoding.ASCII.GetString(list.ToArray());
		string[] array2 = text.Split(new string[1] { "\r\n" }, StringSplitOptions.RemoveEmptyEntries);
		if (array2.Length == 0)
		{
			return false;
		}
		string[] array3 = array2[0].Split(' ');
		if (array3.Length < 2)
		{
			return false;
		}
		method = array3[0].ToUpperInvariant();
		path = array3[1];
		int result = 0;
		for (int i = 1; i < array2.Length; i++)
		{
			int num3 = array2[i].IndexOf(':');
			if (num3 > 0)
			{
				string text2 = array2[i].Substring(0, num3).Trim();
				string text3 = array2[i].Substring(num3 + 1).Trim();
				headers[text2] = text3;
				if (text2.Equals("Content-Length", StringComparison.OrdinalIgnoreCase))
				{
					int.TryParse(text3, out result);
				}
			}
		}
		if (result > 0 && result < 2097152)
		{
			body = new byte[result];
			int num4;
			for (int j = 0; j < result; j += num4)
			{
				num4 = ns.Read(body, j, result - j);
				if (num4 <= 0)
				{
					break;
				}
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
		string text = code switch
		{
			503 => "Service Unavailable", 
			404 => "Not Found", 
			200 => "OK", 
			_ => "Error", 
		};
		string s = $"HTTP/1.1 {code} {text}\r\nContent-Type: {contentType}\r\nContent-Length: {data.Length}\r\n{extraHeaders}Connection: close\r\n\r\n";
		byte[] bytes = Encoding.ASCII.GetBytes(s);
		ns.Write(bytes, 0, bytes.Length);
		if (data.Length > 0)
		{
			ns.Write(data, 0, data.Length);
		}
	}

	private static Dictionary<string, string> ToStrDict(object obj)
	{
		Dictionary<string, string> dictionary = new Dictionary<string, string>();
		if (!(obj is Dictionary<string, object> dictionary2))
		{
			return dictionary;
		}
		foreach (KeyValuePair<string, object> item in dictionary2)
		{
			if (item.Value != null)
			{
				dictionary[item.Key] = item.Value.ToString();
			}
		}
		return dictionary;
	}

	private void BtnFirewall_Click(object sender, EventArgs e)
	{
		try
		{
			ProcessStartInfo processStartInfo = new ProcessStartInfo();
			processStartInfo.FileName = "netsh";
			processStartInfo.Arguments = string.Format("advfirewall firewall add rule name=\"XuperTV Puente PC {0}\" dir=in action=allow protocol=TCP localport={0}", 8787);
			processStartInfo.Verb = "runas";
			processStartInfo.UseShellExecute = true;
			processStartInfo.WindowStyle = ProcessWindowStyle.Hidden;
			ProcessStartInfo startInfo = processStartInfo;
			Process.Start(startInfo)?.WaitForExit();
			Log("Regla de Firewall añadida para TCP " + 8787);
			MessageBox.Show("Puerto " + 8787 + " habilitado en el Firewall de Windows.", "Firewall listo", MessageBoxButtons.OK, MessageBoxIcon.Asterisk);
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
			NetworkInterface[] allNetworkInterfaces = NetworkInterface.GetAllNetworkInterfaces();
			foreach (NetworkInterface networkInterface in allNetworkInterfaces)
			{
				if (networkInterface.OperationalStatus != OperationalStatus.Up || networkInterface.NetworkInterfaceType == NetworkInterfaceType.Loopback || networkInterface.Description.IndexOf("Virtual", StringComparison.OrdinalIgnoreCase) >= 0)
				{
					continue;
				}
				foreach (UnicastIPAddressInformation unicastAddress in networkInterface.GetIPProperties().UnicastAddresses)
				{
					if (unicastAddress.Address.AddressFamily == AddressFamily.InterNetwork)
					{
						string text = unicastAddress.Address.ToString();
						if (text.StartsWith("192.168.") || text.StartsWith("10.") || text.StartsWith("172."))
						{
							return text;
						}
					}
				}
			}
		}
		catch
		{
		}
		return "127.0.0.1";
	}

	private static string FindFfmpeg()
	{
		string text = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "ffmpeg.exe");
		if (File.Exists(text))
		{
			return text;
		}
		string text2 = Environment.GetEnvironmentVariable("PATH") ?? "";
		string[] array = text2.Split(';');
		foreach (string text3 in array)
		{
			if (string.IsNullOrWhiteSpace(text3))
			{
				continue;
			}
			try
			{
				string text4 = Path.Combine(text3.Trim(), "ffmpeg.exe");
				if (File.Exists(text4))
				{
					return text4;
				}
			}
			catch
			{
			}
		}
		try
		{
			string path = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Microsoft\\WinGet\\Packages");
			if (Directory.Exists(path))
			{
				string[] files = Directory.GetFiles(path, "ffmpeg.exe", SearchOption.AllDirectories);
				if (files.Length > 0)
				{
					return files[0];
				}
			}
		}
		catch
		{
		}
		if (File.Exists("C:\\ffmpeg\\bin\\ffmpeg.exe"))
		{
			return "C:\\ffmpeg\\bin\\ffmpeg.exe";
		}
		return null;
	}

	private static string DetectEncoder(string exe)
	{
		string[] array = new string[3] { "h264_qsv", "h264_nvenc", "h264_amf" };
		foreach (string text in array)
		{
			try
			{
				ProcessStartInfo processStartInfo = new ProcessStartInfo();
				processStartInfo.FileName = exe;
				processStartInfo.Arguments = "-hide_banner -y -f lavfi -i color=c=black:s=128x72:r=24:d=0.2 -c:v " + text + " -f null -";
				processStartInfo.UseShellExecute = false;
				processStartInfo.RedirectStandardError = true;
				processStartInfo.CreateNoWindow = true;
				ProcessStartInfo startInfo = processStartInfo;
				using Process process = Process.Start(startInfo);
				process.WaitForExit(3500);
				if (process.HasExited && process.ExitCode == 0)
				{
					return text;
				}
			}
			catch
			{
			}
		}
		return "libx264";
	}

	private void SetStreamLabel(string text)
	{
		if (base.InvokeRequired)
		{
			BeginInvoke((Action)delegate
			{
				lblStream.Text = text;
			});
		}
		else
		{
			lblStream.Text = text;
		}
	}

	private void Log(string msg)
	{
		string line = $"[{DateTime.Now:HH:mm:ss}] {msg}";
		if (base.InvokeRequired)
		{
			BeginInvoke((Action)delegate
			{
				AppendLog(line);
			});
		}
		else
		{
			AppendLog(line);
		}
	}

	private void AppendLog(string line)
	{
		if (txtLog.TextLength > 0)
		{
			txtLog.AppendText("\r\n");
		}
		txtLog.AppendText(line);
	}
}
