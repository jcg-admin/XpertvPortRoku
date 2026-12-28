"""Plan de entradas Desktop; no compila, archiva ni activa herramientas."""

import argparse
import hashlib
import json
import re
import subprocess
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / ".agents/tools"))
from desktop_source_layout import desktop_source_path
VERSION = re.compile(r"(?:0|[1-9][0-9]{0,4})(?:\.(?:0|[1-9][0-9]{0,4})){2}")
OWNED_BRIDGE_SOURCE = "xupertv-desktop/bridge/XuperTvBridge.cs"
BRIDGE_COMPANION_SOURCES = (
    "BridgeAudioMapping.cs",
    "BridgeAudioProbe.cs",
    "BridgeEncoderArguments.cs",
    "BridgeHlsReadiness.cs",
    "BridgeHttpRequest.cs",
    "BridgeHttpResponse.cs",
    "BridgeSessionPolicy.cs",
    "BridgeSessionRetirement.cs",
    "BridgeFfmpegLifecycle.cs",
    "BridgeHlsFileReads.cs",
    "BridgeUiUpdates.cs",
    "BridgeTcpListenerLifecycle.cs",
    "BridgeClientConnection.cs",
    "BridgeLanAddress.cs",
    "BridgePortStatus.cs",
    "BridgeTempWorkspace.cs",
    "BridgeFfmpegDiscovery.cs",
    "BridgeEncoderProbe.cs",
)
EXPECTED = "8a7e348538e7eb91351696911689f49e3d4f63f8bab517432bbe159b8b1104a2"


def file_identity(root, path):
    """Registra los bytes exactos usados como entrada del plan."""
    data = path.read_bytes()
    return {
        "path": path.relative_to(root).as_posix(),
        "bytes": len(data),
        "sha256": hashlib.sha256(data).hexdigest(),
    }


def valid_version(value):
    return isinstance(value, str) and VERSION.fullmatch(value) is not None and all(
        int(part) <= 65534 for part in value.split(".")
    )


def verify_compile_input(project, sources):
    """Comprueba las declaraciones locales; no evalúa ni ejecuta MSBuild."""
    try:
        tree = ET.fromstring(project.read_bytes())
    except ET.ParseError as error:
        raise ValueError(f"Invalid Desktop project XML: {project.name}") from error
    defaults = list(tree.iter("EnableDefaultCompileItems"))
    direct_defaults = [item for group in tree.findall("./PropertyGroup") if not group.attrib
                       for item in group.findall("./EnableDefaultCompileItems") if not item.attrib]
    includes = list(tree.iter("Compile"))
    direct = [item for group in tree.findall("./ItemGroup") if not group.attrib
              for item in group.findall("./Compile")]
    if (tree.tag != "Project" or defaults != direct_defaults
            or [item.text for item in defaults] != ["false"] or direct != includes
            or [item.attrib for item in includes] != [{"Include": source.name} for source in sources]
            or any(len(item) or (item.text or "").strip() for item in includes)):
        raise ValueError(f"Unexpected compile source in Desktop project: {project.name}")
    versions = list(tree.iter("Version"))
    direct_versions = [item for group in tree.findall("./PropertyGroup") if not group.attrib
                       for item in group.findall("./Version") if not item.attrib]
    if versions != direct_versions or len(versions) != 1 or not valid_version(versions[0].text):
        raise ValueError("Expected one unconditional Bridge project version")
    return versions[0].text


def source_plan(root):
    """Identifica la fuente y proyecto activos de Bridge sin construir."""
    root = root.resolve(strict=True)
    plan = {
        "compiler": "Roslyn 8.0.428",
        "framework_references_sha256": EXPECTED,
        "built": False,
        "package_generated": False,
    }
    path = desktop_source_path(root, "bridge")
    project = path.with_suffix(".csproj")
    if not project.is_file() or project.resolve(strict=True) != project:
        raise ValueError(f"Missing or indirect Desktop project: {project.relative_to(root)}")
    sources = (path,)
    if path.relative_to(root).as_posix() == OWNED_BRIDGE_SOURCE:
        sources += tuple(path.with_name(name) for name in BRIDGE_COMPANION_SOURCES)
    version = verify_compile_input(project, sources)
    for source in sources:
        if not source.is_file() or source.resolve(strict=True) != source:
            raise ValueError(f"Missing or indirect Desktop compile source: {source.relative_to(root)}")
    plan["bridge"] = dict(file_identity(root, path), version=version)
    plan["bridge"]["project"] = file_identity(root, project)
    plan["bridge"]["compile_inputs"] = [file_identity(root, source) for source in sources]
    return plan


def release_plan(root, revision, version):
    """Vincula una receta no ejecutable a insumos Git y versión exactos."""
    if not valid_version(version):
        raise ValueError("Expected a three-part assembly version")

    def git(*args):
        return subprocess.check_output(["git", "-C", str(root), *args], text=True).strip()

    if not re.fullmatch(r"[0-9a-f]{40}", revision) or git("rev-parse", "HEAD") != revision:
        raise ValueError("Expected the exact checkout revision")
    if git("status", "--porcelain=v1", "--untracked-files=all"):
        raise ValueError("Desktop release planning requires a clean checkout")

    result = source_plan(root)
    if result["bridge"]["version"] != version:
        raise ValueError("Requested version differs from the Bridge project version")
    layout = json.loads((ROOT / "build/distribution-layout.json").read_bytes())
    result.update(git_revision=revision, version=version, execution="NOT_AUTHORIZED", outputs={},
                  required_evidence=["direction_authorization", "offline_sdk_and_net48",
                                     "verified_product_inputs", "post_build_output_verification"])
    info = result["bridge"]
    artifact = layout["products"]["bridge"]["filename"].replace("<version>", version)
    result["outputs"]["bridge"] = artifact
    info["msbuild_arguments"] = [
        info["project"]["path"], "-restore", "-t:Build", "-nologo",
        "-p:Configuration=Release", f"-p:Version={version}", f"-p:AssemblyVersion={version}.0",
        f"-p:AssemblyName={artifact.removesuffix('.exe')}",
        "-p:FrameworkPathOverride=<verified-net48-reference-directory>",
        "-p:TargetFrameworkRootPath=<verified-net48-reference-root>",
        "-p:RestoreConfigFile=<verified-offline-nuget-config>",
        "-p:RestoreSources=<local-only-feed-directory>",
        "-p:RestoreFallbackFolders=",
        "-p:ImportDirectoryBuildProps=false", "-p:ImportDirectoryBuildTargets=false",
        "-p:OutputPath=<isolated-product-output-directory>",
        "-p:BaseIntermediateOutputPath=<isolated-intermediate-directory-with-trailing-separator>",
        "-p:XprDesktopBuildAuthorized=<explicit-direction-authorization>",
    ]
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--revision", help="exact Git checkout revision for an inert release recipe")
    parser.add_argument("--version", help="adjudicated three-part Desktop assembly version")
    args = parser.parse_args()
    if bool(args.revision) != bool(args.version):
        parser.error("--revision and --version are required together")
    try:
        result = release_plan(ROOT, args.revision, args.version) if args.revision else source_plan(ROOT)
    except (OSError, ValueError, subprocess.CalledProcessError) as error:
        parser.error(str(error))
    print(json.dumps(result, indent=2, sort_keys=True))


if __name__ == "__main__":
    main()
