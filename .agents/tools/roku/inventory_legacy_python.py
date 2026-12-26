from pathlib import Path
import ast
import hashlib
import json
import subprocess as sp
import sys

REV = "aa05e97"
OUT = Path(sys.argv[1])
def git(*args):
    return sp.check_output(["git", *args])
rev = git("rev-parse", REV).decode().strip()
tracked = [x for x in git("ls-tree","-r","--name-only",rev,"tests/roku").decode().splitlines() if x.endswith(".py")]

def plan(path):
    path = Path(path)
    relative = path.relative_to("tests/roku")
    group = relative.parts[0]
    prefix = ".agents/tools/roku/"
    if group in {"native_lan","native_lan_followup","product_tasks_lan"}:
        return "custodied_lab", prefix + "labs/" + str(relative), "Only migrate active successor as a complete kit; preserve the historical embedded paths, assets, package hashes and commands."
    if group == "native":
        if path.name.startswith("test_"):
            return "host_tool_test", prefix + str(relative), "Move together with target modules; preserve fixture lookup and host CLI compatibility."
        if len(relative.parts) > 2 or "pair" in path.stem or "timeline" in path.stem:
            return "receipt_sensitive_host_tool", prefix + str(relative), "Pin legacy evidence paths and revisions; migrate active tool only after old receipt replay."
        return "native_host_tool", prefix + str(relative), "Move native host suite atomically; split product execution evidence from host logic and preserve operator instructions/arguments."
    if group in {"catalog_timeout","live_watch"}:
        return "historical_replay_dual_mode", prefix + "replay/" + str(relative), "Keep pinned original branch and evidence identity; pass checked fixture and revision explicitly."
    if path.name=="run_hls_loopback.py":
        return "active_loopback_runner", prefix + path.name, "Coordination owns move. Preserve public synthetic fixtures, no change to historical receipt paths; replay positive and missing-segment cases."
    return "active_host_runner", prefix + path.name, "Retarget fixture/root references explicitly and rerun declared case population; preserve old command and receipt provenance."

records=[]
for p in tracked:
    raw=git("show",f"{rev}:{p}")
    tree=ast.parse(raw)
    imports=[]
    for n in ast.walk(tree):
        if isinstance(n,ast.Import):imports.extend(q.name for q in n.names)
        elif isinstance(n,ast.ImportFrom) and n.module:imports.append(n.module)
    text=raw.decode("utf-8")
    refs=sp.run(["git","grep","-l","-F",p,rev,"--","build","doc",".agents","tests"],capture_output=True,text=True).stdout.splitlines()
    refs=[x.split(":",1)[1] for x in refs if ":" in x and x.split(":",1)[1]!=p]
    category,destination,gap=plan(p)
    records.append({"path":p,"sha256":hashlib.sha256(raw).hexdigest(),"category":category,
        "proposed_destination":destination,"intent":(ast.get_docstring(tree) or "").splitlines()[0] if ast.get_docstring(tree) else "",
        "imports":sorted(set(imports)),"exact_path_consumers":refs,
        "uses_relative_locations":any(x in text for x in ("__file__",".parents[","Path.cwd()")),
        "migration_gate":gap})
OUT.write_text(json.dumps({"revision":rev,"count":len(records),"files":records},ensure_ascii=False,indent=2)+"\n",encoding="utf-8")
