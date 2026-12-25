"""Verifica los contextos congelados y materializa las ocho tareas de Coordinación."""

import argparse
import ast
import json
import stat
import subprocess
from collections import Counter
import sys
from pathlib import Path
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[2]
RUN = ROOT / ".agents/workspace/agent-engineering/runs/coord-directed-adjudication"
CONTRACTS = RUN.parent / "coord-operational-review/dispatch_contracts"
sys.path.insert(0, str(RUN / "successors"))
from manifest_locator_resolution import canonical, git_blob, read_json, resolve_locators, sha
from media_input_resolution import resolve_media


def git(repo, *args):
    """Consulta Git local; nunca resuelve destinos remotos."""
    return subprocess.check_output(["git", "-C", str(repo), *args], stderr=subprocess.PIPE)


def write(path, data):
    """Conserva JSON legible y reproducible en el expediente de salida."""
    path.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


def context(inputs, output, name, parent_bundles=None):
    """Recupera contexto y referencia exactos sin ejecutar código del despacho."""
    contract_path = CONTRACTS / f"XPR-COORD-{name}-task-contract.json"
    contract = read_json(contract_path.read_bytes())
    spec = contract["context_manifest"]
    archive, = inputs.rglob(spec["file"])
    raw = archive.read_bytes()
    assert len(raw) == spec["size"] and sha(raw) == spec["sha256"], name
    zipped = ZipFile(archive)
    entries = read_json(zipped.read("context-manifest.json"))["entries"]
    names = [canonical(i["path"]) for i in entries]
    assert len(names) == len(set(names)) == spec["entries"]
    assert set(zipped.namelist()) == set(names) | {"context-manifest.json"}
    assert len(zipped.namelist()) == len(entries) + 1
    for item in entries:
        contents = zipped.read(item["path"])
        assert len(contents) == item["size"] and sha(contents) == item["sha256"], item["path"]
    reference = contract.get("reference_bundle", contract.get("reference_recovery"))
    payload = zipped.read(reference.get("path", reference.get("context_path")))
    assert len(payload) == reference["size"] and sha(payload) == reference["sha256"]
    bundle = output / f"{name}.bundle"
    bundle.write_bytes(payload)
    repo = output / name
    repo.mkdir()
    git(repo, "init", "--quiet")
    git(repo, "bundle", "verify", str(bundle))
    expected = reference.get("head", reference.get("expected_head"))
    git(repo, "-c", "gc.auto=0", "fetch", "--quiet", str(bundle), reference["fetch_ref"])
    git(repo, "checkout", "--quiet", "--detach", expected)
    assert git(repo, "rev-parse", "HEAD").decode().strip() == expected
    assert git(repo, "rev-parse", "HEAD^{tree}").decode().strip() == reference.get("tree", reference.get("expected_tree"))
    git(repo, "fsck", "--full", "--strict")
    parent = contract["execution_parent"]
    parent_attempts = []
    if parent_bundles:
        selector = {"W01": "worker-01", "W02": "worker-02", "W03": "worker-03"}[name[:3]]
        for item in sorted(parent_bundles.rglob("*.bundle")):
            if not any(part == selector for part in item.parts):
                continue
            verify = subprocess.run(["git", "-C", str(repo), "bundle", "verify", str(item)],
                                    capture_output=True, text=True, check=False)
            if verify.returncode == 0:
                git(repo, "bundle", "unbundle", str(item))
            parent_attempts.append({"bundle": item.name, "sha256": sha(item.read_bytes()),
                                    "requirements_available": verify.returncode == 0})

    resolved = subprocess.run(["git","-C",str(repo),"rev-parse",parent["head"] + "^{tree}"],
                              capture_output=True,check=False)
    parent_present = resolved.returncode == 0 and resolved.stdout.decode().strip() == parent["tree"]
    return repo, contract, zipped, {"archive_sha256": spec["sha256"], "verified_entries": len(entries),
                             "reference": expected, "original_worker_parent_present": parent_present,
                             "control": contract["id"], "parent_custody_attempts": parent_attempts}


