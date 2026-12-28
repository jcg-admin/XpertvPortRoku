"""Verifica framing HTTP productivo sobre una conexión TCP de loopback."""
import argparse
import hashlib
import os
from pathlib import Path
import subprocess
import sys

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
sys.path.insert(0, str(ROOT / ".agents/tools"))
from desktop_source_layout import desktop_source_path


def main():
    cli = argparse.ArgumentParser()
    cli.add_argument("sdk", type=Path)
    cli.add_argument("output", type=Path)
    variant = cli.add_mutually_exclusive_group()
    variant.add_argument("--mutant", action="store_true")
    variant.add_argument("--body", action="store_true")
    variant.add_argument("--ping", action="store_true")
    variant.add_argument("--head", action="store_true")
    variant.add_argument("--disconnect", action="store_true")
    cli.add_argument("--net48-references", type=Path)
    args = cli.parse_args()
    sdk = args.sdk.resolve(strict=True)
    output = args.output.resolve()
    output.mkdir()
    src = desktop_source_path(ROOT, "bridge")
    original = src.read_bytes()
    text = original.decode("utf-8-sig")
    companion = src.with_name("BridgeHttpResponse.cs")
    response_source = companion.read_text(encoding="utf-8-sig") if companion.is_file() else text
    start = response_source.index("        private static bool SendJson")
    stop = (response_source.rindex("\n    }") if companion.is_file() else
            response_source.index("        private static Dictionary<string, string> ToStrDict", start))
    response = response_source[start:stop] + "\n"
    fragment = response
    if args.mutant:
        old = "contentType, data.Length, extraHeaders"
        if fragment.count(old) != 1:
            raise ValueError("Could not apply exact original mutation")
        fragment = fragment.replace(old, "contentType, data.Length + 1, extraHeaders")
    fixture = "Replay.cs"
    if args.ping or args.head or args.disconnect:
        def extract(start, stop):
            offset = text.index(start)
            return text[offset:text.index(stop, offset)]

        fragment += extract("        private void HandleClient(", "        // Permite controlar")
        request = src.with_name("BridgeHttpRequest.cs")
        if request.is_file():
            request_source = request.read_text(encoding="utf-8-sig")
            fragment += request_source[request_source.index("        private static bool ReadHttpRequest("):
                                       request_source.rindex("\n    }")]
        else:
            fragment += extract(
                "        private static bool ReadHttpRequest(",
                "        private static Dictionary<string, string> ToStrDict("
            )
        connection = src.with_name("BridgeClientConnection.cs")
        if connection.is_file():
            module = connection.read_text(encoding="utf-8-sig")
            fragment += module[module.index("    internal static class BridgeClientConnection"):module.rindex("\n}")]
        fixture = "PingReplay.cs"
    if args.body:
        request_source = src.with_name("BridgeHttpRequest.cs").read_text(encoding="utf-8-sig")
        parser = request_source[request_source.index("        private static bool ReadHttpRequest("):
                                request_source.rindex("\n    }")]
        # Sustituye sólo el tipo de entrada por un stream fragmentado determinista.
        fragment += "\n" + parser.replace("ReadHttpRequest(NetworkStream ns,", "ReadHttpRequest(Stream ns,")
        fixture = "RequestBodyReplay.cs"
    declarations = output / "Declarations.cs"
    declarations.write_text(
        "using System; using System.IO; using System.Text; using System.Net.Sockets; using System.Collections.Generic;\n"
        "#if NET48\nusing System.Web.Script.Serialization;\n#endif\n"
        "internal partial class Replay {\n" + fragment + "}\n"
    )
    config = output / "Replay.runtimeconfig.json"
    config.write_text('{"runtimeOptions":{"tfm":"net8.0","framework":{"name":"Microsoft.NETCore.App","version":"8.0.34"}}}')
    paths = sorted((sdk / "packs/Microsoft.NETCore.App.Ref/8.0.34/ref/net8.0").glob("*.dll"))
    assembly = output / "Replay.dll"
    defines = []
    if args.net48_references:
        paths = [args.net48_references / name for name in
                 ("mscorlib.dll", "System.dll", "System.Core.dll", "System.Web.Extensions.dll")]
        assembly = output / "Replay.exe"
        defines = ["-define:NET48"]
    cmd = [str(sdk/"dotnet"), str(sdk/"sdk/8.0.428/Roslyn/bincore/csc.dll"),
           "-nologo", "-nostdlib+", "-target:exe", "-deterministic+", "-langversion:5",
           f"-out:{assembly}", *defines, *("-r:"+str(p) for p in paths),
           str(declarations), str(HERE / fixture)]
    env = dict(os.environ, DOTNET_ROOT=str(sdk), DOTNET_CLI_HOME=str(output/"home"),
               DOTNET_CLI_TELEMETRY_OPTOUT="1", DOTNET_NOLOGO="1")
    subprocess.run(cmd, env=env, check=True, timeout=30)
    print("Bridge_sha256=" + hashlib.sha256(original).hexdigest(), flush=True)
    if args.net48_references:
        print("COMPILED_NOT_RUN: net48 HTTP client characterization")
        return 0
    mode = ["head"] if args.head else ["disconnect"] if args.disconnect else []
    return subprocess.run([str(sdk/"dotnet"), str(assembly), *mode], env=env, timeout=15).returncode


if __name__ == "__main__":
    raise SystemExit(main())
