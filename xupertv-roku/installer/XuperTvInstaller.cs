using System;
using System.Collections.Generic;
using System.Drawing;
using System.IO;
using System.IO.Compression;
using System.Net;
using System.Net.NetworkInformation;
using System.Net.Sockets;
using System.Reflection;
using System.Runtime.InteropServices;
using Microsoft.Win32.SafeHandles;
using System.Security.Cryptography;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;
using System.Windows.Forms;
using System.Xml;

namespace XuperTvInstaller
{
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
            string dev = DevEnabled ? "Dev ON" : "Dev OFF";
            return string.Format("{0} ({1}) - {2} [{3}]", FriendlyName, ModelName, Ip, dev);
        }
    }

    // Estado de selección y propiedad de archivos, sin dependencias de WinForms.
    // Sus consumidores de producción se serializan en el hilo del formulario.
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

    public class MainForm : Form
    {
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

        private readonly PackageSelection<UpdateAuthority> packageSelection =
            new PackageSelection<UpdateAuthority>();
        private const string EmbeddedZipResourceName = "XuperTV-v3-fixed.zip";
        private static readonly int EmbeddedBuildVersion = ReadEmbeddedBuildVersion();
        private static readonly string BuildLabel = EmbeddedBuildVersion > 0
            ? "Compilación v" + EmbeddedBuildVersion : "Versión sin identificar";
        private const string GitHubManifestUrl = "https://raw.githubusercontent.com/hgarpersonal-ops/XpertvPortRoku/main/XuperTV%20Roku%20vmanguangua%20fixed/manifest";
        private static readonly string[] GitHubZipUrls = new[]
        {
            "https://raw.githubusercontent.com/hgarpersonal-ops/XpertvPortRoku/main/XuperTV-vManguangua-fixed.zip",
            "https://raw.githubusercontent.com/hgarpersonal-ops/XpertvPortRoku/main/XuperTV-v3-fixed.zip"
        };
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
            try { ServicePointManager.SecurityProtocol = (SecurityProtocolType)3072 | SecurityProtocolType.Tls; } catch { }
            InitializeUi();
            LoadSavedConfig();
            this.FormClosed += (s, e) =>
            {
                Interlocked.Increment(ref packageEpoch);
                try { RetireDownload(); }
                finally { packageSelection.Dispose(); }
            };
            this.Shown += (s, e) =>
            {
                packageSelection.RetryRetirements(Log);
                CheckGitHubUpdate(false);
            };
        }

        private void InitializeUi()
        {
            this.Text = "XuperTV - " + BuildLabel + " Edición Manguangua (by wastrike)";
            this.Size = new Size(740, 720);
            this.MinimumSize = new Size(700, 680);
            this.StartPosition = FormStartPosition.CenterScreen;
            this.BackColor = BgDark;
            this.ForeColor = TextLight;
            this.Font = new Font("Segoe UI", 9.5f);
            this.FormBorderStyle = FormBorderStyle.FixedSingle;
            this.MaximizeBox = false;

            // Header
            Panel header = new Panel { Dock = DockStyle.Top, Height = 76, BackColor = Color.FromArgb(6, 11, 24) };
            Panel accentBar = new Panel { Dock = DockStyle.Bottom, Height = 2, BackColor = AccentBlue };
            header.Controls.Add(accentBar);

            Label lblTitle = new Label
            {
                Text = "XuperTV  ·  " + BuildLabel,
                Font = new Font("Segoe UI", 15f, FontStyle.Bold),
                ForeColor = TextLight,
                Location = new Point(22, 12),
                AutoSize = true
            };
            Label lblSub = new Label
            {
                Text = "Edición Manguangua (by wastrike)  ·  Instalador con OTA GitHub",
                Font = new Font("Segoe UI", 9.5f),
                ForeColor = AccentBlue,
                Location = new Point(24, 42),
                AutoSize = true
            };
            header.Controls.Add(lblTitle);
            header.Controls.Add(lblSub);
            this.Controls.Add(header);

            int y = 90;

            // Step 1 Card
            Panel card1 = CreateCard(20, y, 684, 108);
            card1.Controls.Add(CreateStepBadge("PASO 1", 14, 12));
            card1.Controls.Add(new Label
            {
                Text = "Activa el Modo Desarrollador en tu Roku (solo la primera vez)",
                Font = new Font("Segoe UI", 10.5f, FontStyle.Bold),
                ForeColor = TextLight,
                Location = new Point(92, 12),
                AutoSize = true
            });
            card1.Controls.Add(new Label
            {
                Text = "En el control remoto (desde Inicio):  Home ×3  →  Arriba ×2  →  Derecha  Izquierda  Derecha  Izquierda  Derecha\n" +
                       "Acepta los términos, pon una contraseña (ej: abcd) y espera a que el Roku se reinicie.",
                ForeColor = TextMuted,
                Location = new Point(14, 44),
                Size = new Size(656, 52)
            });
            this.Controls.Add(card1);
            y += 120;

            // Step 2 Card
            Panel card2 = CreateCard(20, y, 684, 198);
            card2.Controls.Add(CreateStepBadge("PASO 2", 14, 12));
            card2.Controls.Add(new Label
            {
                Text = "Conecta con tu dispositivo Roku",
                Font = new Font("Segoe UI", 10.5f, FontStyle.Bold),
                ForeColor = TextLight,
                Location = new Point(92, 12),
                AutoSize = true
            });

            btnScan = CreateButton("Buscar Roku en la red", 476, 10, 192, 30, InputBg);
            btnScan.Click += BtnScan_Click;
            card2.Controls.Add(btnScan);

            card2.Controls.Add(new Label { Text = "Dispositivos:", ForeColor = TextMuted, Location = new Point(14, 52), AutoSize = true });
            cmbDevices = new ComboBox
            {
                Location = new Point(115, 49),
                Size = new Size(553, 26),
                DropDownStyle = ComboBoxStyle.DropDownList,
                BackColor = InputBg,
                ForeColor = TextLight,
                FlatStyle = FlatStyle.Flat
            };
            cmbDevices.SelectedIndexChanged += (s, e) =>
            {
                RokuDevice dev = cmbDevices.SelectedItem as RokuDevice;
                if (dev != null)
                {
                    txtIp.Text = dev.Ip;
                    ShowDeviceInfo(dev);
                }
            };
            card2.Controls.Add(cmbDevices);

            card2.Controls.Add(new Label { Text = "IP del Roku:", ForeColor = TextMuted, Location = new Point(14, 90), AutoSize = true });
            txtIp = CreateTextBox(115, 87, 170);
            card2.Controls.Add(txtIp);

            card2.Controls.Add(new Label { Text = "Usuario:", ForeColor = TextMuted, Location = new Point(300, 90), AutoSize = true });
            txtUser = CreateTextBox(362, 87, 92);
            txtUser.Text = "rokudev";
            card2.Controls.Add(txtUser);

            card2.Controls.Add(new Label { Text = "Contraseña:", ForeColor = TextMuted, Location = new Point(468, 90), AutoSize = true });
            txtPass = CreateTextBox(552, 87, 116);
            txtPass.UseSystemPasswordChar = true;
            card2.Controls.Add(txtPass);

            chkShowPass = new CheckBox
            {
                Text = "Mostrar clave",
                ForeColor = TextMuted,
                Location = new Point(552, 118),
                AutoSize = true
            };
            chkShowPass.CheckedChanged += (s, e) => { txtPass.UseSystemPasswordChar = !chkShowPass.Checked; };
            card2.Controls.Add(chkShowPass);

            btnTest = CreateButton("Probar conexión y clave", 115, 118, 210, 30, InputBg);
            btnTest.Click += BtnTest_Click;
            card2.Controls.Add(btnTest);

            lblDeviceStatus = new Label
            {
                Text = "Ingresa la IP de tu Roku (Configuración → Red → Acerca de) o pulsa 'Buscar Roku en la red'.",
                ForeColor = TextMuted,
                Location = new Point(14, 156),
                Size = new Size(654, 36)
            };
            card2.Controls.Add(lblDeviceStatus);
            this.Controls.Add(card2);
            y += 210;

            // Step 3 Card
            Panel card3 = CreateCard(20, y, 684, 128);
            card3.Controls.Add(CreateStepBadge("PASO 3", 14, 12));
            card3.Controls.Add(new Label
            {
                Text = "Paquete e Instalación",
                Font = new Font("Segoe UI", 10.5f, FontStyle.Bold),
                ForeColor = TextLight,
                Location = new Point(92, 12),
                AutoSize = true
            });

            lblZipInfo = new Label
            {
                Text = HasEmbeddedZip() ? "Paquete integrado: " + BuildLabel + " · Manguangua" : "Ningún paquete seleccionado",
                ForeColor = SuccessGreen,
                Location = new Point(14, 44),
                Size = new Size(340, 24)
            };
            card3.Controls.Add(lblZipInfo);

            btnCheckOta = CreateButton("GitHub OTA", 360, 40, 102, 28, InputBg);
            btnCheckOta.Click += (s, e) => CheckGitHubUpdate(true);
            card3.Controls.Add(btnCheckOta);

            btnBrowseZip = CreateButton("Otro ZIP...", 468, 40, 96, 28, InputBg);
            btnBrowseZip.Click += BtnBrowseZip_Click;
            card3.Controls.Add(btnBrowseZip);

            btnUseBuiltIn = CreateButton("Usar incluido", 572, 40, 96, 28, InputBg);
            btnUseBuiltIn.Visible = HasEmbeddedZip();
            btnUseBuiltIn.Click += (s, e) =>
            {
                Interlocked.Increment(ref packageEpoch);
                packageSelection.SelectEmbedded(Log);
                lblZipInfo.Text = "Paquete integrado: " + BuildLabel + " · Manguangua";
                lblZipInfo.ForeColor = SuccessGreen;
            };
            card3.Controls.Add(btnUseBuiltIn);

            btnInstall = CreateButton("Instalar XuperTV en el Roku", 14, 78, 456, 38, AccentBlue);
            btnInstall.Font = new Font("Segoe UI", 10.5f, FontStyle.Bold);
            btnInstall.Click += BtnInstall_Click;
            card3.Controls.Add(btnInstall);

            btnLaunch = CreateButton("Abrir en TV", 482, 78, 186, 38, InputBg);
            btnLaunch.Click += BtnLaunch_Click;
            card3.Controls.Add(btnLaunch);
            this.Controls.Add(card3);
            y += 138;

            progressBar = new ProgressBar
            {
                Location = new Point(20, y),
                Size = new Size(684, 10),
                Style = ProgressBarStyle.Continuous
            };
            this.Controls.Add(progressBar);
            y += 18;

            txtLog = new TextBox
            {
                Location = new Point(20, y),
                Size = new Size(684, 114),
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

        private Panel CreateCard(int x, int y, int w, int h)
        {
            return new Panel { Location = new Point(x, y), Size = new Size(w, h), BackColor = CardBg };
        }

        private Label CreateStepBadge(string text, int x, int y)
        {
            return new Label
            {
                Text = text,
                BackColor = AccentBlue,
                ForeColor = Color.White,
                Font = new Font("Segoe UI", 8.5f, FontStyle.Bold),
                TextAlign = ContentAlignment.MiddleCenter,
                Location = new Point(x, y),
                Size = new Size(68, 22)
            };
        }

        private TextBox CreateTextBox(int x, int y, int w)
        {
            return new TextBox
            {
                Location = new Point(x, y),
                Size = new Size(w, 25),
                BackColor = InputBg,
                ForeColor = TextLight,
                BorderStyle = BorderStyle.FixedSingle
            };
        }

        private Button CreateButton(string text, int x, int y, int w, int h, Color bg)
        {
            Button b = new Button
            {
                Text = text,
                Location = new Point(x, y),
                Size = new Size(w, h),
                BackColor = bg,
                ForeColor = Color.White,
                FlatStyle = FlatStyle.Flat,
                Cursor = Cursors.Hand
            };
            b.FlatAppearance.BorderSize = 0;
            return b;
        }

        private void Log(string msg)
        {
            if (this.InvokeRequired)
            {
                this.BeginInvoke(new Action<string>(Log), msg);
                return;
            }
            txtLog.AppendText(string.Format("[{0:HH:mm:ss}] {1}{2}", DateTime.Now, msg, Environment.NewLine));
        }

        private void SetBusy(bool busy, int progress = 0)
        {
            if (this.InvokeRequired)
            {
                this.BeginInvoke(new Action<bool, int>(SetBusy), busy, progress);
                return;
            }
            btnScan.Enabled = !busy;
            btnTest.Enabled = !busy;
            btnInstall.Enabled = !busy;
            btnLaunch.Enabled = !busy;
            btnBrowseZip.Enabled = !busy;
            if (btnCheckOta != null) btnCheckOta.Enabled = !busy;
            progressBar.Value = Math.Max(0, Math.Min(100, progress));
        }

        private string ConfigPath()
        {
            string dir = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "XuperTV");
            return Path.Combine(dir, "installer.cfg");
        }

        private void LoadSavedConfig()
        {
            try
            {
                string path = ConfigPath();
                if (File.Exists(path))
                {
                    string[] lines = File.ReadAllLines(path);
                    if (lines.Length >= 1 && !string.IsNullOrWhiteSpace(lines[0])) txtIp.Text = lines[0].Trim();
                    if (lines.Length >= 2 && !string.IsNullOrWhiteSpace(lines[1])) txtUser.Text = lines[1].Trim();
                }
            }
            catch { }
        }

        private void SaveConfig()
        {
            try
            {
                string path = ConfigPath();
                Directory.CreateDirectory(Path.GetDirectoryName(path));
                File.WriteAllLines(path, new[] { txtIp.Text.Trim(), txtUser.Text.Trim() });
            }
            catch { }
        }

        private static int ReadEmbeddedBuildVersion()
        {
            try
            {
                using (Stream stream = Assembly.GetExecutingAssembly().GetManifestResourceStream(EmbeddedZipResourceName))
                {
                    if (stream == null) return 0;
                    using (ZipArchive archive = new ZipArchive(stream, ZipArchiveMode.Read))
                    {
                        ZipArchiveEntry manifest = archive.GetEntry("manifest");
                        if (manifest == null) return 0;
                        using (StreamReader reader = new StreamReader(manifest.Open(), Encoding.UTF8))
                        {
                            Match match = Regex.Match(reader.ReadToEnd(), @"(?m)^build_version=([0-9]+)\r?$");
                            int version;
                            if (match.Success && int.TryParse(match.Groups[1].Value, out version) && version > 0)
                                return version;
                        }
                    }
                }
            }
            catch (InvalidDataException) { }
            catch (IOException) { }
            return 0;
        }

        private bool HasEmbeddedZip()
        {
            return Assembly.GetExecutingAssembly().GetManifestResourceInfo(EmbeddedZipResourceName) != null;
        }

        private byte[] GetPackageBytes(out string fileName)
        {
            if (packageSelection.Path != null)
            {
                fileName = Path.GetFileName(packageSelection.Path);
                return packageSelection.ReadSelected(() => updateAuthority, HasUpdateAuthority,
                    (path, authority) =>
                    {
                        byte[] bytes = PackageSelection<UpdateAuthority>.ReadAuthorizedBytes(
                            path, authority.Size, authority.Sha256);
                        ValidateUpdatePackage(bytes, authority.Version, UpdateLimits);
                        return bytes;
                    });
            }
            using (Stream s = Assembly.GetExecutingAssembly().GetManifestResourceStream(EmbeddedZipResourceName))
            {
                if (s != null)
                {
                    fileName = EmbeddedZipResourceName;
                    using (MemoryStream ms = new MemoryStream())
                    {
                        s.CopyTo(ms);
                        return ms.ToArray();
                    }
                }
            }
            string localZip = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, EmbeddedZipResourceName);
            if (File.Exists(localZip))
            {
                fileName = EmbeddedZipResourceName;
                return File.ReadAllBytes(localZip);
            }
            fileName = null;
            return null;
        }

        private void BtnBrowseZip_Click(object sender, EventArgs e)
        {
            using (OpenFileDialog dlg = new OpenFileDialog())
            {
                dlg.Filter = "Paquete Roku (*.zip)|*.zip";
                dlg.Title = "Selecciona el archivo .zip de la aplicación Roku";
                if (dlg.ShowDialog() == DialogResult.OK)
                {
                    if (!packageSelection.SelectManual(dlg.FileName, Log))
                    {
                        Log("No se puede convertir un paquete administrado en manual.");
                        return;
                    }
                    Interlocked.Increment(ref packageEpoch);
                    lblZipInfo.Text = "Paquete externo: " + Path.GetFileName(packageSelection.Path);
                    lblZipInfo.ForeColor = AccentBlue;
                }
            }
        }

        private long packageEpoch;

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

        private static readonly AdmissionLimits UpdateLimits = new AdmissionLimits(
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
                uri.Scheme == Uri.UriSchemeHttps && uri.UserInfo.Length == 0 &&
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
            internal int Local, End, Length, Compressed, DataStart, Method;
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
                    Length = (int)expanded, Compressed = (int)compressed, Crc = crc,
                    DataStart = dataStart, Method = method });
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

        // Valida la estructura raw DEFLATE sin almacenar los bytes expandidos.
        // ZipArchive conserva la responsabilidad de decodificar y verificar CRC.
        private sealed class DeflateBoundary
        {
            private readonly byte[] bytes;
            private readonly int start, bitLimit;
            private int position, expanded;
            private readonly int expected;
            private readonly int[] lengths = new int[318];
            private readonly int[] alphabet = new int[19];
            private readonly Huffman codes = new Huffman(19);
            private readonly Huffman literals = new Huffman(288);
            private readonly Huffman distances = new Huffman(32);
            private static readonly int[] LengthBase =
                { 3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 15, 17, 19, 23, 27, 31, 35, 43,
                    51, 59, 67, 83, 99, 115, 131, 163, 195, 227, 258 };
            private static readonly int[] LengthExtra =
                { 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3,
                    3, 3, 4, 4, 4, 4, 5, 5, 5, 5, 0 };
            private static readonly int[] DistanceBase =
                { 1, 2, 3, 4, 5, 7, 9, 13, 17, 25, 33, 49, 65, 97, 129, 193,
                    257, 385, 513, 769, 1025, 1537, 2049, 3073, 4097, 6145,
                    8193, 12289, 16385, 24577 };
            private static readonly int[] CodeOrder =
                { 16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15 };
            private static readonly Huffman FixedLiterals = CreateFixedLiterals();
            private static readonly Huffman FixedDistances = CreateFixedDistances();

            private DeflateBoundary(byte[] bytes, int start, int count, int expected)
            {
                this.bytes = bytes;
                this.start = start;
                this.expected = expected;
                bitLimit = checked(count * 8);
            }

            internal static void Verify(byte[] bytes, int start, int count, int expected)
            {
                new DeflateBoundary(bytes, start, count, expected).Scan();
            }

            private int Read(int count)
            {
                RequireUpdate(count <= bitLimit - position, "Flujo DEFLATE truncado");
                int value = 0;
                for (int i = 0; i < count; i++, position++)
                    value |= ((bytes[start + position / 8] >> (position % 8)) & 1) << i;
                return value;
            }

            private void AddExpanded(int count)
            {
                RequireUpdate(count <= expected - expanded, "Longitud DEFLATE excedida");
                expanded += count;
            }

            // Tabla canónica: memoria constante y reutilizada por todos los bloques.
            private sealed class Huffman
            {
                private readonly int[] counts = new int[16];
                private readonly int[] offsets = new int[16];
                private readonly int[] symbols;
                private int maximum;

                internal Huffman(int capacity) { symbols = new int[capacity]; }

                internal void Build(int[] source, int start, int length,
                    bool allowEmpty, bool allowSingle)
                {
                    Array.Clear(counts, 0, counts.Length);
                    maximum = 0;
                    for (int i = 0; i < length; i++)
                    {
                        int bits = source[start + i];
                        if (bits == 0) continue;
                        counts[bits]++;
                        maximum = Math.Max(maximum, bits);
                    }
                    RequireUpdate(maximum != 0 || allowEmpty, "Árbol DEFLATE vacío");
                    if (maximum == 0) return;
                    int remaining = 1, offset = 0;
                    for (int bits = 1; bits <= maximum; bits++)
                    {
                        remaining = remaining * 2 - counts[bits];
                        RequireUpdate(remaining >= 0, "Árbol DEFLATE sobresuscrito");
                        offsets[bits] = offset;
                        offset += counts[bits];
                    }
                    RequireUpdate(remaining == 0 || (allowSingle && maximum == 1),
                        "Árbol DEFLATE incompleto");
                    for (int i = 0; i < length; i++)
                    {
                        int bits = source[start + i];
                        if (bits != 0) symbols[offsets[bits]++] = i;
                    }
                }

                internal int Decode(DeflateBoundary input)
                {
                    int code = 0, first = 0, index = 0;
                    for (int bits = 1; bits <= maximum; bits++)
                    {
                        code = (code << 1) | input.Read(1);
                        int count = counts[bits];
                        if (code >= first && code - first < count)
                            return symbols[index + code - first];
                        index += count;
                        first = (first + count) << 1;
                    }
                    throw new InvalidDataException("Código DEFLATE inválido");
                }
            }

            private static Huffman CreateFixedLiterals()
            {
                int[] fixedLengths = new int[288];
                for (int i = 0; i < fixedLengths.Length; i++)
                    fixedLengths[i] = i < 144 ? 8 : i < 256 ? 9 : i < 280 ? 7 : 8;
                var tree = new Huffman(fixedLengths.Length);
                tree.Build(fixedLengths, 0, fixedLengths.Length, false, false);
                return tree;
            }

            private static Huffman CreateFixedDistances()
            {
                int[] fixedLengths = new int[32];
                for (int i = 0; i < fixedLengths.Length; i++) fixedLengths[i] = 5;
                var tree = new Huffman(fixedLengths.Length);
                tree.Build(fixedLengths, 0, fixedLengths.Length, false, false);
                return tree;
            }

            private void ReadDynamicTrees()
            {
                int literalCount = Read(5) + 257, distanceCount = Read(5) + 1;
                int codeCount = Read(4) + 4;
                RequireUpdate(literalCount <= 286, "Cantidad de literales DEFLATE inválida");
                Array.Clear(alphabet, 0, alphabet.Length);
                for (int i = 0; i < codeCount; i++) alphabet[CodeOrder[i]] = Read(3);
                codes.Build(alphabet, 0, alphabet.Length, false, false);
                int total = literalCount + distanceCount;
                for (int index = 0; index < total;)
                {
                    int value = codes.Decode(this), repeat = 1;
                    if (value == 16)
                    {
                        RequireUpdate(index > 0, "Repetición DEFLATE sin precedente");
                        value = lengths[index - 1];
                        repeat = Read(2) + 3;
                    }
                    else if (value == 17) { value = 0; repeat = Read(3) + 3; }
                    else if (value == 18) { value = 0; repeat = Read(7) + 11; }
                    RequireUpdate(repeat <= total - index, "Repetición DEFLATE excedida");
                    while (repeat-- > 0) lengths[index++] = value;
                }
                RequireUpdate(lengths[256] != 0, "Árbol DEFLATE sin EOB");
                literals.Build(lengths, 0, literalCount, false, true);
                distances.Build(lengths, literalCount, distanceCount, true, true);
            }

            private void ScanCompressed(Huffman literal, Huffman distance)
            {
                while (true)
                {
                    int symbol = literal.Decode(this);
                    if (symbol < 256) { AddExpanded(1); continue; }
                    if (symbol == 256) return;
                    RequireUpdate(symbol <= 285, "Longitud DEFLATE reservada");
                    int index = symbol - 257;
                    int length = LengthBase[index] + Read(LengthExtra[index]);
                    int code = distance.Decode(this);
                    RequireUpdate(code < 30, "Distancia DEFLATE reservada");
                    int offset = DistanceBase[code] + Read(code < 4 ? 0 : code / 2 - 1);
                    RequireUpdate(offset <= expanded, "Distancia DEFLATE sin historial");
                    AddExpanded(length);
                }
            }

            private void Scan()
            {
                bool final;
                do
                {
                    final = Read(1) != 0;
                    int type = Read(2);
                    if (type == 0)
                    {
                        Read((8 - position % 8) % 8);
                        int length = Read(16), complement = Read(16);
                        RequireUpdate((length ^ complement) == 65535, "LEN/NLEN DEFLATE inválido");
                        RequireUpdate(length <= (bitLimit - position) / 8, "Bloque DEFLATE truncado");
                        AddExpanded(length);
                        position += length * 8;
                    }
                    else if (type == 1) ScanCompressed(FixedLiterals, FixedDistances);
                    else if (type == 2)
                    {
                        ReadDynamicTrees();
                        ScanCompressed(literals, distances);
                    }
                    else throw new InvalidDataException("Tipo de bloque DEFLATE reservado");
                } while (!final);
                // Los bits restantes del último byte no tienen valor obligatorio.
                RequireUpdate((position + 7) / 8 == bitLimit / 8, "Bytes posteriores a DEFLATE final");
                RequireUpdate(expanded == expected, "Longitud DEFLATE inconsistente");
            }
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
                    if (member.Method == 8)
                        DeflateBoundary.Verify(bytes, member.DataStart, member.Compressed, member.Length);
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
            PackageSelection<UpdateAuthority>.VerifyIdentity(bytes, authority.Size, authority.Sha256);
        }

        private bool CurrentUpdate(long request, long selection, UpdateAuthority authority)
        {
            return Interlocked.Read(ref updateEpoch) == request &&
                Interlocked.Read(ref packageEpoch) == selection &&
                object.ReferenceEquals(updateAuthority, authority);
        }


        private void RetireDownload()
        {
            packageSelection.SelectEmbedded(Log);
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
            ThreadPool.QueueUserWorkItem(_ =>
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
                        string outZip = Path.Combine(PackageSelection<UpdateAuthority>.PackageRoot, "XuperTV-GitHub-v" + authority.Version + "-" + Guid.NewGuid().ToString("N") + ".zip");
                        if (!packageSelection.Publish(outZip, zipBytes, authority,
                            () => CurrentUpdate(request, selection, authority) && HasUpdateAuthority(authority),
                            Log)) return;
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

        private void BtnScan_Click(object sender, EventArgs e)
        {
            SetBusy(true, 15);
            Log("Buscando dispositivos Roku en tu red local...");
            ThreadPool.QueueUserWorkItem(_ =>
            {
                List<RokuDevice> found = DiscoverRokus();
                this.BeginInvoke(new Action(() =>
                {
                    discovered.Clear();
                    cmbDevices.Items.Clear();
                    foreach (var d in found)
                    {
                        discovered.Add(d);
                        cmbDevices.Items.Add(d);
                    }
                    if (found.Count > 0)
                    {
                        cmbDevices.SelectedIndex = 0;
                        Log(string.Format("Se encontró {0} Roku(s).", found.Count));
                    }
                    else
                    {
                        lblDeviceStatus.Text = "No se detectó automáticamente. Verifica Wi-Fi o escribe la IP manualmente.";
                        lblDeviceStatus.ForeColor = WarnGold;
                        Log("No se detectaron Rokus automáticamente. Ingresa la IP manual.");
                    }
                    SetBusy(false, 0);
                }));
            });
        }

        private List<RokuDevice> DiscoverRokus()
        {
            HashSet<string> ips = new HashSet<string>();
            // 1. Fast SSDP multicast discovery
            try
            {
                using (UdpClient udp = new UdpClient())
                {
                    udp.Client.ReceiveTimeout = 1800;
                    udp.EnableBroadcast = true;
                    byte[] req = Encoding.ASCII.GetBytes(
                        "M-SEARCH * HTTP/1.1\r\n" +
                        "HOST: 239.255.255.250:1900\r\n" +
                        "MAN: \"ssdp:discover\"\r\n" +
                        "ST: roku:ecp\r\n" +
                        "MX: 2\r\n\r\n");
                    IPEndPoint ep = new IPEndPoint(IPAddress.Parse("239.255.255.250"), 1900);
                    udp.Send(req, req.Length, ep);
                    DateTime until = DateTime.UtcNow.AddMilliseconds(2200);
                    while (DateTime.UtcNow < until)
                    {
                        try
                        {
                            IPEndPoint remote = new IPEndPoint(IPAddress.Any, 0);
                            byte[] resp = udp.Receive(ref remote);
                            string txt = Encoding.ASCII.GetString(resp);
                            if (txt.IndexOf("roku", StringComparison.OrdinalIgnoreCase) >= 0)
                            {
                                ips.Add(remote.Address.ToString());
                            }
                        }
                        catch { break; }
                    }
                }
            }
            catch { }

            // 2. Parallel TCP 8060 fallback if SSDP returned nothing
            if (ips.Count == 0)
            {
                foreach (string subnet in GetLocalSubnets())
                {
                    object lockObj = new object();
                    List<ManualResetEvent> handles = new List<ManualResetEvent>();
                    for (int i = 1; i <= 254; i++)
                    {
                        string ip = subnet + "." + i;
                        ManualResetEvent ev = new ManualResetEvent(false);
                        handles.Add(ev);
                        ThreadPool.QueueUserWorkItem(state =>
                        {
                            try
                            {
                                using (TcpClient tcp = new TcpClient())
                                {
                                    IAsyncResult ar = tcp.BeginConnect(ip, 8060, null, null);
                                    if (ar.AsyncWaitHandle.WaitOne(350))
                                    {
                                        tcp.EndConnect(ar);
                                        lock (lockObj) { ips.Add(ip); }
                                    }
                                }
                            }
                            catch { }
                            finally { ((ManualResetEvent)state).Set(); }
                        }, ev);
                        if (handles.Count >= 64)
                        {
                            WaitHandle.WaitAll(handles.ToArray());
                            handles.Clear();
                        }
                    }
                    if (handles.Count > 0) WaitHandle.WaitAll(handles.ToArray());
                }
            }

            List<RokuDevice> list = new List<RokuDevice>();
            foreach (string ip in ips)
            {
                RokuDevice dev = QueryDeviceInfo(ip);
                if (dev != null) list.Add(dev);
            }
            return list;
        }

        private List<string> GetLocalSubnets()
        {
            List<string> res = new List<string>();
            try
            {
                foreach (NetworkInterface ni in NetworkInterface.GetAllNetworkInterfaces())
                {
                    if (ni.OperationalStatus != OperationalStatus.Up) continue;
                    if (ni.NetworkInterfaceType == NetworkInterfaceType.Loopback) continue;
                    foreach (UnicastIPAddressInformation ua in ni.GetIPProperties().UnicastAddresses)
                    {
                        if (ua.Address.AddressFamily == AddressFamily.InterNetwork)
                        {
                            string[] parts = ua.Address.ToString().Split('.');
                            if (parts.Length == 4)
                            {
                                string sub = parts[0] + "." + parts[1] + "." + parts[2];
                                if (!res.Contains(sub)) res.Add(sub);
                            }
                        }
                    }
                }
            }
            catch { }
            return res;
        }

        private RokuDevice QueryDeviceInfo(string ip)
        {
            try
            {
                HttpWebRequest req = (HttpWebRequest)WebRequest.Create(string.Format("http://{0}:8060/query/device-info", ip));
                req.Timeout = 2500;
                using (HttpWebResponse resp = (HttpWebResponse)req.GetResponse())
                using (StreamReader sr = new StreamReader(resp.GetResponseStream(), Encoding.UTF8))
                {
                    string xml = sr.ReadToEnd();
                    XmlDocument doc = new XmlDocument();
                    doc.LoadXml(xml);
                    RokuDevice d = new RokuDevice { Ip = ip };
                    d.FriendlyName = GetXmlTag(doc, "friendly-device-name");
                    if (string.IsNullOrEmpty(d.FriendlyName)) d.FriendlyName = GetXmlTag(doc, "user-device-name");
                    d.ModelName = GetXmlTag(doc, "friendly-model-name");
                    if (string.IsNullOrEmpty(d.ModelName)) d.ModelName = GetXmlTag(doc, "model-name");
                    d.ModelNumber = GetXmlTag(doc, "model-number");
                    d.OsVersion = GetXmlTag(doc, "software-version");
                    d.DevEnabled = GetXmlTag(doc, "developer-enabled").Equals("true", StringComparison.OrdinalIgnoreCase);
                    d.VideoMode = GetXmlTag(doc, "video-mode");
                    d.SupportsHevcHint = d.VideoMode.IndexOf("2160", StringComparison.OrdinalIgnoreCase) >= 0 ||
                                         GetXmlTag(doc, "supports-4k").Equals("true", StringComparison.OrdinalIgnoreCase);
                    return d;
                }
            }
            catch (WebException ex)
            {
                if (ex.Response != null) ex.Response.Dispose();
                return null;
            }
            catch { return null; }
        }

        private string GetXmlTag(XmlDocument doc, string tag)
        {
            XmlNodeList nodes = doc.GetElementsByTagName(tag);
            return (nodes.Count > 0 && nodes[0] != null) ? nodes[0].InnerText.Trim() : "";
        }

        private void ShowDeviceInfo(RokuDevice dev)
        {
            if (dev == null) return;
            if (!dev.DevEnabled)
            {
                lblDeviceStatus.Text = string.Format("Conectado: {0} ({1} · Roku OS {2}) — ⚠ Modo Desarrollador APAGADO (ver Paso 1).",
                    dev.FriendlyName, dev.ModelName, dev.OsVersion);
                lblDeviceStatus.ForeColor = ErrorRed;
            }
            else
            {
                string note = dev.SupportsHevcHint ? "Soporta 4K/HEVC" : "Modelo HD (TV en vivo y H.264)";
                lblDeviceStatus.Text = string.Format("✓ Listo: {0} ({1} · OS {2}) · Dev ON · {3}",
                    dev.FriendlyName, dev.ModelName, dev.OsVersion, note);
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
                MessageBox.Show("Escribe la IP de tu Roku primero.", "Falta IP", MessageBoxButtons.OK, MessageBoxIcon.Warning);
                return;
            }
            SetBusy(true, 30);
            Log("Probando conexión con " + ip + "...");
            ThreadPool.QueueUserWorkItem(_ =>
            {
                RokuDevice dev = QueryDeviceInfo(ip);
                string authMsg = null;
                bool authOk = false;
                if (dev != null && dev.DevEnabled)
                {
                    authOk = TestDigestAuth(ip, user, pass, out authMsg);
                }
                this.BeginInvoke(new Action(() =>
                {
                    if (txtIp.Text.Trim() != ip || txtUser.Text.Trim() != user || txtPass.Text != pass)
                    {
                        Log("La configuración cambió durante la prueba. Se descarta el resultado.");
                        SetBusy(false, 0);
                        return;
                    }
                    if (dev == null)
                    {
                        lblDeviceStatus.Text = "✕ No se pudo conectar a " + ip + ". Revisa la IP y que estés en el mismo Wi-Fi.";
                        lblDeviceStatus.ForeColor = ErrorRed;
                        Log("Error: no hay respuesta ECP en " + ip + ":8060");
                    }
                    else
                    {
                        ShowDeviceInfo(dev);
                        Log(string.Format("Roku detectado: {0} ({1}), OS {2}, Dev={3}", dev.FriendlyName, dev.ModelName, dev.OsVersion, dev.DevEnabled));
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
                    SetBusy(false, 0);
                }));
            });
        }

        private void BtnInstall_Click(object sender, EventArgs e)
        {
            string ip = txtIp.Text.Trim();
            string user = txtUser.Text.Trim();
            string pass = txtPass.Text;
            if (string.IsNullOrEmpty(ip))
            {
                MessageBox.Show("Ingresa la IP de tu Roku en el Paso 2.", "Falta IP", MessageBoxButtons.OK, MessageBoxIcon.Warning);
                return;
            }
            if (string.IsNullOrEmpty(pass))
            {
                MessageBox.Show("Ingresa la contraseña de desarrollador del Roku.", "Falta contraseña", MessageBoxButtons.OK, MessageBoxIcon.Warning);
                return;
            }
            Interlocked.Increment(ref packageEpoch);
            string pkgName;
            byte[] pkgBytes;
            try { pkgBytes = GetPackageBytes(out pkgName); }
            catch (InvalidDataException error) { Log("Paquete rechazado: " + error.Message); return; }
            catch (IOException error) { Log("Paquete no disponible: " + error.Message); return; }
            catch (UnauthorizedAccessException error) { Log("Paquete no disponible: " + error.Message); return; }
            if (pkgBytes == null)
            {
                MessageBox.Show("No se encontró el archivo ZIP para instalar.", "Error", MessageBoxButtons.OK, MessageBoxIcon.Error);
                return;
            }

            SaveConfig();
            SetBusy(true, 15);
            Log(string.Format("Iniciando instalación de {0} ({1:N0} bytes) en {2}...", pkgName, pkgBytes.Length, ip));

            ThreadPool.QueueUserWorkItem(_ =>
            {
                try
                {
                    RokuDevice dev = QueryDeviceInfo(ip);
                    if (dev == null)
                    {
                        FinishInstallError("No se encontró ningún Roku en " + ip + ". Verifica la IP y la red Wi-Fi.");
                        return;
                    }
                    if (!dev.DevEnabled)
                    {
                        FinishInstallError("El Modo Desarrollador está apagado en ese Roku. Completa el Paso 1 primero.");
                        return;
                    }

                    this.BeginInvoke(new Action(() => { progressBar.Value = 35; ShowDeviceInfo(dev); }));
                    Log("Solicitando desafío de autenticación (Digest)...");
                    string authChallenge = GetDigestChallenge(ip);
                    if (string.IsNullOrEmpty(authChallenge))
                    {
                        FinishInstallError("El puerto 80 del instalador no respondió. Reinicia el Roku e inténtalo de nuevo.");
                        return;
                    }

                    this.BeginInvoke(new Action(() => { progressBar.Value = 65; }));
                    Log("Subiendo paquete e instalando en el Roku...");
                    string statusLine;
                    string htmlResp = PostPluginInstall(ip, user, pass, authChallenge, pkgName, pkgBytes, out statusLine);

                    this.BeginInvoke(new Action(() => { progressBar.Value = 100; }));

                    if (statusLine.StartsWith("401"))
                    {
                        FinishInstallError("Contraseña incorrecta (HTTP 401). Verifica la clave que pusiste en Modo Desarrollador.");
                        return;
                    }

                    string summary = ExtractRokuInstallResult(htmlResp);
                    bool success = htmlResp.IndexOf("Install Success", StringComparison.OrdinalIgnoreCase) >= 0 ||
                                   htmlResp.IndexOf("Identical to previous", StringComparison.OrdinalIgnoreCase) >= 0;

                    this.BeginInvoke(new Action(() =>
                    {
                        if (success)
                        {
                            Log("✓ " + summary);
                            lblDeviceStatus.Text = "✓ ¡XuperTV instalada con éxito en " + dev.FriendlyName + "!";
                            lblDeviceStatus.ForeColor = SuccessGreen;
                            MessageBox.Show("¡XuperTV se instaló correctamente en tu Roku!\n\n" + summary,
                                "Instalación Exitosa", MessageBoxButtons.OK, MessageBoxIcon.Information);
                        }
                        else
                        {
                            Log("Respuesta del Roku: " + summary);
                            MessageBox.Show("El Roku respondió:\n" + summary, "Resultado de Instalación",
                                MessageBoxButtons.OK, MessageBoxIcon.Warning);
                        }
                        SetBusy(false, 0);
                    }));
                }
                catch (Exception ex)
                {
                    FinishInstallError("Error al instalar: " + ex.Message);
                }
            });
        }

        private void FinishInstallError(string msg)
        {
            this.BeginInvoke(new Action(() =>
            {
                Log("✕ " + msg);
                lblDeviceStatus.Text = "✕ " + msg;
                lblDeviceStatus.ForeColor = ErrorRed;
                SetBusy(false, 0);
                MessageBox.Show(msg, "No se pudo instalar", MessageBoxButtons.OK, MessageBoxIcon.Error);
            }));
        }

        private void BtnLaunch_Click(object sender, EventArgs e)
        {
            string ip = txtIp.Text.Trim();
            if (string.IsNullOrEmpty(ip)) return;
            ThreadPool.QueueUserWorkItem(_ =>
            {
                try
                {
                    HttpWebRequest req = (HttpWebRequest)WebRequest.Create(string.Format("http://{0}:8060/launch/dev", ip));
                    req.Method = "POST";
                    req.ContentLength = 0;
                    req.Timeout = 3000;
                    using (HttpWebResponse resp = (HttpWebResponse)req.GetResponse()) { }
                    Log("Comando 'Abrir XuperTV' enviado al televisor.");
                }
                catch (WebException ex)
                {
                    if (ex.Response != null) ex.Response.Dispose();
                    Log("No se pudo abrir en TV: " + ex.Message);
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
                HttpWebRequest req = (HttpWebRequest)WebRequest.Create(string.Format("http://{0}/", ip));
                req.Method = "GET";
                req.Timeout = 4000;
                using (HttpWebResponse resp = (HttpWebResponse)req.GetResponse())
                {
                    return null;
                }
            }
            catch (WebException wex)
            {
                using (HttpWebResponse resp = wex.Response as HttpWebResponse)
                {
                    if (resp != null && resp.StatusCode == HttpStatusCode.Unauthorized)
                    {
                        return resp.Headers["WWW-Authenticate"];
                    }
                }
                return null;
            }
        }

        private bool TestDigestAuth(string ip, string user, string pass, out string msg)
        {
            string challenge = GetDigestChallenge(ip);
            if (string.IsNullOrEmpty(challenge))
            {
                msg = "Sin respuesta del puerto 80";
                return false;
            }
            try
            {
                HttpWebRequest req = (HttpWebRequest)WebRequest.Create(string.Format("http://{0}/", ip));
                req.Method = "GET";
                req.Timeout = 4000;
                req.Headers["Authorization"] = BuildDigestHeader("GET", "/", user, pass, challenge);
                using (HttpWebResponse resp = (HttpWebResponse)req.GetResponse())
                {
                    msg = resp.StatusCode.ToString();
                    return resp.StatusCode == HttpStatusCode.OK;
                }
            }
            catch (WebException wex)
            {
                using (HttpWebResponse r = wex.Response as HttpWebResponse)
                {
                    msg = r != null ? ((int)r.StatusCode + " " + r.StatusDescription) : wex.Message;
                    return false;
                }
            }
        }

        private string PostPluginInstall(string ip, string user, string pass, string challenge, string fileName, byte[] fileBytes, out string statusLine)
        {
            string boundary = "----XuperBoundary" + Guid.NewGuid().ToString("N");
            byte[] headerBytes = Encoding.UTF8.GetBytes(
                "--" + boundary + "\r\n" +
                "Content-Disposition: form-data; name=\"mysubmit\"\r\n\r\n" +
                "Install\r\n" +
                "--" + boundary + "\r\n" +
                "Content-Disposition: form-data; name=\"archive\"; filename=\"" + fileName + "\"\r\n" +
                "Content-Type: application/zip\r\n\r\n");
            byte[] footerBytes = Encoding.UTF8.GetBytes("\r\n--" + boundary + "--\r\n");

            HttpWebRequest req = (HttpWebRequest)WebRequest.Create(string.Format("http://{0}/plugin_install", ip));
            req.Method = "POST";
            req.Timeout = 45000;
            req.ContentType = "multipart/form-data; boundary=" + boundary;
            req.ContentLength = headerBytes.Length + fileBytes.Length + footerBytes.Length;
            req.Headers["Authorization"] = BuildDigestHeader("POST", "/plugin_install", user, pass, challenge);

            using (Stream reqStream = req.GetRequestStream())
            {
                reqStream.Write(headerBytes, 0, headerBytes.Length);
                reqStream.Write(fileBytes, 0, fileBytes.Length);
                reqStream.Write(footerBytes, 0, footerBytes.Length);
            }

            try
            {
                using (HttpWebResponse resp = (HttpWebResponse)req.GetResponse())
                using (StreamReader sr = new StreamReader(resp.GetResponseStream(), Encoding.UTF8))
                {
                    statusLine = ((int)resp.StatusCode) + " " + resp.StatusDescription;
                    return sr.ReadToEnd();
                }
            }
            catch (WebException wex)
            {
                HttpWebResponse r = wex.Response as HttpWebResponse;
                if (r != null)
                {
                    statusLine = ((int)r.StatusCode) + " " + r.StatusDescription;
                    using (StreamReader sr = new StreamReader(r.GetResponseStream(), Encoding.UTF8))
                    {
                        return sr.ReadToEnd();
                    }
                }
                throw;
            }
        }

        private string BuildDigestHeader(string method, string uri, string user, string pass, string challenge)
        {
            string realm = ParseDigestParam(challenge, "realm");
            string nonce = ParseDigestParam(challenge, "nonce");
            string qop = ParseDigestParam(challenge, "qop");
            string opaque = ParseDigestParam(challenge, "opaque");
            string nc = "00000001";
            string cnonce = Guid.NewGuid().ToString("N").Substring(0, 16);

            string ha1 = Md5Hex(user + ":" + realm + ":" + pass);
            string ha2 = Md5Hex(method + ":" + uri);
            string response;

            StringBuilder sb = new StringBuilder();
            sb.AppendFormat("Digest username=\"{0}\", realm=\"{1}\", nonce=\"{2}\", uri=\"{3}\"", user, realm, nonce, uri);
            if (!string.IsNullOrEmpty(qop))
            {
                string qopVal = qop.Contains("auth") ? "auth" : qop.Split(',')[0].Trim();
                response = Md5Hex(ha1 + ":" + nonce + ":" + nc + ":" + cnonce + ":" + qopVal + ":" + ha2);
                sb.AppendFormat(", qop={0}, nc={1}, cnonce=\"{2}\"", qopVal, nc, cnonce);
            }
            else
            {
                response = Md5Hex(ha1 + ":" + nonce + ":" + ha2);
            }
            sb.AppendFormat(", response=\"{0}\"", response);
            if (!string.IsNullOrEmpty(opaque))
            {
                sb.AppendFormat(", opaque=\"{0}\"", opaque);
            }
            return sb.ToString();
        }

        private string ParseDigestParam(string challenge, string key)
        {
            Match m = Regex.Match(challenge, key + "=\"([^\"]*)\"");
            if (m.Success) return m.Groups[1].Value;
            Match m2 = Regex.Match(challenge, key + "=([^,\\s]+)");
            return m2.Success ? m2.Groups[1].Value : "";
        }

        private string Md5Hex(string input)
        {
            using (MD5 md5 = MD5.Create())
            {
                byte[] hash = md5.ComputeHash(Encoding.UTF8.GetBytes(input));
                StringBuilder sb = new StringBuilder(hash.Length * 2);
                foreach (byte b in hash) sb.Append(b.ToString("x2"));
                return sb.ToString();
            }
        }

        private string ExtractRokuInstallResult(string html)
        {
            MatchCollection matches = Regex.Matches(html, "<font[^>]*>(.*?)</font>", RegexOptions.IgnoreCase | RegexOptions.Singleline);
            List<string> msgs = new List<string>();
            foreach (Match m in matches)
            {
                string t = Regex.Replace(m.Groups[1].Value, "<[^>]+>", "").Trim();
                if (!string.IsNullOrEmpty(t) && !msgs.Contains(t)) msgs.Add(t);
            }
            if (msgs.Count > 0) return string.Join(" ", msgs.ToArray());
            return html.Length > 250 ? html.Substring(0, 250) : html;
        }

        [STAThread]
        public static void Main()
        {
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            Application.Run(new MainForm());
        }
    }
}
