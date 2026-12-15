"""Verifica el índice local, la custodia pública y pérdidas frente a Git."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]
BASE = ".agents/workspace"
# Fuentes de prueba y extracción revisadas. Toda modificación exige revisar su contenido.
REVIEWED = {
    # Propuesta de revisión específica de inc-0014; requiere adjudicación.
    "research/worker02/inc-0014/InstallerDirected.cs": "2ec5b26d71dd5d8633a012c6431daa56858cec149eab26d1c6bf96a4a0bfd29c",
    "research/worker02/inc-0014/MutexProbe.cs": "2d7e6b3deab89b22687d0c690e627e25f47e1375bff52ea7d39d056e63bd5adf",
    "research/worker02/inc-0014/green/BridgeDirected.cs": "14cc267c9c3c24a5e3b80a652b87b29ee41dce3dda0f92c5312cc4d50905186d",
    "research/worker02/inc-0014/green/InstallerUpdateDirected.cs": "ab1eb1e770c730cdee3eeede8af93ce92f7cad208fb5b00e1b478ad15b83b97f",
    "research/worker02/inc-0014/red/BridgeDirected.cs": "a4c10a82ae3013d1dcd70f246da88feb2a95965343ae2591d7428e52c4874535",
    "research/worker02/inc-0014/red/InstallerUpdateDirected.cs": "59c0a938906e4b9090250ba5fe20c7108dc6b059b169c02b0bf1a79b4cb31c35",
    "research/worker02/inc-0014/refactor/BridgeDirected.cs": "14cc267c9c3c24a5e3b80a652b87b29ee41dce3dda0f92c5312cc4d50905186d",
    "research/worker02/inc-0014/refactor/InstallerUpdateDirected.cs": "a31cc1f0bbe547511a12084922d19cc8fd76b4b6142a1e67350e92ab4362b57c",
    # Fuentes de pruebas revisadas en coord-0030, identidades exactas.
    "research/worker02/inc-0013/inspect_attributes.cs": "73e1d876b90c7574effcd58595ffd81bdfd316eabebcaeeaba8ef5ff57ac20d3",
    "research/runs/coord-0030/mutex-probe.cs": "2d7e6b3deab89b22687d0c690e627e25f47e1375bff52ea7d39d056e63bd5adf",
    "research/ilspy/Fixture.cs": "90867e400e59011fa6d50ef9ba33a775ccda87e3790e610a1611380883d4d019",
    "research/ilspy/Methods.cs": "3b40540fbb562f7896418356bdd8e24bf41ea4bae6f323637c386c84cc71cfbf",
    # Arnés STA revisado: loopback, puerto efímero, sin ejecución.
    "research/worker02/inc-0011/NativeListenerProbe.cs": "9770e3b95750b7967c35aef9fa0b2bffac2855a9a2e7b6a5587700e7736397de",
    "research/worker02/inc-0012/NativeCallbackProbe.cs": "256504c4397b53760544c3030d3b343746a936865e9776c7c80f51f6869f8062",
    "research/worker02/inc-0012/NativeEntryProbe.cs": "e4363deb98e332202a8b9d8ebc8a50037bbe3a3349309d08244fb7e98695f9ed",
}
PRODUCT = {"XuperTV Roku vmanguangua fixed/installer/XuperTv" + stem + ".cs"
           for stem in ("Bridge", "Installer")}
STATES = set("""INTEGRATED PRESERVED_AS_EVIDENCE PENDING_INTEGRATION DEFERRED
SUPERSEDED DISCARDED UNVERIFIABLE NOT_RECOVERED""".split())
LINKS = "references dependencies evidence target_authorities recovery".split()
FIELDS = """activity kind title objective git scope provenance experimental_conditions
artifacts integration reproduction limitations disposition results""".split() + LINKS
ARTIFACT = """id path type role size sha256 provenance revision status disposition
location recovery access""".split()


def git(root, *args):
    return subprocess.check_output(["git", *args], cwd=root, text=True,
                                   env=dict(os.environ, GIT_NO_REPLACE_OBJECTS="1"))


def require(ok, message):
    if not ok:
        raise ValueError(message)


def fields(record, names, where):
    require(isinstance(record, dict), f"{where}: se esperaba un objeto")
    for key in names:
        value = record.get(key)
        if key == "size":
            valid = type(value) is int and value >= 0
        elif key == "integration":
            valid = isinstance(value, dict) and value
        elif names == FIELDS and key in (*LINKS, "artifacts"):
            valid = isinstance(value, list) and value
        elif names == FIELDS and key in ("scope", "provenance", "experimental_conditions",
                                         "limitations", "results") and isinstance(value, (list, dict)):
            valid = bool(value)
        else:
            valid = isinstance(value, str) and value.strip()
        require(valid, f"{where}: campo {key} ausente o inválido")


def local(root, name):
    require(isinstance(name, str) and name and "\\" not in name, f"ruta inválida {name}")
    relative = Path(name)
    require(not relative.is_absolute() and ".." not in relative.parts and
            relative.as_posix() == name and name != "." and ".git" not in relative.parts,
            f"ruta inválida {name}")
    path = root / relative
    require(path.resolve() == path and path.exists(), f"ruta ausente o indirecta {name}")
    return path


def publishable(name):
    p = Path(name.lower())
    raw = {"decompiled", "csharp", "cil", "private", ".xpr-private", "dist"}
    forbidden = p.suffix in {".il", ".exe", ".dll", ".zip", ".pdb", ".nupkg", ".pfx", ".key"}
    if p.suffix == ".cs":
        forbidden = name not in PRODUCT and name not in REVIEWED
    require(not forbidden and not raw.intersection(p.parts), f"material no publicable {name}")


def snapshot(root, baseline, history):
    old = {}
    if baseline:
        sha = git(root, "rev-parse", "--verify", "--end-of-options", baseline+"^{commit}").strip()
        require(sha in history, f"revisión no preservada {baseline}")
        paths = git(root, "ls-tree", "-rz", "--name-only", sha, "--", BASE)
        for name in filter(None, paths.split("\0")):
            if Path(name).name == "manifest.json" and len(Path(name).parts) == 4:
                old[Path(name).parent.name] = json.loads(git(root, "show", sha+":"+name))
    return old


def preserved(current, previous, activity):
    for key in ("activity", "disposition", "git"):
        if key in previous:
            require(current[key] == previous[key], f"{activity}: cambió {key}")
    if "integration" in previous:
        require(current["integration"]["status"] == previous["integration"]["status"],
                f"{activity}: cambió integration.status")
    for key in LINKS:
        require(set(previous.get(key, [])) <= set(current[key]), f"{activity}: pérdida en {key}")
    indexed = {item["id"]: item for item in current["artifacts"]}
    for item in previous["artifacts"]:
        identity = item["id"]
        require(identity in indexed, f"{activity}: se perdió {identity}")
        for key in ("path", "revision", "disposition", "size", "sha256"):
            require(item[key] == indexed[identity][key], f"{activity}: cambió {key} de {identity}")


EVOLUTION_POLICY = ".agents/context/workspace-evolution.json"
EVOLUTION_BASE = "dc8bc37924c147cc3ceeca4de5ad22054a7c01dd"


def blob_bytes(root, revision, rel):
    try:
        return subprocess.check_output(
            ["git", "cat-file", "blob", revision + ":" + rel], cwd=root,
            env=dict(os.environ, GIT_NO_REPLACE_OBJECTS="1"))
    except subprocess.CalledProcessError as exc:
        raise ValueError(f"{rel}: objeto perdido en {revision}") from exc


def identity(data):
    return {"size": len(data), "sha256": hashlib.sha256(data).hexdigest()}


class EvolutionPolicy(dict):
    """Registros históricos y correspondencias explícitas de ruta documental."""

    def __init__(self, records, relocations):
        super().__init__(records)
        self.relocations = relocations


def relocation_path(root, name, policy):
    return local(root, getattr(policy, "relocations", {}).get(name, {}).get(
        "target", name))


def validate_relocations(root, history, relocations, *, workspace=False,
                         publication=True):
    targets = set()
    for source, record in relocations.items():
        target = record["target"]
        allowed = (source.startswith("research/") and target.startswith((
            ".agents/tools/", ".agents/workspace/", "doc/knowledge-base/"))
            if workspace else source.startswith("doc/") and target.startswith("doc/"))
        require(allowed and source != target and target not in targets and
                target not in relocations, "traslado ambiguo o fuera de alcance")
        for value in (source, target):
            path = Path(value)
            require(path.as_posix() == value and ".." not in path.parts and
                    "\\" not in value and ".git" not in path.parts,
                    "traslado documental inválido")
        require(not (root / source).exists() and
                not (root / source).is_symlink(), "ruta anterior aún presente")
        if workspace and publication:
            publishable(source)
            publishable(target)
        revision = record["source_revision"]
        require(revision in history, "revisión de traslado ausente")
        require(identity(blob_bytes(root, revision, source)) == record["source"],
                "preimagen de traslado distinta")
        path = local(root, target)
        require(path.is_file(), "destino de traslado no es archivo")
        active = blob_bytes(root, "HEAD", target)
        require(identity(active) == record["active"] and
                path.read_bytes() == active, "postimagen de traslado distinta")
        targets.add(target)


def evolution_policy(root, history, expected_sha256=None, *,
                     publication=True):
    # Los fixtures legados no representan un repositorio Git.
    if not (root / ".git").exists():
        return {}
    path = local(root, EVOLUTION_POLICY)
    raw = path.read_bytes()
    require(raw == blob_bytes(root, "HEAD", EVOLUTION_POLICY),
            "autorización de evolución no confirmada")
    if expected_sha256 is not None:
        require(identity(raw)["sha256"] == expected_sha256,
                "SHA-256 de autorización distinto")
    policy = json.loads(raw)
    require(policy["base"] == EVOLUTION_BASE and EVOLUTION_BASE in history,
            "base de autorización de evolución distinta")
    require(policy["authority"] == "XPR-COORD-0021 / BLD07",
            "autoridad de evolución distinta")
    records = policy["records"]
    require(len({r["id"] for r in records}) == len(records),
            "autorización duplicada")
    relocations = policy.get("document_relocations", {})
    require(isinstance(relocations, dict), "traslados inválidos")
    workspace_moves = policy.get("workspace_relocations", {})
    require(isinstance(workspace_moves, dict), "traslados de workspace inválidos")
    require(not set(relocations) & set(workspace_moves), "origen duplicado")
    combined = {**relocations, **workspace_moves}
    targets = [r["target"] for r in combined.values()]
    require(len(targets) == len(set(targets)) and not set(targets) & set(combined),
            "destino duplicado o cadena de traslados")
    validate_relocations(root, history, relocations)
    validate_relocations(root, history, workspace_moves, workspace=True,
                         publication=publication)
    return EvolutionPolicy({r["id"]: r for r in records}, combined)


def verify_artifact_bytes(root, path, item, history, policy=None):
    rel = item["path"]
    if policy is None:
        policy = evolution_policy(root, history)
    mapped = relocation_path(root, rel, policy)
    # Los consumidores de registros antiguos pueden entregar la ruta lógica.
    require(path == mapped or (path == root / rel and
            rel in getattr(policy, "relocations", {})), f"{rel}: ruta indirecta")
    path = mapped
    active_rel = path.relative_to(root).as_posix()
    entry = policy.get(item["id"])
    if entry is None:
        require(path.stat().st_size == item["size"], f"{rel}: size")
        require(hashlib.sha256(path.read_bytes()).hexdigest() == item["sha256"],
                f"{rel}: sha256")
        if (root / ".git").exists():
            require(item["revision"] in history, f"{rel}: revisión perdida")
            require(identity(blob_bytes(root, item["revision"], rel)) ==
                    {"size": item["size"], "sha256": item["sha256"]},
                    f"{rel}: identidad histórica distinta")
            require(path.read_bytes() == blob_bytes(root, "HEAD", active_rel),
                    f"{rel}: bytes activos difieren de HEAD")
        return
    # Se compara el registro completo con su identidad adjudicada.
    require(entry["record"] == item, f"{rel}: registro histórico distinto")
    effective = entry["effective_revision"]
    require(item["revision"] in history and effective in history,
            f"{rel}: revisión perdida")
    original = blob_bytes(root, effective, rel)
    require(identity(original) == {"size": item["size"], "sha256": item["sha256"]},
            f"{rel}: blob histórico corrupto")
    current = blob_bytes(root, "HEAD", active_rel)
    require(identity(current) == entry["active"],
            f"{rel}: versión activa no autorizada")
    require(path.read_bytes() == current, f"{rel}: bytes activos difieren de HEAD")


def inspect(root, folder, history, policy=None, *, publication=True):
    name = folder.name
    manifest = folder / "manifest.json"
    require(manifest.is_file(), f"{name}: falta manifest.json")
    data = json.loads(manifest.read_text())
    fields(data, FIELDS, name)
    require(data["activity"] == name and re.fullmatch("[a-z][a-z0-9]*(-[a-z0-9]+)+", name),
            f"{name}: identidad inválida")
    require(data["git"] in history, f"{name}: git")
    require(data["disposition"] in STATES, f"{name}: disposition")
    integration = data["integration"]
    fields(integration, ("status", "commit"), name)
    require(integration["status"] in STATES, f"{name}: integration.status")
    require(integration["commit"] in history, f"{name}: integration.commit")
    if policy is None:
        policy = evolution_policy(root, history, publication=publication)
    for key in LINKS:
        for ref in data[key]:
            relocation_path(root, ref, policy)
    readme = folder / "README.md"
    require(readme.is_file() and re.search(r"^#+ Frontera[ \t]*\n\s*[^#\s]", readme.read_text(), re.M),
            f"{name}: falta Frontera")
    paths, ids, versions = set(), set(), set()
    for item in data["artifacts"]:
        fields(item, ARTIFACT, name)
        rel = item["path"]
        path = relocation_path(root, rel, policy)
        require(path.is_file() and path != manifest, f"{name}: ruta {rel}")
        if publication:
            publishable(rel)
        version = (rel, item["revision"], item["sha256"])
        require(version not in versions and item["id"] not in ids,
                f"{name}: identidad duplicada {rel}")
        versions.add(version)
        paths.add(path.relative_to(root).as_posix())
        ids.add(item["id"])
        if publication and rel in REVIEWED:
            require(item["sha256"] == REVIEWED[rel], f"{rel}: revisar publicación")
        allowed_access = {"public"} if publication else {"public", "private"}
        require(item["access"] in allowed_access, f"{rel}: access")
        require(item["revision"] in history, f"{rel}: revision")
        require(item["disposition"] in STATES, f"{rel}: disposition")
        verify_artifact_bytes(root, path, item, history, policy)
    require(any(p.is_file() for p in (folder / "findings").rglob("*")), f"{name}: sin hallazgos")
    for p in folder.rglob("*"):
        require(not p.is_symlink(), f"ruta indirecta {p}")
        if p.is_file() and p != manifest:
            require(p.relative_to(root).as_posix() in paths, f"archivo sin declarar {p}")
    return data


def verify(root=ROOT, baseline=None, evolution_sha256=None, *,
           publication=True):
    """Audita custodia; aplica restricciones de publicación sólo en ese ámbito."""
    root = root.resolve()
    history = set(git(root, "rev-list", "HEAD").splitlines())
    if publication:
        staged = git(root, "diff", "--cached", "--no-renames", "--name-only",
                     "--diff-filter=ACMRT", "-z")
        for name in filter(None, staged.split("\0")):
            publishable(name)
            if name in REVIEWED:
                blob = subprocess.check_output(
                    ["git", "show", ":" + name], cwd=root)
                require(hashlib.sha256(blob).hexdigest() == REVIEWED[name],
                        f"{name}: revisar publicación")
    if publication and (root / ".git").exists():
        require(isinstance(evolution_sha256, str) and
                re.fullmatch("[0-9a-f]{64}", evolution_sha256),
                "se requiere SHA-256 independiente de autorización")
    policy = evolution_policy(root, history, evolution_sha256,
                              publication=publication)
    old = snapshot(root, baseline, history)
    floor = snapshot(root, EVOLUTION_BASE, history) if policy else {}
    base = local(root, BASE)
    index = local(root, BASE+"/README.md").read_text()
    expected = re.findall(r"\[([a-z0-9-]+)\]\(\1/README\.md\)", index)
    actual = {p.name for p in base.iterdir() if p.name != "README.md"}
    require(not floor.keys() - actual, "actividad de autorización perdida")
    require(not old.keys() - actual, f"actividad perdida {sorted(old.keys() - actual)}")
    require(expected and len(expected) == len(actual) and set(expected) == actual,
            f"índice inconsistente {sorted(set(expected) ^ actual)}")
    count = 0
    seen_ids = set()
    for name in expected:
        data = inspect(root, local(root, BASE+"/"+name), history, policy,
                       publication=publication)
        if name in floor:
            preserved(data, floor[name], name)
            current = {r["id"]: r for r in data["artifacts"]}
            for record in floor[name]["artifacts"]:
                require(current[record["id"]] == record,
                        f"{name}: registro histórico modificado")
            old_ids = {r["id"] for r in floor[name]["artifacts"]}
            for record in data["artifacts"]:
                if record["id"] not in old_ids:
                    require(identity(blob_bytes(root, record["revision"], record["path"]))
                            == {"size": record["size"], "sha256": record["sha256"]},
                            f"{name}: nuevo objeto no recuperable")
        if name in old:
            preserved(data, old[name], name)
            current = {r["id"]: r for r in data["artifacts"]}
            for record in old[name]["artifacts"]:
                require(current[record["id"]] == record,
                        f"{name}: registro previo modificado")
        for record in data["artifacts"]:
            require(record["id"] not in seen_ids, "identidad global duplicada")
            seen_ids.add(record["id"])
        count += len(data["artifacts"])
    require(set(policy) <= seen_ids, "registro adjudicado perdido")
    return len(actual), count


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--baseline")
    parser.add_argument("--evolution-sha256")
    parser.add_argument("--scope", choices=("local", "publication"),
                        default="publication")
    args = parser.parse_args()
    try:
        activities, artifacts = verify(
            baseline=args.baseline, evolution_sha256=args.evolution_sha256,
            publication=args.scope == "publication")
    except (ValueError, TypeError, KeyError, OSError, subprocess.CalledProcessError) as error:
        sys.exit(f"Error del workspace: {error}")
    print(f"Ámbito {args.scope}: {activities} actividades, "
          f"{artifacts} registros de artefactos.")
    if args.scope == "local":
        print("Auditoría de custodia local; no acredita publicación.")
    print("Custodia externa y disponibilidad remota no comprobadas por este control.")
