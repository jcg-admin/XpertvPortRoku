"""Observa exclusivamente el arnés sintético propio y sus hijos con strace."""
from collections import Counter
import contextlib
import io
import re
import subprocess
import sys
from tempfile import TemporaryDirectory
from pathlib import Path
from unittest.mock import patch

import lab

SAMPLE = r"""
        Console.WriteLine(stage + " gc=" + GC.CollectionCount(0) + " pipes=" +
            string.Join(",", entries.Select(f => new FileInfo(f).LinkTarget)
                .Where(t => t?.StartsWith("pipe:")==true)));
"""
CHILD = r"""
        var inherited = Directory.GetFiles("/proc/"+id+"/fd")
            .Select(f => new FileInfo(f).LinkTarget).Where(t => t?.StartsWith("pipe:")==true);
        Console.WriteLine("child pipes="+string.Join(",",inherited));
"""
CONTROL = r"""
            Sample("control");
            GC.Collect();
            Sample("forced");
            GC.Collect();
            Sample("repeat");
            var start = new ProcessStartInfo("ffmpeg") {
                UseShellExecute=false, RedirectStandardError=true };
            foreach (string arg in new[]{"-v","error","-nostdin","-i","missing.wav"})
                start.ArgumentList.Add(arg);
            using(var bad=Process.Start(start)) {
                Check(bad.StandardError.ReadToEnd().Length>0, "diagnóstico ausente");
                bad.StandardError.Dispose();
                Check(bad.WaitForExit(5000) && bad.ExitCode!=0, "error esperado");
            }
            Sample("error");
"""


def require(value, message):
    if not value:
        raise AssertionError(message)


def execute(control, cycles):
    source = lab.LAB.replace("var groups =", SAMPLE + "var groups =")
    source = source.replace('string prefix =', CHILD + 'string prefix =')
    if control:
        source = source.replace('for(int i=0;', CONTROL + 'for(int i=0;')
    run = subprocess.run
    with TemporaryDirectory() as tmp:
        trace = Path(tmp) / "trace"

        def launch(cmd, **kwargs):
            if "Lab.dll" in cmd:
                cmd = ["strace", "-f", "-k", "-yy", "-e", "trace=pipe2,pipe,prctl",
                       "-o", trace, *cmd]
            return run(cmd, **kwargs)

        log = io.StringIO()
        with patch.object(lab, "LAB", source), patch.object(lab.subprocess, "run", launch), \
                patch.object(sys, "argv", ["lab", "--cycles", str(cycles)]), contextlib.redirect_stdout(log):
            require(lab.main() == 0, "fallo del arnés")
        return log.getvalue(), trace.read_text()


def observe(control, cycles):
    output, trace = execute(control, cycles)
    samples = [(stage, gc, Counter(re.findall(r'pipe:\[(\d+)\]', links)))
               for stage, gc, links in re.findall(r'^(\w+) gc=(\d+) pipes=(.*)$', output, re.M)]
    before = next(pipes for stage, _, pipes in samples if stage == ("control" if control else "reposo"))
    last = samples[-1][2]
    extra = last - before
    require(sum(extra.values()) == 2 and len(extra) == 1, "par no observado")
    inode, = extra
    first = next(i for i, (_, _, p) in enumerate(samples) if inode in p)
    require(all(p[inode] == 2 for _, _, p in samples[first:]), "par inestable")
    stage, gc, _ = samples[first]
    require(int(gc) > int(samples[first-1][1]), "no coincide con recolección")
    if control:
        require(stage == "forced", "creación posterior al control")
        require(all(before + extra == p for s, _, p in samples if s in ("repeat", "error")),
                "tubería adicional tras repetición o error")
    match = re.search(r'^(\d+) pipe2\(\[\d+<pipe:\['+inode+r'\]>, \d+<pipe:\['+inode+
                      r'\]>\], (\w+)\) = 0\n((?: > .*\n)+)', trace, re.M)
    require(match, "creación sin traza")
    thread, flags, frames = match.groups()
    origin = re.search(r'libcoreclr.so\(\) \[(0x[0-9a-f]+)\]', frames)
    require(origin, "creador distinto de CoreCLR")
    name = re.search(r'^'+thread+r' prctl\(PR_SET_NAME, "([^"]+)"', trace, re.M)
    owner = name.group(1) if name else ("principal" if thread == trace.split()[0] else "sin nombre")
    children = re.findall(r'^child pipes=(.*)$', output, re.M)
    require(len(children) == cycles, "faltan hijos")
    inherited = sum("pipe:["+inode+"]" in line for line in children)
    print("control" if control else "natural", output.splitlines()[0])
    print("ciclos", cycles, "inicio", stage, "GC", gc, "extremos", sum(before.values()), sum(last.values()))
    print("hilo", owner, "pipe2 flags", flags, "CoreCLR", origin.group(1), "hijos con el par", inherited)
    print(*output.splitlines()[-2:], sep="\n")
    return origin.group(1)


if __name__ == "__main__":
    print(subprocess.check_output(["strace", "--version"], text=True).splitlines()[0])
    print(subprocess.check_output(["dotnet", "--list-runtimes"], text=True).split("Microsoft.NETCore.App ")[1].split()[0])
    forced = observe(True, 3)
    spontaneous = observe(False, 64)
    require(forced == spontaneous, "orígenes distintos")
