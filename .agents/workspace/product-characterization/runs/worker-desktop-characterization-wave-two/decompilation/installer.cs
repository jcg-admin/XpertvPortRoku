using System;
using System.Collections.Generic;
using System.Drawing;
using System.IO;
using System.Net;
using System.Net.NetworkInformation;
using System.Net.Sockets;
using System.Reflection;
using System.Runtime.CompilerServices;
using System.Security.Cryptography;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;
using System.Windows.Forms;
using System.Xml;

[assembly: CompilationRelaxations(8)]
[assembly: RuntimeCompatibility(WrapNonExceptionThrows = true)]
[assembly: AssemblyVersion("0.0.0.0")]
namespace XuperTvInstaller;

public class RokuDevice
{
	public string Ip { get; set; }

	public string FriendlyName { get; set; }

	public string ModelName { get; set; }

	public string ModelNumber { get; set; }

	public string OsVersion { get; set; }

	public bool DevEnabled { get; set; }

	public string VideoMode { get; set; }

	public bool SupportsHevcHint { get; set; }

	public override string ToString()
	{
		string text = (DevEnabled ? "Dev ON" : "Dev OFF");
		return $"{FriendlyName} ({ModelName}) - {Ip} [{text}]";
	}
}
public class MainForm : Form
{
	private const string EmbeddedZipResourceName = "XuperTV-v3-fixed.zip";

	private const int EmbeddedBuildVersion = 49;

	private const string GitHubManifestUrl = "https://raw.githubusercontent.com/hgarpersonal-ops/XpertvPortRoku/main/XuperTV%20Roku%20vmanguangua%20fixed/manifest";

	private ComboBox cmbDevices;

	private Button btnScan;

	private TextBox txtIp;

	private TextBox txtUser;

	private TextBox txtPass;

	private CheckBox chkShowPass;

	private Button btnTest;

	private Label lblDeviceStatus;

	private Label lblZipInfo;

	private Button btnBrowseZip;

	private Button btnUseBuiltIn;

	private Button btnInstall;

	private Button btnLaunch;

	private ProgressBar progressBar;

	private TextBox txtLog;

	private string customZipPath;

	private static readonly string[] GitHubZipUrls = new string[2] { "https://raw.githubusercontent.com/hgarpersonal-ops/XpertvPortRoku/main/XuperTV-vManguangua-fixed.zip", "https://raw.githubusercontent.com/hgarpersonal-ops/XpertvPortRoku/main/XuperTV-v3-fixed.zip" };

	private Button btnCheckOta;

	private readonly List<RokuDevice> discovered = new List<RokuDevice>();

	private static readonly Color BgDark = Color.FromArgb(8, 14, 30);

	private static readonly Color CardBg = Color.FromArgb(15, 25, 48);

	private static readonly Color InputBg = Color.FromArgb(22, 36, 68);

	private static readonly Color AccentBlue = Color.FromArgb(14, 165, 233);

	private static readonly Color SuccessGreen = Color.FromArgb(52, 211, 153);

	private static readonly Color WarnGold = Color.FromArgb(255, 200, 61);

	private static readonly Color ErrorRed = Color.FromArgb(255, 90, 110);

	private static readonly Color TextLight = Color.FromArgb(248, 250, 252);

	private static readonly Color TextMuted = Color.FromArgb(148, 163, 184);

	public MainForm()
	{
		ServicePointManager.Expect100Continue = false;
		try
		{
			ServicePointManager.SecurityProtocol = SecurityProtocolType.Tls | SecurityProtocolType.Tls12;
		}
		catch
		{
		}
		InitializeUi();
		LoadSavedConfig();
		base.Shown += delegate
		{
			CheckGitHubUpdate(manual: false);
		};
	}

