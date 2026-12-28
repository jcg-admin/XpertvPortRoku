"""Compila declaraciones literales de Bridge; no inicia conexiones ni procesos del producto."""
import argparse
import hashlib
import os
from pathlib import Path
import subprocess
import sys

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
sys.path.insert(0, str(ROOT / ".agents/tools"))
from desktop_source_layout import desktop_source_path  # noqa: E402


def main():
    cli = argparse.ArgumentParser()
    cli.add_argument("sdk", type=Path)
    cli.add_argument("output", type=Path)
    mutations = cli.add_mutually_exclusive_group()
    mutations.add_argument("--mutant", action="store_true")
    mutations.add_argument("--reverse-audio-ties", action="store_true")
    cli.add_argument("--net48-references", type=Path)
    args = cli.parse_args()
    sdk = args.sdk.resolve(strict=True)
    output = args.output.resolve()
    src = desktop_source_path(ROOT, "bridge")
    output.mkdir()
    original = src.read_bytes()
    text = original.decode("utf-8-sig")
    def extract(start, stop):
        return text[text.index(start):text.index(stop)]
    companion = src.with_name("BridgeAudioMapping.cs")
    if companion.is_file():
        mapped_source = companion.read_bytes()
        audio = mapped_source.decode("utf-8-sig")
        fragment = audio[audio.index("        private sealed class AudioTrack"):audio.rindex("\n    }")]
    else:
        fragment = extract("        private sealed class AudioTrack",
                           "        private string ProbeAudioTracks")
    if args.mutant:
        old = "                    current = null;"
        if fragment.count(old) != 1:
            raise ValueError("Could not apply exact original mutation")
        fragment = fragment.replace(old, "")
    if args.reverse_audio_ties:
        old = "a.Index.CompareTo(b.Index)"
        if fragment.count(old) != 1:
            raise ValueError("Could not apply exact audio tie mutation")
        fragment = fragment.replace(old, "b.Index.CompareTo(a.Index)")
    declarations = output / "Declarations.cs"
    declarations.write_text("using System; using System.IO; using System.Text; using System.Collections.Generic; using System.Text.RegularExpressions;\n"
                            "internal static partial class Replay {\n" + fragment + "}\n")
    config = output / "Replay.runtimeconfig.json"
    config.write_text('{"runtimeOptions":{"tfm":"net8.0","framework":{"name":"Microsoft.NETCore.App","version":"8.0.34"}}}')
    paths = sorted((sdk / "packs/Microsoft.NETCore.App.Ref/8.0.34/ref/net8.0").glob("*.dll"))
    assembly = output / "Replay.dll"
    if args.net48_references:
        paths = [args.net48_references / name for name in ("mscorlib.dll", "System.dll", "System.Core.dll")]
        assembly = output / "Replay.exe"
    cmd = [str(sdk/"dotnet"), str(sdk/"sdk/8.0.428/Roslyn/bincore/csc.dll"),
           "-nologo", "-nostdlib+", "-target:exe", "-deterministic+", "-langversion:5",
           f"-out:{assembly}", *("-r:"+str(p) for p in paths),
           str(declarations), str(HERE/"Replay.cs")]
    env = dict(os.environ, DOTNET_ROOT=str(sdk), DOTNET_CLI_HOME=str(output/"home"),
               DOTNET_CLI_TELEMETRY_OPTOUT="1", DOTNET_NOLOGO="1")
    subprocess.run(cmd, env=env, check=True, timeout=30)
    print("Bridge_sha256=" + hashlib.sha256(original).hexdigest(), flush=True)
    if companion.is_file():
        print("BridgeAudioMapping_sha256=" + hashlib.sha256(mapped_source).hexdigest(), flush=True)
    if args.net48_references:
        print("COMPILED_NOT_RUN: net48 audio mapping characterization")
        return 0
    return subprocess.run([str(sdk/"dotnet"), str(assembly)], env=env, timeout=15).returncode


if __name__ == "__main__":
    raise SystemExit(main())
