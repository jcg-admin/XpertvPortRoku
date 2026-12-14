"""Valida identidades, cobertura y observaciones discriminantes."""
import hashlib
import json
from pathlib import Path
import subprocess
import sys


def sha(raw):
    return hashlib.sha256(raw).hexdigest()


def evaluate(repo, folder):
    manifest = json.loads((folder/'programs/manifest.json').read_text())
    contracts = json.loads((folder/'contracts.json').read_text())
    assert manifest['revision'] == contracts['parent']
    for path, digest in manifest['sources'].items():
        raw = subprocess.check_output(['git','-C',str(repo),'show',contracts['parent']+':'+path])
        assert sha(raw) == digest, path
    for path, digest in manifest['programs'].items():
        assert sha((folder/'programs'/path).read_bytes()) == digest
    for path, digest in manifest['new_fixtures'].items():
        assert sha((folder/path).read_bytes()) == digest
    records = []
    for name in ('seek','task','barrier','transport'):
        logs = folder/'logs'
        assert (logs/(name+'.exit')).read_text().strip() == '0'
        assert not (logs/(name+'.err')).read_bytes()
        for line in (logs/(name+'.log')).read_text().splitlines():
            if line.startswith('@'):
                row = json.loads(line[1:])
                if row['id'] == 'end':
                    row['id'] = 'P'+str(row['failAt'])+'-end'
                records.append(row)
    d = {x['id']:x for x in records}
    assert len(d) == len(records) == 32, len(records)
    def check(key, **fields):
        assert all(d[key][k] == v for k,v in fields.items()), (key,fields,d[key])
    check('S1-fallback-pending', pending=13, launches=0)
    check('S1-playing-before-timer',pending=0,seek=13,launches=0,timerOwner=1)
    check('S1-timer-after-playing',pending=0,launches=1)
    check('S2-replacement',pending=27,launches=1,timerOwner=None)
    a,b=d['S2-replacement'],d['S2-retired-timer']
    assert {k:v for k,v in a.items() if k!='id'}=={k:v for k,v in b.items() if k!='id'}
    check('S2-playing-after-replacement',pending=0,seek=27)
    a,b=d['S3-new-bridge'],d['S3-retired-error']
    assert {k:v for k,v in a.items() if k!='id'}=={k:v for k,v in b.items() if k!='id'}
    check('S3-current-error',owner=2,startSec=31,pending=0,state='PLAYBACK_FAILED')
    check('S4-live-guard',pending=13,seek=-777,state='PLAYBACK_LOADING')
    check('T1-empty-url',plays=[]); check('T1-false',plays=[])
    check('T1-first-url',plays=['http://first.invalid'])
    check('T1-new-url-same-owner',plays=['http://first.invalid','http://second.invalid'])
    check('T1-return-url',plays=['http://first.invalid','http://second.invalid','http://first.invalid'])
    check('T2-old-same-url',plays=['http://same.invalid'])
    check('T2-new-same-url',plays=['http://same.invalid']*2)
    for key in ('T3-aba','T3-index'):
        check(key+'-current',actual=0)
    check('T3-aba-json',selected=1); check('T3-index-only',selected=1)
    check('T4-retire-during-read',owner='none',selected=1)
    assert d['A1-pid-first']['tracks'][0]['pid']==d['A1-pid-reused']['tracks'][0]['pid']==257
    assert d['A1-pid-first']['tracks'][0]['lang']=='eng' and d['A1-pid-reused']['tracks'][0]['lang']=='spa'
    assert d['A1-new-unknown']['tracks']==d['A1-pid-reused']['tracks']
    check('A1-known-empty',tracks=[],selected=-1,target=1,manual=True)
    check('A1-replacement-pid',selected=1,target=1,manual=True)
    check('P1-before-pmt',observed=False,accepted=-1,amount=188)
    check('P1-end',consumed=188,accepted=0,failed=True)
    check('P2-first',observed=True,accepted=564)
    check('P2-after-pmt',observed=True,accepted=-1)
    check('P2-end',consumed=1128,accepted=564,failed=True)
    disposition={'S1':'CHARACTERIZED','S2':'PASS_SCOPE','S3':'CHARACTERIZED','S4':'PASS_SCOPE','T1':'CHARACTERIZED','T2':'PASS_SCOPE','T3':'CHARACTERIZED','T4':'CHARACTERIZED','A1':'CHARACTERIZED','P1':'PASS_SCOPE','P2':'CHARACTERIZED'}
    cases=[]
    for c in contracts['contracts']:
        rows=[r for r in records if r['id'].startswith(c['id']+'-')]
        assert rows
        cases.append({**c,'disposition':disposition[c['id']],'records':rows})
    assert sum(len(c['records']) for c in cases)==len(records)
    return {'parent':contracts['parent'],'cases':cases,'records':len(records),'limits':'Deterministic doubles; no native SceneGraph scheduling, physical Roku or network delivery. Candidate policies not adjudicated.'}


if __name__ == '__main__':
    print(json.dumps(evaluate(Path(sys.argv[1]),Path(sys.argv[2])),indent=2,sort_keys=True))
