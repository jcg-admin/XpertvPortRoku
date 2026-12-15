"""Comprueba correspondencias de líneas, no equivalencia semántica."""

import argparse
from collections import Counter
from difflib import SequenceMatcher
import hashlib
import json
from pathlib import Path
import re
import subprocess


APPLICATION = 'XuperTV Roku vmanguangua fixed/'
TARGET_LOCATOR = re.compile(r'@(.+):(\d+)$')


def digest(content):
    """Conserva ausencia explícita e identidad SHA-256 de fuente."""
    return None if content is None else hashlib.sha256(content).hexdigest()


def read_git_source(repository: Path, revision: str, path: str):
    """Lee una fuente auténtica sin escribir ni modificar referencias."""
    outcome = subprocess.run(
        ['git', '-C', str(repository), 'show',
         f'{revision}:{APPLICATION}{path}'], capture_output=True,
    )
    return outcome.stdout if outcome.returncode == 0 else None


def matching_lines(original: bytes, current: bytes) -> dict:
    """Relaciona bloques de líneas iguales con sus localizadores."""
    matches = {}
    matcher = SequenceMatcher(
        None, original.splitlines(), current.splitlines(), autojunk=False
    )
    for old_index, new_index, length in matcher.get_matching_blocks():
        for offset in range(length):
            matches[old_index + offset + 1] = new_index + offset + 1
    return matches


class SourceCorrespondence:
    """Agrupa lecturas Git y reutiliza mapas por archivo de una revisión."""

    def __init__(self, repository: Path, recorded: str, observed: str):
        """Fija las dos revisiones para la comparación de fuentes."""
        self.repository = repository
        self.recorded = recorded
        self.observed = observed
        self.maps = {}
        self.provenance = {}

    def load(self, path: str, record_identity=False) -> None:
        """Obtiene un mapa de líneas y, si se solicita, sus identidades."""
        original = read_git_source(self.repository, self.recorded, path)
        current = read_git_source(self.repository, self.observed, path)
        if record_identity:
            self.provenance[path] = {
                'record_source_sha256': digest(original),
                'observed_source_sha256': digest(current),
                'identical': original == current and original is not None,
            }
        if original is not None and current is not None:
            self.maps[path] = matching_lines(original, current)

    def target_status(self, original: str, current: str) -> str:
        """Comprueba el destino explícito cuando ambos lados lo contienen."""
        old_target = TARGET_LOCATOR.search(original)
        new_target = TARGET_LOCATOR.search(current)
        if not (old_target and new_target):
            return 'not_applicable'
        target_file = old_target.group(1)
        if target_file not in self.maps:
            self.load(target_file)
        mapped = self.maps.get(target_file, {}).get(int(old_target.group(2)))
        if (
            target_file == new_target.group(1)
            and mapped == int(new_target.group(2))
        ):
            return 'exact_line_mapping'
        return 'unresolved_target_mapping'


def classify_observation(repository: Path, observation: dict) -> dict:
    """Conserva el resultado de cada par léxico único y sus límites."""
    revision = observation['revision']
    recorded = observation['catalog_last_commit']
    tool = observation['tool']
    line_index = 1 if tool == 'structure' else 2
    correspondence = SourceCorrespondence(repository, recorded, revision)
    for path in sorted({group['file'] for group in observation['groups']}):
        correspondence.load(path, record_identity=True)
    counts, pairs = Counter(), []
    for group in observation['groups']:
        if group['cause'] != 'unique_locator_shift_compatible':
            continue
        added, removed = group['added'][0], group['removed'][0]
        path = group['file']
        old_line = int(removed[line_index])
        new_line = int(added[line_index])
        mapped = correspondence.maps.get(path, {}).get(old_line)
        target_status = 'not_applicable'
        if tool == 'structure':
            target_status = correspondence.target_status(
                removed[-1], added[-1]
            )
        status = (
            'source_exact_line_mapping' if old_line and mapped == new_line
            else 'lexical_only_or_unmapped'
        )
        counts[status] += 1
        counts['target_' + target_status] += 1
        pairs.append({
            'file': path, 'relation': group['relation'], 'old_line': old_line,
            'new_line': new_line, 'mapped_line': mapped,
            'origin_status': status, 'target_status': target_status,
            'signature': group['signature'],
        })
    return {
        'tool': tool, 'recorded_catalog_commit': recorded,
        'baseline': revision,
        'source_provenance': correspondence.provenance,
        'pair_counts': dict(counts), 'pairs': pairs,
        'limit': (
            'SequenceMatcher establishes exact matching line blocks, not '
            'identity of dynamic behavior; repeated lines may align '
            'non-uniquely.'
        ),
    }


def reproduce(repository: Path, catalog: dict) -> list:
    """Procesa únicamente observaciones del baseline fijado."""
    return [
        classify_observation(repository, observation)
        for observation in catalog['observations']
        if observation['scope'] == 'baseline'
    ]


def main() -> None:
    """Carga el informe congelado y lee únicamente objetos Git locales."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('repository', type=Path)
    parser.add_argument('catalog', type=Path)
    args = parser.parse_args()
    catalog = json.loads(args.catalog.read_text())
    print(json.dumps(reproduce(args.repository, catalog), indent=2,
                     ensure_ascii=False))


if __name__ == '__main__':
    main()
