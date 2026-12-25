"""Empaqueta fuentes Git y binario verificado; sin sideload ni Windows."""
import argparse
import hashlib
import io
import json
from pathlib import Path, PurePosixPath
import re
import subprocess
import zipfile

ROOT = Path.cwd()
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--windows-build-candidate", required=True, type=Path)
parser.add_argument("--output", required=True, type=Path)
options = parser.parse_args()
OUT = options.output
OUT.mkdir(parents=True, exist_ok=True)
SOURCE = "665d9fcec8a640778d98b36704a473b65de9f0fa"
BASE = "eb50561fb574a9afc49da09e70c25324618117fa"


def git(*args):
    return subprocess.check_output(["git", *args])


def sha(data):
    return hashlib.sha256(data).hexdigest()


def sources(path):
    return {name.removeprefix(path + "/"): git("show", f"{SOURCE}:{name}")
            for name in git("ls-tree", "-r", "--name-only", SOURCE, path).decode().splitlines()}


def write_archive(name, entries):
    """Orden y metadatos constantes; valida todos los nombres y el CRC."""
    dst = OUT / name
    with zipfile.ZipFile(dst, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=9) as z:
        for path, raw in sorted(entries.items()):
            relative = PurePosixPath(path)
            assert not relative.is_absolute() and ".." not in relative.parts and "\\" not in path
            info = zipfile.ZipInfo(path, (2026, 12, 25, 0, 0, 0))
            info.external_attr = (0o100644 << 16)
            info.compress_type = zipfile.ZIP_DEFLATED
            z.writestr(info, raw, compresslevel=9)
    with zipfile.ZipFile(dst) as z:
        assert z.testzip() is None and {n: z.read(n) for n in z.namelist()} == entries
    return dst


def data(obj):
    return (json.dumps(obj, ensure_ascii=False, indent=2) + "\n").encode()


d = sources("tests/desktop/d05_supplement")
candidate = options.windows_build_candidate
assert sha(candidate.read_bytes()) == "a312c5f48491ff72c33d08271b6a52791094a6cd3106850e1d6e4a8df6f9f893"
with zipfile.ZipFile(candidate) as supplied:
    assert supplied.testzip() is None
    for current in ("source/Supplement.cs", "source/Declarations.cs", "source/build.sh"):
        assert d[current] == supplied.read(current)
    d["D05Supplement.exe"] = supplied.read("D05Supplement.exe")
    for item in supplied.infolist():
        if not item.is_dir() and item.filename.startswith("preflight/"):
            d[item.filename] = supplied.read(item)
installer = "XuperTV Roku vmanguangua fixed/installer/XuperTvInstaller.cs"
original = git("show", f"{BASE}:{installer}")
assert original == git("show", f"{SOURCE}:{installer}")
installer_text = original.decode()
decls = ('using System; using System.IO; using System.Collections.Generic; using System.Runtime.InteropServices; '
         'using Microsoft.Win32.SafeHandles; using System.Text; using System.Security.Cryptography; namespace XuperTvInstaller {\n'
         + installer_text[installer_text.index("    internal sealed class PackageSelection<"):
                          installer_text.index("    public class MainForm : Form")] + '}\n').encode()
assert d["source/Declarations.cs"] == decls
assert sha(d["D05Supplement.exe"]) == "fd7637fa53e4e1c624fe6eeb8be3a48b94923ea5817d6081d44b9d151b164525"
d["KIT-IDENTITY.json"] = data({
    "kit_sources_commit": SOURCE, "production_fixture_revision": BASE,
    "installer_source_sha256": sha(original), "net48_exe_sha256": sha(d["D05Supplement.exe"]),
    "status": "COMPILED_NOT_RUN", "scope": "Windows ordinary user; disposable fixed NTFS TEMP",
    "cases": {
        "acl_denial": "Win32 5, preserve identity and bytes, restore both ACLs, retry owns only the fixture.",
        "abrupt_child_reopen": "Own child interrupted after flush; reopen deletes original; keep same-byte successor of another identity."
    },
    "campaign_0007_reexecuted": False,
})
d["kit-checksums.sha256"] = "".join(f"{sha(raw)}  {name}\n" for name, raw in sorted(d.items())).encode()
dz = write_archive("xpr-d05-supplement-windows.zip", d)

r = sources("tests/roku/native_lan")
media = json.loads(r["media-manifest.json"])["files"]
assert len(media) == 13
for name, row in media.items():
    assert len(r[name]) == row["bytes"] and sha(r[name]) == row["sha256"]
r["KIT-IDENTITY.json"] = data({
    "kit_sources_commit": SOURCE, "kit_sources_tree": git("rev-parse", f"{SOURCE}^{{tree}}").decode().strip(),
    "identity_scope": "Diagnostic Video platform channel, not the production application",
    "clock": "Native cases not run here", "platform_validation": "NOT_RUN",
    "media_manifest_sha256": sha(r["media-manifest.json"]),
    "cases": [item["id"] for item in json.loads(r["native-results-template.json"])["results"]],
    "expected": "Visible advancing video; tone only in AV; two SRT cues if physically supported.",
    "ota_real": False, "sideloader_run": False,
})
r["kit-checksums.sha256"] = "".join(f"{sha(raw)}  {name}\n" for name, raw in sorted(r.items())).encode()
rz = write_archive("xpr-roku-native-lan-kit.zip", r)
for archive, identity in [(dz, d["KIT-IDENTITY.json"]), (rz, r["KIT-IDENTITY.json"])]:
    print(archive.name, sha(archive.read_bytes()), archive.stat().st_size)
    with zipfile.ZipFile(archive) as package:
        assert package.read("KIT-IDENTITY.json") == identity