def checked(repo, item):
    """Lee únicamente los bytes identificados por revisión, ruta, blob y modo."""
    revision, rel = item["revision"], canonical(item["path"])
    listing = git(repo, "ls-tree", revision, "--", rel).decode().strip()
    assert listing == f"{item['mode']} blob {item['blob']}\t{rel}", rel
    data = git(repo, "show", f"{revision}:{rel}")
    assert len(data) == item["size"] and sha(data) == item["sha256"], rel
    return data


def compose(worktree, base_repo, ref, rows, zipped, evidence):
    """Coloca las variantes exactas y mide la reversión en el índice del laboratorio."""
    git(base_repo, "worktree", "add", "--quiet", "--detach", str(worktree), ref)
    members, static = [], {}
    for item in rows:
        rel = canonical(item["path"])
        target = worktree / rel
        assert not target.is_symlink() and target.resolve() == target
        raw = zipped.read(item["context_path"])
        assert len(raw) == item["size"] and sha(raw) == item["sha256"], rel
        if item.get("blob"):
            assert git_blob(raw) == item["blob"], rel
        if item.get("retained"):
            assert target.read_bytes() == raw, rel
        elif item.get("preimage"):
            frozen = target.read_bytes()
            assert sha(frozen) == item["preimage"]["sha256"] and len(frozen) == item["preimage"]["size"], rel
        if not item.get("retained"):
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_bytes(raw)
            target.chmod(int(item["mode"][-3:], 8))
        actual_mode = "100755" if target.stat().st_mode & stat.S_IXUSR else "100644"
        assert item["mode"] == actual_mode, rel
        members.append(rel)
        if target.suffix == ".py":
            module = ast.parse(raw, filename=rel)
            imports = {alias.name.split(".")[0] for n in ast.walk(module) if isinstance(n, ast.Import) for alias in n.names}
            imports.update(n.module.split(".")[0] for n in ast.walk(module) if isinstance(n, ast.ImportFrom) and n.module)
            explicit = sorted({n.value for n in ast.walk(module) if isinstance(n, ast.Constant)
                               and isinstance(n.value, str) and n.value.endswith(".py") and "/" in n.value})
            static[rel] = {"imports": sorted(imports), "path_literals": explicit,
                           "historical_path_literals": [p for p in explicit if p.startswith("research/")],
                           "local_imports_missing_from_slice": sorted(imports - sys.stdlib_module_names
                               - {Path(row["path"]).stem for row in rows})}
    git(worktree, "add", "--", *members)
    patch = git(worktree, "diff", "--cached", "--binary")
    assert patch
    patch_path = evidence / f"{worktree.name}.diff"
    patch_path.write_bytes(patch)
    tree = git(worktree, "write-tree").decode().strip()
    git(worktree, "apply", "--cached", "--reverse", str(patch_path))
    assert git(worktree, "write-tree") == git(worktree, "rev-parse", "HEAD^{tree}")
    return {"members": members, "tree": tree, "patch_sha256": sha(patch),
            "index_reversal_exact": True, "static_references": static,
            "consumer_executed": False, "runtime_closure_demonstrated": False}


def replace_once(text, old, new):
    """Rechaza una preimagen distinta en vez de adaptar a ciegas."""
    assert text.count(old) == 1, old
    return text.replace(old, new)


def session_successor(raw):
    """Preserva rutinas y oráculos y retira la entrada de ejecución del candidato."""
    source = raw.decode().split("\ndef execute(", 1)[0]
    for old, new in [
        ("import argparse\n", ""),
        ("ROOT = Path(__file__).resolve().parents[3]\n", ""),
        ("def mock_source():\n    path = ROOT / 'research/worker01/bridge_runtime.py'", "def mock_source(path):"),
        ("def prepare(repo, dest, integrated_repo=None, integrated_ref=None):",
         "def prepare(repo, dest, bridge_runtime, test_contracts, integrated_repo=None, integrated_ref=None):\n"
         "    if not all(path.is_absolute() and path.resolve() == path for path in (repo, dest, bridge_runtime, test_contracts)):\n"
         "        raise ValueError('Explicit canonical paths are required')\n"
         "    ast.parse(test_contracts.read_bytes(), filename=str(test_contracts))"),
        (" + mock_source(),", " + mock_source(bridge_runtime),"),
    ]:
        source = replace_once(source, old, new)
    ast.parse(source)
    return source


