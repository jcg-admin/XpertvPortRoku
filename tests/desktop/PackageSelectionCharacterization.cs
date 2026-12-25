using System;
using System.IO;
using System.Collections.Generic;
using XuperTvInstaller;

namespace XpertvPortRoku.Tests
{
    // Ejecuta la clase de producción sin formulario, proveedor ni instalación.
    internal static class PackageSelectionCharacterization
    {
        private const string Digest = "039058c6f2c0cb492c533b0a4d14ef77cc0f78abccced5287d84a1a2011cfb81";
        private static readonly byte[] Bytes = { 1, 2, 3 };

        private static void Require(bool condition)
        {
            if (!condition) throw new InvalidOperationException("Package selection contract violated");
        }

        private static void Reject<T>(Action action) where T : Exception
        {
            try { action(); }
            catch (T) { return; }
            throw new InvalidOperationException("Expected " + typeof(T).Name);
        }

        private static void WithRoot(Action<string> test)
        {
            string root = Path.Combine(Path.GetTempPath(), "xpr-selection-" + Guid.NewGuid().ToString("N"));
            Directory.CreateDirectory(root);
            try { test(root); }
            finally { Directory.Delete(root, true); }
        }

        private static byte[] ReadAuthorized(string path, object authority)
        {
            return PackageSelection<object>.ReadAuthorizedBytes(path, Bytes.Length, Digest);
        }

        private static void Ignore(string message) { }

        // Doble de identidad y disposición, con archivos y diario reales.
        private sealed class FixtureIdentity : IRetirementIdentity
        {
            private readonly Dictionary<string, string> records = new Dictionary<string, string>();
            internal Action<string> BeforeRetire = _ => { };
            internal bool RejectCommit;

            internal void Replace(string path) { records[path] = Guid.NewGuid().ToString("N"); }

            public string Capture(string path, FileStream stream)
            {
                Replace(path);
                return records[path];
            }

            public RetirementOutcome Retire(string path, string expected)
            {
                if (!File.Exists(path)) return RetirementOutcome.Absent;
                BeforeRetire(path);
                string observed;
                if (!records.TryGetValue(path, out observed) || observed != expected)
                    return RetirementOutcome.Replaced;
                File.Delete(path);
                return RetirementOutcome.Deleted;
            }

            public void Commit(string source, string destination)
            {
                if (RejectCommit) throw new IOException("Controlled commit failure");
                File.Move(source, destination);
            }
        }

        private static PackageSelection<object> Select(string root, IRetirementIdentity identity = null)
        {
            return new PackageSelection<object>(new RetirementJournal(
                Path.Combine(root, "journal"), root, identity ?? new FixtureIdentity()));
        }

