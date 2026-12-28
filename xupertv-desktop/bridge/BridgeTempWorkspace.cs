using System;
using System.IO;
using System.Threading;

namespace XuperTvBridge
{
    public partial class BridgeForm
    {
        private static string GetBridgeTempRoot()
        {
            string root = Path.Combine(Path.GetTempPath(), "XuperTvBridge");
            Directory.CreateDirectory(root);
            return root;
        }

        private static readonly string workspaceNamespace = Guid.NewGuid().ToString("N");
        private static long workspaceSequence;

        private static string NextSessionWorkspaceName()
        {
            long sequence = Interlocked.Increment(ref workspaceSequence);
            if (sequence <= 0) throw new InvalidOperationException("Workspace sequence exhausted");
            return "session-" + workspaceNamespace + "-" + sequence.ToString("x16");
        }

        private static void CleanupOldTempDirs()
        {
            try
            {
                string root = GetBridgeTempRoot();
                foreach (string d in Directory.GetDirectories(root))
                {
                    try { Directory.Delete(d, true); } catch { }
                }
            }
            catch { }
        }
    }
}
