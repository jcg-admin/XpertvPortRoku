"""Empaqueta fuentes adjudicadas y verifica sus propias identidades."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import sys
from tempfile import TemporaryDirectory
import zipfile

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT/'.agents/tools'))
import packages
sys.path.insert(0, str(ROOT / "build/roku-only"))
from build_candidate import roku_version


def identity(data):
    return {'bytes': len(data), 'sha256': hashlib.sha256(data).hexdigest()}


def inventory(stage):
    return {name: {'size': len(data), 'sha256': identity(data)['sha256']}
            for name, data in packages.members(stage)}


def require_roku_gate(evidence, revision, digest):
    if evidence is None:
        raise ValueError("Owned Roku requires Quality Gate evidence")
    gate = ROOT / "build/roku/verify_qualification_gate.py"
    result = subprocess.run(
        [sys.executable, "-B", "-E", "-s", str(gate), str(evidence),
         "--revision", revision, "--action", "packaging", "--package-authorization-sha256", digest],
        capture_output=True, text=True, check=False,
    )
    if result.returncode:
        raise ValueError("Owned Roku Quality Gate denied packaging: " +
                         (result.stdout or result.stderr).strip())


def unique_members(pairs):
    content = {}
    for key, value in pairs:
        if key in content:
            raise ValueError(f"Duplicate authorization field: {key}")
        content[key] = value
    return content


def validate_owned_contract(record):
    """Sólo la primera construcción puede prescindir del hash de un ZIP previo."""
    fields = {"revision", "profile", "version", "inputs"}
    mode = record.get("mode", "rebuild")
    if "mode" in record:
        fields.add("mode")
    if mode == "rebuild":
        fields.add("output")
    if mode not in {"first_construction", "rebuild"} or record.keys() != fields:
        raise ValueError("Invalid owned Roku authorization fields or mode")
    inputs = record["inputs"]
    if not isinstance(inputs, dict) or not inputs:
        raise ValueError("Invalid owned Roku authorization inputs")
    for metadata in inputs.values():
        if (not isinstance(metadata, dict) or metadata.keys() != {"size", "sha256"}
                or type(metadata["size"]) is not int or metadata["size"] < 0
                or not isinstance(metadata["sha256"], str)
                or not re.fullmatch(r"[0-9a-f]{64}", metadata["sha256"])):
            raise ValueError("Invalid owned Roku authorization input identity")
    if mode == "rebuild":
        output = record["output"]
        if (not isinstance(output, dict) or output.keys() != {"bytes", "sha256"}
                or type(output["bytes"]) is not int or output["bytes"] <= 0
                or not isinstance(output["sha256"], str)
                or not re.fullmatch(r"[0-9a-f]{64}", output["sha256"])):
            raise ValueError("Invalid owned Roku authorization output identity")
    return mode


def read_owned_contract(raw):
    """Aplica el mismo contrato en la inspección y en la construcción."""
    record = json.loads(raw, object_pairs_hook=unique_members)
    if not isinstance(record, dict):
        raise ValueError("Invalid owned Roku authorization fields or mode")
    mode = validate_owned_contract(record)
    return record, mode


def compare_owned_plan(stage, contract, revision):
    """Compara el inventario real; no admite ni genera un distribuible."""
    raw = contract.read_bytes()
    record, _ = read_owned_contract(raw)
    if not re.fullmatch("[0-9a-f]{40}", revision) or record["revision"] != revision:
        raise ValueError("Contract revision differs from the prepared revision")
    if (record["profile"] != "owned-roku" or record["version"] != roku_version(stage)):
        raise ValueError("Contract profile or manifest version differs")
    expected = record["inputs"]
    actual = inventory(stage)
    missing = sorted(expected.keys() - actual.keys())
    unexpected = sorted(actual.keys() - expected.keys())
    shared = sorted(actual.keys() & expected.keys())
    changed = {
        name: [field for field in ("size", "sha256") if actual[name][field] != expected[name][field]]
        for name in shared if actual[name] != expected[name]
    }
    return {
        "revision": revision,
        "profile": record["profile"],
        "version": record["version"],
        "contract_sha256": identity(raw)["sha256"],
        "expected_files": len(expected),
        "prepared_files": len(actual),
        "matched_files": len(shared) - len(changed),
        "missing": missing, "unexpected": unexpected, "changed": changed,
        "matches": not (missing or unexpected or changed),
        "authorization": "NOT_EVALUATED",
        "package_generated": False,
    }


def pack(stage, output, authorization, digest, revision, profile, *, gate_evidence=None):
    owned = profile == "owned-roku"
    if owned:
        require_roku_gate(gate_evidence, revision, digest)
    elif gate_evidence is not None:
        raise ValueError("Quality Gate evidence is only accepted for owned Roku packaging")
    stage, output, authorization = (Path(p).absolute() for p in
                                     (stage, output, authorization))
    for path in (stage, output, authorization):
        if path.resolve() != path:
            raise ValueError(f'Ruta indirecta: {path}')
    if not stage.is_dir() or not output.parent.is_dir():
        raise ValueError('Se requieren directorios existentes')
    if output.is_relative_to(stage) or output.exists():
        raise ValueError('Destino nuevo externo al staging requerido')
    raw = authorization.read_bytes()
    if not re.fullmatch('[a-f0-9]{64}', digest) or identity(raw)['sha256'] != digest:
        raise ValueError('Identidad de autorización distinta')
    record, mode = read_owned_contract(raw) if owned else (json.loads(raw), "rebuild")
    if not re.fullmatch('[a-f0-9]{40}', revision) or (record['revision'], record['profile']) != (revision, profile):
        raise ValueError('Revisión o perfil no autorizado')
    subprocess.run(['git', '-C', str(ROOT), 'merge-base', '--is-ancestor',
                    revision, 'HEAD'], check=True)
    if owned:
        version = roku_version(stage)
        if record.get("version") != version or output.name != f"XuperTV-Roku-{version}.zip":
            raise ValueError("Owned Roku version or output name differs")
    expected = record['inputs']
    if owned and "NOTICE.txt" not in expected:
        raise ValueError("Missing owned Roku notice")
    if inventory(stage) != expected:
        raise ValueError('Identidades de entrada distintas')
    # Copiar sólo miembros adjudicados y verificar nuevamente en privado.
    with TemporaryDirectory(dir=output.parent) as directory:
        private = Path(directory)/'inputs'; private.mkdir()
        for name, data in packages.members(stage):
            dest = private/name
            dest.parent.mkdir(parents=True, exist_ok=True)
            dest.write_bytes(data)
        if inventory(private) != expected:
            raise ValueError('Identidades de entrada privadas distintas')
        temporary = Path(directory)/'Channel.zip'
        build = packages.build_canonical if owned else packages.build
        build(private, temporary)
        with zipfile.ZipFile(temporary) as archive:
            if archive.testzip() is not None:
                raise ValueError('CRC incorrecto')
            names = archive.namelist()
            if len(names) != len(set(names)):
                raise ValueError('Entradas duplicadas')
            actual = {name: {'size': len(data), 'sha256': identity(data)['sha256']}
                      for name in names for data in [archive.read(name)]}
            if actual != expected:
                raise ValueError('Contenido ZIP distinto de entradas')
        actual = identity(temporary.read_bytes())
        if mode == 'rebuild' and actual != record['output']:
            raise ValueError('Identidad de salida distinta')
        # Enlace exclusivo en el mismo sistema de archivos: no reemplazo.
        os.link(temporary, output)
    if mode == "first_construction":
        return dict(actual, git_revision=revision, version=version, mode=mode,
                    qualification="NOT_VERIFIED", distribution="NOT_RUN")
    return actual


if __name__ == '__main__':
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('stage', nargs='?'); p.add_argument('output', nargs='?')
    p.add_argument('authorization', nargs='?')
    p.add_argument('--authorization-sha256'); p.add_argument('--revision'); p.add_argument('--profile')
    p.add_argument('--gate-evidence', type=Path)
    p.add_argument('--check-plan', type=Path)
    a = p.parse_args()
    if a.check_plan is not None:
        if not a.stage or not a.revision or any(
                (a.output, a.authorization, a.authorization_sha256, a.profile, a.gate_evidence)):
            p.error("Plan comparison requires only the stage, contract and revision")
        try:
            report = compare_owned_plan(Path(a.stage), a.check_plan, a.revision)
        except (OSError, ValueError, RecursionError) as error:
            p.error(str(error))
        print(json.dumps(report, indent=2))
        raise SystemExit(0 if report["matches"] else 1)
    if not all((a.stage, a.output, a.authorization, a.authorization_sha256, a.revision, a.profile)):
        p.error('Indicar staging, destino, autorización, digest, revisión y perfil')
    print(json.dumps(pack(a.stage, a.output, a.authorization, a.authorization_sha256,
                          a.revision, a.profile, gate_evidence=a.gate_evidence)))
