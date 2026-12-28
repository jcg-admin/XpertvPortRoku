using System;
using System.IO;
using System.Threading;

namespace XuperTvBridge
{
    internal static class BridgeTempWorkspace
    {
        internal static string GetBridgeTempRoot()
        {
            string root = Path.Combine(Path.GetTempPath(), "XuperTvBridge");
            Directory.CreateDirectory(root);
            return root;
        }

        private static readonly string workspaceNamespace = Guid.NewGuid().ToString("N");
        private static long workspaceSequence;

        internal static string NextSessionWorkspacePath(string root)
        {
            long sequence = Interlocked.Increment(ref workspaceSequence);
            if (sequence <= 0) throw new InvalidOperationException("Workspace sequence exhausted");
            return Path.Combine(root, "session-" + workspaceNamespace + "-" + sequence.ToString("x16"));
        }
    }
}
