"""Contrasta el cliente externo y el actual con dos respuestas invertidas."""
from unittest.mock import patch
import subprocess
import session_stop as stop
from upstream_review import D, C


def external(path, original):
    return subprocess.check_output(["git", "show", D + ":" + str(path).replace("xupertv-roku", "XuperTV Roku vmanguangua fixed", 1)], text=True, cwd=stop.ROOT)


if __name__ == "__main__":
    with patch.object(stop, "read", external):
        stop.client(True)
    stop.client(False)
    for path in ("components/Tasks/68d2f.brs", "components/Tasks/BridgeTask.brs"):
        relative = str(stop.APP / path)
        blobs = [subprocess.check_output(["git", "rev-parse", ref + ":" + (relative.replace("68d2f.brs", "manifest_proxy.brs")
                                                        if ref == "HEAD" else relative.replace("xupertv-roku", "XuperTV Roku vmanguangua fixed", 1))],
                                         cwd=stop.ROOT, text=True).strip() for ref in (C, "HEAD")]
        assert blobs[0] == blobs[1]
        print(path, blobs[0])
