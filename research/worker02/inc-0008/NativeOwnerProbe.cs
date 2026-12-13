// Windows STA aislado; no Show/Load ni redes, EXE histórico o datos del usuario.
// Compilar fuentes mantenibles con un recurso ZIP sintético de versión 50.
// Ejecutar exclusivamente con perfil de usuario descartable (LoadSavedConfig).
using System;
using System.Reflection;
using System.Runtime.CompilerServices;
using System.Threading;
using System.Windows.Forms;

internal static class NativeOwnerProbe {
    static T Field<T>(object owner, string name) {
        return (T)owner.GetType().GetField(name,
            BindingFlags.NonPublic | BindingFlags.Instance).GetValue(owner);
    }
    static void Check(bool value, string name) {
        if (!value) throw new Exception("CONTRACT " + name);
    }
    [STAThread]
    static void Main() {
        Application.EnableVisualStyles();
        Application.SetCompatibleTextRenderingDefault(false);
        Check(Thread.CurrentThread.GetApartmentState() == ApartmentState.STA,
              "FIXTURE STA");
        using (var bridge = new XuperTvBridge.BridgeForm()) {
            Check(!Field<bool>(bridge,"running") &&
                  Field<System.Net.Sockets.TcpListener>(bridge,"listener") == null,
                  "bridge ctor no listener before Load");
            Check(Field<Label>(bridge,"lblStream") != null &&
                  Field<Button>(bridge,"btnToggle") != null &&
                  Field<TextBox>(bridge,"txtLog") != null,
                  "bridge ctor initializes controls");
        }
        Type installerType = typeof(XuperTvInstaller.MainForm);
        RuntimeHelpers.RunClassConstructor(installerType.TypeHandle);
        int version = (int)installerType.GetField("EmbeddedBuildVersion",
            BindingFlags.Static | BindingFlags.NonPublic).GetValue(null);
        Check(version == 50, "fixture embedded build version");
        using (var installer = new XuperTvInstaller.MainForm()) {
            Check(installer.Text.Contains("Compilación v50"), "initialized build title");
            Check(Field<Button>(installer,"btnInstall") != null &&
                  Field<TextBox>(installer,"txtIp") != null &&
                  Field<ProgressBar>(installer,"progressBar") != null &&
                  Field<Button>(installer,"btnCheckOta") != null,
                  "installer ctor initializes UI");
            var box = Field<CheckBox>(installer,"chkShowPass");
            var pass = Field<TextBox>(installer,"txtPass");
            box.Checked = false;
            Check(pass.UseSystemPasswordChar, "password masked");
            box.Checked = true;
            Check(!pass.UseSystemPasswordChar, "password visible");
            box.Checked = false;
            Check(pass.UseSystemPasswordChar, "password masked again");
        }
        Console.WriteLine("PASS NATIVE-OWNER-UI");
    }
}
