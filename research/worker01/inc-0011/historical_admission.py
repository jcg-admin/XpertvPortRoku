"""Admitir un ZIP histórico autorizado antes de publicar localmente."""
import argparse
import hashlib
import json
import os
import stat
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
POLICY = HERE / 'admission-policy.json'
POLICY_SHA = '4e55286dca43cdde529f631082c545c67f82f6734224907970c898df2a5487a7'
BUILDER = HERE.parent / 'inc-0010' / 'historical_builder.py'


def require(condition, reason):
    if not condition:
        raise ValueError(reason)


def sha(data):
    return hashlib.sha256(data).hexdigest()


def read_policy(path=POLICY):
    raw = path.read_bytes()
    require(sha(raw) == POLICY_SHA, 'Política de admisión no autorizada')
    return json.loads(raw)


def check_profile(raw, artifact, record):
    require(sha(raw) == record['profile_sha256'], 'SHA-256 del perfil')
    profile = json.loads(raw)
    require(profile['id'] == artifact and profile['kind'] == 'historical',
            'Identidad del artefacto')
    require(profile['source_revision'] == record['source_revision'] and
            all(e['revision'] == record['source_revision']
                for e in profile['entries']), 'Revisión del perfil')
    return profile


def git_environment():
    # No admitir sustituciones transparentes de objetos Git.
    return dict(os.environ, GIT_NO_REPLACE_OBJECTS='1')


def resolve_revision(repo, revision):
    return subprocess.check_output(
        ['git', '-C', str(repo), 'rev-parse', '--verify',
         '--end-of-options', revision + '^{commit}'],
        env=git_environment(), timeout=30).decode().strip()


def construct(repo, profile, staged):
    raw = subprocess.check_output(
        [sys.executable, '-B', str(BUILDER), str(repo), str(profile),
         str(staged)], env=git_environment(), timeout=120)
    return json.loads(raw)


def check_result(path, record):
    require(path.exists() and not path.is_symlink() and
            stat.S_ISREG(path.stat().st_mode), 'Salida no regular o ausente')
    require(path.stat().st_size == record['expected_size'], 'Tamaño histórico')
    require(sha(path.read_bytes()) == record['expected_sha256'],
            'SHA-256 histórico')


def publish(staged, output):
    # Mismo sistema de archivos; creación atómica sin reemplazo.
    os.link(staged, output, follow_symlinks=False)


def admit(repo, artifact, profile, output):
    policy = read_policy()
    require(artifact in policy['approved_profiles'], 'Artefacto no autorizado')
    record = policy['approved_profiles'][artifact]
    require(not os.path.lexists(output), 'Destino existente')
    raw = profile.read_bytes()
    check_profile(raw, artifact, record)
    require(resolve_revision(repo, record['source_revision']) ==
            record['source_revision'], 'Revisión Git no autorizada')
    # Snapshot privado del perfil aprobado; no releer una ruta mutable.
    with tempfile.TemporaryDirectory(prefix='.historical-',
                                     dir=output.parent) as temporary:
        stage = Path(temporary)
        snapshot = stage / 'profile.json'
        snapshot.write_bytes(raw)
        candidate = stage / 'candidate.zip'
        construction = construct(repo, snapshot, candidate)
        # No confiar en los campos de stdout para la aceptación.
        check_result(candidate, record)
        require(construction['id'] == artifact and construction['entries'] == 72
                and construction['size'] == record['expected_size'] and
                construction['sha256'] == record['expected_sha256'],
                'Informe de construcción incompatible')
        publish(candidate, output)
    return {'artifact': artifact, 'profile_sha256': record['profile_sha256'],
            'source_revision': record['source_revision'],
            'policy_sha256': POLICY_SHA, 'size': record['expected_size'],
            'sha256': record['expected_sha256'], 'construction': construction,
            'validation': 'constructor verified',
            'acceptance': 'historical identity verified independently',
            'publication': 'local atomic no-replace'}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('repo', type=Path)
    parser.add_argument('artifact', choices=('ART-003', 'ART-004'))
    parser.add_argument('profile', type=Path)
    parser.add_argument('output', type=Path)
    args = parser.parse_args()
    try:
        report = admit(args.repo.resolve(), args.artifact,
                       args.profile, args.output.absolute())
        print(json.dumps(report, sort_keys=True))
    except (ValueError, KeyError, TypeError, OSError, RuntimeError,
            subprocess.SubprocessError) as error:
        print(f'Admisión rechazada: {error}', file=sys.stderr)
        return 1
    return 0


if __name__ == '__main__':
    sys.exit(main())
