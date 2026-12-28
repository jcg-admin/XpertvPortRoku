using System;

internal sealed partial class Replay
{
    private enum OperationalStatus { Up, Down }
    private enum NetworkInterfaceType { Ethernet, Loopback }
    private enum AddressFamily { InterNetwork, InterNetworkV6 }

    private sealed class Address
    {
        public AddressFamily AddressFamily;
        public string Text;
        public override string ToString() { return Text; }
    }

    private sealed class UnicastIPAddressInformation
    {
        public Address Address;
    }

    private sealed class NetworkInterface
    {
        public static NetworkInterface[] Interfaces;
        public static bool Unavailable;
        public OperationalStatus OperationalStatus;
        public NetworkInterfaceType NetworkInterfaceType;
        public string Description;
        public UnicastIPAddressInformation[] UnicastAddresses;
        public NetworkInterface GetIPProperties() { return this; }
        public static NetworkInterface[] GetAllNetworkInterfaces()
        {
            if (Unavailable) throw new InvalidOperationException("synthetic inventory failure");
            return Interfaces;
        }
    }

    private static NetworkInterface Interface(string description, string address,
        OperationalStatus state = OperationalStatus.Up, NetworkInterfaceType type = NetworkInterfaceType.Ethernet,
        AddressFamily family = AddressFamily.InterNetwork)
    {
        return new NetworkInterface
        {
            Description = description, OperationalStatus = state, NetworkInterfaceType = type,
            UnicastAddresses = new[] { new UnicastIPAddressInformation
                { Address = new Address { AddressFamily = family, Text = address } } }
        };
    }

    private static void Check(string expected, string label)
    {
        if (DetectLanIp() != expected) throw new InvalidOperationException(label);
        Console.WriteLine("PASS " + label);
    }

    private static int Main()
    {
        NetworkInterface.Interfaces = new[] {
            Interface("down", "10.1.1.1", OperationalStatus.Down),
            Interface("loopback", "10.1.1.2", type: NetworkInterfaceType.Loopback),
            Interface("vIrTuAl", "10.1.1.3"),
            Interface("ipv6", "fd00::1", family: AddressFamily.InterNetworkV6),
            Interface("public fixture", "203.0.113.12"),
            Interface("first eligible", "192.168.1.9"),
            Interface("second eligible", "10.1.1.9")
        };
        Check("192.168.1.9", "First eligible IPv4 address wins after filtering");
        NetworkInterface.Interfaces = new NetworkInterface[0];
        Check("127.0.0.1", "Empty interface inventory retains loopback fallback");
        NetworkInterface.Unavailable = true;
        Check("127.0.0.1", "Unavailable interface inventory retains loopback fallback");
        return 0;
    }
}
