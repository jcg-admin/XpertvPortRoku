using System;
using System.Text;
using System.Reflection;
using XuperTvBridge;
using XuperTvInstaller;

namespace XpertvPortRoku.Tests
{
    internal static partial class DesktopCharacterization
    {
        private static void RunAdditionalProductCases()
        {
            Run("Bridge owner and cancellation", () =>
            {
                Equal(true, Invoke(typeof(BridgeForm), "IsCurrentOwner", true, 7L, 7L));
                Equal(false, Invoke(typeof(BridgeForm), "IsCurrentOwner", true, 8L, 7L));
                Equal(false, Invoke(typeof(BridgeForm), "IsCurrentOwner", false, 7L, 7L));
            });
            Run("Bridge time budget boundary", () =>
            {
                Equal(true, Invoke(typeof(BridgeForm), "IsSessionBudgetAvailable", 15499L));
                Equal(false, Invoke(typeof(BridgeForm), "IsSessionBudgetAvailable", 15500L));
            });
            Run("Bridge stale admission and SID", () =>
            {
                Equal(false, Invoke(typeof(BridgeForm), "CanReplaceSession", true, 8L, 7L, "new", null));
                Equal(false, Invoke(typeof(BridgeForm), "CanReplaceSession", true, 8L, null, "new", "old"));
                Equal(true, Invoke(typeof(BridgeForm), "CanReplaceSession", true, 8L, 8L, "new", "new"));
                Equal(true, Invoke(typeof(BridgeForm), "CanReplaceSession", false, 8L, null, "new", null));
                Equal(false, Invoke(typeof(BridgeForm), "CanReplaceSession", false, 8L, 8L, "new", null));
            });
            Run("Bridge encoder argument divergence", () =>
            {
                foreach (string encoder in new[] { "h264_qsv", "h264_nvenc", "libx264" })
                    Equal(true, ((string)Invoke(typeof(BridgeForm), "BuildVideoEncoderArguments", encoder)).Contains("-c:v " + encoder + " "));
                Equal(true, ((string)Invoke(typeof(BridgeForm), "BuildVideoEncoderArguments", "h264_amf")).Contains("-c:v libx264 "));
            });
            Run("Bridge language metadata overrides tag", () =>
            {
                const string report = "Stream #0:1(eng): Audio: aac\n language : es-MX\n";
                Equal("-map 0:a:0? -disposition:a:0 default -metadata:s:a:0 language=spa",
                    Invoke(typeof(BridgeForm), "AudioMap", report, ""));
            });
            Run("Bridge hints classify unknown audio", () =>
            {
                Equal("-map 0:a:0? -disposition:a:0 default -metadata:s:a:0 language=spa",
                    Invoke(typeof(BridgeForm), "AudioMap", "Stream #0:1(und): Audio: aac", "es-MX"));
            });
            Run("Bridge classification priority and identity", () =>
            {
                Type trackType = typeof(BridgeForm).GetNestedType("AudioTrack", BindingFlags.NonPublic);
                object track = Activator.CreateInstance(trackType, true);
                trackType.GetField("Index").SetValue(track, 9);
                trackType.GetField("Tag").SetValue(track, "es-ES");
                trackType.GetField("Title").SetValue(track, "Castellano");
                Invoke(typeof(BridgeForm), "ClassifyAudioTrack", track, "es-MX");
                Equal(9, trackType.GetField("Index").GetValue(track));
                Equal("spa", trackType.GetField("Language").GetValue(track));
                Equal(2, trackType.GetField("Priority").GetValue(track));
            });
            Run("Bridge unknown language remains unknown", () =>
            {
                Equal("und", Invoke(typeof(BridgeForm), "SanitizeIsoLang", "123"));
                Equal("-map 0:a:0? -disposition:a:0 default",
                    Invoke(typeof(BridgeForm), "AudioMap", "Stream #0:1(und): Audio: aac", ""));
            });
            Run("Bridge audio count boundary", () =>
            {
                var report = new StringBuilder();
                for (int index = 0; index < 32; index++)
                    report.AppendFormat("Stream #0:{0}(eng): Audio: aac\n", index);
                string mapped = (string)Invoke(typeof(BridgeForm), "AudioMap", report.ToString(), "");
                Equal(true, mapped.Contains("-map 0:a:31?"));
                report.Append("Stream #0:32(eng): Audio: aac\n");
                Equal("-map 0:a?", Invoke(typeof(BridgeForm), "AudioMap", report.ToString(), ""));
            });
            Run("Installer CRC reference vector", () =>
            {
                byte[] bytes = Encoding.ASCII.GetBytes("123456789");
                uint crc = (uint)Invoke(typeof(MainForm), "UpdateCrc", 0xffffffffu, bytes, bytes.Length);
                Equal(0xcbf43926u, crc ^ 0xffffffffu);
            });
            Run("Installer product exception is failure", () =>
            {
                using (var output = new System.IO.StringWriter())
                using (var errors = new System.IO.StringWriter())
                {
                    var runner = new CaseRunner(output, errors);
                    runner.RunWithFixture("product", () => new byte[] { 1 }, bytes =>
                        Invoke(typeof(MainForm), "UpdateManifestVersion", bytes, 0));
                    Equal(1, runner.ExitCode);
                    Equal(true, errors.ToString().Contains("FAIL product: "));
                    Equal(false, errors.ToString().Contains("NOT_RUN"));
                }
            });
        }
    }
}
