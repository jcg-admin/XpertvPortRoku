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
            Run("Bridge complete transcode arguments", () =>
            {
                var headers = new System.Collections.Generic.Dictionary<string, string>();
                headers.Add("X-Synthetic", "quoted \"value\"");
                const string root = "synthetic directory";
                const string source = "https://example.invalid/video";
                const string audio = "-map 0:a:1? -metadata:s:a:0 language=spa";
                string result = (string)Invoke(typeof(BridgeForm), "BuildTranscodeArguments",
                    root, source, headers, "h264_amf", 12, audio);
                const string expectedPrefix = "-hide_banner -y -reconnect 1 -reconnect_streamed 1 " +
                    "-reconnect_delay_max 2 -headers \"X-Synthetic: quoted \\\"value\\\"\r\n\" " +
                    "-ss 12 -i \"https://example.invalid/video\" -map 0:v:0 " +
                    "-map 0:a:1? -metadata:s:a:0 language=spa " +
                    "-vf \"scale=-2:min(1080\\,ih),format=yuv420p\" -c:v libx264 " +
                    "-profile:v high -level 4.1 -preset veryfast -crf 22 -maxrate 5500k -bufsize 9000k -g 48 " +
                    "-c:a aac -ac 2 -b:a 192k -f hls -hls_time 2 -hls_list_size 0 " +
                    "-hls_playlist_type event -hls_flags temp_file -hls_segment_filename \"";
                Equal(expectedPrefix + System.IO.Path.Combine(root, "seg_%05d.ts") +
                    "\" \"" + System.IO.Path.Combine(root, "index.m3u8") + "\"", result);
                headers.Clear();
                foreach (int start in new[] { 0, -1 })
                {
                    result = (string)Invoke(typeof(BridgeForm), "BuildTranscodeArguments",
                        root, source, headers, "h264_qsv", start, "-map 0:a?");
                    Equal(false, result.Contains("-ss "));
                    Equal(true, result.Contains("-headers \"\" -i "));
                    Equal(true, result.Contains("-c:v h264_qsv "));
                }
            });
            Run("Bridge HLS readiness boundaries", () =>
            {
                const string ready = "#EXTM3U\n#EXTINF:2.0,\nseg_00000.TS\n";
                Equal(true, Invoke(typeof(BridgeForm), "IsHlsReady", ready, 2049L));
                Equal(false, Invoke(typeof(BridgeForm), "IsHlsReady", ready, 2048L));
                Equal(false, Invoke(typeof(BridgeForm), "IsHlsReady", "#EXTM3U", 2049L));
                Equal(false, Invoke(typeof(BridgeForm), "IsHlsReady", "", 2049L));
                Equal(false, Invoke(typeof(BridgeForm), "IsHlsReady",
                    "#EXTINF:0.000000,\nseg_00000.ts", 2049L));
            });
            Run("Bridge HLS replaced session identity", () =>
            {
                Equal(true, Invoke(typeof(BridgeForm), "IsHlsSessionCurrent", "sid", "dir", "sid", "dir"));
                Equal(false, Invoke(typeof(BridgeForm), "IsHlsSessionCurrent", "new", "dir", "sid", "dir"));
                Equal(false, Invoke(typeof(BridgeForm), "IsHlsSessionCurrent", "sid", "new", "sid", "dir"));
                Equal(false, Invoke(typeof(BridgeForm), "IsHlsSessionCurrent", null, null, "sid", "dir"));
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
