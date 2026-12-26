using System;
using System.IO;
using XuperTvInstaller;

internal static class Replay
{
    private sealed class FixtureIdentity : IRetirementIdentity
    {
        public string Capture(string path, FileStream stream) { return path; }

        public RetirementOutcome Retire(string path, string identity)
        {
            if (path != identity) throw new InvalidOperationException("Unexpected fixture identity");
            if (!File.Exists(path)) return RetirementOutcome.Absent;
            File.Delete(path);
            return RetirementOutcome.Deleted;
        }

        public void Commit(string source, string destination) { File.Move(source, destination); }
    }

    private static void Ignore(string message) { }

    private static int Main()
    {
        const string digest = "039058c6f2c0cb492c533b0a4d14ef77cc0f78abccced5287d84a1a2011cfb81";
        string root = Path.Combine(Path.GetTempPath(), "xpr-selection-replay-" + Guid.NewGuid().ToString("N"));
        Directory.CreateDirectory(root);
        try
        {
            using (var selection = new PackageSelection<object>(new RetirementJournal(
                Path.Combine(root, "journal"), root, new FixtureIdentity())))
            {
                var authority = new object();
                byte[] bytes = { 1, 2, 3 };
                string original = Path.Combine(root, "original.fixture");
                string successor = Path.Combine(root, "successor.fixture");
                if (!selection.Publish(original, bytes, authority, () => true, Ignore))
                    throw new InvalidOperationException("Original fixture publication failed");
                byte[] baseline = selection.ReadSelected(() => authority, _ => true,
                    (path, token) => PackageSelection<object>.ReadAuthorizedBytes(path, 3, digest));
                if (baseline.Length != 3 || baseline[2] != 3)
                    throw new InvalidOperationException("Stable selection did not return expected bytes");
                Console.WriteLine("PASS Stable selection returns verified bytes");

                bool switched = false;
                bool rejected = false;
                try
                {
                    selection.ReadSelected(() => authority, _ => true, (path, token) =>
                    {
                        byte[] snapshot = PackageSelection<object>.ReadAuthorizedBytes(path, 3, digest);
                        switched = selection.Publish(successor, bytes, authority, () => true, Ignore);
                        return snapshot;
                    });
                }
                catch (InvalidDataException) { rejected = true; }
                if (!switched || selection.Path != successor || selection.Authority != authority ||
                    File.Exists(original) || !File.Exists(successor))
                    throw new InvalidOperationException("Fixture did not reach the successor selection");
                if (!rejected)
                {
                    Console.Error.WriteLine("FAIL Same-authority successor must reject the retired snapshot");
                    return 1;
                }
                Console.WriteLine("PASS Same-authority successor rejects the retired snapshot");
                return 0;
            }
        }
        finally { Directory.Delete(root, true); }
    }
}