	private void InitializeUi()
	{
		Text = "XuperTV - Compilación v49 Edición Manguangua (by wastrike)";
		base.Size = new Size(740, 720);
		MinimumSize = new Size(700, 680);
		base.StartPosition = FormStartPosition.CenterScreen;
		BackColor = BgDark;
		ForeColor = TextLight;
		Font = new Font("Segoe UI", 9.5f);
		base.FormBorderStyle = FormBorderStyle.FixedSingle;
		base.MaximizeBox = false;
		Panel panel = new Panel();
		panel.Dock = DockStyle.Top;
		panel.Height = 76;
		panel.BackColor = Color.FromArgb(6, 11, 24);
		Panel panel2 = panel;
		Panel panel3 = new Panel();
		panel3.Dock = DockStyle.Bottom;
		panel3.Height = 2;
		panel3.BackColor = AccentBlue;
		Panel value = panel3;
		panel2.Controls.Add(value);
		Label label = new Label();
		label.Text = "XuperTV  ·  Compilación v49";
		label.Font = new Font("Segoe UI", 15f, FontStyle.Bold);
		label.ForeColor = TextLight;
		label.Location = new Point(22, 12);
		label.AutoSize = true;
		Label value2 = label;
		Label label2 = new Label();
		label2.Text = "Edición Manguangua (by wastrike)  ·  Instalador con OTA GitHub";
		label2.Font = new Font("Segoe UI", 9.5f);
		label2.ForeColor = AccentBlue;
		label2.Location = new Point(24, 42);
		label2.AutoSize = true;
		Label value3 = label2;
		panel2.Controls.Add(value2);
		panel2.Controls.Add(value3);
		base.Controls.Add(panel2);
		int num = 90;
		Panel panel4 = CreateCard(20, num, 684, 108);
		panel4.Controls.Add(CreateStepBadge("PASO 1", 14, 12));
		panel4.Controls.Add(new Label
		{
			Text = "Activa el Modo Desarrollador en tu Roku (solo la primera vez)",
			Font = new Font("Segoe UI", 10.5f, FontStyle.Bold),
			ForeColor = TextLight,
			Location = new Point(92, 12),
			AutoSize = true
		});
		panel4.Controls.Add(new Label
		{
			Text = "En el control remoto (desde Inicio):  Home ×3  →  Arriba ×2  →  Derecha  Izquierda  Derecha  Izquierda  Derecha\nAcepta los términos, pon una contraseña (ej: abcd) y espera a que el Roku se reinicie.",
			ForeColor = TextMuted,
			Location = new Point(14, 44),
			Size = new Size(656, 52)
		});
		base.Controls.Add(panel4);
		num += 120;
		Panel panel5 = CreateCard(20, num, 684, 198);
		panel5.Controls.Add(CreateStepBadge("PASO 2", 14, 12));
		panel5.Controls.Add(new Label
		{
			Text = "Conecta con tu dispositivo Roku",
			Font = new Font("Segoe UI", 10.5f, FontStyle.Bold),
			ForeColor = TextLight,
			Location = new Point(92, 12),
			AutoSize = true
		});
		btnScan = CreateButton("Buscar Roku en la red", 476, 10, 192, 30, InputBg);
		btnScan.Click += BtnScan_Click;
		panel5.Controls.Add(btnScan);
		panel5.Controls.Add(new Label
		{
			Text = "Dispositivos:",
			ForeColor = TextMuted,
			Location = new Point(14, 52),
			AutoSize = true
		});
		cmbDevices = new ComboBox
		{
			Location = new Point(115, 49),
			Size = new Size(553, 26),
			DropDownStyle = ComboBoxStyle.DropDownList,
			BackColor = InputBg,
			ForeColor = TextLight,
			FlatStyle = FlatStyle.Flat
		};
		cmbDevices.SelectedIndexChanged += delegate
		{
			if (cmbDevices.SelectedItem is RokuDevice rokuDevice)
			{
				txtIp.Text = rokuDevice.Ip;
				ShowDeviceInfo(rokuDevice);
			}
		};
		panel5.Controls.Add(cmbDevices);
		panel5.Controls.Add(new Label
		{
			Text = "IP del Roku:",
			ForeColor = TextMuted,
			Location = new Point(14, 90),
			AutoSize = true
		});
		txtIp = CreateTextBox(115, 87, 170);
		panel5.Controls.Add(txtIp);
		panel5.Controls.Add(new Label
		{
			Text = "Usuario:",
			ForeColor = TextMuted,
			Location = new Point(300, 90),
			AutoSize = true
		});
		txtUser = CreateTextBox(362, 87, 92);
		txtUser.Text = "rokudev";
		panel5.Controls.Add(txtUser);
		panel5.Controls.Add(new Label
		{
			Text = "Contraseña:",
			ForeColor = TextMuted,
			Location = new Point(468, 90),
			AutoSize = true
		});
		txtPass = CreateTextBox(552, 87, 116);
		txtPass.UseSystemPasswordChar = true;
		panel5.Controls.Add(txtPass);
		chkShowPass = new CheckBox
		{
			Text = "Mostrar clave",
			ForeColor = TextMuted,
			Location = new Point(552, 118),
			AutoSize = true
		};
		chkShowPass.CheckedChanged += delegate
		{
			txtPass.UseSystemPasswordChar = !chkShowPass.Checked;
		};
		panel5.Controls.Add(chkShowPass);
		btnTest = CreateButton("Probar conexión y clave", 115, 118, 210, 30, InputBg);
		btnTest.Click += BtnTest_Click;
		panel5.Controls.Add(btnTest);
		lblDeviceStatus = new Label
		{
			Text = "Ingresa la IP de tu Roku (Configuración → Red → Acerca de) o pulsa 'Buscar Roku en la red'.",
			ForeColor = TextMuted,
			Location = new Point(14, 156),
			Size = new Size(654, 36)
		};
		panel5.Controls.Add(lblDeviceStatus);
		base.Controls.Add(panel5);
		num += 210;
		Panel panel6 = CreateCard(20, num, 684, 128);
		panel6.Controls.Add(CreateStepBadge("PASO 3", 14, 12));
		panel6.Controls.Add(new Label
		{
			Text = "Paquete e Instalación",
			Font = new Font("Segoe UI", 10.5f, FontStyle.Bold),
			ForeColor = TextLight,
			Location = new Point(92, 12),
			AutoSize = true
		});
		lblZipInfo = new Label
		{
			Text = (HasEmbeddedZip() ? "Paquete integrado: Compilación v49 · Manguangua" : "Ningún paquete seleccionado"),
			ForeColor = SuccessGreen,
			Location = new Point(14, 44),
			Size = new Size(340, 24)
		};
		panel6.Controls.Add(lblZipInfo);
		btnCheckOta = CreateButton("GitHub OTA", 360, 40, 102, 28, InputBg);
		btnCheckOta.Click += delegate
		{
			CheckGitHubUpdate(manual: true);
		};
		panel6.Controls.Add(btnCheckOta);
		btnBrowseZip = CreateButton("Otro ZIP...", 468, 40, 96, 28, InputBg);
		btnBrowseZip.Click += BtnBrowseZip_Click;
		panel6.Controls.Add(btnBrowseZip);
		btnUseBuiltIn = CreateButton("Usar incluido", 572, 40, 96, 28, InputBg);
		btnUseBuiltIn.Visible = HasEmbeddedZip();
		btnUseBuiltIn.Click += delegate
		{
			customZipPath = null;
			lblZipInfo.Text = "Paquete integrado: Compilación v49 · Manguangua";
			lblZipInfo.ForeColor = SuccessGreen;
		};
		panel6.Controls.Add(btnUseBuiltIn);
		btnInstall = CreateButton("Instalar XuperTV en el Roku", 14, 78, 456, 38, AccentBlue);
		btnInstall.Font = new Font("Segoe UI", 10.5f, FontStyle.Bold);
		btnInstall.Click += BtnInstall_Click;
		panel6.Controls.Add(btnInstall);
		btnLaunch = CreateButton("Abrir en TV", 482, 78, 186, 38, InputBg);
		btnLaunch.Click += BtnLaunch_Click;
		panel6.Controls.Add(btnLaunch);
		base.Controls.Add(panel6);
		num += 138;
		progressBar = new ProgressBar
		{
			Location = new Point(20, num),
			Size = new Size(684, 10),
			Style = ProgressBarStyle.Continuous
		};
		base.Controls.Add(progressBar);
		num += 18;
		txtLog = new TextBox
		{
			Location = new Point(20, num),
			Size = new Size(684, 114),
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

	private Panel CreateCard(int x, int y, int w, int h)
	{
		Panel panel = new Panel();
		panel.Location = new Point(x, y);
		panel.Size = new Size(w, h);
		panel.BackColor = CardBg;
		return panel;
	}

	private Label CreateStepBadge(string text, int x, int y)
	{
		Label label = new Label();
		label.Text = text;
		label.BackColor = AccentBlue;
		label.ForeColor = Color.White;
		label.Font = new Font("Segoe UI", 8.5f, FontStyle.Bold);
		label.TextAlign = ContentAlignment.MiddleCenter;
		label.Location = new Point(x, y);
		label.Size = new Size(68, 22);
		return label;
	}

	private TextBox CreateTextBox(int x, int y, int w)
	{
		TextBox textBox = new TextBox();
		textBox.Location = new Point(x, y);
		textBox.Size = new Size(w, 25);
		textBox.BackColor = InputBg;
		textBox.ForeColor = TextLight;
		textBox.BorderStyle = BorderStyle.FixedSingle;
		return textBox;
	}

	private Button CreateButton(string text, int x, int y, int w, int h, Color bg)
	{
		Button button = new Button();
		button.Text = text;
		button.Location = new Point(x, y);
		button.Size = new Size(w, h);
		button.BackColor = bg;
		button.ForeColor = Color.White;
		button.FlatStyle = FlatStyle.Flat;
		button.Cursor = Cursors.Hand;
		Button button2 = button;
		button2.FlatAppearance.BorderSize = 0;
		return button2;
	}

	private void Log(string msg)
	{
		if (base.InvokeRequired)
		{
			BeginInvoke(new Action<string>(Log), msg);
		}
		else
		{
			txtLog.AppendText($"[{DateTime.Now:HH:mm:ss}] {msg}{Environment.NewLine}");
		}
	}

	private void SetBusy(bool busy, int progress = 0)
	{
		if (base.InvokeRequired)
		{
			BeginInvoke(new Action<bool, int>(SetBusy), busy, progress);
			return;
		}
		btnScan.Enabled = !busy;
		btnTest.Enabled = !busy;
		btnInstall.Enabled = !busy;
		btnLaunch.Enabled = !busy;
		btnBrowseZip.Enabled = !busy;
		if (btnCheckOta != null)
		{
			btnCheckOta.Enabled = !busy;
		}
		progressBar.Value = Math.Max(0, Math.Min(100, progress));
	}

	private string ConfigPath()
	{
		string path = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "XuperTV");
		return Path.Combine(path, "installer.cfg");
	}

	private void LoadSavedConfig()
	{
		try
		{
			string path = ConfigPath();
			if (File.Exists(path))
			{
				string[] array = File.ReadAllLines(path);
				if (array.Length >= 1 && !string.IsNullOrWhiteSpace(array[0]))
				{
					txtIp.Text = array[0].Trim();
				}
				if (array.Length >= 2 && !string.IsNullOrWhiteSpace(array[1]))
				{
					txtUser.Text = array[1].Trim();
				}
			}
		}
		catch
		{
		}
	}

	private void SaveConfig()
	{
		try
		{
			string path = ConfigPath();
			Directory.CreateDirectory(Path.GetDirectoryName(path));
			File.WriteAllLines(path, new string[2]
			{
				txtIp.Text.Trim(),
				txtUser.Text.Trim()
			});
		}
		catch
		{
		}
	}

	private bool HasEmbeddedZip()
	{
		return Assembly.GetExecutingAssembly().GetManifestResourceInfo("XuperTV-v3-fixed.zip") != null;
	}

	private byte[] GetPackageBytes(out string fileName)
	{
		if (!string.IsNullOrEmpty(customZipPath) && File.Exists(customZipPath))
		{
			fileName = Path.GetFileName(customZipPath);
			return File.ReadAllBytes(customZipPath);
		}
		using (Stream stream = Assembly.GetExecutingAssembly().GetManifestResourceStream("XuperTV-v3-fixed.zip"))
		{
			if (stream != null)
			{
				fileName = "XuperTV-v3-fixed.zip";
				using MemoryStream memoryStream = new MemoryStream();
				stream.CopyTo(memoryStream);
				return memoryStream.ToArray();
			}
		}
		string path = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "XuperTV-v3-fixed.zip");
		if (File.Exists(path))
		{
			fileName = "XuperTV-v3-fixed.zip";
			return File.ReadAllBytes(path);
		}
		fileName = null;
		return null;
	}

