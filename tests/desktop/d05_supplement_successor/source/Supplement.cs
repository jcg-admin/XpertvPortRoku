using System;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Security.AccessControl;
using System.Security.Principal;
using System.Threading;
using System.Threading.Tasks;
using XuperTvInstaller;

internal static class Supplement
{
    [System.Runtime.InteropServices.DllImport("kernel32.dll", EntryPoint = "CreateFileW",
        CharSet = System.Runtime.InteropServices.CharSet.Unicode, SetLastError = true)]
    private static extern Microsoft.Win32.SafeHandles.SafeFileHandle ProbeOpen(
        string path, uint access, uint share, IntPtr security, uint disposition, uint flags, IntPtr template);
    private static readonly byte[] Bytes = { 14, 25, 36 };
    private static void Require(bool ok, string name)
    {
        if (!ok) throw new InvalidOperationException(name);
    }
    private static void Note(string value) { Console.WriteLine(value); }
    private static void NoRawPath(string value) { }
    private static void Observe(object fields)
    {
        Console.WriteLine("OBS " + new System.Web.Script.Serialization.JavaScriptSerializer().Serialize(fields));
    }
    private static string HashFile(string path)
    {
        using (var sha = System.Security.Cryptography.SHA256.Create())
        using (var input = File.OpenRead(path))
            return BitConverter.ToString(sha.ComputeHash(input)).Replace("-", "").ToLowerInvariant();
    }
    private static int Pending(string root)
    {
        return Directory.GetFiles(Path.Combine(root, "journal"), "*.retire").Length;
    }

    private static void CheckRoot(string path)
    {
        var root = new DirectoryInfo(Path.GetFullPath(path));
        var drive = new DriveInfo(root.Root.FullName);
        Require(drive.DriveType == DriveType.Fixed && drive.DriveFormat == "NTFS", "Local fixed NTFS required");
        for (var p = root; p != null; p = p.Parent)
            Require(p.Exists && (p.Attributes & FileAttributes.ReparsePoint) == 0, "Ordinary directory required");
    }

    private static PackageSelection<object> Open(string root)
    {
        return new PackageSelection<object>(
            new RetirementJournal(Path.Combine(root, "journal"), root, new WindowsRetirementIdentity()));
    }
    private static string Identity(string path)
    {
        using (var s = new FileStream(path, FileMode.Open, FileAccess.Read, FileShare.Read))
            return new WindowsRetirementIdentity().Capture(path, s);
    }

    private static int ExactExplicitRuleCount(FileSystemSecurity security, FileSystemAccessRule introduced, bool sameMask = true)
    {
        return security.GetAccessRules(true, false, typeof(SecurityIdentifier))
            .Cast<FileSystemAccessRule>().Count(rule =>
                rule.IdentityReference.Equals(introduced.IdentityReference) &&
                (!sameMask || rule.FileSystemRights == introduced.FileSystemRights) &&
                rule.AccessControlType == introduced.AccessControlType &&
                rule.InheritanceFlags == introduced.InheritanceFlags &&
                rule.PropagationFlags == introduced.PropagationFlags);
    }

    private static byte[] AclBytes(RawAcl acl)
    {
        if (acl == null) return null;
        var bytes = new byte[acl.BinaryLength];
        acl.GetBinaryForm(bytes, 0);
        return bytes;
    }

    private static string Fingerprint(byte[] salt, byte[] bytes)
    {
        if (bytes == null) return null;
        using (var sha = System.Security.Cryptography.SHA256.Create())
            return BitConverter.ToString(sha.ComputeHash(salt.Concat(bytes).ToArray())).Replace("-", "").ToLowerInvariant();
    }

