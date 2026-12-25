"""Prueba RunVodDur productivo con fuente fijada y entradas TS sintéticas."""
import hashlib
import json
import subprocess
import sys
from pathlib import Path

repo, brs, output = map(Path, sys.argv[1:4])
expected_head = "63ded07"
source = "XuperTV Roku vmanguangua fixed/components/Tasks/VodDurTask.brs"

def git(*arguments):
    return subprocess.check_output(["git", "-C", str(repo), *arguments])

head = git("rev-parse", expected_head).decode().strip()
raw = git("show", f"{head}:{source}")
code = raw.decode()
routine = code[code.index("sub RunVodDur()"):code.index("function FetchVodRange(")]
parsing = code[code.index("function VodPtsSeconds("):]
program = routine + parsing + """
function SafeStr(value)
    return value
end function
function FetchVodRange(url, headers, lo, hi)
    m.calls = m.calls + 1
    if m.calls = m.cancelAt then m.top.cancelled = true
    if m.calls = 1 and lo = 0& and hi = 65535& then return m.head
    if m.calls = 2 and lo = 868928& and hi = 999999& then return m.tail
    m.unexpected = true
    return invalid
end function
sub Main()
"""
cases = [
    ("same-validator", "v1", "v1", 0, 256, 90, 2),
    ("different-validator", "v1", "v2", 0, 256, 777, 2),
    ("cancel-after-head", "v1", "v1", 1, 256, 777, 1),
    ("cancel-after-tail", "v1", "v1", 2, 256, 777, 2),
    ("different-video-pid", "v1", "v1", 0, 257, 777, 2),
    ("no-validator-on-tail", "v1", "", 0, 256, 90, 2),
]

def ts(pts, pid):
    pes = [0, 0, 1, 224, 0, 0, 128, 128, 5]
    stamp = [33 | (pts >> 29) & 14, (pts >> 22) & 255, (pts >> 14) & 254 | 1,
             (pts >> 7) & 255, (pts << 1) & 254 | 1]
    data = [71, 64 | (pid >> 8), pid & 255, 16] + pes + stamp
    return (data + [255] * (188 - len(data))) * 3

for name, first_etag, last_etag, cancel, pid, _, _ in cases:
    program += f"""
    m.head = {{data: {json.dumps(ts(0, 256))}, total: 1000000&, etag: "{first_etag}"}}
    m.tail = {{data: {json.dumps(ts(8100000, pid))}, total: 1000000&, etag: "{last_etag}"}}
    m.calls = 0
    m.cancelAt = {cancel}
    m.unexpected = false
    m.top = {{url: "fixture", headers: {{}}, cancelled: false, duration: 777}}
    RunVodDur()
    print "{name}|" + m.top.duration.ToStr() + "|" + m.calls.ToStr()
    if m.unexpected then print "UNEXPECTED_RANGE"
"""
program += "end sub\n"
fixture = output / "duration-fixture.brs"
fixture.write_text(program)
run = subprocess.run([str(brs.resolve()), str(fixture.resolve())], cwd=output,
                     capture_output=True, text=True, timeout=60)
(output / "stdout.log").write_text(run.stdout)
(output / "stderr.log").write_text(run.stderr)
(output / "exit.txt").write_text(f"{run.returncode}\n")
observed = run.stdout.splitlines()
expected = [f"{name}|{duration}|{calls}" for name, *_, duration, calls in cases]
if run.returncode != 0 or observed != expected:
    raise ValueError({"expected": expected, "observed": observed, "stderr": run.stderr})
print(json.dumps({"revision": head, "source": source,
                  "source_sha256": hashlib.sha256(raw).hexdigest(),
                  "fixture_sha256": hashlib.sha256(fixture.read_bytes()).hexdigest(),
                  "executed_functions": ["RunVodDur", "ExtractPtsFromTs", "VodVideoPts", "VodPtsSeconds"],
                  "replaced_boundaries": ["FetchVodRange", "SafeStr"],
                  "scope": "synthetic input; no network or physical Roku",
                  "passed": len(cases), "lines": observed}, indent=2))