	private void BtnBrowseZip_Click(object sender, EventArgs e)
	{
		using OpenFileDialog openFileDialog = new OpenFileDialog();
		openFileDialog.Filter = "Paquete Roku (*.zip)|*.zip";
		openFileDialog.Title = "Selecciona el archivo .zip de la aplicación Roku";
		if (openFileDialog.ShowDialog() == DialogResult.OK)
		{
			customZipPath = openFileDialog.FileName;
			lblZipInfo.Text = "Paquete externo: " + Path.GetFileName(customZipPath);
			lblZipInfo.ForeColor = AccentBlue;
		}
	}

	private void CheckGitHubUpdate(bool manual)
	{
		if (manual)
		{
			Log("Buscando actualización en GitHub (XpertvPortRoku)...");
		}
		ThreadPool.QueueUserWorkItem(delegate
		{
			try
			{
				string text = DateTimeOffset.UtcNow.ToUnixTimeSeconds().ToString();
				HttpWebRequest httpWebRequest = (HttpWebRequest)WebRequest.Create("https://raw.githubusercontent.com/hgarpersonal-ops/XpertvPortRoku/main/XuperTV%20Roku%20vmanguangua%20fixed/manifest?_t=" + text);
				httpWebRequest.UserAgent = "XuperTV-Installer-OTA/1.0";
				httpWebRequest.Timeout = 8000;
				string input = "";
				using (HttpWebResponse httpWebResponse = (HttpWebResponse)httpWebRequest.GetResponse())
				{
					using StreamReader streamReader = new StreamReader(httpWebResponse.GetResponseStream(), Encoding.UTF8);
					input = streamReader.ReadToEnd();
				}
				Match match = Regex.Match(input, "build_version=(\\d+)");
				int remoteBuild = (match.Success ? int.Parse(match.Groups[1].Value) : 0);
				if (remoteBuild > 49)
				{
					byte[] zipBytes = null;
					string[] gitHubZipUrls = GitHubZipUrls;
					foreach (string text2 in gitHubZipUrls)
					{
						try
						{
							HttpWebRequest httpWebRequest2 = (HttpWebRequest)WebRequest.Create(text2 + "?_t=" + text);
							httpWebRequest2.UserAgent = "XuperTV-Installer-OTA/1.0";
							httpWebRequest2.Timeout = 25000;
							using HttpWebResponse httpWebResponse2 = (HttpWebResponse)httpWebRequest2.GetResponse();
							using Stream stream = httpWebResponse2.GetResponseStream();
							using MemoryStream memoryStream = new MemoryStream();
							stream.CopyTo(memoryStream);
							byte[] array = memoryStream.ToArray();
							if (array.Length > 100000 && array[0] == 80 && array[1] == 75)
							{
								zipBytes = array;
								break;
							}
						}
						catch
						{
						}
					}
					if (zipBytes != null)
					{
						string outZip = Path.Combine(Path.GetTempPath(), "XuperTV-GitHub-v" + remoteBuild + ".zip");
						File.WriteAllBytes(outZip, zipBytes);
						BeginInvoke((Action)delegate
						{
							customZipPath = outZip;
							lblZipInfo.Text = $"GitHub OTA listo: v{remoteBuild} (actualizado desde GitHub)";
							lblZipInfo.ForeColor = SuccessGreen;
							Log($"Actualización v{remoteBuild} descargada de GitHub ({zipBytes.Length:N0} bytes).");
						});
						return;
					}
				}
				if (manual)
				{
					BeginInvoke((Action)delegate
					{
						Log((remoteBuild > 0) ? $"Tu paquete ya está al día (local v{49}, GitHub v{remoteBuild})." : "No se pudo leer build_version en GitHub.");
					});
				}
			}
			catch (Exception ex)
			{
				Exception ex2 = ex;
				if (manual)
				{
					BeginInvoke((Action)delegate
					{
						Log("Error consultando GitHub OTA: " + ex2.Message);
					});
				}
			}
		});
	}

