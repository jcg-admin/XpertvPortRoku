"""Contratos de duración VOD sin red ni dispositivo."""
from pathlib import Path
import subprocess
import tempfile
import json

ROOT = Path(__file__).resolve().parents[2]
COMPONENTS = ROOT / "xupertv-roku/components"
BRS = ROOT.parent / ".xpr/node_modules/.bin/brs"
task = (COMPONENTS / "playback/vod/VodDurTask.brs").read_text()
player = (COMPONENTS / "video_player.brs").read_text()
callback = player.split("sub OnVodDurDone")[1].split("end sub")[0]
program = task[task.index("function VodRangeTotal"):] + "sub OnVodDurDone" + callback + """end sub
function Same(other)
    return m.id = other.id
end function
function Node()
    return m.source
end function
function Data()
    return 150
end function
sub Main()
    m.vodDuration = 15
    m.vodGen = 4
    m.osdMode = ""
    m.vodDurTask = {id: 2}
    ev = {GetRoSGNode: Node, GetData: Data, source: {id: 1, generation: 4, isSameNode: Same}}
    OnVodDurDone(ev)
    print m.vodDuration.ToStr()
    ev.source.id = 2
    ev.source.generation = 3
    OnVodDurDone(ev)
    print m.vodDuration.ToStr()
    ev.source.generation = 4
    OnVodDurDone(ev)
    print m.vodDuration.ToStr()
"""
expected = {"nodo anterior":15, "generación anterior":15, "vigente":150}
# Sólo se sustituye la espera del puerto. Se ejecuta el bucle real.
read = task[task.index("function ReadVodRange"):task.index("function VodRangeTotal")]
program = read.replace("wait(100, port)", "FakeWait(100, port)") + """
function FakeWait(ms, port)
    m.ticks = m.ticks + 1
    if m.ticks = port.stopAt then m.top.cancelled = true
    return invalid
end function
function BeginTransfer(path)
    return true
end function
sub CancelTransfer()
    m.calls = m.calls + 1
end sub
""" + program + """
    for each tick in [2, 61]
        m.top = {cancelled: false}
        m.ticks = 0
        transfer = {AsyncGetToFile: BeginTransfer, AsyncCancel: CancelTransfer, calls: 0}
        result = ReadVodRange(transfer, {stopAt: tick}, "", 0&, 65535&)
        if result = invalid then print m.ticks.ToStr()
        print transfer.calls.ToStr()
    end for
"""
expected.update({"esperas antes de cancelar":2, "cancelaciones":1,
                 "esperas sin respuesta":60, "cancelaciones por plazo":1})
for name, code, header, size, total in [
    ("parcial",206,"bytes 0-65535/8589934592",65536,8589934592),
    ("ignorado",200,"bytes 0-65535/8589934592",65536,0),
    ("incompleto",206,"bytes 0-65535/8589934592",65535,0),
    ("total inválido",206,"bytes 0-65535/9x99999",65536,0),
    ("inicio",206,"bytes 1-65536/999999",65536,0),
    ("fin",206,"bytes 0-65534/999999",65536,0),
    ("corto",206,"Bytes 0-999/1000",1000,1000),
]:
    program += f'print VodRangeTotal({code},"{header}",0&,65535&,{size}).ToStr()\n'
    expected[name] = total
for name, start, end, seconds in [
    ("normal",2**32,2**32+90000*90,90),
    ("vuelta",2**33-1,90000*90,0),
    ("reinicio",10000000,1,0),
    ("límite",0,90000*43200,0),
    ("breve",0,90000*60,0),
]:
    program += f'print VodPtsSeconds({start}&,{end}&).ToStr()\n'
    expected[name] = seconds
# PTS máximo y marcadores de PES para tres paquetes del PID 256.
packet = [71,65,0,16,0,0,1,224,0,0,128,128,5,47,255,255,255,255] + [0]*170
for name, changes, pid, pts in [
    ("33 bits",{},256,2**33-1), ("otro PID",{},257,-1),
    ("audio",{7:192},256,-1), ("error TS",{1:193},256,-1),
    ("marcador",{15:254},256,-1), ("cabecera",{12:4},256,-1),
    ("discontinuidad",{191:48,192:1,193:128},256,-1),
]:
    stream = packet * 3
    for i, value in changes.items():
        stream[i] = value
        if i < 188:
            stream[i+188] = stream[i+376] = value
    program += f'p = ExtractPtsFromTs([99,98,{json.dumps(stream)[1:-1]}],true,{pid})\n'
    program += 'if p = invalid then print "-1" else print p.pts.ToStr()\n'
    expected[name] = pts
# Las dos lecturas se simulan para verificar límites, totales y publicación.
run_task = task[task.index("sub RunVodDur"):task.index("function FetchVodRange")]
program = run_task + """
function SafeStr(s)
    return s
end function
function FetchVodRange(url, headers, lo, hi)
    if hi = 65535& and lo = 0& then return {total: 8589934592&, data: m.head}
    if hi = 8589934591& and lo = 8589803520& then return {total: m.total, data: m.tail}
    return invalid
end function
""" + program
for field, stamp in [("head",0), ("tail",90*90000)]:
    data = packet.copy()
    data[13:18] = [33, stamp >> 22, ((stamp >> 14) & 254) | 1,
                   (stamp >> 7) & 255, ((stamp << 1) & 254) | 1]
    program += f"m.{field} = {json.dumps(data * 3)}\n"
program += """
    m.top = {cancelled: false, url: "fixture", headers: {}, duration: 0}
    m.total = 8589934593&
    RunVodDur()
    print m.top.duration.ToStr()
    m.total = 8589934592&
    RunVodDur()
    print m.top.duration.ToStr()
"""
expected.update({"cambio de tamaño":0, "duración publicada":90})
with tempfile.TemporaryDirectory() as temp:
    source = Path(temp)/"test.brs"
    source.write_text(program + "end sub\n")
    run = subprocess.run([BRS, source], cwd=temp, capture_output=True, text=True, timeout=30)
    if run.returncode:
        raise RuntimeError(run.stderr[-600:])
    for (label, value), line in zip(expected.items(), run.stdout.splitlines(), strict=True):
        if line.strip() != str(value):
            raise ValueError((label, value, line))
        print(label, value)
