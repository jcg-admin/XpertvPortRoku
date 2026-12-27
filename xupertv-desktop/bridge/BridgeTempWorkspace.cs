using System.IO;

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
