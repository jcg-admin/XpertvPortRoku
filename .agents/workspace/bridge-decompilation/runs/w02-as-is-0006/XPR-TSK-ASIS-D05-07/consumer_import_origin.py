"""Resolve synthetic import origins without loading application modules."""
import importlib.util
import sys
from pathlib import Path


def require_module_origin(module_name, expected_path, allow_missing=False):
    """Reject a cached or discoverable module from an unexpected origin."""
    expected_path = Path(expected_path).resolve()
    if module_name in sys.modules:
        cached_module = sys.modules[module_name]
        cached_file = getattr(cached_module, '__file__', None)
        if not cached_file or Path(cached_file).resolve() != expected_path:
            raise ImportError(f'Unexpected cached module: {module_name}')
    try:
        module_spec = importlib.util.find_spec(module_name)
    except (ImportError, ValueError, AttributeError) as error:
        raise ImportError(f'Invalid module spec: {module_name}') from error
    if module_spec is None and allow_missing and not expected_path.exists():
        return
    origin = getattr(module_spec, 'origin', None)
    if not expected_path.is_file() or not origin:
        raise ImportError(f'Missing expected module: {module_name}')
    if Path(origin).resolve() != expected_path:
        raise ImportError(f'Unexpected module origin: {module_name}')


def locate_repository(script_path):
    """Locate the nearest Git marker; this does not attest authority."""
    repository_root = next(
        (parent for parent in Path(script_path).resolve().parents
         if (parent / '.git').exists()),
        None,
    )
    if repository_root is None:
        raise FileNotFoundError('Repository marker absent')
    return repository_root
