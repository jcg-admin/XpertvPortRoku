// Sólo Windows STA y red aislada. Fuente adaptada por prepare_callbacks.py.
// Se observa el delegado original, sin sustituir HandleClient.
using System;
using System.Collections.Generic;
using System.Net;
using System.Net.Sockets;
using System.Reflection;
using System.Text;
using System.Threading;
using System.Windows.Forms;
using XuperTvBridge;

internal static class NativeCallbackProbe {
    private sealed class Work {
        internal WaitCallback Callback;
        internal TcpClient Client;
        internal Socket Socket;
        internal object Owner;
        internal ManualResetEventSlim Release = new ManualResetEventSlim(false);
        internal ManualResetEventSlim Done = new ManualResetEventSlim(false);
        internal Exception Error;
        internal int Calls;
    }
    private static readonly List<Work> Records = new List<Work>();
    private static readonly object Sync = new object();
    const BindingFlags Private = BindingFlags.NonPublic | BindingFlags.Instance;
    static void Check(bool ok, string label) {
        if (!ok) throw new Exception("CONTRACT " + label);
    }
    static T Field<T>(object obj, string name) {
        return (T)obj.GetType().GetField(name, Private).GetValue(obj);
    }
    static void Call(object obj, string name) {
        obj.GetType().GetMethod(name, Private).Invoke(obj, null);
    }
    // Recibe el WaitCallback producido por el compilador efectivo.
    internal static bool Dispatch(WaitCallback callback, TcpClient client, object owner) {
        var work = new Work { Callback = callback, Client = client,
                              Socket = client.Client, Owner = owner };
        lock (Sync) { Records.Add(work); Monitor.PulseAll(Sync); }
        bool queued = ThreadPool.QueueUserWorkItem(_ => {
            try {
                Check(work.Release.Wait(30000), "callback barrier timeout");
                Interlocked.Increment(ref work.Calls);
                work.Callback(null);
            } catch (Exception e) { work.Error = e; }
            finally { work.Done.Set(); }
        });
        if (!queued) {
            work.Error = new Exception("dispatch rejected");
            client.Close(); work.Done.Set();
        }
        return queued;
    }
    static Work AwaitRecord(int index) {
        var deadline = System.Diagnostics.Stopwatch.StartNew();
        lock (Sync) {
            while (Records.Count <= index) {
                int left = 3000 - (int)deadline.ElapsedMilliseconds;
                Check(left > 0 && Monitor.Wait(Sync, left), "accept dispatch timeout");
            }
            return Records[index];
        }
    }
    static void Captures(Work work, object owner, TcpClient peer) {
        object target = work.Callback.Target;
        Check(target != null && work.Callback.Method.DeclaringType != null,
              "generated instance callback");
        Check(Object.ReferenceEquals(work.Owner, owner), "same owner at dispatch");
        bool ownerField = false, clientField = false;
        foreach (var field in target.GetType().GetFields(BindingFlags.Public | Private)) {
            object value = field.GetValue(target);
            ownerField |= Object.ReferenceEquals(value, owner);
            clientField |= Object.ReferenceEquals(value, work.Client);
        }
        Check(ownerField && clientField, "capture of this and exact TcpClient");
        Check(work.Socket.RemoteEndPoint.Equals(peer.Client.LocalEndPoint), "correct peer");
        Console.WriteLine("callback method=" + work.Callback.Method.DeclaringType.FullName
            + "::" + work.Callback.Method.Name + " token="
            + work.Callback.Method.MetadataToken.ToString("x8"));
    }
    static void Finish(Work work, TcpClient peer, bool ping) {
        work.Release.Set();
        Check(work.Done.Wait(5000), "callback completed");
        Check(work.Error == null && work.Calls == 1, "exactly one invocation");
        bool disposed = false;
        try { work.Socket.Poll(0, SelectMode.SelectRead); }
        catch (ObjectDisposedException) { disposed = true; }
        Check(disposed, "server socket disposed");
        var ns = peer.GetStream();
        byte[] buffer = new byte[1024];
        var response = new System.IO.MemoryStream();
        int read;
        while ((read = ns.Read(buffer, 0, buffer.Length)) != 0) {
            response.Write(buffer, 0, read);
            Check(response.Length <= 65536, "response bounded");
        }
        string text = Encoding.ASCII.GetString(response.ToArray());
        Check(ping ? text.StartsWith("HTTP/1.1 200") : text.Length == 0,
              "correct connection response and EOF");
        response.Dispose();
    }
    [STAThread]
    static void Main() {
        Check(Thread.CurrentThread.GetApartmentState() == ApartmentState.STA, "STA");
        Application.EnableVisualStyles();
        Application.SetCompatibleTextRenderingDefault(false);
        using (var bridge = new BridgeForm()) {
            IntPtr handle = bridge.Handle; // no Show/Load
            TcpClient a = null, b = null;
            try {
                Call(bridge, "StartServer");
                var endpoint = (IPEndPoint)Field<TcpListener>(bridge, "listener").LocalEndpoint;
                var accept = Field<Thread>(bridge, "acceptThread");
                Check(IPAddress.IsLoopback(endpoint.Address), "isolated listener");
                a = new TcpClient(); a.ReceiveTimeout = 5000; a.Connect(endpoint.Address, endpoint.Port);
                Work first = AwaitRecord(0);
                b = new TcpClient(); b.ReceiveTimeout = 5000; b.Connect(endpoint.Address, endpoint.Port);
                Work second = AwaitRecord(1);
                Captures(first, bridge, a); Captures(second, bridge, b);
                Check(!Object.ReferenceEquals(first.Callback.Target, second.Callback.Target)
                      && !Object.ReferenceEquals(first.Client, second.Client), "per-accept closure");
                byte[] ping = Encoding.ASCII.GetBytes("GET /ping HTTP/1.1\r\nHost: localhost\r\nConnection: close\r\n\r\n");
                b.GetStream().Write(ping, 0, ping.Length);
                a.Client.Shutdown(SocketShutdown.Send); // lectura vacía, no cancelación X01
                Call(bridge, "StopServer");
                Check(accept.Join(3000), "accept thread retires");
                Check(!first.Done.IsSet && !second.Done.IsSet,
                      "accept join is not callback retirement");
                Finish(second, b, true);
                Check(!first.Done.IsSet, "one callback does not retire the other");
                Finish(first, a, false);
                Console.WriteLine("PASS CALLBACK-OWNERSHIP");
            } finally {
                Call(bridge, "ShutdownAll");
                if (a != null) a.Close(); if (b != null) b.Close();
                Work[] pending; lock (Sync) { pending = Records.ToArray(); }
                foreach (Work work in pending) { work.Release.Set(); work.Client.Close(); }
                foreach (Work work in pending) {
                    if (work.Done.Wait(5000)) { work.Release.Dispose(); work.Done.Dispose(); }
                }
            }
        }
    }
}
