"""Selecciona un canal lógico para diagnósticos, sin ejecutar empaquetado."""

from contextlib import contextmanager
import os
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory


@contextmanager
def development_channel(repo, legacy):
    """Conserva el uso histórico; la composición nueva parte de HEAD exacto."""
    if legacy != repo / "xupertv-roku" or not any(
        (repo / name).exists() or (repo / name).is_symlink()
        for name in ("xupertv-app", "xupertv-lib")
    ):
        yield legacy
        return
    env = {key: value for key, value in os.environ.items() if not key.startswith("GIT_")}
    env.update(GIT_NO_REPLACE_OBJECTS="1", GIT_NO_LAZY_FETCH="1", GIT_TERMINAL_PROMPT="0")
    revision = subprocess.check_output(
        ["git", "-c", "protocol.allow=never", "rev-parse", "--verify", "HEAD^{commit}"],
        cwd=repo, env=env, timeout=15, text=True,
    ).strip()
    with TemporaryDirectory(prefix="xpr-roku-diagnostic-") as tmp:
        output = Path(tmp).resolve()
        source = output / "channel"
        subprocess.run(
            [sys.executable, "-B", str(repo / "build/roku/prepare_sources.py"),
             "--profile", "development", "--revision", revision,
             "--proof", str(output / "receipt.json"), str(source)],
            cwd=repo, env=env, check=True, timeout=60,
        )
        yield source
