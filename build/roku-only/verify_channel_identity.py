"""Comprueba branding visible y conserva la identidad técnica del manifiesto."""
import argparse
from pathlib import Path
import re
import subprocess
from tempfile import TemporaryDirectory
import xml.etree.ElementTree as ET

DISPLAY_KEYS = frozenset(("title", "subtitle", "copyright"))
VERSION_KEYS = ("major_version", "minor_version", "build_version")
LEGACY_PUBLIC_TEXT = re.compile(r"(?:manguangua|wastrike|candidato\s+roku-only|compilaci[oó]n\s+v\d+)", re.I)
STATIC_VERSION = re.compile(r"\b\d+\.\d+\.\d+\b|\bv\d+\b", re.I)


def manifest_fields(content):
    fields = {}
    for line in content.splitlines():
        if not line.strip() or line.lstrip().startswith("#"):
            continue
        key, separator, value = line.partition("=")
        if not separator or key != key.strip() or not key or key in fields:
            raise ValueError("invalid_or_duplicate_manifest_field")
        fields[key] = value
    return fields


def verify_manifest(reference, candidate, title="XuperTV", expected_version=None):
    base = manifest_fields(reference)
    new = manifest_fields(candidate)
    if new.get("title") != title or any(LEGACY_PUBLIC_TEXT.search(new.get(k, "")) for k in DISPLAY_KEYS):
        raise ValueError("invalid_public_brand")
    if any(re.fullmatch(r"[0-9]+", new.get(key, "")) is None for key in VERSION_KEYS):
        raise ValueError("invalid_manifest_version")
    if expected_version is not None:
        if re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+", expected_version) is None:
            raise ValueError("invalid_expected_version")
        base.update(zip(VERSION_KEYS, expected_version.split("."), strict=True))
    if ({k: v for k, v in base.items() if k not in DISPLAY_KEYS}
            != {k: v for k, v in new.items() if k not in DISPLAY_KEYS}):
        raise ValueError("technical_identity_changed")
    return ".".join(str(int(new[key])) for key in VERSION_KEYS)


def verify_settings(xml, version_label_id):
    root = ET.fromstring(xml)
    labels = [item for item in root.iter("Label") if item.get("id") == version_label_id]
    if len(labels) != 1:
        raise ValueError("ambiguous_version_label")
    for item in root.iter("Label"):
        if LEGACY_PUBLIC_TEXT.search(item.get("text", "")):
            raise ValueError("legacy_settings_label")
    label_text = labels[0].get("text", "")
    if STATIC_VERSION.search(label_text):
        raise ValueError("static_version_label")


def verify_version_hook(script, version_label_id):
    """Comprueba anclas de integración, no sustituye ejecución BrightScript."""
    if (not re.search(r'(?i)CreateObject\s*\(\s*"roAppInfo"\s*\)', script)
            or not re.search(r"(?i)\.GetVersion\s*\(\s*\)", script)):
        raise ValueError("missing_roappinfo_version_hook")
    if not re.search(r'(?i)FindNode\s*\(\s*"' + re.escape(version_label_id) + r'"\s*\)', script):
        raise ValueError("version_hook_not_wired_to_label")



def verify_version_label_runtime(script, brs):
    """Ejecuta el formateador productivo con roAppInfo simulado."""
    matches = re.findall(r"(?im)^function AppVersionLabel\([^\n]*\)[\s\S]*?^end function", script)
    if len(matches) != 1:
        raise ValueError("missing_or_duplicate_app_version_label")
    fixture = """
function fixture_version() as String
    return m.version
end function

sub Main()
    print AppVersionLabel({GetVersion: fixture_version, version:"2.0.56"})
    print AppVersionLabel({GetVersion: fixture_version, version:"7.8.90"})
    print AppVersionLabel({GetVersion: fixture_version, version:""})
    print AppVersionLabel(invalid)
end sub
"""
    with TemporaryDirectory(prefix="xpr-channel-label-") as temp:
        root = Path(temp)
        (root / "manifest").write_text("title=Local version probe\nmajor_version=1\n")
        source = root / "probe.brs"
        source.write_text(matches[0] + "\n" + fixture, encoding="utf-8")
        outcome = subprocess.run([str(brs.resolve(strict=True)), "-r", temp, str(source)],
                                 timeout=10, capture_output=True, text=True)
    if (outcome.returncode or outcome.stderr or outcome.stdout.splitlines() !=
            ["XuperTV 2.0.56", "XuperTV 7.8.90", "XuperTV", "XuperTV"]):
        raise ValueError("incorrect_app_version_label_results")

def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("reference_manifest", type=Path)
    cli.add_argument("candidate_manifest", type=Path)
    cli.add_argument("settings_xml", type=Path)
    cli.add_argument("settings_script", type=Path)
    cli.add_argument("--version-label-id", default="appVersion")
    cli.add_argument("--expected-version")
    cli.add_argument("--brs", type=Path)
    cli.add_argument("--version-helper", type=Path)
    args = cli.parse_args()
    try:
        version = verify_manifest(args.reference_manifest.read_text(encoding="utf-8"),
                                  args.candidate_manifest.read_text(encoding="utf-8"),
                                  expected_version=args.expected_version)
        verify_settings(args.settings_xml.read_text(encoding="utf-8"), args.version_label_id)
        script = args.settings_script.read_text(encoding="utf-8")
        if args.version_helper is not None:
            script += "\n" + args.version_helper.read_text(encoding="utf-8")
        verify_version_hook(script, args.version_label_id)
        if args.brs is not None:
            verify_version_label_runtime(script, args.brs)
    except (OSError, ValueError, ET.ParseError, subprocess.TimeoutExpired) as error:
        cli.exit(2, f"Channel identity check failed: {error}\n")
    print(f"PASS public branding, technical manifest identity, settings anchors ({version})")


if __name__ == "__main__":
    main()