def audio_successor(raw):
    """Inyecta entradas y herramientas; no carga módulos ni procesa medios al importar."""
    source = raw.decode().split("\nif __name__", 1)[0]
    start, end = source.index("HERE = "), source.index("\ndef sha")
    source = source[:start] + source[end:]
    for old, new in [
        ("import argparse\n", ""), ("import importlib.util\n", ""),
        ("def section(packet):", "def section(packet, media):"),
        ("def inspect(path):", "def inspect(path, media):"),
        ("section(packet)", "section(packet, media)"),  # Se trata en bloque por los dos usos.
        ("def characterize(output, report):", "def characterize(output, report, prior_report, fixtures, ffmpeg, ffprobe, media):"),
    ]:
        if old == "section(packet)":
            assert source.count(old) == 2
            source = source.replace(old, new)
        else:
            source = replace_once(source, old, new)
    a, b = source.index("    prior = json.loads"), source.index("    for name, path in fixtures.items()")
    source = source[:a] + (
        "    paths = (output, report, prior_report, ffmpeg, ffprobe, *fixtures.values())\n"
        "    if not all(path.is_absolute() and path.resolve() == path for path in paths):\n"
        "        raise ValueError('Explicit canonical paths are required')\n"
        "    if set(fixtures) != {'forward', 'reverse'}:\n"
        "        raise ValueError('Both explicit source fixtures are required')\n"
        "    fixtures = dict(fixtures)\n"
        "    prior = json.loads(prior_report.read_text(encoding='utf-8'))\n"
    ) + source[b:]
    source = source.replace("MEDIA.", "media.").replace("inspect(path) for", "inspect(path, media) for")
    source = source.replace("['ffmpeg',", "[str(ffmpeg),").replace("['ffprobe',", "[str(ffprobe),")
    source = source.replace("        'ffprobe',", "        str(ffprobe),")
    ast.parse(source)
    return source


def strip_docstrings(source):
    """Descarta únicamente docstrings para comparar el AST de una normalización."""
    class WithoutDocstrings(ast.NodeTransformer):
        def generic_visit(self, node):
            if isinstance(node, (ast.Module, ast.ClassDef, ast.FunctionDef, ast.AsyncFunctionDef)):
                if ast.get_docstring(node, clean=False) is not None:
                    node.body.pop(0)
            return super().generic_visit(node)
    return ast.dump(WithoutDocstrings().visit(ast.parse(source)))


