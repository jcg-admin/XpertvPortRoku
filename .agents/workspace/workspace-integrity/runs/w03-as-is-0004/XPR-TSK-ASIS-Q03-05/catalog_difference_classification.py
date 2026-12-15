"""Clasifica diferencias léxicas sin regenerar catálogos."""

import argparse
from collections import Counter, defaultdict
import hashlib
import importlib.util
import json
import os
from pathlib import Path
import re
import subprocess
import sys


TOOLS = ('structure', 'transports')
MUTATION_EVENTS = {
    'os.mkdir', 'os.remove', 'os.rmdir', 'os.rename', 'os.link',
    'os.symlink', 'os.chmod', 'os.chown', 'os.truncate', 'os.utime',
}
PROCESS_EVENTS = {
    'subprocess.Popen', 'os.system', 'os.exec', 'os.posix_spawn',
    'os.fork', 'os.forkpty', 'os.spawn',
}
WRITE_FLAGS = (
    os.O_WRONLY | os.O_RDWR | os.O_CREAT | os.O_TRUNC | os.O_APPEND
)


def digest(content: bytes) -> str:
    """Calcula la identidad de una población o fuente."""
    return hashlib.sha256(content).hexdigest()


def signature(row: tuple, tool: str) -> tuple:
    """Retira sólo los localizadores explícitos de línea de la firma."""
    path, first, second, kind, target = row
    if tool == 'structure':
        target = re.sub(r'(@[^@]+):\d+$', r'\1:<line>', target)
        return path, second, kind, target
    return path, first, kind, target


def group_rows(difference: Counter, tool: str) -> dict:
    """Conserva la multiplicidad al agrupar filas por firma léxica."""
    grouped = defaultdict(list)
    for row, count in difference.items():
        grouped[signature(row, tool)].extend([row] * count)
    return grouped


def classify(expected: list, observed: list, tool: str) -> dict:
    """Clasifica altas y bajas sin inferir equivalencia funcional."""
    recorded = Counter(expected)
    current = Counter(observed)
    added = current - recorded
    removed = recorded - current
    additions = group_rows(added, tool)
    removals = group_rows(removed, tool)
    causes = []
    for key in sorted(additions.keys() | removals.keys()):
        new_rows, old_rows = additions[key], removals[key]
        if len(new_rows) == len(old_rows) == 1:
            category = 'unique_locator_shift_compatible'
        elif new_rows and old_rows:
            category = 'ambiguous_lexical_pairing'
        else:
            category = 'unmatched_lexical_signature'
        causes.append({
            'file': key[0], 'relation': key[2], 'signature': list(key),
            'cause': category, 'added': new_rows, 'removed': old_rows,
        })
    totals = defaultdict(lambda: {'added': 0, 'removed': 0, 'groups': 0})
    per_file = defaultdict(lambda: {'added': 0, 'removed': 0})
    per_relation = defaultdict(lambda: {'added': 0, 'removed': 0})
    for group in causes:
        additions_count = len(group['added'])
        removals_count = len(group['removed'])
        totals[group['cause']]['added'] += additions_count
        totals[group['cause']]['removed'] += removals_count
        totals[group['cause']]['groups'] += 1
        per_file[group['file']]['added'] += additions_count
        per_file[group['file']]['removed'] += removals_count
        per_relation[group['relation']]['added'] += additions_count
        per_relation[group['relation']]['removed'] += removals_count
    return {
        'recorded_rows': len(expected), 'observed_rows': len(observed),
        'added_rows': sum(added.values()),
        'removed_rows': sum(removed.values()),
        'content_equal': recorded == current,
        'classification': dict(totals), 'per_file': dict(per_file),
        'per_relation': dict(per_relation), 'groups': causes,
    }


def verify_discriminants() -> dict:
    """Conserva los tres controles históricos de clasificación."""
    recorded = [('p', 'f', '1', 'client', 'A')]
    observed = [('p', 'f', '1', 'client', 'B')]
    assert len(recorded) == len(observed)
    assert not classify(recorded, observed, 'transports')['content_equal']
    observed = [('p', 'f', '2', 'client', 'A')]
    unique = classify(recorded, observed, 'transports')['classification']
    assert unique['unique_locator_shift_compatible']['groups'] == 1
    recorded = [('p', 'f', '1', 'client', 'A'),
                ('p', 'f', '2', 'client', 'A')]
    observed = [('p', 'f', '3', 'client', 'A'),
                ('p', 'f', '4', 'client', 'A')]
    ambiguous = classify(recorded, observed, 'transports')['classification']
    assert ambiguous['ambiguous_lexical_pairing']['groups'] == 1
    return {
        'equal_count_different_content': 'PASS', 'unique_shift': 'PASS',
        'ambiguous_pairing': 'PASS',
    }


