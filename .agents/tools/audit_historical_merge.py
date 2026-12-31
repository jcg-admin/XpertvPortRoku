"""Inspecciona un incidente histórico sin conceder una excepción de Git Gate."""

import argparse
import hashlib
import json
import os
import re
import subprocess
from dataclasses import dataclass


@dataclass(frozen=True)
class MergeIdentity:
    """Identidad exacta del objeto sometido a adjudicación."""

    commit: str
    parents: tuple[str, str]
    tree: str
    author: str
    committer: str
    message: str


INCIDENT = MergeIdentity(
    commit="56b162a6e74d121a8870551f2ec3a0976bbed418",
    parents=("d265d0c8a3217d7d841b363bbcd1c53f110f117e",
             "284b0cf4932b528e0b8a9e513adeb3afa79c9e0f"),
    tree="9ab202d815c239c5bc7111e8a9b22dc59280b07d",
    author="jcg-admin <169318663+jcg-admin@users.noreply.github.com>",
    committer="GitHub <noreply@github.com>",
    message=("Integrate verified ordinary PR tools\n\n"
             "Preserve reviewed exact history and seven documentary units."),
)


def git(*args):
    """Lee objetos sin sustituciones, injertos ni descargas implícitas."""
    environment = {key: value for key, value in os.environ.items()
                   if not key.upper().startswith("GIT_")}
    environment.update(GIT_NO_REPLACE_OBJECTS="1", GIT_GRAFT_FILE=os.devnull,
                       GIT_NO_LAZY_FETCH="1", GIT_TERMINAL_PROMPT="0",
                       GIT_CONFIG_NOSYSTEM="1", GIT_CONFIG_GLOBAL=os.devnull)
    return subprocess.check_output(
        ["git", "-c", "advice.graftFileDeprecated=false",
         "-c", "protocol.allow=never", *args], env=environment
    )


def object_identity(raw):
    """Calcula el OID de un objeto commit con su cabecera Git."""
    return hashlib.sha1(b"commit " + str(len(raw)).encode() + b"\0" + raw).hexdigest()


def parse_commit(raw):
    """Extrae los campos únicos y preserva el orden de los padres."""
    headers, separator, message = raw.partition(b"\n\n")
    if not separator:
        raise ValueError("Missing commit message")
    fields = {}
    for line in headers.splitlines():
        if line.startswith(b" "):
            continue
        key, separator, value = line.partition(b" ")
        if not separator:
            raise ValueError("Malformed commit header")
        fields.setdefault(key.decode("ascii"), []).append(value.decode("utf-8"))
    for key in ("tree", "author", "committer"):
        if len(fields.get(key, [])) != 1:
            raise ValueError("Missing or duplicate commit header")
    return fields, message.decode("utf-8").rstrip("\n")


def verify_identity(raw, expected):
    """Rechaza cambios de objeto, metadatos, orden o firma ausente."""
    if object_identity(raw) != expected.commit:
        raise ValueError("Commit object differs from the reviewed OID")
    fields, message = parse_commit(raw)
    if fields["tree"] != [expected.tree] or fields.get("parent", []) != list(expected.parents):
        raise ValueError("Tree or ordered parents differ")
    for key, identity in (("author", expected.author), ("committer", expected.committer)):
        if not re.fullmatch(re.escape(identity) + r" [0-9]+ [+-][0-9]{4}", fields[key][0]):
            raise ValueError("Commit identity differs")
    if message != expected.message or len(fields.get("gpgsig", [])) != 1:
        raise ValueError("Commit message or signature header differs")


def audit(expected=INCIDENT):
    """Comprueba la estructura local; la firma requiere evidencia independiente."""
    if git("rev-parse", "--is-shallow-repository").strip() != b"false":
        raise ValueError("Complete repository history required")
    verify_identity(git("cat-file", "commit", expected.commit), expected)
    for parent in expected.parents:
        if git("cat-file", "-t", parent).strip() != b"commit":
            raise ValueError("Missing parent commit")
    second_tree = git("rev-parse", expected.parents[1] + "^{tree}").decode().strip()
    if second_tree != expected.tree:
        raise ValueError("Reviewed head tree differs from merge tree")
    git("merge-base", "--is-ancestor", expected.parents[0], expected.parents[1])
    return {"commit": expected.commit, "parents": list(expected.parents),
            "tree": expected.tree, "structure": "PASS",
            "signature": "HEADER_PRESENT_NOT_CRYPTOGRAPHICALLY_VERIFIED",
            "disposition": "DIRECTION_ADJUDICATED_EXACT_MERGE"}


if __name__ == "__main__":
    argparse.ArgumentParser(description=__doc__).parse_args()
    try:
        print(json.dumps(audit(), indent=2))
    except (ValueError, OSError, subprocess.CalledProcessError) as error:
        raise SystemExit(str(error)) from error