def check_quality(task, repo, phase, parent, evidence):
    """Coteja localizadores y sucesores sin ejecutar los consumidores."""
    matches = list(ROOT.glob(f".agents/workspace/**/{task['id']}"))
    base, = matches
    ledger = read_json((base / "manifest_locator_dispositions.json").read_bytes())
    expected = 115 if task["id"].endswith("Q01-07") else 64
    assert ledger["count"] == len(ledger["records"]) == expected
    decisions_raw = (base / "reserved_execution_decisions.json").read_bytes()
    decisions = read_json(decisions_raw)
    assert decisions["prohibited_operations_executed"] == 0
    assert len(decisions["operations"]) == (6 if expected == 115 else 2)
    behavior = read_json((base / "behavior_preservation.json").read_bytes())
    syntax = {}
    for spec in behavior["normalizations"]:
        path = ROOT / canonical(spec["candidate_path"])
        data = path.read_bytes()
        assert sha(data) == spec["postimage"]["sha256"]
        prior = git(repo, "show", f"{parent}:{canonical(spec['source'])}")
        assert sha(prior) == spec["preimage"]["sha256"] and strip_docstrings(prior) == strip_docstrings(data)
        syntax[path.name] = {"sha256": sha(data), "ast_excluding_docstrings_equal": True}
    assert len(syntax) == (2 if expected == 115 else 1)
    cache = {}
    def blob(revision, name):
        key = revision, name
        if key not in cache:
            proc = subprocess.run(["git", "-C", str(repo), "show", f"{revision}:{name}"],
                                  capture_output=True, check=False)
            cache[key] = proc.stdout if proc.returncode == 0 else None
        return cache[key]

    paths = []
    for row in ledger["records"]:
        path = canonical(row["manifest"])
        frozen = blob(row["manifest_revision"], path)
        matches = False
        if frozen is not None and sha(frozen) == row["sha256"]:
            lines = frozen.decode().splitlines()
            matches = all(0 < loc["line"] <= len(lines) and lines[loc["line"]-1] == loc["text"]
                          for loc in row["observed_lines"])
        authority = row["historical_locator"]
        payload = blob(authority["revision"], canonical(authority["path"]))
        paths.append({"source": canonical(row["source"]), "manifest": path,
                      "frozen_lines_match": matches, "authority_bytes_match":
                      payload is not None and sha(payload) == authority["sha256"],
                      "disposition": row["decision"], "record": row})
    assert len({json.dumps(row["record"],sort_keys=True) for row in paths}) == expected
    write(evidence / f"{task['id']}-locators.json", paths)
    return {"locators_reviewed": len(paths), "frozen_lines_match": sum(r["frozen_lines_match"] for r in paths),
            "authority_bytes_match": sum(r["authority_bytes_match"] for r in paths),
            "reserved_operations": len(decisions["operations"]),
            "reserved_register_sha256": sha(decisions_raw), "successor_ast": syntax,
            "worker_parent_present": phase["original_worker_parent_present"],
            "consumers_executed": False}


def reversible_proposal(repo, phase, key, source_files, evidence, lab):
    """Materializa el sucesor sin reemplazar su original y comprueba reversión."""
    view = lab / key
    git(repo, "worktree", "add", "--quiet", "--detach", str(view), phase["reference"])
    folder = view / "coordination-proposals" / key
    folder.mkdir(parents=True)
    for name, data in source_files.items():
        (folder / name).write_bytes(data)
    git(view, "add", "--", str(folder.relative_to(view)))
    patch = evidence / f"{key}.diff"
    patch.write_bytes(git(view, "diff", "--cached", "--binary"))
    tree = git(view, "write-tree").decode().strip()
    git(view, "apply", "--cached", "--reverse", str(patch))
    assert git(view, "write-tree") == git(view, "rev-parse", "HEAD^{tree}")
    return {"tree": tree, "patch_sha256": sha(patch.read_bytes()), "index_reversal_exact": True}


def media_proposal(raw):
    """Propone usar el resolvedor antes de pasar al consumidor, sin ejecutar la ruta."""
    source = raw.decode().split("def main():", 1)[0]
    source += """
def prepare_media_inputs(root, identity_records, requests):
    from media_input_resolution import resolve_media
    return resolve_media(root, identity_records, requests)
"""
    ast.parse(source)
    return source.encode()


