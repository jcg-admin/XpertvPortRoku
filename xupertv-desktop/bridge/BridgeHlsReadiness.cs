using System;
using System.Globalization;
using System.IO;

internal static class BridgeHlsReadiness
{
    internal const string FirstSegmentName = "seg_00000.ts";
    private const int TsPacketBytes = 188;
    private const string DurationTag = "#EXTINF:";

    internal static bool IsReadable(string playlist, string segmentPath)
    {
        try
        {
            // No basta con que el directorio informe un tamaño positivo.
            using (var segment = new FileStream(segmentPath, FileMode.Open, FileAccess.Read,
                       FileShare.ReadWrite | FileShare.Delete))
            {
                long length = segment.Length;
                if (length > 2048) return IsReady(playlist, length) && segment.ReadByte() >= 0;
                // Un HLS breve puede finalizar con un solo cuadro y pocos paquetes.
                if (length < 3 * TsPacketBytes || length % TsPacketBytes != 0 ||
                    !IsPlaylistReady(playlist) ||
                    !HasSingleFinalEndList(playlist)) return false;
                for (long offset = 0; offset < length; offset += TsPacketBytes)
                {
                    segment.Position = offset;
                    if (segment.ReadByte() != 0x47) return false;
                }
                return segment.Length == length;
            }
        }
        catch (IOException) { return false; }
        catch (UnauthorizedAccessException) { return false; }
    }

    private static bool HasSingleFinalEndList(string playlist)
    {
        using (var reader = new StringReader(playlist))
        {
            bool endList = false;
            string line;
            while ((line = reader.ReadLine()) != null)
            {
                line = line.Trim();
                if (line.Length == 0) continue;
                if (endList) return false;
                endList = line == "#EXT-X-ENDLIST";
            }
            return endList;
        }
    }

    internal static bool IsReady(string playlist, long segmentLength)
    {
        return segmentLength > 2048 && IsPlaylistReady(playlist);
    }

    private static bool IsPlaylistReady(string playlist)
    {
        if (string.IsNullOrEmpty(playlist)) return false;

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
