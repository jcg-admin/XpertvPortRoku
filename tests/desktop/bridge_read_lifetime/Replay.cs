using System;
using System.IO;
using System.Reflection;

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
        byte[] largeSegment = new byte[200000];
        for (int i = 0; i < largeSegment.Length; i++) largeSegment[i] = (byte)(i % 251);
        File.WriteAllBytes(path, largeSegment);
        int readChecks = 0;
        byte[] retiredDuringRead = ReadSharedBytes(path, () => ++readChecks == 1);
        if (retiredDuringRead != null || readChecks != 2)
            throw new InvalidOperationException("Retired segment was returned after file acquisition");
        Console.WriteLine("PASS Retirement during file acquisition drops the segment bytes");
        readChecks = 0;
        byte[] completeSegment = ReadSharedBytes(path, () => { readChecks++; return true; });
        if (completeSegment == null || completeSegment.Length != largeSegment.Length || readChecks < 4)
            throw new InvalidOperationException("Current segment did not complete blockwise acquisition");
        for (int i = 0; i < completeSegment.Length; i++)
            if (completeSegment[i] != largeSegment[i]) throw new InvalidOperationException("Segment bytes changed");
        Console.WriteLine("PASS A current owner receives the complete segment across multiple blocks");
        // El mismo arnés reproduce la interfaz anterior y la nueva.
        MethodInfo readPlaylist = typeof(Replay).GetMethod("ReadSharedText", BindingFlags.Static | BindingFlags.NonPublic);
        Func<Func<bool>, string> readOwned = owner => (string)readPlaylist.Invoke(null,
            readPlaylist.GetParameters().Length == 1 ? new object[] { playlist } : new object[] { playlist, owner });
        string longPlaylist = "#EXTM3U\n# " + new string('ñ', 200000) + "\n";
        File.WriteAllText(playlist, longPlaylist, new System.Text.UTF8Encoding(true));
        int failures = 0;
        readChecks = 0;
        if (readOwned(() => { readChecks++; return false; }) != "" || readChecks != 1)
        {
            Console.WriteLine("FAIL Retired owner cannot open a playlist");
            failures++;
        }
        else Console.WriteLine("PASS Retired owner cannot open a playlist");
        readChecks = 0;
        if (readOwned(() => ++readChecks == 1) != "" || readChecks != 2)
        {
            Console.WriteLine("FAIL Retirement during playlist read drops all text");
            failures++;
        }
        else Console.WriteLine("PASS Retirement during playlist read drops all text");
        readChecks = 0;
        if (readOwned(() => { readChecks++; return true; }) != longPlaylist || readChecks < 4)
        {
            Console.WriteLine("FAIL Current owner reads complete UTF-8 playlist across blocks");
            failures++;
        }
        else Console.WriteLine("PASS Current owner reads complete UTF-8 playlist across blocks");
        int live = 0;
        foreach (string fd in Directory.EnumerateFiles("/proc/self/fd"))
            if (new FileInfo(fd).LinkTarget == path || new FileInfo(fd).LinkTarget == playlist) live++;
        Console.WriteLine("Fixture handles remaining=" + live);
        return live == 0 && failures == 0 ? 0 : 1;
    }
}