def main():
    """Procesa laboratorios separados y emite una evidencia por frontera."""
    parser = argparse.ArgumentParser()
    parser.add_argument("originals", type=Path)
    parser.add_argument("lab", type=Path)
    parser.add_argument("evidence", type=Path)
    parser.add_argument("--parent-bundles", type=Path)
    args = parser.parse_args()
    args.lab.mkdir(); args.evidence.mkdir()
    references = {}; results = {}
    for code in ("W01-ASIS-0007", "W02-ASIS-0008", "W03-ASIS-0006"):
        repo, contract, zipped, phase = context(args.originals, args.lab, code, args.parent_bundles)
        references[code] = phase
        for task in contract["tasks"]:
            key = task["id"]
            if key.endswith("Q03-07"):
                continue
            if code.startswith("W03"):
                results[key] = check_quality(task, repo, phase, contract["execution_parent"]["head"], args.evidence)
                continue
            if code.startswith("W02"):
                scope = task["integration_scope"]
                if key.endswith("D01-09"):
                    overlay = zipped.read("coordination/desktop_locator_overlay_original.json")
                    frozen = zipped.read("coordination/desktop_manifest_original.json")
                    topology = read_json(zipped.read("coordination/proposed_topology_identities.json"))
                    targets = {row["path"]: (row["mode"], zipped.read(row["context_path"]))
                               for row in topology["entries"]}
                    resolved = resolve_locators(overlay, frozen, targets, scope["locator_keys"])
                    assert len(resolved) == scope["count"]
                    for original in read_json(overlay).values():
                        active = original["active_candidate"]
                        src = canonical(active["source"])
                        rev = active["frozen_revision"]
                        expected = active["original_identity"]
                        checked(repo, {"revision": rev, "path": src, "mode": active["original_mode"],
                                       "blob": expected["git_blob"], **expected})
                    for control in (lambda: resolve_locators(overlay, frozen, {}, scope["locator_keys"]),
                                    lambda: resolve_locators(overlay, frozen, targets, scope["locator_keys"] + [scope["locator_keys"][0]]),
                                    lambda: resolve_locators(b'{"dup":1,"dup":2}', frozen, targets, scope["locator_keys"])):
                        try:
                            control()
                        except ValueError:
                            continue
                        raise AssertionError("Negative locator control accepted")
                    write(args.evidence / f"{key}-locators.json", resolved)
                    results[key] = {"locators": len(resolved), "negative_controls": 3, "frozen_git_identities": len(resolved), "consumer_executed": False}
                else:
                    rows = list(scope["slice"])
                    if "focal_variant" in scope:
                        rows.append(scope["focal_variant"])
                    results[key] = compose(args.lab / key, repo, phase["reference"], rows, zipped, args.evidence)
                continue
            scope = task["adaptation_scope"]
            inputs = [checked(repo, item) for item in scope["input_identities"]]
            if key.endswith("R01-08"):
                entries = scope["media_identity_records"]
                for row in entries:
                    checked(repo, row)
                requested = [row["path"] for row in entries]
                records = resolve_media(repo, entries, requested)
                assert len(records) == 14 and len({r["context"] for r in records if r["path"].endswith("index.m3u8")}) == 2
                for names in (["index.m3u8"], ["../" + requested[0]], [requested[0]] * 2):
                    try:
                        resolve_media(repo, entries, names)
                    except ValueError:
                        continue
                    raise AssertionError("Negative media locator control accepted")
                write(args.evidence / f"{key}-media.json", records)
                proposal = media_proposal(inputs[0])
                name = "media_characterize_with_explicit_resolution.py"
                (args.evidence / name).write_bytes(proposal)
                results[key] = {"media_identities": len(records), "negative_controls": 3, "consumer_executed": False}
                results[key].update(reversible_proposal(repo, phase, key, {
                    name: proposal,
                    "media_input_resolution.py": (RUN / "successors/media_input_resolution.py").read_bytes(),
                    "manifest_locator_resolution.py": (RUN / "successors/manifest_locator_resolution.py").read_bytes(),
                }, args.evidence, args.lab))
            else:
                successor = session_successor(inputs[0]) if key.endswith("R02-08") else audio_successor(inputs[0])
                (args.evidence / scope["successor"]).write_text(successor, encoding="utf-8")
                after = ast.parse(successor)
                before = ast.parse(inputs[0])
                def assertions(module):
                    # La inyección explícita renombra MEDIA sin cambiar el predicado.
                    return Counter(ast.dump(n).replace("id='MEDIA'", "id='media'")
                                   for n in ast.walk(module) if isinstance(n, ast.Assert))
                expected_assertions = assertions(before)
                actual_assertions = assertions(after)
                assert expected_assertions == actual_assertions
                results[key] = {"verified_inputs": len(inputs), "assertions_preserved": sum(actual_assertions.values()),
                                "consumer_executed": False, "successor_sha256": sha(successor.encode())}
                results[key].update(reversible_proposal(repo, phase, key,
                    {scope["successor"]: successor.encode()}, args.evidence, args.lab))
    assert len(results) == 8 and all(not record.get("consumer_executed", False) for record in results.values())
    write(args.evidence / "laboratory.json", {"contexts": references, "tasks": results,
          "worker_dispatches_reactivated": False, "bld07_changed": False, "ota_executed": False})


if __name__ == "__main__":
    main()
