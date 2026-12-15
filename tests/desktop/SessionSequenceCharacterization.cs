using System;
using System.IO;
using System.Reflection;
using System.Runtime.Serialization;
using System.Text;
using XuperTvBridge;

namespace XpertvPortRoku.Tests
{
    internal static partial class DesktopCharacterization
    {
        private const string SyntheticRequest = "{\"url\":\"https://example.invalid/media\"}";

        private static void SetBridgeField(BridgeForm form, string name, object value)
        {
            typeof(BridgeForm).GetField(name, BindingFlags.Instance | BindingFlags.NonPublic).SetValue(form, value);
        }

        private static object BridgeField(BridgeForm form, string name)
        {
            return typeof(BridgeForm).GetField(name, BindingFlags.Instance | BindingFlags.NonPublic).GetValue(form);
        }

        private static object InvokeBridge(BridgeForm form, string name, params object[] args)
        {
            return typeof(BridgeForm).GetMethod(name, BindingFlags.Instance | BindingFlags.NonPublic).Invoke(form, args);
        }

        private static BridgeForm UninitializedBridge()
        {
            // No constructor, ventana, servidor, configuración de usuario ni proceso.
            var form = (BridgeForm)FormatterServices.GetUninitializedObject(typeof(BridgeForm));
            SetBridgeField(form, "procLock", new object());
            SetBridgeField(form, "running", true);
            SetBridgeField(form, "ffmpegPath", "synthetic");
            SetBridgeField(form, "encoderName", "libx264");
            SetBridgeField(form, "localIp", "127.0.0.1");
            return form;
        }

        private static void WithSessionRoot(Action<string> test)
        {
            string root = Path.Combine(Path.GetTempPath(), "xpr-session-" + Guid.NewGuid().ToString("N"));
            Directory.CreateDirectory(root);
            try { test(root); }
            finally { Directory.Delete(root, true); }
        }

        private static BridgeForm.SessionOperations SessionOperations(string root, BridgeForm form)
        {
            return new BridgeForm.SessionOperations
            {
                TempRoot = () => root,
                Probe = (url, headers, hints, owner, budget) => "-map 0:a?",
                Launch = (sid, dir, title, url, headers, encoder, start, owner, budget, audio) =>
                {
                    SetBridgeField(form, "activeSid", sid);
                    return true;
                },
                Log = _ => { },
                Label = _ => { }
            };
        }

        private static long StopSession(BridgeForm form, string sid, Action<Action> schedule)
        {
            return (long)InvokeBridge(form, "KillActiveStream", null, sid, null, schedule);
        }