	private void BtnScan_Click(object sender, EventArgs e)
	{
		SetBusy(busy: true, 15);
		Log("Buscando dispositivos Roku en tu red local...");
		ThreadPool.QueueUserWorkItem(delegate
		{
			List<RokuDevice> found = DiscoverRokus();
			BeginInvoke((Action)delegate
			{
				discovered.Clear();
				cmbDevices.Items.Clear();
				foreach (RokuDevice item in found)
				{
					discovered.Add(item);
					cmbDevices.Items.Add(item);
				}
				if (found.Count > 0)
				{
					cmbDevices.SelectedIndex = 0;
					Log($"Se encontró {found.Count} Roku(s).");
				}
				else
				{
					lblDeviceStatus.Text = "No se detectó automáticamente. Verifica Wi-Fi o escribe la IP manualmente.";
					lblDeviceStatus.ForeColor = WarnGold;
					Log("No se detectaron Rokus automáticamente. Ingresa la IP manual.");
				}
				SetBusy(busy: false);
			});
		});
	}

	private List<RokuDevice> DiscoverRokus()
	{
		HashSet<string> ips = new HashSet<string>();
		try
		{
			using UdpClient udpClient = new UdpClient();
			udpClient.Client.ReceiveTimeout = 1800;
			udpClient.EnableBroadcast = true;
			byte[] bytes = Encoding.ASCII.GetBytes("M-SEARCH * HTTP/1.1\r\nHOST: 239.255.255.250:1900\r\nMAN: \"ssdp:discover\"\r\nST: roku:ecp\r\nMX: 2\r\n\r\n");
			IPEndPoint endPoint = new IPEndPoint(IPAddress.Parse("239.255.255.250"), 1900);
			udpClient.Send(bytes, bytes.Length, endPoint);
			DateTime dateTime = DateTime.UtcNow.AddMilliseconds(2200.0);
			while (DateTime.UtcNow < dateTime)
			{
				try
				{
					IPEndPoint remoteEP = new IPEndPoint(IPAddress.Any, 0);
					byte[] bytes2 = udpClient.Receive(ref remoteEP);
					string text = Encoding.ASCII.GetString(bytes2);
					if (text.IndexOf("roku", StringComparison.OrdinalIgnoreCase) >= 0)
					{
						ips.Add(remoteEP.Address.ToString());
					}
				}
				catch
				{
					break;
				}
			}
		}
		catch
		{
		}
		if (ips.Count == 0)
		{
			foreach (string localSubnet in GetLocalSubnets())
			{
				object lockObj = new object();
				List<ManualResetEvent> list = new List<ManualResetEvent>();
				for (int i = 1; i <= 254; i++)
				{
					string ip = localSubnet + "." + i;
					ManualResetEvent manualResetEvent = new ManualResetEvent(initialState: false);
					list.Add(manualResetEvent);
					ThreadPool.QueueUserWorkItem(delegate(object state)
					{
						try
						{
							using TcpClient tcpClient = new TcpClient();
							IAsyncResult asyncResult = tcpClient.BeginConnect(ip, 8060, null, null);
							if (asyncResult.AsyncWaitHandle.WaitOne(350))
							{
								tcpClient.EndConnect(asyncResult);
								lock (lockObj)
								{
									ips.Add(ip);
									return;
								}
							}
						}
						catch
						{
						}
						finally
						{
							((ManualResetEvent)state).Set();
						}
					}, manualResetEvent);
					if (list.Count >= 64)
					{
						WaitHandle.WaitAll(list.ToArray());
						list.Clear();
					}
				}
				if (list.Count > 0)
				{
					WaitHandle.WaitAll(list.ToArray());
				}
			}
		}
		List<RokuDevice> list2 = new List<RokuDevice>();
		foreach (string item in ips)
		{
			RokuDevice rokuDevice = QueryDeviceInfo(item);
			if (rokuDevice != null)
			{
				list2.Add(rokuDevice);
			}
		}
		return list2;
	}

