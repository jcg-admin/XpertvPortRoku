import json,struct,sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[2]/'worker02/inc-0011'))
from output_contract import check_bridge,managed
from resource_contract import blob,BASE,identity
b=blob(BASE,'XuperTV-Puente-PC.exe'); im=managed(b)
clr=im.offset(im.u32(im.pe+24+96+14*8)); meta=im.offset(im.u32(clr+8)); pos=meta+16+im.u32(meta+12)+4
while True:
    end=b.index(0,pos+8)
    if b[pos+8:end]==b'#~':break
    pos=(end+4)&~3
x=bytearray(b); struct.pack_into('<I',x,pos+4,0)
print(json.dumps({'id':'XPR-BLD-CLR-F02','original':identity(b),'offset':pos+4,'old_declared_size':im.u32(pos+4),'mutated_declared_size':0,'mutant':identity(bytes(x)),'observed':check_bridge(bytes(x)),'expected':'reject malformed metadata before absence claim','limits':'Historical PE32 mutated in memory; not a candidate compilation or production defect'},indent=2))
