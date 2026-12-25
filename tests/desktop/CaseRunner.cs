using System;
using System.IO;
using System.Security.Cryptography;

namespace XpertvPortRoku.Tests
{
    // Mantiene separados los impedimentos de entrada y las fallas del caso.
    internal sealed class CaseRunner
    {
        private readonly TextWriter output;
        private readonly TextWriter errors;
        private int failures;
        private int notRun;
        internal bool ListNativeCases { get; set; }

        internal CaseRunner(TextWriter output, TextWriter errors)
        {
            this.output = output;
            this.errors = errors;
        }

        internal int ExitCode
        {
            get { return failures != 0 ? 1 : notRun != 0 ? 2 : 0; }
        }

        internal void Run(string name, Action test)
        {
            if (ListNativeCases) { output.WriteLine(name); return; }
            try
            {
                test();
                output.WriteLine("PASS " + name);
            }
            catch (Exception error)
            {
                failures++;
                errors.WriteLine("FAIL " + name + ": " + error);
            }
        }

        internal void RunWithFixture(string name, Func<byte[]> read, Action<byte[]> test)
        {
            if (ListNativeCases) { output.WriteLine(name); return; }
            byte[] bytes;
            try { bytes = read(); }
            catch (InvalidDataException error) { Unavailable(name, error); return; }
            catch (IOException error) { Unavailable(name, error); return; }
            catch (UnauthorizedAccessException error) { Unavailable(name, error); return; }
            Run(name, () => test(bytes));
        }

        private void Unavailable(string name, Exception error)
        {
            notRun++;
            errors.WriteLine("NOT_RUN " + name + ": " + error);
        }

        internal static byte[] ReadFixture(string root, string name, int size, string digest)
        {
            if (string.IsNullOrEmpty(root) || !Directory.Exists(root))
                throw new DirectoryNotFoundException("Fixture directory required");
            string path = Path.Combine(root, name + ".zip");
            if (new FileInfo(path).Length != size)
                throw new InvalidDataException("Fixture size mismatch: " + name);
            byte[] bytes = File.ReadAllBytes(path);
            if (bytes.Length != size)
                throw new InvalidDataException("Fixture size mismatch: " + name);
            using (SHA256 sha = SHA256.Create())
            {
                string actual = BitConverter.ToString(sha.ComputeHash(bytes))
                    .Replace("-", "").ToLowerInvariant();
                if (!string.Equals(digest, actual, StringComparison.Ordinal))
                    throw new InvalidDataException("Fixture SHA-256 mismatch: " + name);
            }
            return bytes;
        }
    }
}
