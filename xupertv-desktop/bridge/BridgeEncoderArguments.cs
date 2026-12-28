using System.Collections.Generic;
using System.IO;
using System.Text;

namespace XuperTvBridge
{
    internal static class BridgeEncoderArguments
    {
        private static string BuildVideoEncoderArguments(string enc)
        {
            string filter = BuildVideoFilterArguments(enc == "h264_qsv" ? "nv12" : "yuv420p");
            if (enc == "h264_qsv")
            {
                return filter + " -c:v h264_qsv -profile:v high -level 4.1 -preset veryfast -b:v 4500k -maxrate 6000k -bufsize 9000k -g 48";
            }
            else if (enc == "h264_nvenc")
            {
                return filter + " -c:v h264_nvenc -profile:v high -level 4.1 -preset p3 -b:v 4500k -maxrate 6000k -bufsize 9000k -g 48";
            }
            else
            {
                return filter + " -c:v libx264 -profile:v high -level 4.1 -preset veryfast -crf 22 -maxrate 5500k -bufsize 9000k -g 48";
            }
        }

        private static string BuildVideoFilterArguments(string pixelFormat)
        {
            // Ajusta al tamaño de origen y al límite, sin ampliar ningún eje.
            string scale = "scale=min(1920\\,iw):min(1080\\,ih)" +
                ":force_original_aspect_ratio=decrease:force_divisible_by=2";
            // A 1080p, treinta cuadros respetan la tasa de macrobloques del nivel.
            // El fin de una fuente corta no debe perder su único cuadro.
            string cadence = "fps='if(gt(source_fps,0),min(source_fps,30),30)':eof_action=pass";
            return "-vf \"" + scale + "," + cadence + ",format=" + pixelFormat + "\"";
        }

        // Construye los argumentos reales sin crear procesos ni acceder al disco.
        internal static string BuildTranscodeArguments(string dir, string srcUrl,
            Dictionary<string, string> hdrs, string enc, int startSec, string audioMap)
        {
            StringBuilder hdrArg = new StringBuilder();
            foreach (var kv in hdrs)
            {
                hdrArg.Append(kv.Key).Append(": ").Append(kv.Value).Append("\r\n");
            }

            string vEncArgs = BuildVideoEncoderArguments(enc);

            string seekArg = startSec > 0 ? string.Format("-ss {0} ", startSec) : "";
            string segTpl = Path.Combine(dir, "seg_%05d.ts");
            string m3u8Path = Path.Combine(dir, "index.m3u8");
            string escapedHdr = hdrArg.ToString().Replace("\"", "\\\"");

            return string.Format(
                "-hide_banner -y -reconnect 1 -reconnect_streamed 1 -reconnect_delay_max 2 -headers \"{0}\" {1}-i \"{2}\" " +
                "-map 0:v:0 {6} {3} -c:a aac -ac 2 -b:a 192k " +
                "-f hls -hls_time 2 -hls_list_size 0 -hls_playlist_type event -hls_flags temp_file -hls_segment_filename \"{4}\" \"{5}\"",
                escapedHdr, seekArg, srcUrl, vEncArgs, segTpl, m3u8Path, audioMap);
        }
    }
}
