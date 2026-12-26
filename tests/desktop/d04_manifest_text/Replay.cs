using System;
using System.IO;
using System.Text;

internal static partial class Replay
{
    private static void Check(bool ok, string label)
    {
        if (!ok) throw new InvalidOperationException(label);
        Console.WriteLine("PASS " + label);
    }

    private static bool Rejected<T>(Action test) where T : Exception
    {
        try { test(); }
        catch (T) { return true; }
        return false;
    }

    private static void Parse(string text)
    {
        var bytes = Encoding.UTF8.GetBytes(text);
        UpdateManifestVersion(bytes, bytes.Length);
    }

    private static int Main()
    {
        byte[] highest = Encoding.UTF8.GetBytes("title=Árbol\r\nbuild_version=2147483647\r\n");
        Check(UpdateManifestVersion(highest, highest.Length) == Int32.MaxValue,
            "CRLF and multibyte title fit an exact byte limit at Int32 maximum");
        Check(Rejected<InvalidDataException>(() => Parse("build_version=2147483648\n")),
            "Version above Int32 maximum is rejected");
        Check(Rejected<InvalidDataException>(() => Parse("build_version=+42\n")),
            "Version is unsigned decimal syntax");
        byte[] corrupt = Encoding.UTF8.GetBytes("title=?\nbuild_version=42\n");
        corrupt[6] = 0xff;
        Check(Rejected<DecoderFallbackException>(() => UpdateManifestVersion(corrupt, corrupt.Length)),
            "Invalid UTF-8 is rejected even outside the version field");
        return 0;
    }
}