	private List<string> GetLocalSubnets()
	{
		List<string> list = new List<string>();
		try
		{
			NetworkInterface[] allNetworkInterfaces = NetworkInterface.GetAllNetworkInterfaces();
			foreach (NetworkInterface networkInterface in allNetworkInterfaces)
			{
				if (networkInterface.OperationalStatus != OperationalStatus.Up || networkInterface.NetworkInterfaceType == NetworkInterfaceType.Loopback)
				{
					continue;
				}
				foreach (UnicastIPAddressInformation unicastAddress in networkInterface.GetIPProperties().UnicastAddresses)
				{
					if (unicastAddress.Address.AddressFamily != AddressFamily.InterNetwork)
					{
						continue;
					}
					string[] array = unicastAddress.Address.ToString().Split('.');
					if (array.Length == 4)
					{
						string item = array[0] + "." + array[1] + "." + array[2];
						if (!list.Contains(item))
						{
							list.Add(item);
						}
					}
				}
			}
		}
		catch
		{
		}
		return list;
	}

	private RokuDevice QueryDeviceInfo(string ip)
	{
		try
		{
			HttpWebRequest httpWebRequest = (HttpWebRequest)WebRequest.Create($"http://{ip}:8060/query/device-info");
			httpWebRequest.Timeout = 2500;
			using HttpWebResponse httpWebResponse = (HttpWebResponse)httpWebRequest.GetResponse();
			using StreamReader streamReader = new StreamReader(httpWebResponse.GetResponseStream(), Encoding.UTF8);
			string xml = streamReader.ReadToEnd();
			XmlDocument xmlDocument = new XmlDocument();
			xmlDocument.LoadXml(xml);
			RokuDevice rokuDevice = new RokuDevice();
			rokuDevice.Ip = ip;
			RokuDevice rokuDevice2 = rokuDevice;
			rokuDevice2.FriendlyName = GetXmlTag(xmlDocument, "friendly-device-name");
			if (string.IsNullOrEmpty(rokuDevice2.FriendlyName))
			{
				rokuDevice2.FriendlyName = GetXmlTag(xmlDocument, "user-device-name");
			}
			rokuDevice2.ModelName = GetXmlTag(xmlDocument, "friendly-model-name");
			if (string.IsNullOrEmpty(rokuDevice2.ModelName))
			{
				rokuDevice2.ModelName = GetXmlTag(xmlDocument, "model-name");
			}
			rokuDevice2.ModelNumber = GetXmlTag(xmlDocument, "model-number");
			rokuDevice2.OsVersion = GetXmlTag(xmlDocument, "software-version");
			rokuDevice2.DevEnabled = GetXmlTag(xmlDocument, "developer-enabled").Equals("true", StringComparison.OrdinalIgnoreCase);
			rokuDevice2.VideoMode = GetXmlTag(xmlDocument, "video-mode");
			rokuDevice2.SupportsHevcHint = rokuDevice2.VideoMode.IndexOf("2160", StringComparison.OrdinalIgnoreCase) >= 0 || GetXmlTag(xmlDocument, "supports-4k").Equals("true", StringComparison.OrdinalIgnoreCase);
			return rokuDevice2;
		}
		catch
		{
			return null;
		}
	}

