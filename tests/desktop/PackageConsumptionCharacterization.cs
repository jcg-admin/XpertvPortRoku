using System;
using System.IO;
using System.Reflection;
using System.Runtime.Serialization;
using XuperTvInstaller;

namespace XpertvPortRoku.Tests
{
    internal static partial class DesktopCharacterization
    {
        private static object InvokeInstance(object target, string name, params object[] args)
        {
            MethodInfo method = target.GetType().GetMethod(name,
                BindingFlags.Instance | BindingFlags.NonPublic);
            if (method == null) throw new MissingMethodException(name);
            try { return method.Invoke(target, args); }
            catch (TargetInvocationException error)
            {
                if (error.InnerException == null) throw;
                System.Runtime.ExceptionServices.ExceptionDispatchInfo.Capture(error.InnerException).Throw();
                throw;
            }
        }

        private static void RunPackageConsumptionCases(string fixtures)
        {
            const string digest = "b4a82eef9259e5ab407d7e7d73c33e4ea08ee3fecb86cb4b066db11ebcc1d6fa";
            Runner.RunWithFixture("Installer native route validates downloaded consumption",
                () => CaseRunner.ReadFixture(fixtures, "stored", 227, digest), bytes =>
            {
                Type type = typeof(MainForm);
                var form = (MainForm)FormatterServices.GetUninitializedObject(type);
                var authorityType = type.GetNestedType("UpdateAuthority", BindingFlags.NonPublic);
                var authorityField = type.GetField("updateAuthority", BindingFlags.Instance | BindingFlags.NonPublic);
                var selectionField = type.GetField("packageSelection", BindingFlags.Instance | BindingFlags.NonPublic);
                string manifestUrl = (string)type.GetField("GitHubManifestUrl", BindingFlags.Static | BindingFlags.NonPublic).GetRawConstantValue();
                string[] packageUrls = (string[])type.GetField("GitHubZipUrls", BindingFlags.Static | BindingFlags.NonPublic).GetValue(null);
                object authority = Activator.CreateInstance(authorityType,
                    BindingFlags.Instance | BindingFlags.NonPublic, null,
                    new object[] { 12345, bytes.Length, digest, new string('a', 40), manifestUrl, packageUrls[0] }, null);
                string root = Path.Combine(Path.GetTempPath(), "xpr-consume-" + Guid.NewGuid().ToString("N"));
                Directory.CreateDirectory(root);
                var journal = new RetirementJournal(Path.Combine(root, "journal"), root, new WindowsRetirementIdentity());
                string path = Path.Combine(root, "owned.zip");
                try
                {
                    object selection = Activator.CreateInstance(selectionField.FieldType,
                        BindingFlags.Instance | BindingFlags.NonPublic, null, new object[] { journal }, null);
                    selectionField.SetValue(form, selection);
                    authorityField.SetValue(form, authority);
                    Equal(true, InvokeInstance(selection, "Publish", path, bytes, authority,
                        (Func<bool>)(() => true), (Action<string>)(_ => { })));
                    object[] arguments = { null };
                    byte[] result = (byte[])InvokeInstance(form, "GetPackageBytes", arguments);
                    Equal(Convert.ToBase64String(bytes), Convert.ToBase64String(result));
                    Equal("owned.zip", arguments[0]);
                    var replaced = (byte[])bytes.Clone();
                    replaced[0] ^= 1;
                    File.WriteAllBytes(path, replaced);
                    Reject<InvalidDataException>(() => InvokeInstance(form, "GetPackageBytes", new object[] { null }));
                    File.WriteAllBytes(path, bytes);
                    authorityField.SetValue(form, null);
                    Reject<InvalidDataException>(() => InvokeInstance(form, "GetPackageBytes", new object[] { null }));
                    authorityField.SetValue(form, authority);
                    File.Delete(path);
                    Reject<FileNotFoundException>(() => InvokeInstance(form, "GetPackageBytes", new object[] { null }));
                }
                finally { journal.Dispose(); Directory.Delete(root, true); }
            });
        }
    }
}
