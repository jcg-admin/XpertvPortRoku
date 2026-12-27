using System;

namespace XuperTvBridge
{
    public partial class BridgeForm
    {
        private void SetStreamLabel(string text)
        {
            if (InvokeRequired) { BeginInvoke(new Action(() => lblStream.Text = text)); return; }
            lblStream.Text = text;
        }

        private void Log(string msg)
        {
            string line = string.Format("[{0:HH:mm:ss}] {1}", DateTime.Now, msg);
            if (InvokeRequired)
            {
                BeginInvoke(new Action(() => AppendLog(line)));
            }
            else
            {
                AppendLog(line);
            }
        }

        private void AppendLog(string line)
        {
            if (txtLog.TextLength > 0) txtLog.AppendText("\r\n");
            txtLog.AppendText(line);
        }
    }
}
