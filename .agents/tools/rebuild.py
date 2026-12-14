"""Recompilación aislada de las vistas históricas, sin ejecutar los PE."""
from collections import Counter
import json
import os
from pathlib import Path
import re
import subprocess
import tempfile
import zipfile

from decompile import PRIVATE, require, sha
from managed import FILES, ROOT, inspect, compare


def recover(key):
    activity = ROOT / ".agents/workspace" / (key.lower() + "-decompilation")
    report = json.loads((activity / "results/coverage.json").read_text())
    name = json.loads((activity / "manifest.json").read_text())["custody"]["run"]
    parent = PRIVATE / ("sha256-" + report["input"])
    for source in sorted(parent.glob("run-*"), key=lambda p: (p.name != name, p.name)):
        manifest = source / "manifest.json"
        if manifest.is_file() and json.loads(manifest.read_text())["report"] == report:
            require(sha(source / "assembly.cs") == report["csharp"], key)
            return source, report
    raise ValueError("Falta la custodia comprobable de " + key)


def compile_view(work, compiler, args, label):
    log = work / (label + ".log")
    result = subprocess.run(["dotnet", compiler, *args], cwd=work, timeout=90,
                            stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    log.write_bytes(result.stdout)
    codes = Counter(re.findall(r"\bCS\d{4}\b", result.stdout.decode()))
    return dict(exit=result.returncode, diagnostics=dict(codes))


def compare_methods(before, after):
    changes = compare(before, after)
    tracked = {}
    for signature, status in changes["shared"].items():
        m = before["methods"][signature]
        n = after["methods"][signature]
        tracked[signature] = dict(status=status, normalized=n["normalized"],
                                  same_calls=m["calls"] == n["calls"],
                                  same_exception_count=len(m["exceptions"]) == len(n["exceptions"]))
        if m["calls"] != n["calls"]:
            def callset(method):
                return Counter({op + " " + target: count for op, target, count in method["calls"]})
            old, new = callset(m), callset(n)
            tracked[signature].update(missing_calls=dict(old - new), extra_calls=dict(new - old))
    return dict(counts=dict(Counter(changes["shared"].values()),
                            removed=len(changes["removed"]), added=len(changes["added"])),
                shared=tracked, added=changes["added"], removed=changes["removed"])


def summarize(report):
    return {k: report[k] for k in ("sha256", "size", "clr", "pe", "metrics", "resources")}


def derive(key, root):
    source, report = recover(key)
    binary = ROOT / FILES[key]
    before = inspect(binary)
    require(before["sha256"] == report["input"], key)
    compiler = Path(os.environ["DOTNET_ROOT"]) / "sdk/8.0.428/Roslyn/bincore/csc.dll"
    require(sha(compiler) == report["compiler"], "Roslyn")
    refs = Path(os.environ["XPR_NET48"])
    require(sha(refs) == report["references"], "net48")
    work = root / key
    work.mkdir()
    names = [item.split("@")[0]+".dll" for item in before["clr"]["references"]]
    with zipfile.ZipFile(refs) as lib:
        for item in names:
            (work / item).write_bytes(lib.read("build/.NETFramework/v4.8/" + item))
    args = ["-nologo", "-noconfig", "-nostdlib+", "-target:winexe", "-platform:anycpu",
            "-deterministic+", "-debug-", *("-r:" + n for n in names)]
    for i, resource in enumerate(report["resources"]):
        data = source / ("resource-" + str(i))
        require(sha(data) == resource["sha256"], key)
        args.append("-resource:" + str(data) + "," + resource["name"])
    result = dict(original=before["sha256"], csharp=report["csharp"], references=names,
                  compiler=report["compiler"], package=report["references"])
    result["historical"] = summarize(before)
    views = {}
    for lang, profile in (("5", "optimized"), ("10", "optimized"),
                          ("12", "optimized"), ("12", "diagnostic")):
        label = lang + "-" + profile
        target = work / label
        target.mkdir()
        exe = target / binary.name
        flag = "-optimize+" if profile == "optimized" else "-optimize-"
        options = [*args, "-langversion:" + lang, flag, "-out:" + str(exe), str(source / "assembly.cs")]
        info = compile_view(work, compiler, options, label)
        result[label] = info
        if lang == "5":
            require(info == {"exit": 1, "diagnostics": {"CS8026": 1}}, "Control de C# 5")
            continue
        require(info["exit"] == 0, label)
        after = inspect(exe)
        for field in ("assembly", "entry", "references", "runtime", "flags"):
            require(before["clr"][field] == after["clr"][field], field)
        require(before["resources"] == after["resources"], "Recursos")
        require(before["pe"]["subsystem"] == after["pe"]["subsystem"], "Subsistema")
        views[label] = after
        info.update(summarize(after))
    result["comparison"] = compare_methods(before, views["12-optimized"])
    result["optimization_control"] = compare_methods(views["12-optimized"], views["12-diagnostic"])
    lang = compare_methods(views["10-optimized"], views["12-optimized"])
    result["language_control"] = dict(counts=lang["counts"], added=lang["added"])
    result["options"] = args[:6]
    result["types"] = {key: sorted(view["types"]) for key, view in
                       [("original", before), ("recompiled", views["12-optimized"])]}
    require(sha(source / "assembly.cs") == report["csharp"], "Alteración del original")
    return result



def main():
    os.umask(0o077)
    require(not PRIVATE.is_symlink() and PRIVATE.is_dir(), "Custodia privada requerida")
    root = Path(tempfile.mkdtemp(prefix="rebuild-", dir=PRIVATE))
    summary = {k: derive(k, root) for k in FILES}
    (root / "report.json").write_text(json.dumps(summary, indent=2, sort_keys=True) + "\n")
    print((root / "report.json").read_text(), end="")


if __name__ == "__main__":
    main()
