// Prueba dirigida de fuentes mantenibles; ejecutar sólo en Windows aislado.
// No Show/Load, no OTA, no StartServer, no instalación ni operaciones de red.
using System;
using System.Diagnostics;
using System.Reflection;
using System.Threading;
using System.Windows.Forms;

internal static class NativeLifecycleProbe {
    static object Invoke(Form owner, string name, params object[] args) {
        return owner.GetType().GetMethod(name, BindingFlags.NonPublic | BindingFlags.Instance).Invoke(owner, args);
    }
    static T Field<T>(Form owner, string name) {
        return (T)owner.GetType().GetField(name, BindingFlags.NonPublic | BindingFlags.Instance).GetValue(owner);
    }
    static void Check(bool ok, string name) {
        if (!ok) throw new Exception("CONTRACT " + name);
    }
    static void Queue(Action operation) {
        Exception error = null;
        var worker = new Thread(() => { try { operation(); } catch(Exception e) { error=e; } });
        worker.Start();
        Check(worker.Join(5000), "FIXTURE worker join");
        if(error != null) throw error;
    }
    static void PumpUntil(Func<bool> predicate) {
        var timer = Stopwatch.StartNew();
        while(!predicate() && timer.ElapsedMilliseconds < 5000) {
            Application.DoEvents(); Thread.Sleep(10);
        }
        Check(predicate(), "queued callback did not arrive");
    }
    [STAThread]
    static void Main() {
        Application.EnableVisualStyles();
        Application.SetCompatibleTextRenderingDefault(false);
        Control.CheckForIllegalCrossThreadCalls = true;
        using(var bridge = new XuperTvBridge.BridgeForm()) {
            IntPtr handle = bridge.Handle;
            var label = Field<Label>(bridge,"lblStream");
            var log = Field<TextBox>(bridge,"txtLog");
            Queue(() => Invoke(bridge,"SetStreamLabel","fixture-worker"));
            PumpUntil(() => label.Text == "fixture-worker");
            Invoke(bridge,"AppendLog","fixture-first");
            Invoke(bridge,"AppendLog","fixture-second");
            Check(log.Text.EndsWith("fixture-first\r\nfixture-second"), "AppendLog separator");
            Console.WriteLine("PASS NATIVE-BRIDGE-LABEL-APPEND");
        }
        using(var installer = new XuperTvInstaller.MainForm()) {
            IntPtr handle = installer.Handle;
            var progress = Field<ProgressBar>(installer,"progressBar");
            var scan = Field<Button>(installer,"btnScan");
            var log = Field<TextBox>(installer,"txtLog");
            Queue(() => Invoke(installer,"SetBusy",true,150));
            PumpUntil(() => progress.Value == 100 && !scan.Enabled);
            Queue(() => Invoke(installer,"SetBusy",false,-5));
            PumpUntil(() => progress.Value == 0 && scan.Enabled);
            Queue(() => Invoke(installer,"Log","fixture-installer"));
            PumpUntil(() => log.Text.Contains("fixture-installer"));
            Console.WriteLine("PASS NATIVE-INSTALLER-BUSY-LOG");
        }
    }
}
