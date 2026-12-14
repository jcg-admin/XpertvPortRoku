"""Recibe registros completos; contrasta bytes PSI, inventario y oráculos."""
import hashlib
import json
from pathlib import Path
import sys

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent/'inc-0014'))
from check_transitions import psi


def rows(folder, name):
    assert (folder/(name+'.exit')).read_text().strip() == '0'
    assert not (folder/(name+'.err')).read_bytes()
    return [json.loads(x[1:]) for x in (folder/(name+'.log')).read_text().splitlines() if x.startswith('@')]


def stream_entries(packet):
    section = psi.section(bytes(packet))
    assert section is not None and section[0] == 2
    cursor = 12+(int.from_bytes(section[10:12],'big') & 4095)
    end = len(section)-4
    entries = []
    while cursor < end:
        length = 5+(int.from_bytes(section[cursor+3:cursor+5],'big') & 4095)
        assert cursor+length <= end
        entries.append((section[cursor], int.from_bytes(section[cursor+1:cursor+3],'big') & 8191))
        cursor += length
    assert cursor == end
    return entries


def check_phase(folder, corrected):
    t=rows(folder,'transport'); m=rows(folder,'menu'); h=rows(folder/'headers','vod-headers')
    assert [r['id'] for r in t] == ['T06','T06-repeat','end','T07','T07-repeat','T08','T09','end','T10-failed-send','end']
    assert [r['id'] for r in m] == ['T06','T06-OK','T06-repeat','T07','T07-OK','T07-repeat','T08','T09']
    assert [r['id'].split('-')[0] for r in h] == ['H01','H02','H03','H04','H05','H12','H13','H06','H07','H08','H09','H10','H11']
    expected={'T06':([263],0),'T06-repeat':([263],0),'T07':([], -1),'T07-repeat':([], -1),'T08':([257,263],0),'T09':([], -1),'T10-failed-send':([263],0)}
    tests={}; emitted={}
    single=(HERE.parent/'inc-0012/audio-originals/remaining.ts').read_bytes()[376:564]
    video=(HERE.parent/'inc-0007/originals/a.ts').read_bytes()[376:564]
    for r in t:
        k=r['id']
        if k=='end': continue
        inventory,sel=expected[k]; es=stream_entries(r['packet']); emitted[k]=es
        assert es==([(2,256)] if k.startswith(('T07','T09')) else [(15,257 if k=='T08' else 263)])
        if k.startswith(('T06','T10')): assert bytes(r['packet'])==single
        if k.startswith(('T07','T09')): assert bytes(r['packet'])==video
        assert [x['idx'] for x in r['tracks']]==list(range(len(r['tracks'])))
        tests[k]=r['observed'] and [x['pid'] for x in r['tracks']]==inventory and r['selected']==sel and r['delivered']==(0 if k.startswith('T10') else 564)
    for r in m:
        k=r['id']
        if k.endswith('-OK'): tests['menu-'+k]=not r['manual'] and r['launches']==0
        else:
            inventory,sel=expected[k]
            tests['menu-'+k]=r['inventory'] is not None and [x['pid'] for x in r['inventory']]==inventory and r['selected']==sel and sum(x['kind']=='tsidx' for x in r['choices'])==(2 if len(inventory)>1 else 0)
    tests['processed-not-delivered']=t[-2]['delivered']==0 and t[-1]['failed']
    assert [r['consumed'] for r in t if r['id']=='end']==[1128,2256,564]
    assert [r['failed'] for r in t if r['id']=='end']==[False,False,True]
    # Repeticiones dentro de cada contexto: solo una publicación inicial.
    publications=(folder/'transport.log').read_text().count('[XuperTsProxy] PMT tracks=')
    assert publications==(5 if corrected else 2), publications
    checks={r['id']:r['accepted']==(r['id'].split('-')[0] in {'H01','H02','H03','H05','H11'}) for r in h}
    header={r['id'].split('-')[0]:r for r in h}
    assert header['H08']['cancelCalls']==1
    assert [header[k]['etagBytes'] for k in ('H01','H02','H03','H05','H11')]==[list(b'"strong-a"'),[],list(b'W/"weak-a"'),list(b'"strong-a"'),list(b'"strong-b"')]
    result={'audio':{'passed':sum(tests.values()),'total':len(tests),'tests':tests,'emitted_streams':emitted,'publications':publications},'headers':{'passed':sum(checks.values()),'total':len(checks),'tests':checks}}
    return result


def verify():
    r,g,f=(check_phase(HERE/n,n!='red') for n in ('red','green','refactor'))
    assert (r['audio']['passed'],r['headers']['passed'])==(5,10)
    assert g==f and (f['audio']['passed'],f['headers']['passed'])==(16,13)
    for name in ('transport.log','menu.log','headers/vod-headers.log'):
        assert (HERE/'green'/name).read_bytes()==(HERE/'refactor'/name).read_bytes()
    for i in (1,2,3): rows(HERE/'refactor'/f'group-{i}','transport')
    assert b''.join((HERE/'refactor'/f'group-{i}'/'transport.log').read_bytes() for i in (1,2,3))==(HERE/'refactor/transport.log').read_bytes()
    old=HERE.parent/'inc-0014/regressions'; new=HERE/'regressions'
    a,b=rows(old,'pmt'),rows(new,'pmt')
    assert len(a)==len(b)==6 and a[:-1]==b[:-1]
    assert b[-1]['reported'] and b[-1]['selected']==0 and [t['pid'] for t in b[-1]['tracks']]==[263]
    assert a[-1]['pmtPacket']==b[-1]['pmtPacket']; assert rows(old,'audio')==rows(new,'audio') and len(rows(new,'audio'))==10
    assert (new/'duration.log').read_bytes()==(HERE.parent/'inc-0013/logs/duration-refactor.log').read_bytes()
    assert len((new/'duration.log').read_text().splitlines())==28
    assert json.loads((new/'vod-identity.json').read_text())['actual']==[90,0,0]
    assert json.loads((new/'fragmented.log').read_text())=={'changed':0,'pmtPid':4096,'reported':False,'tracks':''}
    assert len(json.loads((new/'ts-proxy.log').read_text())['cases'])==14
    for n in ('duration','fragmented','ts-proxy','bsc'):
        assert (new/(n+'.exit')).read_text().strip()=='0' and not (new/(n+'.err')).read_bytes()
    return {'red':r,'green':g,'refactor':f,'regressions':{'duration':28,'inter_response':[90,0,0],'ts_proxy':14,'pmt_unchanged':5,'pmt_intended_change':'P05 observed singleton; packet unchanged','audio_unchanged':10,'fragmented':1,'bsc_exit':0},'limits':['actual routines with bounded doubles; no native SceneGraph or HTTP','inventory denotes processed PMT, not successful delivery','H11 collapsed key cannot be recovered','no selection fallback or universal identity']}

if __name__=='__main__':print(json.dumps(verify(),indent=2,sort_keys=True,ensure_ascii=False))
