using System;

namespace XuperTvBridge
{
    public partial class BridgeForm
    {
        private void PresentStoppedServer()
        {
            lblStatus.Text = "Puente detenido";
            lblStatus.ForeColor = WarnGold;
            btnToggle.Text = "Abrir puerto local";
            btnToggle.BackColor = AccentBlue;
            SetStreamLabel("Transmisión activa: detenida");
            Log("Puente detenido.");
        }

        private void ToggleLocalPort()
        {
            if (running) StopServer();
            else StartServer();
        }

        private void RefreshPortStatus()
        {
            BridgePortState state = BridgePortStatus.Read(running, DefaultPort);
            string description;
            switch (state)
            {
                case BridgePortState.Owned: description = "abierto por Bridge"; break;
                case BridgePortState.Occupied: description = "otro listener local detectado"; break;
                case BridgePortState.Closed: description = "cerrado"; break;
                default: description = "estado no disponible"; break;
            }
            lblPortStatus.Text = "Puerto TCP local " + DefaultPort + ": " + description;
        }

        private void SetStreamLabel(string text)
        {
            SetStreamLabel(text, null);
        }

        private void SetStreamLabel(string text, Func<bool> current)
        {
            Action publish = () =>
            {
                if (current == null || current()) lblStream.Text = text;
            };
            if (InvokeRequired) BeginInvoke(publish);
            else publish();
        }

        private void PresentIdleAfterStop(long stoppedEpoch)
        {
            SetStreamLabel("Transmisión activa: en espera de conexión desde el Roku", () =>
            {
                lock (procLock)
                {
                    return running && sessionEpoch == stoppedEpoch && activeSid == null;
                }
            });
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
