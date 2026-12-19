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

        private static void RunDeflateBoundaryCases(string root)
        {
            RunPackageCase(root, "raw-stored-final", 254,
                "b6b1ec266e55d197239004690104a1fd963565bd9125643a49d3e883215082fc",
                12345, 254,
                "b6b1ec266e55d197239004690104a1fd963565bd9125643a49d3e883215082fc",
                true, false);
            RunPackageCase(root, "raw-fixed-final", 265,
                "5113903634ead1be2493d0f0bf78358be661a0ea8b471c212e4ce11a908cf3e0",
                12345, 265,
                "5113903634ead1be2493d0f0bf78358be661a0ea8b471c212e4ce11a908cf3e0",
                true, false);
            RunPackageCase(root, "raw-dynamic-final", 2499,
                "8dab6dba8bf78922f06616173f572db70b5caf1b90e265b21da8b9468f368377",
                12345, 2499,
                "8dab6dba8bf78922f06616173f572db70b5caf1b90e265b21da8b9468f368377",
                true, false);
            RunPackageCase(root, "raw-mixed-blocks", 273,
                "134ca17241f88415f84050cbb59c065d722457b845fde92f31e30d4b86145370",
                12345, 273,
                "134ca17241f88415f84050cbb59c065d722457b845fde92f31e30d4b86145370",
                true, false);
            RunPackageCase(root, "raw-empty-padding", 248,
                "35a526af73a85513e7474e6c8c08639a5e5e8150377c2061a02fe05d65994f6b",
                12345, 248,
                "35a526af73a85513e7474e6c8c08639a5e5e8150377c2061a02fe05d65994f6b",
                true, false);
            RunPackageCase(root, "raw-stored-padding", 254,
                "3342bd637aa057d65b48c10e826485a37ffadc96de3c479b8d442592f513f118",
                12345, 254,
                "3342bd637aa057d65b48c10e826485a37ffadc96de3c479b8d442592f513f118",
                true, false);
            RunPackageCase(root, "raw-empty-stored", 251,
                "d7a2c93b828b2e39ba68fb9f4f2e6fbe36def500e22334e8308d1f71a81801a8",
                12345, 251,
                "d7a2c93b828b2e39ba68fb9f4f2e6fbe36def500e22334e8308d1f71a81801a8",
                true, false);
            RunPackageCase(root, "raw-stored-incomplete", 253,
                "ae8df5c7cb0135585b54d2ae8f20175accad20c22c612a16863fd469e1502621",
                12345, 253,
                "ae8df5c7cb0135585b54d2ae8f20175accad20c22c612a16863fd469e1502621",
                false, false);
            RunPackageCase(root, "raw-stored-complement", 254,
                "f4fd8ea35829e5fd5191f8d8d6bc3c6137c954bb49170c8de632b645252c8fa7",
                12345, 254,
                "f4fd8ea35829e5fd5191f8d8d6bc3c6137c954bb49170c8de632b645252c8fa7",
                false, false);
            RunPackageCase(root, "raw-nonfinal", 254,
                "7d0b199c9f6132536ffb5fa254567ceea3276e1bc14cf21a254a985c08ffa57b",
                12345, 254,
                "7d0b199c9f6132536ffb5fa254567ceea3276e1bc14cf21a254a985c08ffa57b",
                false, false);
            RunPackageCase(root, "raw-reserved-block", 247,
                "a92994d75c6c08f57dfa19b31c5a88fa20a6453f4f0b6fcbc5a2ca51f21a7ed2",
                12345, 247,
                "a92994d75c6c08f57dfa19b31c5a88fa20a6453f4f0b6fcbc5a2ca51f21a7ed2",
                false, false);
            RunPackageCase(root, "raw-fixed-truncated", 264,
                "d036be1038e165ce42910fe59d4de741d1bb682862e58847fd23e06ae2339eca",
                12345, 264,
                "d036be1038e165ce42910fe59d4de741d1bb682862e58847fd23e06ae2339eca",
                false, false);
            RunPackageCase(root, "raw-dynamic-truncated", 2498,
                "f059d1b4bfcc60062b03e2d427cfab6b8c4608aa18c31c8cca81eb3540581b26",
                12345, 2498,
                "f059d1b4bfcc60062b03e2d427cfab6b8c4608aa18c31c8cca81eb3540581b26",
                false, false);
            RunPackageCase(root, "raw-dynamic-trailing", 2500,
                "68bbc77ff4b8cbb0acb36de1ebba1cfe1d844accc6404093f572f3006b37792f",
                12345, 2500,
                "68bbc77ff4b8cbb0acb36de1ebba1cfe1d844accc6404093f572f3006b37792f",
                false, false);
            RunPackageCase(root, "raw-empty-concatenated", 250,
                "591895640dc3e832a76e7c53d94720339bc29badc7a594bfc1d005be8fcc161d",
                12345, 250,
                "591895640dc3e832a76e7c53d94720339bc29badc7a594bfc1d005be8fcc161d",
                false, false);
            RunPackageCase(root, "raw-size-understated", 265,
                "1bfe3618ac7de48a6c63409b168f4bd1cb35e8c31646d0ebaa929500f67c53ac",
                12345, 265,
                "1bfe3618ac7de48a6c63409b168f4bd1cb35e8c31646d0ebaa929500f67c53ac",
                false, false);
            RunPackageCase(root, "raw-size-overstated", 265,
                "d203db3b1725dc493594bcb5a66fbf5e93dda3d09bdc16c6c66a490fec85f66a",
                12345, 265,
                "d203db3b1725dc493594bcb5a66fbf5e93dda3d09bdc16c6c66a490fec85f66a",
                false, false);
            RunPackageCase(root, "raw-empty-without-eob", 247,
                "5d3322dfacd3ea3527007fcb5a6a912e4558a7a562d4b8474500431ca8be1778",
                12345, 247,
                "5d3322dfacd3ea3527007fcb5a6a912e4558a7a562d4b8474500431ca8be1778",
                false, false);
            RunPackageCase(root, "raw-distance-without-history", 249,
                "7b286f024f1f2b71d600d6daf024c6ca83da2cd5a927a38d9f3857a90fe6e2f5",
                12345, 249,
                "7b286f024f1f2b71d600d6daf024c6ca83da2cd5a927a38d9f3857a90fe6e2f5",
                false, false);
        }

        private static void RunAdmissionLimitCases(string root)
        {
            Run("Installer deflate bounded empty blocks", () =>
            {
                // Diez bits por bloque fijo vacío (BTYPE=01, EOB=0000000).
                // El escaneo no genera salida ni requiere una tabla por bloque.
                const int blocks = 6000000;
                byte[] raw = new byte[(blocks * 10 + 7) / 8];
                for (int index = 0; index < blocks; index++)
                {
                    int bit = index * 10 + 1;
                    raw[bit / 8] |= (byte)(1 << (bit % 8));
                }
                int finalBit = (blocks - 1) * 10;
                raw[finalBit / 8] |= (byte)(1 << (finalBit % 8));
                Type boundary = typeof(MainForm).GetNestedType("DeflateBoundary", BindingFlags.NonPublic);
                if (boundary == null) throw new MissingMemberException("DeflateBoundary");
                Invoke(boundary, "Verify", raw, 0, raw.Length, 0);
            });
            string[] names = { "exact bounds", "archive excess", "expanded excess",
                "entry excess", "member excess", "manifest excess" };
            int[][] values = {
                new[] { 254, 37, 2, 34, 1, 34 },
                new[] { 253, 37, 2, 34, 1, 34 },
                new[] { 254, 36, 2, 34, 1, 34 },
                new[] { 254, 37, 1, 34, 1, 34 },
                new[] { 254, 37, 2, 33, 1, 34 },
                new[] { 254, 37, 2, 34, 1, 33 }
            };
            const string digest = "b6b1ec266e55d197239004690104a1fd963565bd9125643a49d3e883215082fc";
            for (int index = 0; index < names.Length; index++)
            {
                int selected = index;
                Runner.RunWithFixture("Installer admission " + names[selected],
                    () => CaseRunner.ReadFixture(root, "raw-stored-final", 254, digest), bytes =>
                {
                    Type limitType = typeof(MainForm).GetNestedType("AdmissionLimits", BindingFlags.NonPublic);
                    object[] arguments = Array.ConvertAll(values[selected], value => (object)value);
                    object limits = Activator.CreateInstance(limitType,
                        BindingFlags.Instance | BindingFlags.NonPublic, null, arguments, null);
                    Action validate = () => Invoke(typeof(MainForm), "ValidateUpdatePackage",
                        bytes, 12345, limits);
                    if (selected == 0) validate();
                    else Reject<InvalidDataException>(validate);
                });
            }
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
