using System;
using System.IO;
using System.Reflection;
using System.Text;
using XuperTvBridge;
using XuperTvInstaller;

namespace XpertvPortRoku.Tests
{
    // Las pruebas llaman a los métodos de las fuentes reales enlazadas.
    // No construyen formularios ni ejecutan las entradas Main del producto.
    internal static partial class DesktopCharacterization
    {
        private static readonly CaseRunner Runner = new CaseRunner(Console.Out, Console.Error);

        private static object Invoke(Type owner, string name, params object[] args)
        {
            MethodInfo method = owner.GetMethod(name,
                BindingFlags.NonPublic | BindingFlags.Static);
            if (method == null)
                throw new MissingMethodException(owner.FullName, name);
            try
            {
                return method.Invoke(null, args);
            }
            catch (TargetInvocationException error)
            {
                if (error.InnerException == null) throw;
                System.Runtime.ExceptionServices.ExceptionDispatchInfo
                    .Capture(error.InnerException).Throw();
                throw;
            }
        }

        private static void Equal<T>(T expected, object actual)
        {
            if (!object.Equals(expected, actual))
                throw new InvalidOperationException(string.Format(
                    "Expected: {0}; actual: {1}", expected, actual));
        }

        private static void Reject<T>(Action action) where T : Exception
        {
            try { action(); }
            catch (T) { return; }
            throw new InvalidOperationException("Expected " + typeof(T).Name);
        }

        private static void Run(string name, Action test)
        {
            Runner.Run(name, test);
        }

        private static void LanguageAliasesAreNormalized()
        {
            Equal("spa", Invoke(typeof(BridgeForm), "SanitizeIsoLang", "es-MX"));
            Equal("fra", Invoke(typeof(BridgeForm), "SanitizeIsoLang", "fre"));
            Equal("und", Invoke(typeof(BridgeForm), "SanitizeIsoLang", "??"));
            Equal("und", Invoke(typeof(BridgeForm), "SanitizeIsoLang", (object)null));
        }

        private static void LatinSpanishPrecedesEnglish()
        {
            const string report = "Stream #0:1(eng): Audio: aac\n" +
                "Stream #0:2(spa): Audio: aac\n title : Latino";
            const string expected = "-map 0:a:1? -disposition:a:0 default" +
                " -metadata:s:a:0 language=spa -map 0:a:0?" +
                " -disposition:a:1 0 -metadata:s:a:1 language=eng";
            Equal(expected, Invoke(typeof(BridgeForm), "AudioMap", report, ""));
        }

        private static void EqualPriorityRetainsInputOrder()
        {
            const string report = "Stream #0:1(spa): Audio: aac\n" +
                "Stream #0:2(spa): Audio: aac";
            const string expected = "-map 0:a:0? -disposition:a:0 default" +
                " -metadata:s:a:0 language=spa -map 0:a:1?" +
                " -disposition:a:1 0 -metadata:s:a:1 language=spa";
            Equal(expected, Invoke(typeof(BridgeForm), "AudioMap", report, ""));
        }

        private static void AmbiguousAudioPreservesAllTracks()
        {
            const string report = "Stream #1:0: Audio: aac";
            Equal("-map 0:a?", Invoke(typeof(BridgeForm), "AudioMap", report, ""));
        }

        private static void MissingAudioUsesOptionalMap()
        {
            Equal("-map 0:a?", Invoke(typeof(BridgeForm), "AudioMap", "", ""));
        }

        private static void SixTrackPriorityPreservesIdentity()
        {
            const string report = "Stream #0:1(por): Audio: aac\n" +
                "Stream #0:2(eng): Audio: aac\n" +
                "Stream #0:3(spa): Audio: aac\n title : Latino\n" +
                "Stream #0:4(und): Audio: aac\n" +
                "Stream #0:5(spa): Audio: aac\n" +
                "Stream #0:6(fra): Audio: aac\n";
            string result = (string)Invoke(typeof(BridgeForm), "AudioMap",
                report, "");
            var order = new System.Collections.Generic.List<string>();
            foreach (System.Text.RegularExpressions.Match match in
                System.Text.RegularExpressions.Regex.Matches(result,
                    @"-map 0:a:(\d+)\?"))
                order.Add(match.Groups[1].Value);
            Equal("2,4,1,3,5,0", string.Join(",", order));
        }

        private static void ManifestReturnsDeclaredVersion()
        {
            byte[] bytes = Encoding.UTF8.GetBytes("title=Fixture\nbuild_version=50\n");
            Equal(50, Invoke(typeof(MainForm), "UpdateManifestVersion", bytes, 128));
        }

