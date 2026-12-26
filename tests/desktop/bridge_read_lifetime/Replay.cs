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
        int live = 0;
        foreach (string fd in Directory.EnumerateFiles("/proc/self/fd"))
            if (new FileInfo(fd).LinkTarget == path) live++;
        Console.WriteLine("Fixture handles remaining=" + live);
        return live == 0 ? 0 : 1;
    }
}