	private string GetXmlTag(XmlDocument doc, string tag)
	{
		XmlNodeList elementsByTagName = doc.GetElementsByTagName(tag);
		if (elementsByTagName.Count <= 0 || elementsByTagName[0] == null)
		{
			return "";
		}
		return elementsByTagName[0].InnerText.Trim();
	}

	private void ShowDeviceInfo(RokuDevice dev)
	{
		if (dev != null)
		{
			if (!dev.DevEnabled)
			{
				lblDeviceStatus.Text = $"Conectado: {dev.FriendlyName} ({dev.ModelName} · Roku OS {dev.OsVersion}) — ⚠ Modo Desarrollador APAGADO (ver Paso 1).";
				lblDeviceStatus.ForeColor = ErrorRed;
				return;
			}
			string text = (dev.SupportsHevcHint ? "Soporta 4K/HEVC" : "Modelo HD (TV en vivo y H.264)");
			lblDeviceStatus.Text = $"✓ Listo: {dev.FriendlyName} ({dev.ModelName} · OS {dev.OsVersion}) · Dev ON · {text}";
			lblDeviceStatus.ForeColor = SuccessGreen;
		}
	}

	private void BtnTest_Click(object sender, EventArgs e)
	{
		string ip = txtIp.Text.Trim();
		string user = txtUser.Text.Trim();
		string pass = txtPass.Text;
		if (string.IsNullOrEmpty(ip))
		{
			MessageBox.Show("Escribe la IP de tu Roku primero.", "Falta IP", MessageBoxButtons.OK, MessageBoxIcon.Exclamation);
			return;
		}
		SetBusy(busy: true, 30);
		Log("Probando conexión con " + ip + "...");
		ThreadPool.QueueUserWorkItem(delegate
		{
			RokuDevice dev = QueryDeviceInfo(ip);
			string authMsg = null;
			bool authOk = false;
			if (dev != null && dev.DevEnabled)
			{
				authOk = TestDigestAuth(ip, user, pass, out authMsg);
			}
			BeginInvoke((Action)delegate
			{
				if (dev == null)
				{
					lblDeviceStatus.Text = "✕ No se pudo conectar a " + ip + ". Revisa la IP y que estés en el mismo Wi-Fi.";
					lblDeviceStatus.ForeColor = ErrorRed;
					Log("Error: no hay respuesta ECP en " + ip + ":8060");
				}
				else
				{
					ShowDeviceInfo(dev);
					Log($"Roku detectado: {dev.FriendlyName} ({dev.ModelName}), OS {dev.OsVersion}, Dev={dev.DevEnabled}");
					if (dev.DevEnabled)
					{
						if (authOk)
						{
							SaveConfig();
							Log("✓ Autenticación correcta (rokudev).");
						}
						else
						{
							lblDeviceStatus.Text = "⚠ Roku conectado, pero contraseña incorrecta (" + authMsg + ").";
							lblDeviceStatus.ForeColor = WarnGold;
							Log("Error de contraseña: " + authMsg);
						}
					}
				}
				SetBusy(busy: false);
			});
		});
	}