    private static bool VerifyRestoredDacl(string target, FileSystemSecurity saved,
        FileSystemSecurity restored, FileSystemAccessRule introduced, byte[] salt)
    {
        var baseline = new RawSecurityDescriptor(saved.GetSecurityDescriptorBinaryForm(), 0);
        var actual = new RawSecurityDescriptor(restored.GetSecurityDescriptorBinaryForm(), 0);
        var mask = ControlFlags.DiscretionaryAclPresent | ControlFlags.DiscretionaryAclDefaulted |
            ControlFlags.DiscretionaryAclProtected | ControlFlags.DiscretionaryAclAutoInherited |
            ControlFlags.DiscretionaryAclAutoInheritRequired;
        byte[] before = AclBytes(baseline.DiscretionaryAcl), after = AclBytes(actual.DiscretionaryAcl);
        bool aclEqual = before != null && after != null && before.SequenceEqual(after);
        bool flagsEqual = (baseline.ControlFlags & mask) == (actual.ControlFlags & mask);
        bool sameSddl = saved.GetSecurityDescriptorSddlForm(AccessControlSections.Access) ==
            restored.GetSecurityDescriptorSddlForm(AccessControlSections.Access);
        int remaining = ExactExplicitRuleCount(restored, introduced);
        bool verified = aclEqual && flagsEqual && remaining == 0;
        Observe(new { @case = "acl_denial", stage = "acl_restore_check", target = target,
            verified = verified, raw_ordered_dacl_equal = aclEqual, dacl_flags_equal = flagsEqual,
            sddl_equal = sameSddl, introduced_explicit_rule_count = remaining,
            baseline_dacl_count = baseline.DiscretionaryAcl == null ? -1 : baseline.DiscretionaryAcl.Count,
            restored_dacl_count = actual.DiscretionaryAcl == null ? -1 : actual.DiscretionaryAcl.Count,
            baseline_dacl_fingerprint = Fingerprint(salt, before),
            restored_dacl_fingerprint = Fingerprint(salt, after) });
        return verified;
    }

    private static void Denial(string root, SecurityIdentifier sid)
    {
        string path = Path.Combine(root, "owned.bin");
        string sentinel = Path.Combine(root, "sentinel.bin");
        File.WriteAllText(sentinel, "foreign");
        using (var first = Open(root))
            Require(first.Publish(path, Bytes, new object(), () => true, NoRawPath), "Publish fixture");
        string identity = Identity(path);
        string originalHash = HashFile(path);
        string sentinelHash = HashFile(sentinel);
        bool fileAclRestored = false, directoryAclRestored = false;
        FileSecurity savedFile = File.GetAccessControl(path, AccessControlSections.Access);
        DirectorySecurity savedParent = Directory.GetAccessControl(root, AccessControlSections.Access);
        var fileRule = new FileSystemAccessRule(sid, FileSystemRights.Delete, AccessControlType.Deny);
        var directoryRule = new FileSystemAccessRule(sid, FileSystemRights.DeleteSubdirectoriesAndFiles, AccessControlType.Deny);
        byte[] salt = Guid.NewGuid().ToByteArray();
        bool fileAttempted = false, directoryAttempted = false;
        Require(ExactExplicitRuleCount(savedFile, fileRule, false) == 0 &&
            ExactExplicitRuleCount(savedParent, directoryRule, false) == 0, "Fixture has pre-existing denial");
        try
        {
            FileSecurity denyFile = File.GetAccessControl(path, AccessControlSections.Access);
            denyFile.AddAccessRule(fileRule);
            fileAttempted = true;
            File.SetAccessControl(path, denyFile);
            DirectorySecurity denyParent = Directory.GetAccessControl(root, AccessControlSections.Access);
            denyParent.AddAccessRule(directoryRule);
            directoryAttempted = true;
            Directory.SetAccessControl(root, denyParent);
            Require(ExactExplicitRuleCount(File.GetAccessControl(path, AccessControlSections.Access), fileRule) == 1 &&
                ExactExplicitRuleCount(Directory.GetAccessControl(root, AccessControlSections.Access), directoryRule) == 1,
                "Fixture denial rules are not exact");
            int nativeError;
            using (var handle = ProbeOpen(path, 0x10080, 1, IntPtr.Zero, 3, 0x00200000, IntPtr.Zero))
                nativeError = handle.IsInvalid ? System.Runtime.InteropServices.Marshal.GetLastWin32Error() : 0;
            Require(nativeError == 5, "Expected native access denial (5), not sharing (32)");
            using (var reopened = Open(root))
            {
                string diagnostic = null;
                reopened.RetryRetirements(x => { diagnostic = x; });
                Require(reopened.PendingRetirements.Length == 1 &&
                    diagnostic != null && diagnostic.Contains(path), "Pending with exact path");
                Require(Identity(path) == identity && HashFile(path) == originalHash, "Owned fixture unchanged while denied");
                Observe(new { @case = "acl_denial", stage = "denied_reopen",
                    win32_code = nativeError, pending_entries = reopened.PendingRetirements.Length,
                    journal_entries = Pending(root), diagnostic_basename = Path.GetFileName(path),
                    identity_preserved = true, owned_sha256_before = originalHash,
                    owned_sha256_while_denied = HashFile(path) });
            }
        }
        finally
        {
            try
            {
                if (fileAttempted && File.Exists(path))
                {
                    FileSecurity restored = File.GetAccessControl(path, AccessControlSections.Access);
                    if (ExactExplicitRuleCount(restored, fileRule) == 1)
                    {
                        restored.RemoveAccessRuleSpecific(fileRule);
                        File.SetAccessControl(path, restored);
                    }
                    fileAclRestored = VerifyRestoredDacl("owned_file", savedFile,
                        File.GetAccessControl(path, AccessControlSections.Access), fileRule, salt);
                    Require(fileAclRestored, "File ACL restoration");
                }
            }
            finally
            {
                if (directoryAttempted)
                {
                    DirectorySecurity restored = Directory.GetAccessControl(root, AccessControlSections.Access);
                    if (ExactExplicitRuleCount(restored, directoryRule) == 1)
                    {
                        restored.RemoveAccessRuleSpecific(directoryRule);
                        Directory.SetAccessControl(root, restored);
                    }
                    directoryAclRestored = VerifyRestoredDacl("fixture_directory", savedParent,
                        Directory.GetAccessControl(root, AccessControlSections.Access), directoryRule, salt);
                    Require(directoryAclRestored, "Fixture directory ACL restoration");
                }
            }
        }
        using (var final = Open(root))
        {
            final.RetryRetirements(NoRawPath);
            Require(!File.Exists(path) && final.PendingRetirements.Length == 0, "Retire owned file after ACL restoration");
            final.RetryRetirements(_ => { throw new InvalidOperationException("Expected silent second retry"); });
            Require(HashFile(sentinel) == sentinelHash, "Preserve sentinel");
            Observe(new { @case = "acl_denial", stage = "restored_recovery",
                file_acl_restored = fileAclRestored, directory_acl_restored = directoryAclRestored,
                owned_file_retired = !File.Exists(path), pending_after_retry = final.PendingRetirements.Length,
                journal_entries_after_retry = Pending(root), second_retry_silent = true,
                sentinel_sha256 = HashFile(sentinel), sentinel_unchanged = true });
        }
        Require(File.ReadAllText(sentinel) == "foreign", "Preserve sentinel");
    }

