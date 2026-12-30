using System;
using System.Globalization;
using System.IO;

internal static class BridgeHlsReadiness
{
    internal const string FirstSegmentName = "seg_00000.ts";
    private const int TsPacketBytes = 188;
    private const string DurationTag = "#EXTINF:";

    internal static bool IsReadable(string playlist, string segmentPath, Func<bool> current = null)
    {
        if (current != null && !current()) return false;
        try
        {
            // No basta con que el directorio informe un tamaño positivo.
            using (var segment = new FileStream(segmentPath, FileMode.Open, FileAccess.Read,
                       FileShare.ReadWrite | FileShare.Delete))
            {
                long length = segment.Length;
                // La publicación de TS exige paquetes completos cualquiera sea
                // el tamaño. Un HLS breve sólo es admisible si ya finalizó.
                if (length < 3 * TsPacketBytes || length % TsPacketBytes != 0 ||
                    !IsPlaylistReady(playlist) ||
                    (length <= 2048 && !HasSingleFinalEndList(playlist))) return false;
                // Leer bloques alineados para verificar todos los paquetes sin
                // retener la sesión ni recorrer un archivo retirado.
                var block = new byte[TsPacketBytes * 256];
                long remaining = length;
                while (remaining > 0)
                {
                    if (current != null && !current()) return false;
                    int count = (int)Math.Min(remaining, block.Length);
                    int filled = 0;
                    while (filled < count)
                    {
                        int read = segment.Read(block, filled, count - filled);
                        if (read == 0 || (current != null && !current())) return false;
                        filled += read;
                    }
                    for (int offset = 0; offset < count; offset += TsPacketBytes)
                        if (block[offset] != 0x47) return false;
                    remaining -= count;
                }
                return segment.Length == length && (current == null || current());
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
