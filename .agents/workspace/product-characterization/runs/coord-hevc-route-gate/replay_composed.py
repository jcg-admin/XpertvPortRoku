"""Une decisión VOD y registro productivo; sólo sustituye el borde SceneGraph."""
from pathlib import Path
import re
import subprocess
import sys

repo = Path(sys.argv[1])
rev = sys.argv[2]
root = Path(__file__).resolve().parent
app = "XuperTV Roku vmanguangua fixed/"


def source(path):
    if rev == "WORKTREE":
        return (repo / (app + path)).read_bytes()
    return subprocess.check_output(["git", "-C", str(repo), "show", f"{rev}:{app}{path}"])


def routines(raw, *symbols):
    for symbol in symbols:
        pattern = rb"^(function|sub) " + symbol.encode() + rb"\(.*?^end \1\r?\n"
        match = re.search(pattern, raw, re.M | re.S)
        if not match:
            raise ValueError(f"Missing production routine: {symbol}")
        yield match[0]


parts = list(routines(source("components/5ac93.brs"), "VodVariantScore", "TryStartVod"))
parts += list(routines(source("source/19d6e.brs"), "PcBridge_DefaultHost", "PcBridge_LoadHost", "Hardware_CodecSupported"))
parts[-2] = parts[-2].replace(b'CreateObject("roRegistrySection", "xuper_prefs")', b'FixtureRegistry("xuper_prefs")')
fixture = (root / "doubles.brs").read_bytes()
names = {"PcBridge_LoadHost", "Hardware_CodecSupported", "Main"}
for symbol in sorted(names):
    for declaration in routines(fixture, symbol):
        fixture = fixture.replace(declaration, b"", 1)
fixture = fixture.replace(b"m.hardwareInfo = {hevc:hevc}", b"m.hardwareInfo = {hevc:hevc,avc:true}")
parts.append(fixture)
parts.append(b"""
function FixtureRegistry(section as String) as Dynamic
    return {Exists: FixtureHasPreference, Read: FixtureReadPreference, value: m.host}
end function
function FixtureHasPreference(key as String) as Boolean
    return m.value <> "absent"
end function
function FixtureReadPreference(key as String) as String
    return m.value
end function
sub Main()
    m.failures = 0
    RouteCase("fresh_unknown_host_hevc", false, "absent", [Variant("H.265/HEVC")], "", 0, 0)
    RouteCase("persisted_bridge_hevc", false, "bridge.invalid", [Variant("H.265/HEVC")], "H.265/HEVC", 0, 1)
    RouteCase("fresh_prefer_avc", false, "absent", [Variant("H.265/HEVC"),Variant("H.264/AVC")], "H.264/AVC", 1, 0)
    RouteCase("fresh_native_hevc", true, "absent", [Variant("H.265/HEVC")], "H.265/HEVC", 1, 0)
    print "FAILURES=";m.failures
end sub
""")
Path(sys.argv[3]).write_bytes(b"\n".join(parts))
