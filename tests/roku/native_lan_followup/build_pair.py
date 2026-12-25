"""Construye un par HLS que difiere sólo en la señalización/transporte AAC."""
from collections import Counter
from pathlib import Path
import hashlib
import json
import sys

TS_SIZE = 188
PAT = 0
PMT = 0x1000
VIDEO = 0x100
AUDIO = 0x101
NULL = 0x1fff

def mpeg_crc(data):
    crc = 0xffffffff
    for byte in data:
        crc ^= byte << 24
        for _ in range(8):
            crc = ((crc << 1) ^ (0x04c11db7 if crc & 0x80000000 else 0)) & 0xffffffff
    return crc

def pid(packet):
    return ((packet[1] & 31) << 8) | packet[2]

def pat(packet):
    assert (packet[1] & 64) and (packet[3] & 0x30) == 0x10
    start = packet[4] + 5
    sec = packet[start:start+3+(((packet[start+1] & 15) << 8) | packet[start+2])]
    assert sec[0] == 0 and mpeg_crc(sec) == 0 and len(sec) == 16
    assert int.from_bytes(sec[8:10], 'big') == 1
    assert int.from_bytes(sec[10:12], 'big') & 0x1fff == PMT

def filter_pmt(packet):
    assert (packet[1] & 64) and (packet[3] & 0x30) == 0x10
    start = packet[4] + 5
    end = start + 3 + (((packet[start+1] & 15) << 8) | packet[start+2])
    assert end <= TS_SIZE
    sec = packet[start:end]
    assert sec[0] == 2 and mpeg_crc(sec) == 0
    assert int.from_bytes(sec[8:10], 'big') & 0x1fff == VIDEO
    index = 12 + (int.from_bytes(sec[10:12], 'big') & 0xfff)
    updated = bytearray(sec[:index])
    source_streams = []
    while index < len(sec)-4:
        stream_pid = int.from_bytes(sec[index+1:index+3], 'big') & 0x1fff
        stream_type = sec[index]
        source_streams.append((stream_pid, stream_type))
        next_index = index + 5 + (int.from_bytes(sec[index+3:index+5], 'big') & 0xfff)
        assert next_index <= len(sec)-4
        if stream_pid != AUDIO:
            updated.extend(sec[index:next_index])
        index = next_index
    assert source_streams == [(VIDEO, 0x1b), (AUDIO, 0x0f)]
    length = len(updated)+1
    updated[1] = (updated[1] & 0xf0) | (length >> 8)
    updated[2] = length & 255
    updated.extend(mpeg_crc(updated).to_bytes(4, 'big'))
    assert mpeg_crc(updated) == 0
    return packet[:start] + bytes(updated) + b'\xff'*(TS_SIZE-start-len(updated))

def packets(data):
    assert len(data) % TS_SIZE == 0
    for start in range(0, len(data), TS_SIZE):
        packet = data[start:start+TS_SIZE]
        assert packet[0] == 0x47 and not packet[1] & 0x80
        yield packet

source, output = map(Path, sys.argv[1:])
for v in ('av', 'video'):
    (output/v).mkdir(parents=True)
    (output/v/'index.m3u8').write_bytes((source/'index.m3u8').read_bytes())
evidence = []
for path in sorted(source.glob('seg*.ts')):
    original = path.read_bytes()
    counts = Counter()
    wire = bytearray()
    for packet in packets(original):
        current = pid(packet)
        counts[current] += 1
        if current == PMT:
            wire.extend(filter_pmt(packet))
        elif current == AUDIO:
            wire.extend(b'\x47\x1f\xff\x10' + b'\xff'*184)
        else:
            if current == PAT:
                pat(packet)
            wire.extend(packet)
    assert all(counts[value] for value in (PAT, PMT, VIDEO, AUDIO))
    assert len(wire) == len(original)
    assert all(
        a == b if pid(a) not in (PMT, AUDIO) else pid(b) == (PMT if pid(a) == PMT else NULL)
        for a,b in zip(packets(original), packets(wire), strict=True)
    )
    (output/'av'/path.name).write_bytes(original)
    (output/'video'/path.name).write_bytes(wire)
    evidence.append(dict(segment=path.name, bytes=len(wire), pat_packets=counts[PAT], pmt_packets=counts[PMT], video_packets_identical=counts[VIDEO], audio_packets_to_null=counts[AUDIO], av_sha256=hashlib.sha256(original).hexdigest(), video_sha256=hashlib.sha256(wire).hexdigest()))
assert len(evidence) == 4
print(json.dumps(evidence, indent=2))
