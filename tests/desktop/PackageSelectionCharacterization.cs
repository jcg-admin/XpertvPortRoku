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

        internal static void RunAll(CaseRunner runner)
        {
            runner.Run("Installer sequence stale before write", () => WithRoot(root =>
            {
                var selection = new PackageSelection<object>();
                string path = Path.Combine(root, "stale.zip");
                Require(!selection.Publish(path, Bytes, new object(), () => false, Ignore));
                Require(!File.Exists(path) && selection.Path == null);
            }));
            runner.Run("Installer sequence stale after write retains predecessor", () => WithRoot(root =>
            {
                var selection = new PackageSelection<object>();
                var authority = new object();
                string previous = Path.Combine(root, "previous.zip");
                string path = Path.Combine(root, "stale.zip");
                Require(selection.Publish(previous, Bytes, authority, () => true, Ignore));
                int checks = 0;
                Require(!selection.Publish(path, Bytes, authority, () => ++checks == 1, Ignore));
                Require(checks == 2 && selection.Path == previous && File.Exists(previous) && !File.Exists(path));
            }));
            runner.Run("Installer sequence replacement of selection during write", () => WithRoot(root =>
            {
                var selection = new PackageSelection<object>();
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
            }));
            runner.Run("Installer sequence collision preserves existing file", () => WithRoot(root =>
            {
                var selection = new PackageSelection<object>();
                string path = Path.Combine(root, "existing.zip");
                File.WriteAllBytes(path, new byte[] { 9 });
                Require(!selection.Publish(path, Bytes, new object(), () => true, Ignore));
                Require(File.ReadAllBytes(path)[0] == 9 && selection.Path == null);
            }));
            runner.Run("Installer sequence consume verified snapshot", () => WithRoot(root =>
            {
                var selection = new PackageSelection<object>();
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
            }));
            runner.Run("Installer sequence absent or replaced authority", () => WithRoot(root =>
            {
                var selection = new PackageSelection<object>();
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
            }));
            runner.Run("Installer sequence pending retirement and retry", () => WithRoot(root =>
            {
                string previous = Path.Combine(root, "previous.zip");
                string successor = Path.Combine(root, "successor.zip");
                bool retained = true;
                var messages = new List<string>();
                var selection = new PackageSelection<object>(path =>
                {
                    if (path == previous && retained) throw new IOException("Controlled retained file");
                    File.Delete(path);
                });
                Require(selection.Publish(previous, Bytes, new object(), () => true, messages.Add));
                Require(selection.Publish(successor, Bytes, new object(), () => true, messages.Add));
                Require(selection.Path == successor && File.Exists(successor) && File.Exists(previous));
                Require(selection.PendingRetirements.Length == 1 && selection.PendingRetirements[0] == previous && messages.Count == 1);
                Require(!selection.SelectManual(previous, messages.Add) && !selection.SelectManual(successor, messages.Add));
                retained = false;
                selection.RetryRetirements(messages.Add);
                Require(!File.Exists(previous) && File.Exists(successor) && selection.PendingRetirements.Length == 0);
            }));
            runner.Run("Installer sequence manual and embedded provenance", () => WithRoot(root =>
            {
                var selection = new PackageSelection<object>();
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
            }));
            runner.Run("Installer sequence stale provisional retirement retry", () => WithRoot(root =>
            {
                string path = Path.Combine(root, "stale.zip");
                bool retained = true;
                var messages = new List<string>();
                var selection = new PackageSelection<object>(candidate =>
                {
                    if (retained) throw new UnauthorizedAccessException("Controlled denial");
                    File.Delete(candidate);
                });
                int checks = 0;
                Require(!selection.Publish(path, Bytes, new object(), () => ++checks == 1, messages.Add));
                Require(selection.Path == null && selection.PendingRetirements.Length == 1 && File.Exists(path));
                retained = false;
                selection.RetryRetirements(messages.Add);
                Require(!File.Exists(path) && selection.PendingRetirements.Length == 0);
            }));
            runner.Run("Installer close retries outstanding retirements", () => WithRoot(root =>
            {
                string old = Path.Combine(root, "old.zip");
                string selected = Path.Combine(root, "selected.zip");
                bool blocked = true;
                var selection = new PackageSelection<object>(path =>
                {
                    if (blocked) throw new IOException("Controlled denial");
                    File.Delete(path);
                });
                Require(selection.Publish(old, Bytes, new object(), () => true, Ignore));
                Require(selection.Publish(selected, Bytes, new object(), () => true, Ignore));
                // RetireDownload usa SelectEmbedded al cerrar Form.
                blocked = false;
                selection.SelectEmbedded(Ignore);
                Require(selection.Path == null && selection.Authority == null);
                Require(selection.PendingRetirements.Length == 0 &&
                    !File.Exists(old) && !File.Exists(selected));
            }));
            runner.Run("Installer close failure has no durable retry", () => WithRoot(root =>
            {
                string path = Path.Combine(root, "owned.zip");
                var selection = new PackageSelection<object>(_ =>
                    { throw new UnauthorizedAccessException("Controlled denial"); });
                Require(selection.Publish(path, Bytes, new object(), () => true, Ignore));
                selection.SelectEmbedded(Ignore);
                Require(selection.PendingRetirements.Length == 1 && File.Exists(path));
                var reopened = new PackageSelection<object>();
                Require(reopened.PendingRetirements.Length == 0 && File.Exists(path));
            }));
            runner.Run("Installer retirement must preserve externally replaced path", () => WithRoot(root =>
            {
                string path = Path.Combine(root, "owned.zip");
                bool blocked = true;
                var selection = new PackageSelection<object>(candidate =>
                {
                    if (blocked) throw new IOException("Controlled denial");
                    File.Delete(candidate);
                });
                Require(selection.Publish(path, Bytes, new object(), () => true, Ignore));
                selection.SelectEmbedded(Ignore);
                Require(selection.PendingRetirements.Length == 1);
                File.Delete(path);
                File.WriteAllBytes(path, new byte[] { 9 });
                blocked = false;
                selection.RetryRetirements(Ignore);
                // Contrato pendiente: la ruta sola no identifica el archivo original.
                if (!File.Exists(path) || File.ReadAllBytes(path)[0] != 9)
                    throw new InvalidOperationException("Retirement deleted a replacement file");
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
