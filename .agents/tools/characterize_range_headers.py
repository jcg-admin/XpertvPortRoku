import json, re, subprocess, sys
from pathlib import Path
SOURCE=Path(sys.argv[1])
FIXTURE=Path(sys.argv[2])
OUT=Path(sys.argv[3])
BRS=Path(sys.argv[4])
EXPECTED_FAILS=set(sys.argv[5:])
src=SOURCE.read_text()
match=re.search(r'^function ReadVodRange\(.*?(?=^function VodPtsSeconds\()',src,re.M|re.S)
assert match
routine=match[0]
for old,new in [('wait(100, port)','FakeWait(100, port)'),('type(msg) = "roUrlEvent"','type(msg) = "roAssociativeArray"'),('CreateObject("roFileSystem").Stat(outPath)','m.testInfo'),('data = CreateObject("roByteArray")','data = m.testData'),('not data.ReadFile(outPath)','not m.testReadOk')]:
    assert routine.count(old)==1
    routine=routine.replace(old,new)
fixture=FIXTURE.read_text().split('function SafeStr(',1)[1]
fixture, terminator=fixture.rsplit('end sub',1)
assert not terminator.strip()
cases={
 'range-contradictory-total':('bytes 0-65535/90000','bytes 0-65535/90001',65536,False),
 'range-contradictory-total-swapped':('bytes 0-65535/90001','bytes 0-65535/90000',65536,False),
 'range-valid-then-malformed':('bytes 0-999/1000','malformed',1000,False),
 'range-malformed-then-valid':('malformed','bytes 0-999/1000',1000,False),
 'range-duplicate-equivalent':('bytes 0-999/1000','BYTES 0-999/1000 ',1000,True),
 'range-duplicate-identical':('bytes 0-999/1000','bytes 0-999/1000',1000,True),
 'range-collapsed-before-reader':('bytes 0-999/999','bytes 0-999/1000',1000,True),
}
for key,(left,right,size,_) in cases.items():
    fixture+='    h = CreateObject("roAssociativeArray")\n'
    mode='case-sensitive' if key!='range-collapsed-before-reader' else 'default'
    if mode=='case-sensitive':
        fixture+='    h.SetModeCaseSensitive()\n'
    fixture+=f'    h["Content-Range"] = {json.dumps(left)}\n    h["content-range"] = {json.dumps(right)}\n'
    fixture+=f'    HeaderCase("{key}", h, 206, {size}, -1)\n'
OUT.mkdir(parents=True,exist_ok=True)
program=OUT/'program.brs'
program.write_text(routine+'function SafeStr('+fixture+'end sub\n')
run=subprocess.run([BRS,"--root",OUT,program],cwd=OUT,text=True,capture_output=True,timeout=30,check=False)
(OUT/'raw.log').write_text(run.stdout)
(OUT/'stderr.log').write_text(run.stderr)
(OUT/'interpreter.exit').write_text(str(run.returncode)+'\n')
assert run.returncode==0,run.stderr
results={}; failures=set()
historical_expected=dict(zip(
 ('H01','H02','H03','H04','H05','H06','H07','H08','H09','H10','H11','H12','H13'),
 (True,True,True,False,True,False,False,False,False,False,True,False,False),
 strict=True))
for line in run.stdout.splitlines():
    if not line.startswith('@'): continue
    value=json.loads(line[1:])
    key=value['id']
    assert key not in results
    if key in cases:
        expected=cases[key][3]
        assert len(value['headerKeys'])==(1 if key.endswith('before-reader') else 2)
        assert value['cancelCalls']==0 and value['ticks']==1
        if value['accepted'] and expected: assert value['total']==1000
    else:
        expected=historical_expected[key.split('-')[0]]
    value['expectedAccepted']=expected
    value['result']='PASS' if value['accepted']==expected else 'FAIL'
    if value['result']=='FAIL': failures.add(key)
    results[key]=value
assert len(results)==20,results.keys()
(OUT/'results.json').write_text(json.dumps(list(results.values()),indent=2)+'\n')
print(f'{20-len(failures)} PASS / {len(failures)} FAIL: {sorted(failures)}')
assert failures==EXPECTED_FAILS,(failures,EXPECTED_FAILS)
