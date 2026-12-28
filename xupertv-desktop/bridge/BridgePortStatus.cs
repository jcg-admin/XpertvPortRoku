using System;
using System.Net;
using System.Net.NetworkInformation;

namespace XuperTvBridge
{
    internal enum BridgePortState { Closed, Owned, Occupied, Unknown }

    internal static class BridgePortStatus
    {
        internal static BridgePortState Read(bool ownsListener, int port)
        {
            return Read(ownsListener, port, () => IPGlobalProperties.GetIPGlobalProperties().GetActiveTcpListeners());
        }

        internal static BridgePortState Read(bool ownsListener, int port, Func<IPEndPoint[]> getListeners)
        {
            if (ownsListener) return BridgePortState.Owned;
            try
            {
                foreach (IPEndPoint endpoint in getListeners())
                    if (endpoint.Port == port) return BridgePortState.Occupied;
                return BridgePortState.Closed;
            }
            catch (NetworkInformationException) { return BridgePortState.Unknown; }
            catch (PlatformNotSupportedException) { return BridgePortState.Unknown; }
            catch (UnauthorizedAccessException) { return BridgePortState.Unknown; }
        }
    }
}
