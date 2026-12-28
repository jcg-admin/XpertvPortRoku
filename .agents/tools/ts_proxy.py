"""Ejecuta el parser y el transporte con paquetes sintéticos y dobles locales."""
import hashlib
import json
import os
from pathlib import Path
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "xupertv-roku/components/VideoPlayer/audio/TsAudioProxy.brs"
LANGUAGE_POLICY = ROOT / "xupertv-roku/source/TsAudioLanguagePolicy.brs"
PROGRAM_TABLES = ROOT / "xupertv-roku/source/TsProgramTables.brs"
BRS = os.getenv("BRS", ROOT.parent / ".xpr/node_modules/.bin/brs")


def crc(section):
    value = 0xffffffff
    for byte in section:
        value ^= byte << 24
        for _ in range(8):
            value = ((value << 1) ^ (0x04c11db7 if value >> 31 else 0)) & 0xffffffff
    return value


def section(packet):
    start = 5 + packet[4]
    length = 3 + (int.from_bytes(packet[start+1:start+3], "big") & 4095)
    return packet[start:start+length]


def change(packet, offset, value, repair=False):
    data = bytearray(packet)
    data[offset] = value
    if repair:
        sec = section(data)
        data[1+len(sec):5+len(sec)] = crc(sec[:-4]).to_bytes(4, "big")
        assert crc(section(data)) == 0
    return bytes(data)


MOCK = """
function readable() as Boolean
    return true
end function

function noEvent() as Boolean
    return false
end function

function readChunk(buf as Object, offset as Integer, amount as Integer) as Integer
    n = m.sizes.Shift()
    for i = 0 to n - 1
        buf[offset+i] = m.bytes[m.cursor+i]
    end for
    m.cursor = m.cursor + n
    return n
end function

function writeChunk(buf as Object, offset as Integer, amount as Integer) as Integer
    n = amount
    if n > 17 then n = 17
    for i = 0 to n - 1
        m.output.Push(buf[offset+i])
    end for
    return n
end function

sub Main()
    m.crcTable = BuildMpeg2CrcTable()
    m.top = {stopReq:false}
    m.stopFlag = false
    m.varTokens = []
    m.requestPath = "/8/current/vod.ts"
    print FormatJson([ValidProxyRequest("GET /8/current/vod.ts HTTP/1.1"), ValidProxyRequest("HEAD /8/current/vod.ts HTTP/1.0"), ValidProxyRequest("GET /8/stale/vod.ts HTTP/1.1"), ValidProxyRequest("POST /8/current/vod.ts HTTP/1.1")])
    print ComputeMpeg2Crc32([49,50,51,52,53,54,55,56,57],0,9)
"""


def source_input(path):
    """Normaliza texto para el arnés y conserva la identidad del original."""
    raw = path.read_bytes()
    return raw.decode("utf-8").replace("\r\n", "\n").replace("\r", "\n"), hashlib.sha256(raw).hexdigest()


