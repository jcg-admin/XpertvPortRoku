"""Prueba de exclusión mediante señuelos en un árbol temporal."""
import json
import tempfile
from pathlib import Path

import candidates as c


def test(revision):
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        app = root / c.CHANNEL.name
        inputs = c.stage(app, revision)
        c.require(all(n.startswith(app.name + "/") for n in inputs), "Entrada ajena")
        for name in (".agents/workspace/control", "research", "dist/experimental/old"):
            folder = root / name
            folder.mkdir(parents=True)
            (folder / "Ignore.cs").write_text("#error unexpected input")
            (folder / "manifest").write_text("build_version=999")
            (folder / "Channel.zip").write_bytes(b"invalid")
        (app / "installer/Ignore.cs").write_text("#error unexpected input")
        (app / "installer/old.exe").write_bytes(b"invalid")
        out = root / "out"
        out.mkdir()
        c.build(app, out / c.ZIP)
        for profile in c.PROFILE["profiles"]:
            identity = revision + "-" + profile
            record = json.loads((c.ROOT / "build/manifests" / identity / "build-manifest.json").read_text())
            c.require(inputs == record["sources"], "Cambios en las fuentes")
            c.compile_forms(app, out, profile, revision)
            for name in (c.ZIP, "Installer.exe", "Bridge.exe"):
                c.require(c.describe((out / name).read_bytes()) == record["artifacts"][name], name)
            print(identity, "ZIP y ambos PE idénticos con señuelos")


if __name__ == "__main__":
    test("1d46b107e8f56407f8f8ebdc862860963d17285e")
