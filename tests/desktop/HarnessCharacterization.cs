using System;
using System.IO;

namespace XpertvPortRoku.Tests
{
    internal static class HarnessCharacterization
    {
        private const string Digest = "039058c6f2c0cb492c533b0a4d14ef77cc0f78abccced5287d84a1a2011cfb81";

        private static void Require(bool condition)
        {
            if (!condition) throw new InvalidOperationException("Harness contract violated");
        }

        private static void WithFixture(Action<string> test)
        {
            string root = Path.Combine(Path.GetTempPath(), "xpr-fixture-" + Guid.NewGuid().ToString("N"));
            Directory.CreateDirectory(root);
            try
            {
                File.WriteAllBytes(Path.Combine(root, "present.zip"), new byte[] { 1, 2, 3 });
                test(root);
            }
            finally { Directory.Delete(root, true); }
        }

        private static void CheckUnavailable(Func<byte[]> read)
        {
            using (var output = new StringWriter())
            using (var errors = new StringWriter())
            {
                var runner = new CaseRunner(output, errors);
                bool invoked = false;
                runner.RunWithFixture("unavailable", read, bytes => invoked = true);
                Require(!invoked && runner.ExitCode == 2);
                Require(errors.ToString().StartsWith("NOT_RUN unavailable: ", StringComparison.Ordinal));
                runner.Run("independent", () => invoked = true);
                Require(invoked && runner.ExitCode == 2);
                Require(output.ToString().Contains("PASS independent"));
            }
        }

        internal static void RunAll(CaseRunner runner)
        {
            runner.Run("Harness missing directory", () => CheckUnavailable(() =>
                CaseRunner.ReadFixture(null, "present", 3, Digest)));
            runner.Run("Harness missing file", () => WithFixture(root => CheckUnavailable(() =>
                CaseRunner.ReadFixture(root, "absent", 3, Digest))));
            runner.Run("Harness unreadable input", () => CheckUnavailable(() =>
                { throw new UnauthorizedAccessException("Controlled reader denial"); }));
            runner.Run("Harness wrong size", () => WithFixture(root => CheckUnavailable(() =>
                CaseRunner.ReadFixture(root, "present", 4, Digest))));
            runner.Run("Harness wrong digest", () => WithFixture(root => CheckUnavailable(() =>
                CaseRunner.ReadFixture(root, "present", 3, new string('0', 64)))));
            runner.Run("Harness valid identity", () => WithFixture(root =>
            {
                using (var output = new StringWriter())
                using (var errors = new StringWriter())
                {
                    var candidate = new CaseRunner(output, errors);
                    bool invoked = false;
                    candidate.RunWithFixture("valid", () => CaseRunner.ReadFixture(root, "present", 3, Digest),
                        bytes => { invoked = bytes.Length == 3 && bytes[2] == 3; });
                    Require(invoked && candidate.ExitCode == 0 && output.ToString().Contains("PASS valid"));
                }
            }));
            runner.Run("Harness failure precedence", () => WithFixture(root =>
            {
                using (var output = new StringWriter())
                using (var errors = new StringWriter())
                {
                    var candidate = new CaseRunner(output, errors);
                    candidate.RunWithFixture("absent", () => { throw new FileNotFoundException(); }, bytes => { });
                    candidate.RunWithFixture("product", () => CaseRunner.ReadFixture(root, "present", 3, Digest),
                        bytes => { throw new InvalidDataException("Product exception"); });
                    Require(candidate.ExitCode == 1 && errors.ToString().Contains("FAIL product: "));
                    candidate.Run("later", () => { });
                    Require(output.ToString().Contains("PASS later") && candidate.ExitCode == 1);
                }
            }));
            runner.Run("Harness failure before unavailable fixture", () =>
            {
                using (var output = new StringWriter())
                using (var errors = new StringWriter())
                {
                    var candidate = new CaseRunner(output, errors);
                    candidate.Run("failure", () => { throw new InvalidOperationException(); });
                    candidate.RunWithFixture("absent", () => { throw new FileNotFoundException(); },
                        bytes => { throw new InvalidOperationException("Must not invoke"); });
                    Require(candidate.ExitCode == 1 && errors.ToString().Contains("NOT_RUN absent: "));
                    candidate.Run("later", () => { });
                    Require(candidate.ExitCode == 1 && output.ToString().Contains("PASS later"));
                }
            });
            runner.Run("Harness consumer access denial is failure", () => WithFixture(root =>
            {
                using (var output = new StringWriter())
                using (var errors = new StringWriter())
                {
                    var candidate = new CaseRunner(output, errors);
                    candidate.RunWithFixture("consumer", () => CaseRunner.ReadFixture(root, "present", 3, Digest),
                        bytes => { throw new UnauthorizedAccessException("Consumer denial"); });
                    Require(candidate.ExitCode == 1 && errors.ToString().Contains("FAIL consumer: "));
                    Require(!errors.ToString().Contains("NOT_RUN"));
                }
            }));
        }

        // Entrada independiente para verificar solamente el arnés en un runtime compatible.
        private static int Main()
        {
            var runner = new CaseRunner(Console.Out, Console.Error);
            RunAll(runner);
            return runner.ExitCode;
        }
    }
}
