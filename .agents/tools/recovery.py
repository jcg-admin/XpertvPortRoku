"""Recuperación de objetos XPR hasta la línea base publicada de XPR-EXEC-02."""
import argparse
from functools import lru_cache
from hashlib import sha256
from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]
BASE = "497e95b4f834b026110015219031afe35a325976"
OUTPUT = ROOT / "research/runs/exec03/recovery.tsv"
GROUPS = {
    "brightscript-characterization": "quality before static regression baseline",
    "artifact-provenance": "provenance desktop desktop_check packages auxiliary",
    "managed-assembly-analysis": "managed assembly",
    "source-reconciliation": "reconcile matrix installer installer_versions",
    "hls-characterization": "hls windows_hls restart identity media subtitles",
    "audio-equivalence": "audio languages probe",
    "connection-lifecycle": "bridge network transports deadline loopback flows catalog ota",
    "resource-lifecycle": "descriptors endurance",
    "reproducible-builds": "crossbuild build candidates provision profile env toolchain bootstrap",
    "integration-laboratory": "lab verify status outcomes",
    "artifact-qualification": "contracts compare diagnostic reproducibility recover",
    "static-reachability": "structure metrics reach ownership",
}


def git(*args):
    return subprocess.check_output(["git", *args], cwd=ROOT)


def tree(revision):
    files = {}
    for entry in git("ls-tree", "-rz", revision).decode().split("\0"):
        if entry:
            meta, path = entry.split("\t", 1)
            files[path] = meta.split()[-1]
    return files


@lru_cache(None)
def identity(blob):
    data = git("cat-file", "blob", blob)
    return len(data), sha256(data).hexdigest()


def classify(path):
    name = Path(path).stem.lower().removesuffix("_green").removesuffix("_red")
    if path.endswith((".zip", ".exe")):
        return "artifact-provenance", "referencia"
    if path.startswith("build/manifests/"):
        return "artifact-qualification", "registro"
    if path.startswith("build/toolchain/"):
        return "reproducible-builds", "dependencias"
    if path.startswith(("research/runs/", "research/evidence/")):
        kind = "resultado"
    elif path.startswith(("doc/", ".agents/", ".githooks/")) or path.endswith(".md"):
        kind = "autoridad"
    elif path.startswith(("research/", "build/")):
        kind = "herramienta"
    else:
        return "product-baseline", "entrada"
    for group, stems in GROUPS.items():
        if name in stems.split():
            return group, kind
    return "recovery-inventory", kind


def inventory():
    history = git("rev-list", "--topo-order", "--reverse", BASE).decode().split()
    versions = {}
    checked = set()
    registered = set()
    count = 0
    for rev in history:
        files = tree(rev)
        for path, blob in files.items():
            versions.setdefault((path, blob), rev)
        for record in ("research/checksums.sha256", "research/evidence/baseline.sha256"):
            if record not in files or files[record] in checked:
                continue
            for line in git("cat-file", "blob", files[record]).decode().splitlines():
                digest, path = line.split("  ", 1)
                if digest != identity(files[path])[1]:
                    raise ValueError((rev, record, path))
                registered.add((path, files[path]))
                count += 1
            checked.add(files[record])
    print(f"{len(history)} revisiones, {len(files)} rutas finales, "
          f"{len(checked)} registros, {count} huellas", file=sys.stderr)
    yield ("actividad", "tipo", "ruta", "bytes", "sha256", "blob", "primera_revision",
           "disposicion", "motivo", "registro_anterior", "recuperacion")
    for (path, blob), rev in sorted(versions.items()):
        activity, kind = classify(path)
        if files.get(path) != blob:
            status, reason = "SUPERSEDED", "histórico"
        elif kind in ("registro", "resultado", "referencia"):
            status, reason = "PRESERVED_AS_EVIDENCE", "evidencia vigente"
        else:
            status, reason = "INTEGRATED", "vigente en la base"
        yield (activity, kind, path, *identity(blob), blob, rev, status, reason,
               "SHA-256 y Git" if (path, blob) in registered else "Git", "git cat-file blob")


def candidates():
    from json import loads
    for path, blob in tree(BASE).items():
        if not (path.startswith("build/manifests/") and path.endswith("/checksums.sha256")):
            continue
        directory = Path(path).parent.name
        folder = ROOT / "dist/experimental" / directory
        listing = git("cat-file", "blob", blob)
        if (folder / "checksums.sha256").read_bytes() != listing:
            raise ValueError(directory)
        for line in listing.decode().splitlines():
            digest, name = line.split("  ", 1)
            target = folder / name
            if target.is_symlink() or sha256(target.read_bytes()).hexdigest() != digest:
                raise ValueError(name)
        manifest = loads((folder / "build-manifest.json").read_bytes())
        if directory != manifest["id"]:
            raise ValueError(directory)
        print(directory, len(listing.splitlines()), "huellas verificadas", file=sys.stderr)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    parser.add_argument("--candidates", action="store_true")
    args = parser.parse_args()
    text = "".join("\t".join(map(str, row)) + "\n" for row in inventory())
    if args.check:
        if OUTPUT.read_bytes() != text.encode():
            raise ValueError("Inventario distinto de los objetos históricos")
    else:
        sys.stdout.buffer.write(text.encode())
    if args.candidates:
        candidates()


if __name__ == "__main__":
    main()
