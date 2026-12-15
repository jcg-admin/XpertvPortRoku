using System;
using System.IO;
using System.Reflection;
using XuperTvInstaller;

namespace XpertvPortRoku.Tests
{
    internal static partial class DesktopCharacterization
    {
        // Los ZIP sintéticos se recuperan de custodia, no de distribución.
        // No se ejecuta el analizador DEFLATE experimental ni el formulario.
        private static void RunPackageCases(string root)
        {
            RunPackageCase(root, "stored", 227,
                "b4a82eef9259e5ab407d7e7d73c33e4ea08ee3fecb86cb4b066db11ebcc1d6fa",
                12345, 227,
                "b4a82eef9259e5ab407d7e7d73c33e4ea08ee3fecb86cb4b066db11ebcc1d6fa",
                true, false);
            RunPackageCase(root, "deflated", 234,
                "6aada456774d6e761ef3f4ecee561ae4677454e8335efc6b09cd9ac9c94b2e2c",
                12345, 234,
                "6aada456774d6e761ef3f4ecee561ae4677454e8335efc6b09cd9ac9c94b2e2c",
                true, false);
            RunPackageCase(root, "multiple", 325,
                "7fb1db35a728c1658b9c459ce83223d7a11294da686598ca80e2e918597f903f",
                12345, 325,
                "7fb1db35a728c1658b9c459ce83223d7a11294da686598ca80e2e918597f903f",
                true, false);
            RunPackageCase(root, "compressed-manifest", 136,
                "48206098f84a937f1c5f2688c3e1ec6c1d983885028791daf41f29437d32a870",
                12345, 136,
                "48206098f84a937f1c5f2688c3e1ec6c1d983885028791daf41f29437d32a870",
                true, false);
            RunPackageCase(root, "no-manifest", 122,
                "bcf41e1ed55a56faecef8c7fd4f59d1e99ce41c5690aee21f2791c38f3d4772b",
                12345, 122,
                "bcf41e1ed55a56faecef8c7fd4f59d1e99ce41c5690aee21f2791c38f3d4772b",
                false, false);
            RunPackageCase(root, "wrong-version", 234,
                "6aada456774d6e761ef3f4ecee561ae4677454e8335efc6b09cd9ac9c94b2e2c",
                12346, 234,
                "6aada456774d6e761ef3f4ecee561ae4677454e8335efc6b09cd9ac9c94b2e2c",
                false, false);
            RunPackageCase(root, "ambiguous-version", 154,
                "a585a6a5a3e51e64f99ffbcb8037a79705969cc4694e0de263fc94247024b007",
                12345, 154,
                "a585a6a5a3e51e64f99ffbcb8037a79705969cc4694e0de263fc94247024b007",
                false, false);
            RunPackageCase(root, "identity-mismatch", 234,
                "6aada456774d6e761ef3f4ecee561ae4677454e8335efc6b09cd9ac9c94b2e2c",
                12345, 234,
                "0000000000000000000000000000000000000000000000000000000000000000",
                false, true);
            RunPackageCase(root, "identity-size", 234,
                "6aada456774d6e761ef3f4ecee561ae4677454e8335efc6b09cd9ac9c94b2e2c",
                12345, 235,
                "6aada456774d6e761ef3f4ecee561ae4677454e8335efc6b09cd9ac9c94b2e2c",
                false, true);
            RunPackageCase(root, "crc", 234,
                "d405c1b8b2423f7d7361f943c74f43e25f329ab8e19051d7cbba06e70c58d570",
                12345, 234,
                "d405c1b8b2423f7d7361f943c74f43e25f329ab8e19051d7cbba06e70c58d570",
                false, false);
            RunPackageCase(root, "trailing", 235,
                "605da08c556514a0a5f6082412b04a1da74afe908c75107e7e7a059c6d4b4f5d",
                12345, 235,
                "605da08c556514a0a5f6082412b04a1da74afe908c75107e7e7a059c6d4b4f5d",
                false, false);
            RunPackageCase(root, "concatenated", 236,
                "a64256d5ca0c4241e43c43db4761e1b1252c0aa92cf39e9bb992b40c2c7e96a0",
                12345, 236,
                "a64256d5ca0c4241e43c43db4761e1b1252c0aa92cf39e9bb992b40c2c7e96a0",
                false, false);
            RunPackageCase(root, "local-name", 234,
                "e8ae14a40d5590c0a2a0df0b40d4b1056146dfb6e662838ac716d3b5d45bfb9e",
                12345, 234,
                "e8ae14a40d5590c0a2a0df0b40d4b1056146dfb6e662838ac716d3b5d45bfb9e",
                false, false);
            RunPackageCase(root, "truncated-eob", 225,
                "0dcd6394096c91a7cd61e92667679e1b343ab4cce07fa2d33ca0ee30aabf8ac1",
                12345, 225,
                "0dcd6394096c91a7cd61e92667679e1b343ab4cce07fa2d33ca0ee30aabf8ac1",
                false, false);
            RunPackageCase(root, "duplicate", 334,
                "b0b85d1825873a8431f11ddb09ba7c147ad79214be6702275c3c46dcac33977c",
                12345, 334,
                "b0b85d1825873a8431f11ddb09ba7c147ad79214be6702275c3c46dcac33977c",
                false, false);
            RunPackageCase(root, "ratio-over", 339,
                "86e8d4de946d4cf126a73fa18730c258c403caeec1e39e8026de20b908592fb8",
                12345, 339,
                "86e8d4de946d4cf126a73fa18730c258c403caeec1e39e8026de20b908592fb8",
                false, false);
        }