    private static int Child(string nonce)
    {
        // El hijo sólo opera dentro del directorio de trabajo creado por el padre.
        string root = Environment.CurrentDirectory;
        CheckRoot(root);
        Require(System.Text.RegularExpressions.Regex.IsMatch(nonce, "^[0-9a-f]{32}$") &&
            String.Equals(Path.GetDirectoryName(root), Path.GetFullPath(Path.GetTempPath()).TrimEnd(Path.DirectorySeparatorChar), StringComparison.OrdinalIgnoreCase) &&
            Path.GetFileName(root) == "xpr-d05-" + nonce &&
            Console.ReadLine() == nonce &&
            File.ReadAllText(Path.Combine(root, "fixture.token")) == nonce, "Invalid fixture handshake");
        using (var owner = Open(root))
        {
            int check = 0;
            owner.Publish(Path.Combine(root, "owned.bin"), Bytes, new object(), () =>
            {
                if (++check == 1) return true;
                Console.WriteLine("FLUSHED " + nonce);
                Console.Out.Flush();
                Thread.Sleep(30000);
                return false;
            }, Note);
        }
        return 2; // Fin normal no acredita corte.
    }

    private static void Abrupt(bool replacement)
    {
        string nonce = Guid.NewGuid().ToString("N");
        string root = Path.Combine(Path.GetTempPath(), "xpr-d05-" + nonce);
        Directory.CreateDirectory(root);
        CheckRoot(root);
        try
        {
            string owned = Path.Combine(root, "owned.bin");
            File.WriteAllText(Path.Combine(root, "fixture.token"), nonce);
            string sentinelPath = Path.Combine(root, "sentinel.bin");
            File.WriteAllText(sentinelPath, "foreign");
            string sentinelHash = HashFile(sentinelPath);
            string checkpointHash = null;
            string variant = replacement ? "equal_byte_successor" : "original_owned";
            int childExit = 0;
            var start = new ProcessStartInfo(System.Reflection.Assembly.GetExecutingAssembly().Location, "--fixture-child " + nonce);
            start.WorkingDirectory = root;
            start.UseShellExecute = false;
            start.RedirectStandardInput = true;
            start.RedirectStandardOutput = true;
            using (Process child = Process.Start(start))
            {
                try
                {
                child.StandardInput.WriteLine(nonce);
                child.StandardInput.Close();
                Task<string> line = child.StandardOutput.ReadLineAsync();
                Require(line.Wait(10000) && line.Result == "FLUSHED " + nonce && !child.HasExited, "Fixture child did not reach checkpoint");
                Require(File.ReadAllBytes(owned).SequenceEqual(Bytes) &&
                    Directory.GetFiles(Path.Combine(root, "journal"), "*.retire").Length == 1, "Real journal and bytes at checkpoint");
                checkpointHash = HashFile(owned);
                Observe(new { @case = "abrupt_child_reopen", stage = "checkpoint", variant = variant,
                    flushed_marker = "FLUSHED", marker_matches_expected_child = true,
                    child_alive_at_checkpoint = true, owned_sha256 = checkpointHash,
                    journal_entries = Pending(root) });
                child.Kill(); // El objeto Process sólo corresponde al hijo de este fixture.
                Require(child.WaitForExit(10000) && child.ExitCode != 0 && child.ExitCode != 1 && child.ExitCode != 2, "Child must stop without graceful dispose");
                childExit = child.ExitCode;
                Observe(new { @case = "abrupt_child_reopen", stage = "terminated", variant = variant,
                    child_exited = child.HasExited, child_exit_code = childExit, graceful_child_exit_code = 2 });
                }
                finally
                {
                    // En fallo de preflight tampoco debe quedar el hijo en ejecución.
                    if (!child.HasExited)
                    {
                        child.Kill();
                        Require(child.WaitForExit(10000), "Fixture child did not stop");
                    }
                }
            }
            string successor = null;
            if (replacement)
            {
                string before = Identity(owned);
                string incoming = Path.Combine(root, "incoming.bin");
                File.WriteAllBytes(incoming, Bytes);
                File.Replace(incoming, owned, null);
                successor = Identity(owned);
                Require(successor != before, "Replacement must have a different actual identity");
            }
            using (var reopened = Open(root))
            {
                reopened.RetryRetirements(NoRawPath);
                Require(reopened.PendingRetirements.Length == 0 &&
                    Directory.GetFiles(Path.Combine(root, "journal"), "*.retire").Length == 0, "Journal consumed after real process exit");
            }
            Require(replacement ? File.ReadAllBytes(owned).SequenceEqual(Bytes) && Identity(owned) == successor :
                !File.Exists(owned), "Expected recovery result");
            Require(HashFile(sentinelPath) == sentinelHash, "Preserve sentinel");
            Observe(new { @case = "abrupt_child_reopen", stage = "fresh_journal_recovery", variant = variant,
                child_exit_code = childExit, lease_reacquired = true, journal_entries_after_retry = Pending(root),
                original_removed_without_replacement = !replacement && !File.Exists(owned),
                successor_identity_distinct = replacement && successor != null,
                successor_identity_preserved = replacement && Identity(owned) == successor,
                successor_sha256 = replacement ? HashFile(owned) : null, owned_sha256_at_checkpoint = checkpointHash,
                sentinel_sha256 = HashFile(sentinelPath), sentinel_unchanged = true });
        }
        finally { Directory.Delete(root, true); }
        Observe(new { @case = "abrupt_child_reopen", stage = "cleanup",
            variant = replacement ? "equal_byte_successor" : "original_owned", fixture_root_removed = !Directory.Exists(root) });
    }