def verify(tmp):
    def run(*args):
        return subprocess.check_output(args, cwd=tmp, timeout=45)

    run("ffmpeg", "-v", "error", "-f", "lavfi", "-i", "sine=440:d=1",
        "-f", "lavfi", "-i", "sine=880:d=1", "-map", "0:a", "-map", "1:a",
        "-metadata:s:a:0", "language=eng", "-metadata:s:a:1", "language=spa",
        "-c:a", "aac", "-f", "mpegts", "in.ts")

    def probe(name):
        data = json.loads(run("ffprobe", "-v", "error", "-show_programs", "-of", "json", name))
        return [(s["id"], s.get("tags", {}).get("language")) for s in data["programs"][0]["streams"]]

    before = probe("in.ts")
    assert before == [("0x100", "eng"), ("0x101", "spa")]
    raw = (tmp / "in.ts").read_bytes()
    packets = [raw[i:i+188] for i in range(0, len(raw), 188)]
    assert all(len(p) == 188 and p[0] == 71 for p in packets)
    pat = next(p for p in packets if p[1:3] == b'\x40\x00')
    pmt = next(p for p in packets if p[1:3] == b'\x50\x00')
    assert crc(section(pat)) == crc(section(pmt)) == 0
    valid = pat + pmt
    cases = {
        "auto": valid, "manual": valid, "tei": pat + change(pmt, 1, 208),
        "scrambled": pat + change(pmt, 3, 144),
        "bad_pat": change(pat, 8, 99) + pmt, "bad_pmt": pat + change(pmt, 8, 99),
        "short": valid[:-1], "misaligned": b'X' + valid,
        "extra_section": pat + change(pmt, 5 + len(section(pmt)), 2),
        "descriptor": pat + change(pmt, pmt.index(b'eng') - 1, 9, True),
        "es_length": pat + change(pmt, pmt.index(b'spa') - 3, 99, True),
        "next_table": pat + change(pmt, 10, 192, True),
        "bad_pointer": pat + change(pmt, 4, 255),
        "bad_adaptation": pat + change(change(pmt, 3, 48), 4, 255)
    }
    src, source_digest = source_input(SOURCE)
    code = src[src.index("function ValidProxyRequest"):src.index("function PendingProxyClient")]
    tables, tables_digest = source_input(PROGRAM_TABLES)
    language, language_digest = source_input(LANGUAGE_POLICY)
    code += src[src.index("function StreamAndPatch"):] + language + tables + MOCK
    # brs carece de roByteArray. Sustituir solamente la reserva del búfer.
    code = code.replace('workBuf = CreateObject("roByteArray")', "workBuf = []")
    for name, data in cases.items():
        code += f"""
    m.pmtPid = -1
    m.reportedPmt = false
    m.targetAudioIdx = {0 if name == 'manual' else -1}
    buf = {list(data)}
    ScanAndPatchChunk(buf, buf.Count())
    print FormatJson(buf)
"""
    code += f"""
    m.pmtPid = -1
    m.listener = {{isReadable:noEvent}}
    c = {{output:[], send:writeChunk, isException:noEvent}}
    up = {{sizes:[189,190,0], cursor:0, bytes:{list(valid+b'abc')}, isReadable:readable, receive:readChunk}}
    result = StreamAndPatch(c, up, [], 0, 7)
    print FormatJson(c.output)
end sub
"""
    (tmp / "test.brs").write_text(code)
    out = run(BRS, "test.brs").decode().splitlines()
    assert json.loads(out[0]) == [True, True, False, False]
    assert int(out[1]) == crc(b"123456789") == 0x0376e6e7
    results = [bytes(json.loads(line)) for line in out[2:] if line.startswith("[") and not line.startswith("[Xuper")]
    assert len(results) == len(cases) + 1
    for (name, data), result in zip(cases.items(), results):
        if name not in ("auto", "manual"):
            assert data == result, name
            continue
        sec = section(result[188:])
        assert len(result) == 376 and result[:188] == pat and crc(sec) == 0
        assert len(sec) == len(section(pmt)) - 11
        assert (b'eng' if name == "manual" else b'spa') in sec
        assert (int.from_bytes(sec[13:15], "big") & 8191) == (256 if name == "manual" else 257)
    assert results[-1] == results[0][7:] + b'abc'
    patched = b''.join(p[:4]+results[0][192:] if p[1:3] == pmt[1:3] else p for p in packets)
    assert len(patched) == len(raw)
    (tmp / "out.ts").write_bytes(patched)
    after = probe("out.ts")
    assert ("0x101", "spa") in after and ("0x100", "eng") not in after
    print(json.dumps(dict(cases=list(cases), packets=len(packets), before=before, after=after,
                          crc="0376e6e7", reads=[189, 190, 0], max_send=17, skip=7,
                          input_sha256=hashlib.sha256(raw).hexdigest(),
                          output_sha256=hashlib.sha256(patched).hexdigest(),
                          source_sha256=source_digest,
                          language_policy_sha256=language_digest,
                          program_tables_sha256=tables_digest), indent=2))


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as folder:
        verify(Path(folder))