        private static void RunProvisionalCases()
        {
            Run("Installer stale provisional is discarded", () => CheckProvisional(false));
            Run("Installer current provisional is retained", () => CheckProvisional(true));
            Run("Installer locked stale provisional remains rejected", () =>
            {
                string root = Path.Combine(Path.GetTempPath(), "xpr-locked-" + Guid.NewGuid().ToString("N"));
                Directory.CreateDirectory(root);
                string path = Path.Combine(root, "provisional.zip");
                var messages = new System.Collections.Generic.List<string>();
                try
                {
                    using (var handle = new FileStream(path, FileMode.CreateNew,
                        FileAccess.Write, FileShare.None))
                    {
                        Equal(false, Invoke(typeof(MainForm), "RevalidateProvisional", path,
                            (Func<bool>)(() => false), (Action<string>)messages.Add));
                        Equal(true, File.Exists(path));
                        Equal(1, messages.Count);
                        Equal(true, messages[0].Contains(path));
                    }
                }
                finally { Directory.Delete(root, true); }
            });
            Run("Installer missing provisional cleanup is idempotent", () =>
            {
                string path = Path.Combine(Path.GetTempPath(), "xpr-absent-" + Guid.NewGuid().ToString("N"));
                var messages = new System.Collections.Generic.List<string>();
                Invoke(typeof(MainForm), "DiscardProvisional", path, (Action<string>)messages.Add);
                Equal(0, messages.Count);
            });
        }

        private static void CheckProvisional(bool current)
        {
            string root = Path.Combine(Path.GetTempPath(), "xpr-provisional-" + Guid.NewGuid().ToString("N"));
            Directory.CreateDirectory(root);
            try
            {
                string provisional = Path.Combine(root, "provisional.zip");
                string previous = Path.Combine(root, "previous.zip");
                File.WriteAllBytes(provisional, new byte[] { 1 });
                File.WriteAllBytes(previous, new byte[] { 2 });
                var messages = new System.Collections.Generic.List<string>();
                int checks = 0;
                Func<bool> isCurrent = () => { checks++; return current; };
                Equal(current, Invoke(typeof(MainForm), "RevalidateProvisional",
                    provisional, isCurrent, (Action<string>)messages.Add));
                Equal(1, checks);
                Equal(current, File.Exists(provisional));
                Equal(true, File.Exists(previous));
                Equal((byte)2, File.ReadAllBytes(previous)[0]);
                Equal(0, messages.Count);
            }
            finally { Directory.Delete(root, true); }
        }

        private static void RunPackageCase(string root, string name,
            int size, string digest, int version, int authorizedSize,
            string authorizedDigest, bool expected, bool identityOnly)
        {
            Runner.RunWithFixture("Installer ZIP " + name,
                () => CaseRunner.ReadFixture(root, name, size, digest), bytes =>
            {
                Type owner = typeof(MainForm);
                Type authorityType = owner.GetNestedType("UpdateAuthority",
                    BindingFlags.NonPublic);
                if (authorityType == null)
                    throw new InvalidOperationException("Missing authority type");
                object authority = Activator.CreateInstance(authorityType,
                    BindingFlags.Instance | BindingFlags.NonPublic |
                    BindingFlags.Public, null,
                    new object[] { version, authorizedSize, authorizedDigest,
                        "synthetic", "", "" }, null);
                Action verify = () => Invoke(owner, "VerifyUpdateIdentity",
                    bytes, authority);
                if (identityOnly)
                {
                    // El rechazo debe proceder de identidad, no del ZIP.
                    Reject<InvalidDataException>(verify);
                    return;
                }
                verify();
                FieldInfo field = owner.GetField("UpdateLimits",
                    BindingFlags.NonPublic | BindingFlags.Static);
                if (field == null)
                    throw new MissingFieldException(owner.FullName, "UpdateLimits");
                object limits = field.GetValue(null);
                Action validate = () => Invoke(owner, "ValidateUpdatePackage",
                    bytes, version, limits);
                if (expected) validate();
                else Reject<InvalidDataException>(validate);
            });
        }

    }
}