        private static void RunSessionSequenceCases()
        {
            Run("Bridge sequence cancelled before producer ready", () => WithSessionRoot(root =>
            {
                BridgeForm form = UninitializedBridge();
                var operations = SessionOperations(root, form);
                operations.Launch = (sid, dir, title, url, headers, encoder, start, owner, budget, audio) =>
                {
                    StopSession(form, null, null);
                    return false;
                };
                using (var output = new MemoryStream())
                {
                    InvokeBridge(form, "HandleSession", output, SyntheticRequest, "localhost", operations);
                    Equal(0L, output.Length);
                    Equal(2L, BridgeField(form, "sessionEpoch"));
                    Equal<object>(null, BridgeField(form, "activeSid"));
                }
            }));
            Run("Bridge sequence successor before ready preserves owner", () => WithSessionRoot(root =>
            {
                BridgeForm form = UninitializedBridge();
                var operations = SessionOperations(root, form);
                string oldSid = null;
                string successorSid = null;
                operations.Launch = (sid, dir, title, url, headers, encoder, start, owner, budget, audio) =>
                {
                    oldSid = sid;
                    using (var successor = new MemoryStream())
                    {
                        InvokeBridge(form, "HandleSession", successor, SyntheticRequest, "localhost", SessionOperations(root, form));
                        Equal(true, Encoding.UTF8.GetString(successor.ToArray()).StartsWith("HTTP/1.1 200"));
                        successorSid = (string)BridgeField(form, "activeSid");
                    }
                    return true;
                };
                using (var output = new MemoryStream())
                {
                    InvokeBridge(form, "HandleSession", output, SyntheticRequest, "localhost", operations);
                    Equal(0L, output.Length);
                    Equal(false, string.IsNullOrEmpty(successorSid));
                    Equal(successorSid, BridgeField(form, "activeSid"));
                    Equal(-1L, StopSession(form, oldSid, null));
                    Equal(successorSid, BridgeField(form, "activeSid"));
                }
            }));
            Run("Bridge sequence observes late response window", () => WithSessionRoot(root =>
            {
                BridgeForm form = UninitializedBridge();
                var operations = SessionOperations(root, form);
                string previousSid = null;
                string successorSid = null;
                operations.Launch = (sid, dir, title, url, headers, encoder, start, owner, budget, audio) =>
                {
                    previousSid = sid;
                    SetBridgeField(form, "activeSid", sid);
                    return true;
                };
                // La presentación sucede después de CanStart y antes del envío.
                // El resultado esperado documenta la brecha AS-IS, no su corrección.
                operations.Label = text =>
                {
                    if (!text.StartsWith("Transmitiendo")) return;
                    using (var successor = new MemoryStream())
                    {
                        InvokeBridge(form, "HandleSession", successor, SyntheticRequest, "localhost", SessionOperations(root, form));
                        Equal(true, Encoding.UTF8.GetString(successor.ToArray()).StartsWith("HTTP/1.1 200"));
                        successorSid = (string)BridgeField(form, "activeSid");
                    }
                };
                using (var output = new MemoryStream())
                {
                    InvokeBridge(form, "HandleSession", output, SyntheticRequest, "localhost", operations);
                    string response = Encoding.UTF8.GetString(output.ToArray());
                    Equal(true, response.StartsWith("HTTP/1.1 200"));
                    Equal(true, response.Contains(previousSid));
                    Equal(false, response.Contains(successorSid));
                    Equal(successorSid, BridgeField(form, "activeSid"));
                }
            }));
            Run("Bridge sequence cancellation during probe prevents launch", () => WithSessionRoot(root =>
            {
                BridgeForm form = UninitializedBridge();
                var operations = SessionOperations(root, form);
                operations.Probe = (url, headers, hints, owner, budget) =>
                {
                    StopSession(form, null, null);
                    return "-map 0:a?";
                };
                operations.Launch = (sid, dir, title, url, headers, encoder, start, owner, budget, audio) =>
                {
                    throw new InvalidOperationException("Cancelled owner must not launch");
                };
                using (var output = new MemoryStream())
                {
                    InvokeBridge(form, "HandleSession", output, SyntheticRequest, "localhost", operations);
                    Equal(0L, output.Length);
                    Equal(2L, BridgeField(form, "sessionEpoch"));
                }
            }));
            Run("Bridge sequence HLS replaced during read", () => WithSessionRoot(root =>
            {
                BridgeForm form = UninitializedBridge();
                string old = Path.Combine(root, "old");
                string successor = Path.Combine(root, "successor");
                Directory.CreateDirectory(old);
                Directory.CreateDirectory(successor);
                File.WriteAllBytes(Path.Combine(old, "seg.ts"), new byte[] { 1, 2 });
                SetBridgeField(form, "activeSid", "old");
                SetBridgeField(form, "activeDir", old);
                Func<string, byte[]> read = path =>
                {
                    byte[] bytes = File.ReadAllBytes(path);
                    SetBridgeField(form, "activeSid", "successor");
                    SetBridgeField(form, "activeDir", successor);
                    return bytes;
                };
                using (var output = new MemoryStream())
                {
                    InvokeBridge(form, "HandleHlsFile", output, "/hls/old/seg.ts", read);
                    Equal(true, Encoding.UTF8.GetString(output.ToArray()).StartsWith("HTTP/1.1 404"));
                    Equal(successor, BridgeField(form, "activeDir"));
                }
            }));
            Run("Bridge sequence delayed retirement preserves successor", () => WithSessionRoot(root =>
            {
                BridgeForm form = UninitializedBridge();
                string previous = Path.Combine(root, "old");
                string successor = Path.Combine(root, "successor");
                Directory.CreateDirectory(previous);
                Directory.CreateDirectory(successor);
                SetBridgeField(form, "activeDir", previous);
                SetBridgeField(form, "activeSid", "old");
                Action cleanup = null;
                Equal(1L, StopSession(form, "old", action => cleanup = action));
                Equal<object>(null, BridgeField(form, "activeDir"));
                SetBridgeField(form, "activeDir", successor);
                SetBridgeField(form, "activeSid", "successor");
                Equal(-1L, StopSession(form, "old", null));
                Equal(true, Directory.Exists(previous));
                cleanup();
                Equal(false, Directory.Exists(previous));
                Equal(true, Directory.Exists(successor));
                Equal(successor, BridgeField(form, "activeDir"));
            }));
        }
    }
}
