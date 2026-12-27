"""Recupera y verifica fuentes de referencia sin ejecutar ni versionar el material."""

from __future__ import annotations

import argparse
from contextlib import contextmanager
import hashlib
import json
import re
from pathlib import Path, PurePosixPath
import shutil
import stat
import tarfile
import tempfile
import zipfile

INVENTORY = "doc/engineering/multiplatform-reference-inventory.json"
ROOT = Path(__file__).resolve().parents[3]
SOURCE_SUFFIXES = {
    ".js", ".mjs", ".cjs", ".jsx", ".ts", ".tsx", ".cs", ".csproj", ".sln", ".swift",
    ".kt", ".java", ".cpp", ".c", ".h", ".py", ".go", ".rs", ".xml", ".json", ".html",
    ".css", ".scss", ".md", ".rst", ".plist", ".pbxproj", ".xaml", ".gradle",
}
SKIP_DIRECTORIES = {"node_modules", ".git", "__macosx", "__pycache__", "bin", "obj"}
MAX_MEMBERS = 25000
MAX_BYTES = 256 * 1024 * 1024


def digest(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def write_json(path, data):
    path.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def validate_inventory(items):
    keys, names = set(), set()
    if not isinstance(items, list) or not items:
        raise ValueError("Missing pinned reference inventory")
    for record in items:
        filename = record["filename"]
        if (not re.fullmatch(r"[a-z0-9]+(?:-[a-z0-9]+)*", record["key"])
                or not re.fullmatch(r"[A-Za-z0-9_.-]+\.(?:tar\.gz|zip)", filename)
                or record["library_path"] != f"/Roku/References/{filename}"
                or not re.fullmatch(r"[a-f0-9]{64}", record["sha256"])
                or type(record["bytes"]) is not int or record["bytes"] < 1
                or record["key"] in keys or filename.casefold() in names):
            raise ValueError("Invalid pinned reference identity")
        keys.add(record["key"])
        names.add(filename.casefold())


def plan_download(items, envelope, destination):
    """Usa la lista original y selecciona únicamente las cinco rutas exactas."""
    validate_inventory(items)
    data = envelope
    while "items" not in data and "structuredContent" in data:
        data = data["structuredContent"]
    indexes = []
    for record in items:
        matches = [index for index, item in enumerate(data["items"])
                   if item.get("path") == record["library_path"]]
        if len(matches) != 1 or matches[0] > 999:
            raise ValueError(f"Expected one Library entry for {record['library_path']}")
        current = data["items"][matches[0]]
        if (current.get("size_bytes") != record["bytes"]
                or current.get("version_id") != record["library_version_id"]):
            raise ValueError(f"Library metadata changed for {record['library_path']}")
        indexes.extend(matches)
    return {"result": envelope, "selection": "".join(f"{i:03}" for i in indexes),
            "destination": destination}


def safe_member(name):
    path = PurePosixPath(name)
    if (path.is_absolute() or not path.parts or ".." in path.parts
            or "\\" in name or any(":" in part or "\x00" in part for part in path.parts)):
        raise ValueError("Unsafe archive member path")
    return path


def wanted(path):
    if any(p.lower() in SKIP_DIRECTORIES or p.startswith(".") for p in path.parts):
        return False
    return (path.suffix.lower() in SOURCE_SUFFIXES
            or path.name.lower() in {"readme", "license", "notice", "makefile"})


@contextmanager
def archive_members(archive):
    """Expone miembros y lectura puntual sin utilizar extractall."""
    if archive.name.endswith(".zip"):
        with zipfile.ZipFile(archive) as reader:
            def entries():
                for item in reader.infolist():
                    mode = stat.S_IFMT(item.external_attr >> 16)
                    regular = not item.is_dir() and mode in {0, stat.S_IFREG}
                    yield item.filename, regular, item.file_size, item
            yield entries(), reader.open
    elif archive.name.endswith(".tar.gz"):
        with tarfile.open(archive, "r:gz") as reader:
            yield ((item.name, item.isfile(), item.size, item) for item in reader), reader.extractfile
    else:
        raise ValueError(f"Unsupported archive type: {archive.name}")


def extract_sources(archive, stage):
    seen = set()
    files = []
    total = 0
    with archive_members(archive) as (members, open_member):
        for ordinal, (name, regular, size, token) in enumerate(members, 1):
            if ordinal > MAX_MEMBERS:
                raise ValueError("Archive member limit exceeded")
            path = safe_member(name)
            if not regular or not wanted(path):
                continue
            key = path.as_posix().casefold()
            if key in seen:
                raise ValueError("Ambiguous source path in archive")
            seen.add(key)
            if size < 0 or total + size > MAX_BYTES:
                raise ValueError("Source extraction limit exceeded")
            target = stage / path
            target.parent.mkdir(parents=True, exist_ok=True)
            with open_member(token) as source, target.open("xb") as output:
                remaining = size
                while remaining:
                    data = source.read(min(remaining, 1024 * 1024))
                    if not data:
                        raise ValueError("Unexpected end of archive member")
                    output.write(data)
                    remaining -= len(data)
            total += size
            files.append({"path": path.as_posix(), "bytes": size, "sha256": digest(target)})
    if not files:
        raise ValueError("Archive contained no source files")
    return sorted(files, key=lambda entry: entry["path"])


def verify(path, record):
    if (not path.is_file() or path.is_symlink() or path.stat().st_size != record["bytes"]
            or digest(path) != record["sha256"]):
        raise ValueError(f"SHA-256 or size mismatch: {record['filename']}")


def restore(records, custody, incoming=None):
    """Conserva original y fuentes por SHA; una ejecución posterior usa los mismos bytes."""
    validate_inventory(records)
    if custody.is_symlink():
        raise ValueError("Reference custody cannot be a symbolic link")
    custody.mkdir(parents=True, mode=0o700, exist_ok=True)
    custody = custody.resolve(strict=True)
    result = []
    for record in records:
        filename = record["filename"]
        saved = custody / "objects" / record["sha256"] / filename
        if not saved.resolve().is_relative_to(custody):
            raise ValueError("Archive object leaves reference custody")
        if incoming is not None:
            original = incoming / record["library_path"].lstrip("/")
            verify(original, record)
            saved.parent.mkdir(parents=True, exist_ok=True)
            if not saved.exists():
                with tempfile.TemporaryDirectory(dir=saved.parent) as directory:
                    stage = Path(directory) / filename
                    shutil.copyfile(original, stage)
                    verify(stage, record)
                    stage.replace(saved)
        verify(saved, record)
        tree = custody / "sources" / record["key"] / record["sha256"]
        if not tree.resolve().is_relative_to(custody) or tree.is_symlink():
            raise ValueError("Source tree leaves reference custody")
        tree.parent.mkdir(parents=True, exist_ok=True)
        if not tree.exists():
            with tempfile.TemporaryDirectory(dir=tree.parent) as directory:
                stage = Path(directory) / "sources"
                stage.mkdir()
                files = extract_sources(saved, stage)
                write_json(stage / ".source-receipt.json", {"archive_sha256": record["sha256"], "files": files})
                stage.rename(tree)
        receipt = json.loads((tree / ".source-receipt.json").read_text(encoding="utf-8"))
        if receipt["archive_sha256"] != record["sha256"] or not receipt["files"]:
            raise ValueError(f"Extraction identity mismatch: {filename}")
        expected = {entry["path"] for entry in receipt["files"]}
        actual = {f.relative_to(tree).as_posix() for f in tree.rglob("*") if f.is_file()}
        if actual != expected | {".source-receipt.json"}:
            raise ValueError(f"Source inventory mismatch: {filename}")
        for entry in receipt["files"]:
            member = tree / safe_member(entry["path"])
            if not member.resolve().is_relative_to(tree):
                raise ValueError("Source member leaves reference custody")
            verify(member, dict(entry, filename=entry["path"]))
        result.append({"filename": filename, "sha256": record["sha256"],
                       "bytes": record["bytes"], "source_files": len(expected),
                       "object": saved.relative_to(custody).as_posix(),
                       "source_tree": tree.relative_to(custody).as_posix()})
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parsers = parser.add_subparsers(dest="command", required=True)
    plan = parsers.add_parser("plan")
    plan.add_argument("library_list", type=Path)
    plan.add_argument("destination")
    recovery = parsers.add_parser("restore")
    recovery.add_argument("custody", type=Path)
    recovery.add_argument("--incoming", type=Path)
    args = parser.parse_args()
    items = json.loads((ROOT / INVENTORY).read_text(encoding="utf-8"))["items"]
    if args.command == "plan":
        report = plan_download(items, json.loads(args.library_list.read_text(encoding="utf-8")), args.destination)
    else:
        report = restore(items, args.custody, args.incoming)
    print(json.dumps(report, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
