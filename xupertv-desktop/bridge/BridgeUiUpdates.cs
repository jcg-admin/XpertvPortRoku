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
            DispatchPresentation(() =>
            {
                if (current == null || current()) lblStream.Text = text;
            });
        }

        private void DispatchPresentation(Action update)
        {
            if (IsDisposed || Disposing) return;
            Action publish = () =>
            {
                if (!IsDisposed && !Disposing) update();
            };
            if (InvokeRequired)
            {
                try { BeginInvoke(publish); }
                catch (InvalidOperationException)
                {
                    // La ventana puede perder su handle durante el despacho.
                    if (!IsDisposed && !Disposing) throw;
                }
            }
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
            DispatchPresentation(() => AppendLog(line));
        }

        private void AppendLog(string line)
        {
            if (txtLog.TextLength > 0) txtLog.AppendText("\r\n");
            txtLog.AppendText(line);
        }
    }
}
