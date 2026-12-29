"""Contrasta el cliente externo y el actual con dos respuestas invertidas."""
from unittest.mock import patch
import subprocess
from roku.source_locator import BRIDGE_TASK, revision_bytes
import session_stop as stop
from upstream_review import D, C


def external(path, original):
    return revision_bytes(stop.ROOT, D, path.relative_to(stop.APP).as_posix()).decode("utf-8")


if __name__ == "__main__":
    with patch.object(stop, "read", external):
        stop.client(True)
    stop.client(False)
    for path in ("components/Tasks/68d2f.brs", BRIDGE_TASK):
        original, actual = [revision_bytes(stop.ROOT, ref, path) for ref in (C, "HEAD")]
        assert original == actual
        oid = subprocess.check_output(
            ["git", "hash-object", "--stdin"], input=original, cwd=stop.ROOT)
        print(path, oid.decode("ascii").strip())
