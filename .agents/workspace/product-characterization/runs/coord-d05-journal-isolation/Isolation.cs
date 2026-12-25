using System;
using System.IO;
using System.Linq;
using System.Collections.Generic;

internal sealed class FixtureIdentity : IRetirementIdentity
{
    public string Denied;
    private readonly Dictionary<string,string> tokens = new Dictionary<string,string>();
    public string Capture(string path, FileStream stream)
    {
        string token = Guid.NewGuid().ToString("N");
        tokens[path] = token;
        return token;
    }
    public RetirementOutcome Retire(string path, string token)
    {
        if (!File.Exists(path)) return RetirementOutcome.Absent;
        if (path == Denied) throw new UnauthorizedAccessException("Synthetic denial");
        if (!tokens.ContainsKey(path) || tokens[path] != token) return RetirementOutcome.Replaced;
        File.Delete(path);
        return RetirementOutcome.Deleted;
    }
    public void Commit(string source, string target) { File.Move(source,target); }
}
internal static class Probe
{
    static void Check(bool value, string description)
    {
        if (!value) throw new InvalidOperationException(description);
        Console.WriteLine("PASS " + description);
    }
    public static void Main()
    {
        string root = Path.Combine(Path.GetTempPath(),"d05-sweep-"+Guid.NewGuid().ToString("N"));
        Directory.CreateDirectory(root);
        try
        {
            string journalRoot = Path.Combine(root,"journal");
            string denied = Path.Combine(root,"denied.bin");
            string healthy = Path.Combine(root,"healthy.bin");
            string pending = Path.Combine(root,"pending.bin");
            string bad = Path.Combine(journalRoot,"bad.retire");
            var fixture = new FixtureIdentity();
            using (var initial = new RetirementJournal(journalRoot,root,fixture))
            {
                initial.Open();
                foreach (string p in new[] {denied,healthy,pending})
                    using (var file = File.Create(p)) { initial.Register(p,file); file.WriteByte(42); }
                string pendingRecord = Directory.GetFiles(journalRoot,"*.retire")
                    .Single(p => File.ReadAllBytes(p).Length > 0 &&
                         System.Text.Encoding.UTF8.GetString(File.ReadAllBytes(p)).Contains(pending));
                File.Move(pendingRecord,pendingRecord+".pending");
                File.WriteAllBytes(bad,new byte[] {0});
            }
            fixture.Denied = denied;
            var log = new List<string>();
            using (var reopened = new RetirementJournal(journalRoot,root,fixture))
            {
                reopened.Open();
                reopened.Retry(_ => false, log.Add);
                Check(!File.Exists(healthy) && File.Exists(denied), "Denied record cannot block distinct healthy retirement");
                Check(File.Exists(bad) && File.Exists(pending), "Malformed or uncommitted records do not authorize retirement");
                Check(log.Any(x => x.Contains(denied)), "Retriable report includes the affected path");
                fixture.Denied = null;
                reopened.Retry(_ => false, log.Add);
                Check(!File.Exists(denied) && File.Exists(pending) && File.Exists(bad),
                    "Reopened sweep completes only the former denial");
            }
        }
        finally { Directory.Delete(root,true); }
    }
}