        private static void DuplicateManifestVersionIsRejected()
        {
            byte[] bytes = Encoding.UTF8.GetBytes("build_version=50\nbuild_version=51\n");
            Reject<InvalidDataException>(() =>
                Invoke(typeof(MainForm), "UpdateManifestVersion", bytes, 128));
        }

        private static void ManifestWithoutVersionIsRejected()
        {
            byte[] bytes = Encoding.UTF8.GetBytes("title=Fixture\n");
            Reject<InvalidDataException>(() =>
                Invoke(typeof(MainForm), "UpdateManifestVersion", bytes, 128));
        }

        private static void NonCanonicalVersionKeyIsRejected()
        {
            byte[] bytes = Encoding.UTF8.GetBytes("BUILD_VERSION=50\n");
            Reject<InvalidDataException>(() =>
                Invoke(typeof(MainForm), "UpdateManifestVersion", bytes, 128));
        }

        private static void OversizedManifestIsRejected()
        {
            byte[] bytes = Encoding.UTF8.GetBytes("build_version=50\n");
            Reject<InvalidDataException>(() =>
                Invoke(typeof(MainForm), "UpdateManifestVersion", bytes, bytes.Length - 1));
        }

        private static void ExactDownloadLimitPreservesBytes()
        {
            byte[] input = { 1, 2, 3, 4 };
            using (var stream = new MemoryStream(input))
            {
                var result = (byte[])Invoke(typeof(MainForm), "ReadUpdateBytes", stream, 4);
                Equal(Convert.ToBase64String(input), Convert.ToBase64String(result));
            }
        }

        private static void ExcessDownloadBytesAreRejected()
        {
            using (var stream = new MemoryStream(new byte[] { 1, 2, 3, 4, 5 }))
            {
                Reject<InvalidDataException>(() =>
                    Invoke(typeof(MainForm), "ReadUpdateBytes", stream, 4));
            }
        }

        private static void UpdateSourceSyntaxIsRestricted()
        {
            Equal(true, Invoke(typeof(MainForm), "IsAdmittedUpdateSource",
                "https://example.invalid/package.zip"));
            foreach (string source in new[] {
                "http://example.invalid/package.zip",
                "https://user@example.invalid/package.zip",
                "https://example.invalid/package.zip?query=value",
                "https://example.invalid/package.zip#fragment",
                "/package.zip" })
            {
                Equal(false, Invoke(typeof(MainForm), "IsAdmittedUpdateSource", source));
            }
        }

        private static int Main(string[] args)
        {
            if (args.Length > 0 && args[0].StartsWith("--", StringComparison.Ordinal))
            {
                if (args.Length == 5 && args[0] == "--verify-native-results")
                    return NativeResultValidation.Verify(args[1], args[2], args[3], args[4]);
                if (args.Length != 1 || args[0] != "--list-native-cases")
                {
                    Console.Error.WriteLine("INVALID INVOCATION");
                    return 3;
                }
                Runner.ListNativeCases = true;
            }
            Run("Bridge language aliases", LanguageAliasesAreNormalized);
            Run("Bridge Latin Spanish priority", LatinSpanishPrecedesEnglish);
            Run("Bridge stable audio ordering", EqualPriorityRetainsInputOrder);
            Run("Bridge ambiguous audio", AmbiguousAudioPreservesAllTracks);
            Run("Bridge missing audio", MissingAudioUsesOptionalMap);
            Run("Bridge six-track ordering", SixTrackPriorityPreservesIdentity);
            Run("Installer manifest version", ManifestReturnsDeclaredVersion);
            Run("Installer duplicate version", DuplicateManifestVersionIsRejected);
            Run("Installer missing version", ManifestWithoutVersionIsRejected);
            Run("Installer noncanonical version key", NonCanonicalVersionKeyIsRejected);
            Run("Installer manifest size", OversizedManifestIsRejected);
            Run("Installer download exact limit", ExactDownloadLimitPreservesBytes);
            Run("Installer download excess", ExcessDownloadBytesAreRejected);
            Run("Installer source syntax", UpdateSourceSyntaxIsRestricted);
            RunAdditionalProductCases();
            PackageSelectionCharacterization.RunAll(Runner);
            RunSessionSequenceCases();
            RunSessionResponseCases();
            HarnessCharacterization.RunAll(Runner);
            RunPackageCases(args.Length == 1 ? args[0] : null);
            RunDeflateBoundaryCases(args.Length == 1 ? args[0] : null);
            RunAdmissionLimitCases(args.Length == 1 ? args[0] : null);
            RunPackageConsumptionCases(args.Length == 1 ? args[0] : null);
            return Runner.ExitCode;
        }
    }
}
