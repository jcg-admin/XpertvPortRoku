// Preparación para Windows STA, perfil descartable y red aislada.
// Sólo fuente mantenible adaptada: listener loopback de puerto efímero.
using System;
using System.IO;
using System.Net;
using System.Net.Sockets;
using System.Reflection;
using System.Text;
using System.Threading;
using System.Windows.Forms;

internal static class NativeListenerProbe {
    const BindingFlags Private = BindingFlags.NonPublic | BindingFlags.Instance;
    static T Field<T>(object owner, string name) {
        return (T)owner.GetType().GetField(name, Private).GetValue(owner);
    }
    static void Call(object owner, string name) {
        owner.GetType().GetMethod(name, Private).Invoke(owner, null);
    }
    static void Check(bool condition, string contract) {
        if (!condition) throw new Exception("CONTRACT " + contract);
    }
    static void Ping(int port) {
        using (var client = new TcpClient()) {
            client.ReceiveTimeout = 3000;
            client.SendTimeout = 3000;
            client.Connect(IPAddress.Loopback, port);
            using (var stream = client.GetStream()) {
                byte[] request = Encoding.ASCII.GetBytes(
                    "GET /ping HTTP/1.1\r\nHost: localhost\r\nConnection: close\r\n\r\n");
                stream.Write(request, 0, request.Length);
                using (var reader = new StreamReader(stream)) {
                    string line = reader.ReadLine();
                    Check(line != null && line.Contains(" 200 "), "accept callback /ping");
                }
            }
        }
    }
    static Thread Start(XuperTvBridge.BridgeForm bridge) {
        Call(bridge, "StartServer");
        var listener = Field<TcpListener>(bridge, "listener");
        var thread = Field<Thread>(bridge, "acceptThread");
        Check(Field<bool>(bridge, "running") && listener != null && thread != null,
              "StartServer publishes listener and thread");
        var ep = (IPEndPoint)listener.LocalEndpoint;
        Check(IPAddress.IsLoopback(ep.Address) && ep.Port > 0, "fixture loopback");
        Ping(ep.Port);
        return thread;
    }
    static void Stopped(XuperTvBridge.BridgeForm bridge, Thread thread) {
        Check(!Field<bool>(bridge, "running"), "running false");
        Check(thread.Join(3000), "accept thread retires");
        Check(Field<string>(bridge, "activeSid") == null, "no active SID");
    }
    [STAThread]
    static void Main() {
        Check(Thread.CurrentThread.GetApartmentState() == ApartmentState.STA, "fixture STA");
        Application.EnableVisualStyles();
        Application.SetCompatibleTextRenderingDefault(false);
        using (var bridge = new XuperTvBridge.BridgeForm()) {
            // Crear handle sin Show/Load (no ejecutar BeginSetup).
            IntPtr handle = bridge.Handle;
            try {
                Thread first = Start(bridge);
                Call(bridge, "StopServer");
                Stopped(bridge, first);
                Thread second = Start(bridge);
                Call(bridge, "ShutdownAll");
                Stopped(bridge, second);
                Thread third = Start(bridge);
                typeof(Form).GetMethod("OnFormClosing", Private).Invoke(bridge,
                    new object[] { new FormClosingEventArgs(CloseReason.UserClosing, false) });
                Stopped(bridge, third);
            } finally { Call(bridge, "ShutdownAll"); }
        }
        Console.WriteLine("PASS NATIVE-LISTENER");
    }
}