        internal static void RunAll(CaseRunner runner)
        {
            runner.Run("Installer sequence stale before write", () => WithRoot(root =>
            {
                using (var selection = Select(root))
                {
                    string path = Path.Combine(root, "stale.zip");
                    Require(!selection.Publish(path, Bytes, new object(), () => false, Ignore));
                    Require(!File.Exists(path) && selection.Path == null);
                }
            }));
            runner.Run("Installer sequence stale after write retains predecessor", () => WithRoot(root =>
            {
                using (var selection = Select(root))
                {
                    var authority = new object();
                    string previous = Path.Combine(root, "previous.zip");
                    string path = Path.Combine(root, "stale.zip");
                    Require(selection.Publish(previous, Bytes, authority, () => true, Ignore));
                    int checks = 0;
                    var messages = new List<string>();
                    Require(!selection.Publish(path, Bytes, authority, () =>
                    {
                        if (++checks == 1) return true;
                        Require(File.ReadAllBytes(path)[2] == Bytes[2]);
                        return false;
                    }, messages.Add));
                    Require(checks == 2 && selection.Path == previous && selection.Authority == authority);
                    Require(File.ReadAllBytes(previous)[2] == Bytes[2] && !File.Exists(path));
                    Require(selection.PendingRetirements.Length == 0 && messages.Count == 0);
                }
            }));
            runner.Run("Installer current provisional becomes the selected package", () => WithRoot(root =>
            {
                var authority = new object();
                string previous = Path.Combine(root, "previous.zip");
                string path = Path.Combine(root, "current.zip");
                var messages = new List<string>();
                using (var selection = Select(root))
                {
                    File.WriteAllBytes(previous, new byte[] { 9 });
                    Require(selection.SelectManual(previous, messages.Add));
                    int checks = 0;
                    Require(selection.Publish(path, Bytes, authority, () =>
                    {
                        if (++checks == 2)
                            Require(selection.Path == previous && File.ReadAllBytes(path)[2] == Bytes[2]);
                        return true;
                    }, messages.Add));
                    Require(checks == 2 && selection.Path == path && selection.Authority == authority);
                    Require(selection.ReadSelected(() => authority, _ => true, ReadAuthorized)[2] == Bytes[2]);
                    Require(File.ReadAllBytes(previous)[0] == 9 && messages.Count == 0);
                }
            }));
            runner.Run("Installer missing provisional retirement is silent and idempotent", () => WithRoot(root =>
            {
                var authority = new object();
                var messages = new List<string>();
                var identity = new FixtureIdentity();
                string path = Path.Combine(root, "missing.zip");
                string journalPath = Path.Combine(root, "journal");
                using (var selection = Select(root, identity))
                {
                    Require(selection.Publish(path, Bytes, authority, () => true, messages.Add));
                    Require(Directory.GetFiles(journalPath, "*.retire").Length == 1);
                    File.Delete(path);
                }
                using (var reopened = Select(root, identity))
                {
                    reopened.RetryRetirements(messages.Add);
                    reopened.RetryRetirements(messages.Add);
                    Require(!File.Exists(path) && reopened.Path == null && reopened.Authority == null);
                    Require(reopened.PendingRetirements.Length == 0 && messages.Count == 0);
                    Require(Directory.GetFiles(journalPath, "*.retire").Length == 0);
                }
            }));
            runner.Run("Installer sequence replacement of selection during write", () => WithRoot(root =>
            {
                using (var selection = Select(root))
                {
                    string path = Path.Combine(root, "stale.zip");
                    string manual = Path.Combine(root, "manual.zip");
                    File.WriteAllBytes(manual, Bytes);
                    int checks = 0;
                    Require(!selection.Publish(path, Bytes, new object(), () =>
                {
                        if (++checks == 1) return true;
                        Require(selection.SelectManual(manual, Ignore));
                        return false;
                    }, Ignore));
                    Require(selection.Path == manual && selection.Authority == null && File.Exists(manual) && !File.Exists(path));
                }
            }));
            runner.Run("Installer sequence collision preserves existing file", () => WithRoot(root =>
            {
                using (var selection = Select(root))
                {
                    string path = Path.Combine(root, "existing.zip");
                    File.WriteAllBytes(path, new byte[] { 9 });
                    Require(!selection.Publish(path, Bytes, new object(), () => true, Ignore));
                    Require(File.ReadAllBytes(path)[0] == 9 && selection.Path == null);
                }
            }));
            runner.Run("Installer sequence consume verified snapshot", () => WithRoot(root =>
            {
                using (var selection = Select(root))
                {
                    var authority = new object();
                    string path = Path.Combine(root, "owned.zip");
                    Require(selection.Publish(path, Bytes, authority, () => true, Ignore));
                    byte[] observed = selection.ReadSelected(() => authority, _ => true, ReadAuthorized);
                    Require(observed.Length == 3 && observed[0] == 1 && observed[2] == 3);
                    File.WriteAllBytes(path, new byte[] { 1, 2, 9 });
                    Reject<InvalidDataException>(() => selection.ReadSelected(() => authority, _ => true, ReadAuthorized));
                    File.Delete(path);
                    Reject<FileNotFoundException>(() => selection.ReadSelected(() => authority, _ => true, ReadAuthorized));
                    Require(selection.Path == path && selection.Authority == authority);
                }
            }));
            runner.Run("Installer sequence absent or replaced authority", () => WithRoot(root =>
            {
                using (var selection = Select(root))
                {
                    var authority = new object();
                    Require(selection.Publish(Path.Combine(root, "owned.zip"), Bytes, authority, () => true, Ignore));
                    bool read = false;
                    Func<string, object, byte[]> consumer = (path, token) => { read = true; return Bytes; };
                    Reject<InvalidDataException>(() => selection.ReadSelected(() => null, _ => true, consumer));
                    Reject<InvalidDataException>(() => selection.ReadSelected(() => new object(), _ => true, consumer));
                    Reject<InvalidDataException>(() => selection.ReadSelected(() => authority, _ => false, consumer));
                    Require(!read);
                    object current = authority;
                    Reject<InvalidDataException>(() => selection.ReadSelected(() => current, _ => true,
                        (path, token) => { byte[] data = ReadAuthorized(path, token); current = null; return data; }));
                }
            }));
            runner.Run("Installer sequence pending retirement and retry", () => WithRoot(root =>
            {
                string previous = Path.Combine(root, "previous.zip");
                string successor = Path.Combine(root, "successor.zip");
                bool retained = true;
                var messages = new List<string>();
                var identity = new FixtureIdentity();
                identity.BeforeRetire = path => { if (path == previous && retained) throw new IOException("Controlled retained file"); };
                using (var selection = Select(root, identity))
                {
                    Require(selection.Publish(previous, Bytes, new object(), () => true, messages.Add));
                    Require(selection.Publish(successor, Bytes, new object(), () => true, messages.Add));
                    Require(selection.Path == successor && File.Exists(successor) && File.Exists(previous));
                    Require(selection.PendingRetirements.Length == 1 && selection.PendingRetirements[0] == previous && messages.Count == 1);
                    Require(!selection.SelectManual(previous, messages.Add) && !selection.SelectManual(successor, messages.Add));
                    retained = false;
                    selection.RetryRetirements(messages.Add);
                    Require(!File.Exists(previous) && File.Exists(successor) && selection.PendingRetirements.Length == 0);
                }
            }));
            runner.Run("Installer sequence manual and embedded provenance", () => WithRoot(root =>
            {
                using (var selection = Select(root))
                {
                    string owned = Path.Combine(root, "owned.zip");
                    string manual = Path.Combine(root, "manual.zip");
                    File.WriteAllBytes(manual, Bytes);
                    Require(selection.Publish(owned, Bytes, new object(), () => true, Ignore));
                    Require(!selection.SelectManual(owned, Ignore));
                    Require(selection.SelectManual(manual, Ignore));
                    Require(!File.Exists(owned) && File.Exists(manual) && selection.Authority == null);
                    Require(selection.ReadSelected(() => null, _ => false, ReadAuthorized)[2] == 3);
                    selection.SelectEmbedded(Ignore);
                    Require(selection.ReadSelected(() => null, _ => false, ReadAuthorized) == null && File.Exists(manual));
                }
            }));
            runner.Run("Installer sequence stale provisional retirement retry", () => WithRoot(root =>
            {
                string path = Path.Combine(root, "stale.zip");
                bool retained = true;
                var messages = new List<string>();
                var identity = new FixtureIdentity();
                identity.BeforeRetire = candidate =>
                {
                    Require(candidate == path);
                    if (retained) throw new UnauthorizedAccessException("Controlled denial");
                };
                using (var selection = Select(root, identity))
                {
                    int checks = 0;
                    Require(!selection.Publish(path, Bytes, new object(), () => ++checks == 1, messages.Add));
                    Require(checks == 2 && selection.Path == null && selection.Authority == null);
                    Require(selection.PendingRetirements.Length == 1 && selection.PendingRetirements[0] == path);
                    Require(File.ReadAllBytes(path)[2] == Bytes[2] && messages.Count == 1 && messages[0].Contains(path));
                    retained = false;
                    selection.RetryRetirements(messages.Add);
                    Require(!File.Exists(path) && selection.PendingRetirements.Length == 0 && messages.Count == 1);
                }
            }));
            runner.Run("Installer close retries outstanding retirements", () => WithRoot(root =>
            {
                string old = Path.Combine(root, "old.zip");
                string selected = Path.Combine(root, "selected.zip");
                bool blocked = true;
                var identity = new FixtureIdentity();
                identity.BeforeRetire = path => { if (blocked) throw new IOException("Controlled denial"); };
                using (var selection = Select(root, identity))
                {
                    Require(selection.Publish(old, Bytes, new object(), () => true, Ignore));
                    Require(selection.Publish(selected, Bytes, new object(), () => true, Ignore));
                    // RetireDownload usa SelectEmbedded al cerrar Form.
                    blocked = false;
                    selection.SelectEmbedded(Ignore);
                    Require(selection.Path == null && selection.Authority == null);
                    Require(selection.PendingRetirements.Length == 0 &&
                        !File.Exists(old) && !File.Exists(selected));
                }
            }));
            runner.Run("Installer denied retirement resumes after reopening", () => WithRoot(root =>
            {
                string path = Path.Combine(root, "owned.zip");
                var identity = new FixtureIdentity();
                identity.BeforeRetire = _ => { throw new UnauthorizedAccessException("Controlled denial"); };
                using (var selection = Select(root, identity))
                {
                    Require(selection.Publish(path, Bytes, new object(), () => true, Ignore));
                    selection.SelectEmbedded(Ignore);
                    Require(selection.PendingRetirements.Length == 1 && File.Exists(path));
                }
                using (var reopened = Select(root, identity))
                {
                    reopened.RetryRetirements(Ignore);
                    Require(File.Exists(path) && reopened.PendingRetirements.Length == 1);
                    identity.BeforeRetire = _ => { };
                    reopened.RetryRetirements(Ignore);
                    Require(!File.Exists(path) && reopened.PendingRetirements.Length == 0);
                }
            }));
            runner.Run("Installer retirement must preserve externally replaced path", () => WithRoot(root =>
            {
                string path = Path.Combine(root, "owned.zip");
                string renamed = Path.Combine(root, "renamed.zip");
                var identity = new FixtureIdentity();
                using (var selection = Select(root, identity))
                    Require(selection.Publish(path, Bytes, new object(), () => true, Ignore));
                File.Move(path, renamed);
                File.WriteAllBytes(path, Bytes);
                identity.Replace(path);
                using (var reopened = Select(root, identity))
                {
                    reopened.RetryRetirements(Ignore);
                    Require(File.Exists(path) && File.Exists(renamed));
                    Require(reopened.PendingRetirements.Length == 0);
                }
            }));
            runner.Run("Installer recovery preserves same bytes with a different identity", () => WithRoot(root =>
            {
                string path = Path.Combine(root, "owned.zip");
                string journalPath = Path.Combine(root, "journal");
                var identity = new FixtureIdentity();
                using (var selection = Select(root, identity))
                    Require(selection.Publish(path, Bytes, new object(), () => true, Ignore));
                File.Delete(path);
                File.WriteAllBytes(path, Bytes);
                identity.Replace(path);
                var messages = new List<string>();
                using (var reopened = Select(root, identity))
                {
                    reopened.RetryRetirements(messages.Add);
                    Require(File.ReadAllBytes(path)[2] == Bytes[2]);
                    Require(messages.Count == 1 && messages[0].Contains(path));
                    Require(reopened.PendingRetirements.Length == 0);
                    Require(Directory.GetFiles(journalPath, "*.retire").Length == 0);
                    reopened.RetryRetirements(messages.Add);
                    Require(File.Exists(path) && messages.Count == 1);
                }
            }));
            runner.Run("Installer recovers a selection abandoned before close", () => WithRoot(root =>
            {
                string path = Path.Combine(root, "owned.zip");
                var identity = new FixtureIdentity();
                using (var selection = Select(root, identity))
                    Require(selection.Publish(path, Bytes, new object(), () => true, Ignore));
                using (var reopened = Select(root, identity))
                {
                    reopened.RetryRetirements(Ignore);
                    Require(!File.Exists(path));
                }
            }));
            runner.Run("Installer unconfirmed journal never authorizes deletion", () => WithRoot(root =>
            {
                var identity = new FixtureIdentity { RejectCommit = true };
                string path = Path.Combine(root, "ambiguous.zip");
                using (var selection = Select(root, identity))
                    Require(!selection.Publish(path, Bytes, new object(), () => true, Ignore));
                using (var reopened = Select(root, identity))
                {
                    reopened.RetryRetirements(Ignore);
                    Require(new FileInfo(path).Length == 0 && reopened.PendingRetirements.Length == 0);
                }
            }));
            runner.Run("Installer second session must not retire the active owner", () => WithRoot(root =>
            {
                string path = Path.Combine(root, "owned.zip");
                var identity = new FixtureIdentity();
                using (var first = Select(root, identity))
                using (var second = Select(root, identity))
                {
                    Require(first.Publish(path, Bytes, new object(), () => true, Ignore));
                    second.RetryRetirements(Ignore);
                    Require(File.Exists(path));
                    Require(!second.Publish(Path.Combine(root, "blocked.zip"), Bytes, new object(), () => true, Ignore));
                }
            }));
            runner.Run("Installer damaged journal record preserves unrelated files", () => WithRoot(root =>
            {
                string path = Path.Combine(root, "unrelated.zip");
                File.WriteAllBytes(path, Bytes);
                Directory.CreateDirectory(Path.Combine(root, "journal"));
                string record = Path.Combine(root, "journal", "bad.retire");
                File.WriteAllBytes(record, new byte[] { 1, 4, 8 });
                using (var selection = Select(root)) selection.RetryRetirements(Ignore);
                Require(File.Exists(path) && File.Exists(record));
            }));
            if (runner.ListNativeCases || Environment.OSVersion.Platform == PlatformID.Win32NT)
                RunNativeRetirement(runner);
        }