    private static int Main(string[] args)
    {
        try
        {
            Require(Environment.OSVersion.Platform == PlatformID.Win32NT, "Windows only");
            CheckRoot(Path.GetTempPath());
            using (var user = WindowsIdentity.GetCurrent())
            {
                Require(!new WindowsPrincipal(user).IsInRole(WindowsBuiltInRole.Administrator), "Run as ordinary user");
                if (args.Length == 2 && args[0] == "--fixture-child") return Child(args[1]);
                Require(args.Length == 2 && args[0] == "--approved-d05-fixtures" &&
                    (args[1] == "acl_denial" || args[1] == "abrupt_child_reopen"), "Explicit fixture case required");
                object registered = Microsoft.Win32.Registry.GetValue(
                    @"HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\NET Framework Setup\NDP\v4\Full", "Release", null);
                Require(registered is int && (int)registered >= 528040, "Expected .NET Framework 4.8 or later");
                Observe(new { stage = "environment", filesystem = "NTFS", net48_release = (int)registered,
                    scoped_fixture_only = true, campaign_0007_started = false });
                if (args[1] == "acl_denial")
                {
                    string root = Path.Combine(Path.GetTempPath(), "xpr-d05-acl-" + Guid.NewGuid().ToString("N"));
                    Directory.CreateDirectory(root);
                    CheckRoot(root);
                    try { Denial(root, user.User); }
                    finally { Directory.Delete(root, true); }
                    Observe(new { @case = "acl_denial", stage = "cleanup", fixture_root_removed = !Directory.Exists(root) });
                    Note("PASS ACL denial and recovery");
                }
                else
                {
                    Abrupt(false);
                    Abrupt(true);
                    Note("PASS abrupt fixture interruption and recovery");
                }
            }
            return 0;
        }
        catch (Exception error) { Console.Error.WriteLine(error); return 1; }
    }
}
