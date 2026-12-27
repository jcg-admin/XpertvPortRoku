using System;
using System.IO;

internal static partial class Replay
{
    private static int Main(string[] args)
    {
        string path = Path.Combine(args[0], "segment.fixture");
        File.WriteAllBytes(path, new byte[] { 17, 42, 9 });
        for (int i = 0; i < 32; i++)
        {
            byte[] bytes = ReadSharedBytes(path);
            if (bytes == null || bytes.Length != 3 || bytes[0] != 17 ||
                bytes[1] != 42 || bytes[2] != 9)
                throw new InvalidOperationException("Read bytes mismatch");
        }
        string playlist = Path.Combine(args[0], "playlist.fixture");
        const string expected = "#EXTM3U\n# Título sintético\n";
        File.WriteAllText(playlist, expected, new System.Text.UTF8Encoding(true));
        if (ReadSharedText(playlist) != expected) throw new InvalidOperationException("Playlist text mismatch");
        Console.WriteLine("PASS UTF-8 playlist removes the encoding marker and preserves the text");
        string empty = Path.Combine(args[0], "empty.fixture");
        string absent = Path.Combine(args[0], "absent.fixture");
        File.WriteAllBytes(empty, new byte[0]);
        byte[] emptyBytes = ReadSharedBytes(empty);
        if (emptyBytes == null || emptyBytes.Length != 0 || ReadSharedBytes(absent) != null ||
            ReadSharedText(empty) != "" || ReadSharedText(absent) != "")
            throw new InvalidOperationException("Empty and missing file contracts changed");
        Console.WriteLine("PASS Empty bytes differ from a missing segment; text retains its sentinel");
        int checks = 0;
        byte[] retired = ReadSharedBytes(absent, () => ++checks == 1);
        if (retired != null || checks != 2)
            throw new InvalidOperationException("Retired segment did not stop retrying");
        byte[] current = ReadSharedBytes(path, () => true);
        if (current == null || current.Length != 3 || current[1] != 42)
            throw new InvalidOperationException("Current segment no longer readable");
        Console.WriteLine("PASS Segment retry stops when its owner retires");
        int live = 0;
        foreach (string fd in Directory.EnumerateFiles("/proc/self/fd"))
            if (new FileInfo(fd).LinkTarget == path) live++;
        Console.WriteLine("Fixture handles remaining=" + live);
        return live == 0 ? 0 : 1;
    }
}
