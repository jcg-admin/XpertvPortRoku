"""Reproduce seis contratos de staging bajo un perímetro sintético."""

import argparse
import json
import os
from pathlib import Path
import sys
import tempfile
import unittest


CONTRACT_NAMES = (
    'test_bad_approval_identity_zero_stage',
    'test_no_standalone_internal_admission',
    'test_existing_destination_preserved',
    'test_license_pending_zero_stage',
    'test_stale_snapshot_rejected',
    'test_mismatched_inventory_approval_zero_stage',
)
PROCESS_EVENTS = {
    'subprocess.Popen', 'os.system', 'os.exec', 'os.posix_spawn',
    'os.fork', 'os.forkpty', 'os.spawn',
}
MUTATION_EVENTS = {
    'os.mkdir', 'os.remove', 'os.rmdir', 'os.chmod', 'os.chown',
    'os.truncate', 'os.utime',
}
WRITE_FLAGS = (
    os.O_WRONLY | os.O_RDWR | os.O_CREAT | os.O_TRUNC | os.O_APPEND
)


class SyntheticEffectGuard:
    """Observa y rechaza eventos fuera del ámbito privado de pruebas."""

    def __init__(self, root: Path):
        """Fija el directorio permitido y un registro de rechazos."""
        self.root = root.resolve()
        self.blocked_events = []

    def contains(self, path, directory_descriptor=None) -> bool:
        """Resuelve rutas y descriptores sin realizar escrituras."""
        if isinstance(path, int):
            path = os.readlink(f'/proc/self/fd/{path}')
        candidate = Path(os.fsdecode(path))
        if not candidate.is_absolute() and (
            isinstance(directory_descriptor, int)
            and directory_descriptor >= 0
        ):
            parent = os.readlink(f'/proc/self/fd/{directory_descriptor}')
            candidate = Path(parent) / candidate
        return candidate.resolve().is_relative_to(self.root)

    def reject(self, event: str) -> None:
        """Registra y bloquea un efecto no autorizado."""
        self.blocked_events.append(event)
        raise PermissionError(event)

    def audit(self, event: str, arguments: tuple) -> None:
        """Aplica el perímetro equivalente al guard histórico."""
        if event in PROCESS_EVENTS or event.startswith('socket.'):
            self.reject(event)
        if event == 'open':
            path, _, flags = arguments
            if flags & WRITE_FLAGS and not self.contains(path):
                self.reject(event)
        elif event in MUTATION_EVENTS:
            descriptor = None if event == 'os.truncate' else arguments[-1]
            if not self.contains(arguments[0], descriptor):
                self.reject(event)
        elif event == 'os.rename':
            if not self.contains(arguments[0], arguments[2]) or not (
                self.contains(arguments[1], arguments[3])
            ):
                self.reject(event)
        elif event in {'os.link', 'os.symlink'}:
            self.reject(event)

    def verify_negative_controls(self) -> list:
        """Comprueba tres eventos sintéticos sin iniciar esos efectos."""
        cases = (
            ('subprocess.Popen', ('sentinel',)),
            ('socket.connect', ('sentinel',)),
            ('open', ('/outside-synthetic-scope', 'w', os.O_WRONLY)),
        )
        for event, arguments in cases:
            try:
                sys.audit(event, *arguments)
            except PermissionError:
                continue
            raise AssertionError(event)
        result = self.blocked_events.copy()
        if result != [event for event, _ in cases]:
            raise AssertionError(result)
        self.blocked_events.clear()
        return result


def run_contracts(laboratory: Path, context: Path, root: Path) -> dict:
    """Reproduce los métodos auténticos sin ejecutar sus entradas CLI."""
    sys.dont_write_bytecode = True
    root.mkdir(exist_ok=False)
    tempfile.tempdir = str(root)
    # Las rutas contienen identificadores históricos exigidos por el contexto.
    sys.path[:0] = [
        str(laboratory / 'build/toolchain'),
        str(context / 'research/worker03/inc-0019'),
        str(context / 'research/worker03/inc-0018'),
    ]
    import test_single_staging

    guard = SyntheticEffectGuard(root)
    sys.addaudithook(guard.audit)
    controls = guard.verify_negative_controls()
    suite = unittest.TestSuite(
        test_single_staging.SingleStagingTests(name)
        for name in CONTRACT_NAMES
    )
    outcome = unittest.TextTestRunner(verbosity=2).run(suite)
    result = {
        'tests': outcome.testsRun,
        'failures': len(outcome.failures),
        'errors': len(outcome.errors),
        'negative_controls': controls,
        'blocked_events': guard.blocked_events,
        'temporary_children': list(map(str, root.iterdir())),
    }
    if (
        not outcome.wasSuccessful() or guard.blocked_events
        or list(root.iterdir())
    ):
        raise AssertionError(result)
    return result


def main() -> None:
    """Recibe rutas explícitas; no realiza ninguna operación al importar."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('laboratory', type=Path)
    parser.add_argument('context', type=Path)
    parser.add_argument('temporary_root', type=Path)
    args = parser.parse_args()
    result = run_contracts(
        args.laboratory.resolve(), args.context.resolve(),
        args.temporary_root.resolve(),
    )
    print(json.dumps(result, indent=2))


if __name__ == '__main__':
    main()
