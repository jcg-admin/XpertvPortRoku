"""Reproduce el inventario y simula el publicador D sin tocar destinos."""
import ast
import json
import posixpath
import subprocess
from types import SimpleNamespace as NS

C = "9f85e2c8405b5632a595e0c3146fb6f9da3b4cff"
D = "3c40d67900dc63969b6144611c33dfb6d30b9a0f"


def git(*args):
    return subprocess.check_output(["git", *args], text=True).strip()


def simulate(source, dirty, fail=None):
    calls = []

    def run(argv, check, **kwargs):
        assert check and argv[:3] == ["git", "-C", "/fake/Documents/GitHub/XpertvPortRoku"]
        calls.append(" ".join(argv[3:]))
        if argv[3] == fail:
            raise OSError(fail)
        return NS(stdout=" M file" if dirty else "")

    def record(op):
        return lambda path, *args: calls.append(op + " " + posixpath.basename(path))

    paths = NS(expanduser=lambda _: "/fake", join=posixpath.join, isdir=lambda _: True,
               isfile=lambda p: p.endswith("/manifest"))
    scope = dict(ROOT="/stage", os=NS(path=paths), subprocess=NS(run=run),
                 shutil=NS(which=lambda _: "git", copy2=record("copy"), rmtree=record("remove"),
                           copytree=record("tree")), print=lambda _: None)
    fn, = [n for n in ast.parse(source).body if isinstance(n, ast.FunctionDef)
           and n.name == "sync_and_push"]
    exec(compile(ast.Module([fn], []), "publisher-D", "exec"), scope)
    try:
        scope["sync_and_push"]("fixture")
        assert fail is None
    except OSError as error:
        assert fail and str(error) == fail
    return calls


def main():
    base = git("merge-base", C, D)
    assert base == "8656d3bb872afe61fb414027eef11d229d849767"
    assert git("rev-list", "--left-right", "--count", C + "..." + D).split() == ["29", "1"]
    merge = subprocess.run(["git", "merge-tree", "--write-tree", "--name-only", C, D],
                           text=True, stdout=subprocess.PIPE)
    conflicts = merge.stdout.split("\n\n")[0].splitlines()[1:]
    assert merge.returncode == 1 and len(conflicts) == 3
    rows = {}
    for line in git("diff", "--numstat", base, D).splitlines():
        added, removed, name = line.split("\t")
        blobs = [git("ls-tree", ref, "--", name).split() for ref in (base, C, D)]
        rows[name] = dict(added=added, removed=removed, conflict=name in conflicts,
                          blobs=[b[2] if b else None for b in blobs])
    assert len(rows) == 19
    blob, = [v["blobs"][2] for k, v in rows.items() if k.endswith("/publicar_ota.py")]
    assert blob == "3292918c030da7d19dad9c12fc8c5ea83c39eddd"
    source = git("cat-file", "blob", blob)
    dirty = simulate(source, True)
    clean = simulate(source, False)
    assert dirty == clean + ["commit -m fixture", "push origin main"]
    assert clean[-2:] == ["add -A", "status --porcelain"]
    assert simulate(source, True, "pull") == ["pull --rebase origin main"]
    assert simulate(source, True, "commit") == dirty[:-1]
    assert sum(c.startswith("remove ") for c in dirty) == 4
    assert not any("v3-fixed" in c for c in dirty)
    print(json.dumps(dict(inputs=[base, C, D], files=rows, simulated=dirty,
                          cases=["dirty", "clean", "pull-error", "commit-error"]), indent=2))


if __name__ == "__main__":
    main()