	private void BtnInstall_Click(object sender, EventArgs e)
	{
		string ip = txtIp.Text.Trim();
		string user = txtUser.Text.Trim();
		string pass = txtPass.Text;
		if (string.IsNullOrEmpty(ip))
		{
			MessageBox.Show("Ingresa la IP de tu Roku en el Paso 2.", "Falta IP", MessageBoxButtons.OK, MessageBoxIcon.Exclamation);
			return;
		}
		if (string.IsNullOrEmpty(pass))
		{
			MessageBox.Show("Ingresa la contraseña de desarrollador del Roku.", "Falta contraseña", MessageBoxButtons.OK, MessageBoxIcon.Exclamation);
			return;
		}
		string pkgName;
		byte[] pkgBytes = GetPackageBytes(out pkgName);
		if (pkgBytes == null)
		{
			MessageBox.Show("No se encontró el archivo ZIP para instalar.", "Error", MessageBoxButtons.OK, MessageBoxIcon.Hand);
			return;
		}
		SaveConfig();
		SetBusy(busy: true, 15);
		Log($"Iniciando instalación de {pkgName} ({pkgBytes.Length:N0} bytes) en {ip}...");
		ThreadPool.QueueUserWorkItem(delegate
		{
			try
			{
				RokuDevice dev = QueryDeviceInfo(ip);
				if (dev == null)
				{
					FinishInstallError("No se encontró ningún Roku en " + ip + ". Verifica la IP y la red Wi-Fi.");
				}
				else if (!dev.DevEnabled)
				{
					FinishInstallError("El Modo Desarrollador está apagado en ese Roku. Completa el Paso 1 primero.");
				}
				else
				{
					BeginInvoke((Action)delegate
					{
						progressBar.Value = 35;
						ShowDeviceInfo(dev);
					});
					Log("Solicitando desafío de autenticación (Digest)...");
					string digestChallenge = GetDigestChallenge(ip);
					if (string.IsNullOrEmpty(digestChallenge))
					{
						FinishInstallError("El puerto 80 del instalador no respondió. Reinicia el Roku e inténtalo de nuevo.");
					}
					else
					{
						BeginInvoke((Action)delegate
						{
							progressBar.Value = 65;
						});
						Log("Subiendo paquete e instalando en el Roku...");
						string statusLine;
						string text = PostPluginInstall(ip, user, pass, digestChallenge, pkgName, pkgBytes, out statusLine);
						BeginInvoke((Action)delegate
						{
							progressBar.Value = 100;
						});
						if (statusLine.StartsWith("401"))
						{
							FinishInstallError("Contraseña incorrecta (HTTP 401). Verifica la clave que pusiste en Modo Desarrollador.");
						}
						else
						{
							string summary = ExtractRokuInstallResult(text);
							bool success = text.IndexOf("Install Success", StringComparison.OrdinalIgnoreCase) >= 0 || text.IndexOf("Identical to previous", StringComparison.OrdinalIgnoreCase) >= 0;
							BeginInvoke((Action)delegate
							{
								if (success)
								{
									Log("✓ " + summary);
									lblDeviceStatus.Text = "✓ ¡XuperTV instalada con éxito en " + dev.FriendlyName + "!";
									lblDeviceStatus.ForeColor = SuccessGreen;
									MessageBox.Show("¡XuperTV se instaló correctamente en tu Roku!\n\n" + summary, "Instalación Exitosa", MessageBoxButtons.OK, MessageBoxIcon.Asterisk);
								}
								else
								{
									Log("Respuesta del Roku: " + summary);
									MessageBox.Show("El Roku respondió:\n" + summary, "Resultado de Instalación", MessageBoxButtons.OK, MessageBoxIcon.Exclamation);
								}
								SetBusy(busy: false);
							});
						}
					}
				}
			}
			catch (Exception ex)
			{
				FinishInstallError("Error al instalar: " + ex.Message);
			}
		});
	}

	private void FinishInstallError(string msg)
	{
		BeginInvoke((Action)delegate
		{
			Log("✕ " + msg);
			lblDeviceStatus.Text = "✕ " + msg;
			lblDeviceStatus.ForeColor = ErrorRed;
			SetBusy(busy: false);
			MessageBox.Show(msg, "No se pudo instalar", MessageBoxButtons.OK, MessageBoxIcon.Hand);
		});
	}

	private void BtnLaunch_Click(object sender, EventArgs e)
	{
		string ip = txtIp.Text.Trim();
		if (string.IsNullOrEmpty(ip))
		{
			return;
		}
		ThreadPool.QueueUserWorkItem(delegate
		{
			try
			{
				HttpWebRequest httpWebRequest = (HttpWebRequest)WebRequest.Create($"http://{ip}:8060/launch/dev");
				httpWebRequest.Method = "POST";
				httpWebRequest.ContentLength = 0L;
				httpWebRequest.Timeout = 3000;
				using ((HttpWebResponse)httpWebRequest.GetResponse())
				{
				}
				Log("Comando 'Abrir XuperTV' enviado al televisor.");
			}
			catch (Exception ex)
			{
				Log("No se pudo abrir en TV: " + ex.Message);
			}
		});
	}

	private string GetDigestChallenge(string ip)
	{
		try
		{
			HttpWebRequest httpWebRequest = (HttpWebRequest)WebRequest.Create($"http://{ip}/");
			httpWebRequest.Method = "GET";
			httpWebRequest.Timeout = 4000;
			using ((HttpWebResponse)httpWebRequest.GetResponse())
			{
				return null;
			}
		}
		catch (WebException ex)
		{
			if (ex.Response is HttpWebResponse { StatusCode: HttpStatusCode.Unauthorized } httpWebResponse)
			{
				return httpWebResponse.Headers["WWW-Authenticate"];
			}
			return null;
		}
	}

	private bool TestDigestAuth(string ip, string user, string pass, out string msg)
	{
		string digestChallenge = GetDigestChallenge(ip);
		if (string.IsNullOrEmpty(digestChallenge))
		{
			msg = "Sin respuesta del puerto 80";
			return false;
		}
		try
		{
			HttpWebRequest httpWebRequest = (HttpWebRequest)WebRequest.Create($"http://{ip}/");
			httpWebRequest.Method = "GET";
			httpWebRequest.Timeout = 4000;
			httpWebRequest.Headers["Authorization"] = BuildDigestHeader("GET", "/", user, pass, digestChallenge);
			using HttpWebResponse httpWebResponse = (HttpWebResponse)httpWebRequest.GetResponse();
			msg = httpWebResponse.StatusCode.ToString();
			return httpWebResponse.StatusCode == HttpStatusCode.OK;
		}
		catch (WebException ex)
		{
			HttpWebResponse httpWebResponse2 = ex.Response as HttpWebResponse;
			msg = ((httpWebResponse2 != null) ? ((int)httpWebResponse2.StatusCode + " " + httpWebResponse2.StatusDescription) : ex.Message);
			return false;
		}
	}

