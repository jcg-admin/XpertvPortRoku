"""Confronta manifest y bytes de una entrega existente; no otorga autoridad."""

import argparse
from hashlib import file_digest, sha256
import os
import json
from pathlib import Path
import re
import stat
import sys


LAYOUT = Path(__file__).with_name("distribution-layout.json")
REVISION = re.compile(r"[0-9a-f]{40}")
DIGEST = re.compile(r"[0-9a-f]{64}")
VERSION = re.compile(r"[0-9]+(?:\.[0-9]+){1,3}(?:-[0-9A-Za-z]+(?:[.-][0-9A-Za-z]+)*)?")


def unique_fields(pairs):
    obj = {}
    for key, value in pairs:
        if key in obj:
            raise ValueError(f"Duplicate JSON field: {key}")
        obj[key] = value
    return obj


def require(condition, message):
    if not condition:
        raise ValueError(message)


def regular_file(root, name):
    path = root / name
    require(stat.S_ISREG(path.lstat().st_mode), f"Expected a regular in-tree file: {name}")
    return path


def read_small(path):
    with path.open("rb") as source:
        content = source.read(1024 * 1024 + 1)
    require(len(content) <= 1024 * 1024, f"Oversized receipt: {path.name}")
    return content


def read_checksums(path):
    entries = {}
    for line in read_small(path).decode("ascii").splitlines():
        match = re.fullmatch(r"([0-9a-f]{64})  ([0-9A-Za-z._-]+)", line)
        require(match is not None, "Invalid checksums row")
        digest, name = match.groups()
        require(name not in entries, "Duplicate checksums entry")
        entries[name] = digest
    return entries


def check_products(layout, products):
    require(isinstance(products, dict) and products.keys() == layout["products"].keys(),
            "Manifest must describe exactly the three products")
    names = {}
    for product, template in layout["products"].items():
        record = products[product]
        require(isinstance(record, dict) and set(record) == set(layout["build_manifest"]["product_fields"]),
                f"Invalid product fields: {product}")
        version = record["version"]
        require(isinstance(version, str) and len(version) <= 48 and VERSION.fullmatch(version),
                f"Invalid product version: {product}")
        name = template["filename"].replace("<version>", version)
        require(record["path"] == name, f"Invalid product path: {product}")
        require(type(record["size_bytes"]) is int and record["size_bytes"] > 0,
                f"Invalid product size: {product}")
        require(isinstance(record["sha256"], str) and DIGEST.fullmatch(record["sha256"]),
                f"Invalid product digest: {product}")
        names[name] = record
    return names


def verify(root, revision):
    require(REVISION.fullmatch(revision), "Expected a full git_revision")
    require(stat.S_ISDIR(root.lstat().st_mode), "Expected a real release directory")
    layout = json.loads(LAYOUT.read_bytes(), object_pairs_hook=unique_fields)
    manifest_name = layout["build_manifest"]["filename"]
    checksums_name = layout["checksums"]["filename"]
    manifest_bytes = read_small(regular_file(root, manifest_name))
    manifest = json.loads(manifest_bytes, object_pairs_hook=unique_fields)
    require(isinstance(manifest, dict) and set(manifest) == set(layout["build_manifest"]["required_fields"]),
            "Invalid build manifest fields")
    require(manifest["git_revision"] == revision, "Manifest git_revision differs from expected revision")
    for field in ("toolchain", "dependencies", "verification"):
        require(isinstance(manifest[field], dict) and manifest[field], f"Missing manifest metadata: {field}")
    require(isinstance(manifest["direction_authorization"], str) and manifest["direction_authorization"].strip(),
            "Missing authorization reference")
    products = check_products(layout, manifest["products"])
    roku = manifest["products"]["roku"]
    require(manifest["dependencies"].get("installer_roku") ==
            {"path": roku["path"], "sha256": roku["sha256"]},
            "installer_roku must identify the exact declared Roku product")
    names = set(products) | {manifest_name}
    require({path.name for path in root.iterdir()} == names | {checksums_name}, "Unexpected directory contents")
    checksums = read_checksums(regular_file(root, checksums_name))
    require(checksums.keys() == names, "Unexpected checksums coverage")
    require(sha256(manifest_bytes).hexdigest() == checksums[manifest_name],
            f"Digest differs: {manifest_name}")
    for name, record in sorted(products.items()):
        path = regular_file(root, name)
        with path.open("rb") as file:
            opened = os.fstat(file.fileno())
            require(stat.S_ISREG(opened.st_mode) and opened.st_size == record["size_bytes"]
                    and record["sha256"] == checksums[name], f"Product metadata differs: {name}")
            require(file_digest(file, "sha256").hexdigest() == checksums[name], f"Digest differs: {name}")
    return {"integrity": "PASS", "git_revision": revision, "products": len(products),
            "authorization": "NOT_VERIFIED", "qualification": "NOT_VERIFIED"}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    parser.add_argument("--revision", required=True)
    args = parser.parse_args()
    try:
        print(json.dumps(verify(args.directory, args.revision)))
    except (OSError, ValueError, RecursionError) as error:
        print(error, file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
