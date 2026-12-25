using System;
using System.IO;
using System.Text;
using XuperTvBridge;

namespace XpertvPortRoku.Tests
{
    internal static partial class DesktopCharacterization
    {
        private sealed class RevokingStream : MemoryStream
        {
            internal bool Current = true;
            public override void Write(byte[] buffer, int offset, int count)
            {
                base.Write(buffer, offset, count);
                Current = false;
            }
        }

        private static void EmitBridgeWireFixtures(string destination)
        {
            Directory.CreateDirectory(destination);
            foreach (string sid in new[] { "current", "previous" })
            {
                using (var stream = new MemoryStream())
                {
                    string json = "{\"ok\":true,\"sid\":\"" + sid + "\",\"playUrl\":\"http://service.invalid/" +
                        sid + "/index.m3u8\",\"encoder\":\"AVC\"}";
                    Func<bool> permitted = () => (bool)Invoke(typeof(BridgeForm), "CanSendSessionResponse",
                        true, 8L, 8L, sid, sid, 10L);
                    Equal(true, Invoke(typeof(BridgeForm), "SendJson", stream, 200, json, permitted));
                    File.WriteAllBytes(Path.Combine(destination, sid + ".http"), stream.ToArray());
                }
            }
            using (var stream = new MemoryStream())
            {
                Equal(true, Invoke(typeof(BridgeForm), "SendJson", stream, 503,
                    "{\"ok\":false}", (Func<bool>)(() => true)));
                File.WriteAllBytes(Path.Combine(destination, "rejected.http"), stream.ToArray());
            }
            using (var stream = new MemoryStream())
            {
                Func<bool> canceled = () => (bool)Invoke(typeof(BridgeForm), "CanSendSessionResponse",
                    false, 8L, 8L, "current", "current", 10L);
                Equal(false, Invoke(typeof(BridgeForm), "SendJson", stream, 200, "{}", canceled));
                File.WriteAllBytes(Path.Combine(destination, "canceled.http"), stream.ToArray());
            }
            using (var stream = new RevokingStream())
            {
                Equal(false, Invoke(typeof(BridgeForm), "SendJson", stream, 200,
                    "{\"ok\":true}", (Func<bool>)(() => stream.Current)));
                File.WriteAllBytes(Path.Combine(destination, "truncated.http"), stream.ToArray());
            }
        }

        private static void RunSessionResponseCases()
        {
            string wire = Environment.GetEnvironmentVariable("XPR_BRIDGE_WIRE_OUT");
            if (!Runner.ListNativeCases && !string.IsNullOrEmpty(wire))
                Run("Bridge emits correlated wire fixtures", () => EmitBridgeWireFixtures(wire));
            Run("Bridge response current owner and SID", () =>
                Equal(true, Invoke(typeof(BridgeForm), "CanSendSessionResponse",
                    true, 8L, 8L, "current", "current", 15499L)));
            Run("Bridge response replaced owner", () =>
                Equal(false, Invoke(typeof(BridgeForm), "CanSendSessionResponse",
                    true, 9L, 8L, "successor", "previous", 10L)));
            Run("Bridge response wrong SID with same epoch", () =>
                Equal(false, Invoke(typeof(BridgeForm), "CanSendSessionResponse",
                    true, 8L, 8L, "successor", "previous", 10L)));
            Run("Bridge response cancellation", () =>
                Equal(false, Invoke(typeof(BridgeForm), "CanSendSessionResponse",
                    false, 8L, 8L, "current", "current", 10L)));
            Run("Bridge response expired budget", () =>
                Equal(false, Invoke(typeof(BridgeForm), "CanSendSessionResponse",
                    true, 8L, 8L, "current", "current", 15500L)));
            Run("Bridge writer rejects stale before header", () =>
            {
                using (var stream = new MemoryStream())
                {
                    Equal(false, Invoke(typeof(BridgeForm), "SendJson", stream, 200,
                        "{\"sid\":\"previous\"}", (Func<bool>)(() => false)));
                    Equal(0L, stream.Length);
                }
            });
            Run("Bridge writer omits body after header revocation", () =>
            {
                using (var stream = new RevokingStream())
                {
                    Equal(false, Invoke(typeof(BridgeForm), "SendBytes", stream, 200,
                        "video/mp2t", new byte[] { 1, 2, 3 }, "", (Func<bool>)(() => stream.Current)));
                    string header = Encoding.ASCII.GetString(stream.ToArray());
                    Equal(true, header.EndsWith("\r\n\r\n"));
                    Equal(true, header.Contains("Content-Length: 3"));
                }
            });
            Run("Bridge writer sends current complete body", () =>
            {
                using (var stream = new MemoryStream())
                {
                    Equal(true, Invoke(typeof(BridgeForm), "SendJson", stream, 200,
                        "{\"sid\":\"current\"}", (Func<bool>)(() => true)));
                    Equal(true, Encoding.UTF8.GetString(stream.ToArray()).EndsWith("{\"sid\":\"current\"}"));
                }
            });
        }
    }
}
