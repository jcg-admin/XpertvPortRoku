"""Muestrea recursos entre sustituciones concurrentes con un productor activo."""
from session_race import RACE, SOURCE, run

SAMPLE = r"""
                if ((i+1)%8==0) {
                    using var sample=Process.GetCurrentProcess();
                    var files=Directory.GetFiles("/proc/self/fd");
                    var sockets=files.Count(f=>new FileInfo(f).LinkTarget?.StartsWith("socket:")==true);
                    var heap=GC.GetTotalMemory(true)/1024;
                    Console.WriteLine($"cambio={i+1} sockets={sockets} fd={files.Length} heapKiB={heap} rssKiB={sample.WorkingSet64/1024} EOF={closed}");
                    Check(Directory.GetDirectories(".","s*").Length==1,"temporales");
                }
"""


def extended():
    harness = RACE
    for old, new in [('for(int i=0;i<6;i++)', 'for(int i=0;i<72;i++)'),
                     ('Retire("s6",id)', 'Retire("s72",id)'),
                     ('Check(closed==49', 'Check(closed==577'),
                     ('hijos retirados 7 directorios retirados 7', 'hijos retirados 73 directorios retirados 73'),
                     ('Console.WriteLine($"s{i} seis respuestas HTTP {expected} retiro y reemplazo correctos");', SAMPLE)]:
        if harness.count(old) != 1:
            raise ValueError("Revisar el arnés R-06")
        harness = harness.replace(old, new)
    return harness


if __name__ == "__main__":
    run(SOURCE.read_text(), False, extended())