        private static void RunNativeRetirement(CaseRunner runner)
        {
            runner.Run("Installer native handle preserves replacement", () => WithRoot(root =>
            {
                string path = Path.Combine(root, "owned.zip");
                string replacement = Path.Combine(root, "new.zip");
                using (var selection = Select(root, new WindowsRetirementIdentity()))
                    Require(selection.Publish(path, Bytes, new object(), () => true, Ignore));
                File.WriteAllBytes(replacement, Bytes);
                File.Replace(replacement, path, null);
                using (var reopened = Select(root, new WindowsRetirementIdentity()))
                {
                    reopened.RetryRetirements(Ignore);
                    Require(reopened.PendingRetirements.Length == 0 && File.Exists(path));
                }
            }));
            runner.Run("Installer locked stale provisional remains rejected on NTFS", () => WithRoot(root =>
            {
                string path = Path.Combine(root, "stale.zip");
                string previous = Path.Combine(root, "previous.zip");
                var messages = new List<string>();
                int checks = 0;
                FileStream held = null;
                File.WriteAllBytes(previous, new byte[] { 9 });
                using (var selection = Select(root, new WindowsRetirementIdentity()))
                {
                    Require(selection.SelectManual(previous, messages.Add));
                    try
                    {
                        Require(!selection.Publish(path, Bytes, new object(), () =>
                        {
                            if (++checks == 1) return true;
                            held = new FileStream(path, FileMode.Open, FileAccess.Read, FileShare.None);
                            return false;
                        }, messages.Add));
                        Require(checks == 2 && selection.Path == previous && selection.Authority == null);
                        Require(File.Exists(path) && held.ReadByte() == Bytes[0]);
                        Require(selection.PendingRetirements.Length == 1 && selection.PendingRetirements[0] == path);
                        Require(messages.Count == 1 && messages[0].Contains(path));
                    }
                    finally { if (held != null) held.Dispose(); }
                    selection.RetryRetirements(messages.Add);
                    Require(!File.Exists(path) && selection.PendingRetirements.Length == 0);
                    Require(File.ReadAllBytes(previous)[0] == 9 && messages.Count == 1);
                }
            }));
            runner.Run("Installer native retirement treats a missing owned path idempotently", () => WithRoot(root =>
            {
                string path = Path.Combine(root, "owned.zip");
                string journalPath = Path.Combine(root, "journal");
                using (var selection = Select(root, new WindowsRetirementIdentity()))
                    Require(selection.Publish(path, Bytes, new object(), () => true, Ignore));
                File.Delete(path);
                var messages = new List<string>();
                using (var reopened = Select(root, new WindowsRetirementIdentity()))
                {
                    reopened.RetryRetirements(messages.Add);
                    reopened.RetryRetirements(messages.Add);
                    Require(!File.Exists(path) && reopened.PendingRetirements.Length == 0);
                    Require(Directory.GetFiles(journalPath, "*.retire").Length == 0 && messages.Count == 0);
                }
            }));
            runner.Run("Installer native handle retries after sharing violation", () => WithRoot(root =>
            {
                string path = Path.Combine(root, "owned.zip");
                using (var selection = Select(root, new WindowsRetirementIdentity()))
                {
                    Require(selection.Publish(path, Bytes, new object(), () => true, Ignore));
                    using (var held = new FileStream(path, FileMode.Open, FileAccess.Read, FileShare.None))
                    {
                        selection.SelectEmbedded(Ignore);
                        Require(File.Exists(path) && selection.PendingRetirements.Length == 1);
                    }
                    selection.RetryRetirements(Ignore);
                    Require(!File.Exists(path));
                }
            }));
        }

        // Punto de entrada portable; la compilación net48 elige el ejecutor completo.
        private static int Main()
        {
            var runner = new CaseRunner(Console.Out, Console.Error);
            RunAll(runner);
            return runner.ExitCode;
        }
    }
}
