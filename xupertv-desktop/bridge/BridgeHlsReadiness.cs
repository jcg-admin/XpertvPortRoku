using System;
using System.Globalization;
using System.IO;

internal static class BridgeHlsReadiness
{
    internal const string FirstSegmentName = "seg_00000.ts";
    private const string DurationTag = "#EXTINF:";

    internal static bool IsReadable(string playlist, string segmentPath)
    {
        try
        {
            // No basta con que el directorio informe un tamaño positivo.
            using (var segment = new FileStream(segmentPath, FileMode.Open, FileAccess.Read,
                       FileShare.ReadWrite | FileShare.Delete))
                return IsReady(playlist, segment.Length) && segment.ReadByte() >= 0;
        }
        catch (IOException) { return false; }
        catch (UnauthorizedAccessException) { return false; }
    }

    internal static bool IsReady(string playlist, long segmentLength)
    {
        if (segmentLength <= 2048 || string.IsNullOrEmpty(playlist)) return false;

        using (StringReader reader = new StringReader(playlist))
        {
            if (reader.ReadLine() != "#EXTM3U") return false;

            bool hasPositiveDuration = false;
            string line;
            while ((line = reader.ReadLine()) != null)
            {
                line = line.Trim();
                if (line.Length == 0) continue;
                if (line == "#EXT-X-ENDLIST") return false;
                if (line.StartsWith(DurationTag, StringComparison.OrdinalIgnoreCase))
                {
                    int comma = line.IndexOf(',', DurationTag.Length);
                    decimal duration;
                    hasPositiveDuration = comma > DurationTag.Length &&
                        decimal.TryParse(line.Substring(DurationTag.Length, comma - DurationTag.Length),
                            NumberStyles.AllowDecimalPoint, CultureInfo.InvariantCulture, out duration) &&
                        duration > 0m;
                    continue;
                }
                if (line[0] == '#') continue;

                // La duración corresponde sólo a la URI de esta entrada.
                if (string.Equals(line, FirstSegmentName, StringComparison.OrdinalIgnoreCase))
                    return hasPositiveDuration;
                hasPositiveDuration = false;
            }
        }
        return false;
    }
}
