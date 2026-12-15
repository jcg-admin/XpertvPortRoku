"""Exercise synthetic modules and local fixtures in an isolated process."""
import hashlib
import importlib
import json
import sys
import tempfile
from pathlib import Path

from consumer_import_origin import locate_repository, require_module_origin


def execute_case(case):
    """Run a single independent fixture with no application imports."""
    with tempfile.TemporaryDirectory() as temporary:
        root = Path(temporary)
        expected_dir = root / 'expected'
        competing_dir = root / 'competing'
        expected_dir.mkdir()
        competing_dir.mkdir()
        module_name = 'synthetic_consumer_dependency'
        expected = expected_dir / (module_name + '.py')
        competing = competing_dir / (module_name + '.py')
        expected.write_text('ORIGIN = "expected"\n')
        competing.write_text('ORIGIN = "competing"\n')
        scenario = case['scenario']
        try:
            if scenario.startswith('root_'):
                script = root / 'nested' / 'deeper' / 'consumer.py'
                if scenario == 'root_shallow':
                    script = root / 'consumer.py'
                if scenario != 'root_absent':
                    marker = root / '.git'
                    if scenario == 'root_worktree':
                        marker.write_text('gitdir: synthetic\n')
                    else:
                        marker.mkdir()
                result = locate_repository(script)
                return 'expected_root' if result == root else 'wrong_root'
            if scenario.startswith('source_'):
                payload = root / 'retained_source.cs'
                if scenario != 'source_missing':
                    payload.write_bytes(b'synthetic retained source')
                expected_digest = hashlib.sha256(
                    b'synthetic retained source'
                ).hexdigest()
                if scenario == 'source_wrong_identity':
                    payload.write_bytes(b'wrong source')
                if not payload.is_file():
                    return 'missing_source'
                if hashlib.sha256(payload.read_bytes()).hexdigest() != (
                    expected_digest
                ):
                    return 'wrong_identity'
                return 'retained_identity_only'
            if scenario.startswith('direct_'):
                if scenario == 'direct_missing':
                    expected.unlink()
                if not expected.is_file():
                    return 'missing_source'
                module_spec = importlib.util.spec_from_file_location(
                    module_name, expected
                )
                loaded = importlib.util.module_from_spec(module_spec)
                module_spec.loader.exec_module(loaded)
                return loaded.ORIGIN
            if scenario == 'relative_obsolete':
                return ('missing_source' if not (root / 'old').exists()
                        else 'unexpected_source')
            if scenario == 'relative_exact':
                return 'expected_path' if expected.is_file() else 'missing'
            if scenario in ('cached_competing', 'cache_origin_invalid'):
                sys.path.insert(0, str(competing_dir))
                loaded = importlib.import_module(module_name)
                if scenario == 'cache_origin_invalid':
                    loaded.__spec__ = None
                    loaded.__file__ = str(expected)
            if scenario == 'cached_expected':
                sys.path.insert(0, str(expected_dir))
                importlib.import_module(module_name)
            if scenario == 'cached_none':
                sys.modules[module_name] = None
            if scenario in ('missing_module', 'optional_missing',
                            'optional_competing'):
                expected.unlink()
                if scenario != 'optional_competing':
                    competing.unlink()
            if scenario == 'competing_precedence':
                sys.path[:0] = [str(competing_dir), str(expected_dir)]
            else:
                sys.path[:0] = [str(expected_dir), str(competing_dir)]
            if case['mode'] == 'guarded':
                require_module_origin(
                    module_name, expected,
                    allow_missing=scenario.startswith('optional_'),
                )
            try:
                loaded = importlib.import_module(module_name)
            except ModuleNotFoundError:
                return 'missing_module'
            return loaded.ORIGIN
        except FileNotFoundError:
            return 'missing_root'
        except ImportError:
            return 'rejected_origin'


def main():
    """Print a deterministic JSON observation for one fixture."""
    cases = json.loads(Path(sys.argv[1]).read_text())
    observations = []
    for case in cases:
        original_paths = list(sys.path)
        try:
            observations.append(execute_case(case))
        finally:
            sys.path[:] = original_paths
            sys.modules.pop('synthetic_consumer_dependency', None)
    print(json.dumps(observations))


if __name__ == '__main__':
    main()
