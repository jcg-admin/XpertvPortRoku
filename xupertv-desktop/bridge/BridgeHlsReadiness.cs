using System;

internal static class BridgeHlsReadiness
{
    internal static bool IsReady(string playlist, long segmentLength)
    {
        return !string.IsNullOrEmpty(playlist) &&
            playlist.IndexOf(".ts", StringComparison.OrdinalIgnoreCase) >= 0 &&
            segmentLength > 2048 &&
            playlist.IndexOf("#EXTINF:0.000000", StringComparison.OrdinalIgnoreCase) < 0;
    }
}