def legacy_guard(environment: dict, path_identity: bool) -> str:
    """Conserva la precedencia mínima sin conceder activación."""
    if environment.get('NODE_PATH') or environment.get('NODE_OPTIONS'):
        return 'environment_denial'
    if not path_identity:
        return 'path_denial'
    return 'model_pass_only'


def verify_legacy() -> list:
    """Comprueba los cuatro casos del modelo puro original."""
    cases = [
        ({'NODE_PATH': 'synthetic'}, False, 'environment_denial'),
        ({'NODE_OPTIONS': 'synthetic'}, False, 'environment_denial'),
        ({}, False, 'path_denial'), ({}, True, 'model_pass_only'),
    ]
    result = []
    for environment, path_identity, expected in cases:
        actual = legacy_guard(environment, path_identity)
        assert actual == expected
        result.append({
            'env': environment, 'path_match': path_identity,
            'expected': expected, 'observed': actual,
        })
    return result


def git_read(repository: Path, *arguments: str) -> bytes:
    """Consulta exclusivamente objetos Git locales antes del guard."""
    return subprocess.check_output(['git', '-C', str(repository), *arguments])


def capture_inputs(repository: Path, scope: str) -> list:
    """Fija identidades y carga las funciones léxicas, no sus CLI."""
    revision = git_read(repository, 'rev-parse', 'HEAD').decode().strip()
    inputs = []
    for tool in TOOLS:
        source = repository / '.agents/tools' / (tool + '.py')
        record = repository / 'research/runs' / (tool + '.tsv')
        last = git_read(
            repository, 'log', '-1', '--format=%H', 'HEAD', '--',
            str(record.relative_to(repository)),
        ).decode().strip()
        raw = record.read_bytes()
        specification = importlib.util.spec_from_file_location(
            scope + '_' + tool, source
        )
        module = importlib.util.module_from_spec(specification)
        specification.loader.exec_module(module)
        inputs.append((scope, tool, raw, module, {
            'revision': revision, 'tool_sha256': digest(source.read_bytes()),
            'recorded_sha256': digest(raw), 'catalog_last_commit': last,
        }))
    return inputs


def install_read_only_guard(blocked_events: list) -> None:
    """Rechaza procesos, red y mutación durante las funciones léxicas."""
    def audit(event, arguments):
        """Impide efectos del analizador fuera de las lecturas."""
        forbidden = (
            event in PROCESS_EVENTS or event.startswith('socket.')
            or event in MUTATION_EVENTS
        )
        if event == 'open' and arguments[2] & WRITE_FLAGS:
            forbidden = True
        if forbidden:
            blocked_events.append(event)
            raise PermissionError(event)

    sys.addaudithook(audit)


def reproduce(baseline: Path, reference: Path, active: Path) -> dict:
    """Reproduce la población completa sin escribir los catálogos."""
    sys.dont_write_bytecode = True
    inputs = capture_inputs(baseline, 'baseline')
    inputs += capture_inputs(reference, 'reference')
    source_path = active / 'build/toolchain/native_activation.py'
    legacy_source = source_path.read_bytes()
    source_text = legacy_source.decode()
    assert source_text.index('NODE_OPTIONS') < source_text.index(
        'Node no corresponde a la resolución PATH'
    )
    blocked_events = []
    install_read_only_guard(blocked_events)
    controls = verify_discriminants()
    observations, populations = [], {}
    for scope, tool, raw, module, metadata in inputs:
        header, *lines = raw.decode().splitlines()
        expected = [tuple(line.split('\t')) for line in lines]
        actual = [tuple(map(str, row)) for row in module.inventory()]
        populations[(scope, tool)] = actual
        rendered = (header + '\n' + '\n'.join(
            '\t'.join(row) for row in actual
        ) + '\n').encode()
        summary = classify(expected, actual, tool)
        summary.update(
            metadata, tool=tool, scope=scope,
            observed_sha256=digest(rendered), byte_equal=raw == rendered,
        )
        observations.append(summary)
    for tool in TOOLS:
        summary = classify(
            populations[('baseline', tool)], populations[('reference', tool)],
            tool,
        )
        summary.update(tool=tool, scope='baseline_vs_candidate_observed')
        observations.append(summary)
    return {
        'observations': observations, 'controls': controls,
        'legacy': verify_legacy(),
        'legacy_source_sha256': digest(legacy_source),
        'blocked_events': blocked_events,
        'limits': (
            'Unique lexical signature pairing is compatible with locator '
            'drift; not proof of same semantic behavior. Unmatched signatures '
            'are observable lexical differences, not necessarily product '
            'logic changes; ambiguous multiset pairs are not forced.'
        ),
    }


def main() -> None:
    """Carga revisiones explícitas y emite el informe original normalizado."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('baseline', type=Path)
    parser.add_argument('reference', type=Path)
    parser.add_argument('active', type=Path)
    args = parser.parse_args()
    result = reproduce(args.baseline, args.reference, args.active)
    print(json.dumps(result, ensure_ascii=False, indent=2))


if __name__ == '__main__':
    main()
