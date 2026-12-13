// Windows STA aislado; Main mantenible intacto, Shown OTA y lectura local
// sustituidos sólo en la copia experimental. Requiere watchdog externo.
using System;
using System.Threading;
using System.Windows.Forms;
using XuperTvInstaller;

internal static class NativeEntryProbe {
    private static int owner;
    private static bool shown, dispatched, closed;
    private static System.Windows.Forms.Timer timer;
    static void Check(bool ok, string label) {
        if (!ok) throw new Exception("CONTRACT " + label);
    }
    internal static void OnShown(MainForm form) {
        Check(Thread.CurrentThread.ManagedThreadId == owner && Application.MessageLoop,
              "Shown on entrypoint STA message loop");
        Check(form.IsHandleCreated && !form.IsDisposed && !shown, "owner visible once");
        shown = true;
        form.FormClosed += (s,e) => { closed = true; };
        form.BeginInvoke((MethodInvoker)delegate {
            Check(Thread.CurrentThread.ManagedThreadId == owner && Application.MessageLoop,
                  "queued UI callback on owner");
            dispatched = true;
            form.Close();
        });
        timer = new System.Windows.Forms.Timer { Interval = 5000 };
        timer.Tick += (s,e) => {
            timer.Stop(); timer.Dispose();
            throw new Exception("CONTRACT entrypoint callback timeout");
        };
        timer.Start();
    }
    [STAThread]
    static void Main() {
        Check(Thread.CurrentThread.GetApartmentState() == ApartmentState.STA, "STA");
        owner = Thread.CurrentThread.ManagedThreadId;
        Application.SetUnhandledExceptionMode(UnhandledExceptionMode.ThrowException);
        try { MainForm.Main(); } // cuerpo de entrada original de la fuente mantenible
        finally { if (timer != null) { timer.Stop(); timer.Dispose(); } }
        Check(shown && dispatched && closed && !Application.MessageLoop,
              "entrypoint returns after controlled close");
        Console.WriteLine("PASS INSTALLER-ENTRYPOINT");
    }
}
