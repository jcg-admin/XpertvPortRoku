"""Caracteriza la admisión de resultados Bridge del mismo propietario."""
import hashlib
import json
import re
import subprocess
import sys
import tempfile
from pathlib import Path


def main():
    source, runtime, output = map(Path, sys.argv[1:4])
    raw = source.read_bytes()
    main_body = b'''sub Main()
    PairCase("duplicate",false)
    PairCase("different",true)
end sub
sub PairCase(mode as String, different as Boolean)
    m.vodGen = 8
    m.plays = []
    m.bridgeTask = TaskNode("current",8,[])
    m.bridgeSid = "existing"
    m.spinner = {visible:true}
    m.playingBridge = false
    m.top = {}
    m.playback = "unchanged"
    first = {ok:true,generation:8,sid:"first-sid",playUrl:"http://synthetic.invalid/first",encoder:"H264"}
    second = first
    if different then second = {ok:true,generation:8,sid:"second-sid",playUrl:"http://synthetic.invalid/second",encoder:"H264"}
    OnBridgeSessionResult(Event(m.bridgeTask,first))
    OnBridgeSessionResult(Event(m.bridgeTask,second))
    print "@" + FormatJson({id:mode,sid:m.bridgeSid,plays:m.plays,playingBridge:m.playingBridge})
end sub'''
    program, count = re.subn(rb'(?m)^sub Main\(\)\n[\s\S]*?^end sub$', lambda _:main_body, raw, count=1)
    assert count == 1
    with tempfile.TemporaryDirectory(prefix='xpr-w01-bridge-') as tmp:
        script = Path(tmp)/'pair.brs'
        script.write_bytes(program)
        result = subprocess.run([str(runtime.resolve()), '--root', tmp,
                                 str(script)], capture_output=True, timeout=30)
    result.check_returncode()
    assert not result.stderr
    rows = [json.loads(line[1:]) for line in result.stdout.decode().splitlines() if line.startswith('@')]
    assert len(rows)==2
    for row, different in zip(rows,(False,True)):
        assert row['id']==('different' if different else 'duplicate')
        assert row['sid']==('second-sid' if different else 'first-sid')
        assert row['playingBridge'] is True
        assert row['plays']==[{'url':'http://synthetic.invalid/first','format':'hls'}, {'url':'http://synthetic.invalid/'+('second' if different else 'first'),'format':'hls'}]
    data = dict(scope='Explicit sequential callback invocation using exact extracted routine and worker doubles; not native scheduling, delivery, or policy.',source_sha256=hashlib.sha256(raw).hexdigest(),generated_sha256=hashlib.sha256(program).hexdigest(),exit=result.returncode,observations=rows)
    output.write_text(json.dumps(data,indent=2,ensure_ascii=False)+'\n')


if __name__=='__main__':
    main()
