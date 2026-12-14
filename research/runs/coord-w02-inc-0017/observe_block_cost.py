"""Contratos dirigidos sobre bloques vacíos y límites independientes."""
import base64, hashlib, json, os, subprocess, sys, time, zlib
from pathlib import Path

def empty_fixed(count):
    # Bloques fijos vacíos: tres bits de cabecera y siete de EOB.
    out = bytearray((10*count+7)//8)
    for i in range(count):
        pos=10*i
        out[pos//8] |= (3 if i==count-1 else 2) << (pos%8)
    return bytes(out)

def run():
    sdk, assembly, output = map(Path, sys.argv[1:])
    rows=[]
    for count in (1,1024,16384,262144,1048576):
        raw=empty_fixed(count)
        oracle=zlib.decompressobj(-15); data=oracle.decompress(raw,1)
        assert oracle.eof and not data and not oracle.unused_data and not oracle.unconsumed_tail
        request=f'empty-{count}\t0\t0\t{base64.b64encode(raw).decode()}\n'
        started=time.perf_counter()
        p=subprocess.run([str(sdk/'dotnet'),str(assembly),'scan'],input=request,text=True,capture_output=True,timeout=30)
        elapsed=time.perf_counter()-started
        assert p.returncode==0 and p.stdout.strip()==f'empty-{count}\tACCEPT\t{10*count}', (p.stdout,p.stderr)
        rows.append(dict(blocks=count, compressed_bytes=len(raw), expanded_bytes=0, sha256=hashlib.sha256(raw).hexdigest(), logical_bits=10*count, expected=True, accepted=True, elapsed_seconds=round(elapsed,6)))
    # CRC, longitud y datos posteriores se comprueban de forma separada.
    raw=empty_fixed(1024); negative=[]
    for label,b,expected,crc in [('wrong-crc',raw,0,1),('wrong-expanded-length',raw,1,0),('trailing-byte',raw+b'\0',0,0),('truncated-eob',raw[:-1],0,0)]:
        p=subprocess.run([str(sdk/'dotnet'),str(assembly),'scan'],input=f'{label}\t{expected}\t{crc}\t{base64.b64encode(b).decode()}\n',text=True,capture_output=True,timeout=30)
        assert p.returncode==0 and p.stdout.startswith(label+'\tREJECT\t'),(p.stdout,p.stderr)
        negative.append(dict(case=label,sha256=hashlib.sha256(b).hexdigest(),result=p.stdout.strip().split('\t')[2]))
    output.write_text(json.dumps(dict(scope='CoreCLR end-to-end process elapsed; synthetic empty fixed blocks; not a worst-case bound or native benchmark',cases=rows,negative=negative),indent=2)+'\n')
    print(output.read_text())
if __name__=='__main__': run()