	private string PostPluginInstall(string ip, string user, string pass, string challenge, string fileName, byte[] fileBytes, out string statusLine)
	{
		string text = "----XuperBoundary" + Guid.NewGuid().ToString("N");
		byte[] bytes = Encoding.UTF8.GetBytes("--" + text + "\r\nContent-Disposition: form-data; name=\"mysubmit\"\r\n\r\nInstall\r\n--" + text + "\r\nContent-Disposition: form-data; name=\"archive\"; filename=\"" + fileName + "\"\r\nContent-Type: application/zip\r\n\r\n");
		byte[] bytes2 = Encoding.UTF8.GetBytes("\r\n--" + text + "--\r\n");
		HttpWebRequest httpWebRequest = (HttpWebRequest)WebRequest.Create($"http://{ip}/plugin_install");
		httpWebRequest.Method = "POST";
		httpWebRequest.Timeout = 45000;
		httpWebRequest.ContentType = "multipart/form-data; boundary=" + text;
		httpWebRequest.ContentLength = bytes.Length + fileBytes.Length + bytes2.Length;
		httpWebRequest.Headers["Authorization"] = BuildDigestHeader("POST", "/plugin_install", user, pass, challenge);
		using (Stream stream = httpWebRequest.GetRequestStream())
		{
			stream.Write(bytes, 0, bytes.Length);
			stream.Write(fileBytes, 0, fileBytes.Length);
			stream.Write(bytes2, 0, bytes2.Length);
		}
		try
		{
			using HttpWebResponse httpWebResponse = (HttpWebResponse)httpWebRequest.GetResponse();
			using StreamReader streamReader = new StreamReader(httpWebResponse.GetResponseStream(), Encoding.UTF8);
			statusLine = (int)httpWebResponse.StatusCode + " " + httpWebResponse.StatusDescription;
			return streamReader.ReadToEnd();
		}
		catch (WebException ex)
		{
			if (ex.Response is HttpWebResponse httpWebResponse2)
			{
				statusLine = (int)httpWebResponse2.StatusCode + " " + httpWebResponse2.StatusDescription;
				using StreamReader streamReader2 = new StreamReader(httpWebResponse2.GetResponseStream(), Encoding.UTF8);
				return streamReader2.ReadToEnd();
			}
			throw;
		}
	}

	private string BuildDigestHeader(string method, string uri, string user, string pass, string challenge)
	{
		string text = ParseDigestParam(challenge, "realm");
		string text2 = ParseDigestParam(challenge, "nonce");
		string text3 = ParseDigestParam(challenge, "qop");
		string text4 = ParseDigestParam(challenge, "opaque");
		string text5 = "00000001";
		string text6 = Guid.NewGuid().ToString("N").Substring(0, 16);
		string text7 = Md5Hex(user + ":" + text + ":" + pass);
		string text8 = Md5Hex(method + ":" + uri);
		StringBuilder stringBuilder = new StringBuilder();
		stringBuilder.AppendFormat("Digest username=\"{0}\", realm=\"{1}\", nonce=\"{2}\", uri=\"{3}\"", user, text, text2, uri);
		string arg;
		if (!string.IsNullOrEmpty(text3))
		{
			string text9 = (text3.Contains("auth") ? "auth" : text3.Split(',')[0].Trim());
			arg = Md5Hex(text7 + ":" + text2 + ":" + text5 + ":" + text6 + ":" + text9 + ":" + text8);
			stringBuilder.AppendFormat(", qop={0}, nc={1}, cnonce=\"{2}\"", text9, text5, text6);
		}
		else
		{
			arg = Md5Hex(text7 + ":" + text2 + ":" + text8);
		}
		stringBuilder.AppendFormat(", response=\"{0}\"", arg);
		if (!string.IsNullOrEmpty(text4))
		{
			stringBuilder.AppendFormat(", opaque=\"{0}\"", text4);
		}
		return stringBuilder.ToString();
	}

	private string ParseDigestParam(string challenge, string key)
	{
		Match match = Regex.Match(challenge, key + "=\"([^\"]*)\"");
		if (match.Success)
		{
			return match.Groups[1].Value;
		}
		Match match2 = Regex.Match(challenge, key + "=([^,\\s]+)");
		if (!match2.Success)
		{
			return "";
		}
		return match2.Groups[1].Value;
	}

	private string Md5Hex(string input)
	{
		using MD5 mD = MD5.Create();
		byte[] array = mD.ComputeHash(Encoding.UTF8.GetBytes(input));
		StringBuilder stringBuilder = new StringBuilder(array.Length * 2);
		byte[] array2 = array;
		foreach (byte b in array2)
		{
			stringBuilder.Append(b.ToString("x2"));
		}
		return stringBuilder.ToString();
	}

	private string ExtractRokuInstallResult(string html)
	{
		MatchCollection matchCollection = Regex.Matches(html, "<font[^>]*>(.*?)</font>", RegexOptions.IgnoreCase | RegexOptions.Singleline);
		List<string> list = new List<string>();
		foreach (Match item in matchCollection)
		{
			string text = Regex.Replace(item.Groups[1].Value, "<[^>]+>", "").Trim();
			if (!string.IsNullOrEmpty(text) && !list.Contains(text))
			{
				list.Add(text);
			}
		}
		if (list.Count > 0)
		{
			return string.Join(" ", list.ToArray());
		}
		if (html.Length <= 250)
		{
			return html;
		}
		return html.Substring(0, 250);
	}

	[STAThread]
	public static void Main()
	{
		Application.EnableVisualStyles();
		Application.SetCompatibleTextRenderingDefault(defaultValue: false);
		Application.Run(new MainForm());
	}
}
