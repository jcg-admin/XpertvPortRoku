"""Recepción independiente de los registros efectivos del incremento."""
import argparse
import json
from pathlib import Path
from check_transitions import evaluate, psi

HERE = Path(__file__).resolve().parent


def load(folder, name, expected):
    assert (folder/(name+'.exit')).read_text().strip() == '0'
    assert not (folder/(name+'.err')).read_bytes()
    rows = [json.loads(x[1:]) for x in (folder/(name+'.log')).read_text().splitlines()
            if x.startswith('@')]
    keys = [r['id'].split('-', 1)[0] for r in rows]
    assert keys == expected, keys
    return dict(zip(keys,rows))


def verify(root):
    red, green, refactor = [evaluate(root/p) for p in ('red','green','refactor')]
    assert (red['passed'],red['failed']) == (3,11)
    assert green == refactor and refactor['failed'] == 0
    pmt = load(root/'regressions','pmt',['P01','P06','P02','P03','P04','P05'])
    expected = {'P01':([257,263],257,0), 'P06':([257,263],257,0),
                'P02':([263,257],263,0), 'P03':([263],263,0),
                'P04':([263,257],263,0), 'P05':([],263,-1)}
    for k,(inventory,pid,selected) in expected.items():
        r=pmt[k]; sec=psi.section(bytes(r['pmtPacket'])); assert sec is not None
        off=12+(int.from_bytes(sec[10:12],'big')&4095)
        assert int.from_bytes(sec[off+1:off+3],'big')&8191 == pid
        assert [t['pid'] for t in r['tracks']]==inventory
        assert r['selected']==selected and r['reported']==bool(inventory)
    assert pmt['P01']['pmtPacket']==pmt['P06']['pmtPacket']
    assert (root/'regressions/pmt.log').read_text().count('[XuperTsProxy] PMT tracks=')==4
    audio=load(root/'regressions','audio',[f'A{i:02}' for i in range(1,11)])
    contracts=json.loads((HERE.parent/'inc-0012/audio-contracts.json').read_text())['cases']
    controls={c['id']:all(audio[c['id']].get(k)==v for k,v in c['assertions'].items())
              for c in contracts if c['kind']=='control' and c['id'].startswith('A')}
    assert len(controls)==5 and all(controls.values())
    assert audio['A09']['nativeId'] in ('native-a','native-b')
    for n in ('player','ts-proxy','fragmented','bsc-refactor'):
        assert (root/'regressions'/(n+'.exit')).read_text().strip()=='0'
        assert not (root/'regressions'/(n+'.err')).read_bytes()
    assert len(json.loads((root/'regressions/ts-proxy.log').read_text())['cases'])==14
    fragment=json.loads((root/'regressions/fragmented.log').read_text())
    assert fragment=={'changed':0,'pmtPid':4096,'reported':False,'tracks':''}
    assert len([s for s in (root/'regressions/player.log').read_text().splitlines() if s.split(" ",1)[0].isdigit()])==10
    before=load(root/'red','followups',['F01','F02','FT01','FT03','FT05'])
    after=load(root/'refactor','followups',['F01','F02','FT01','FT03','FT05'])
    assert len(before['F01']['choices'])==len(after['F01']['choices'])==2
    assert len(before['F02']['choices'])==2 and after['F02']['choices'][0]['kind']=='none' and len(after['F02']['choices'])==1
    assert [t['pid'] for t in after['FT01']['inventory']]==[257,263]
    assert [t['pid'] for t in after['FT03']['inventory']]==[263,257]
    assert [t['pid'] for t in after['FT05']['inventory']]==[263]
    assert [t['pid'] for t in before['FT03']['inventory']]==[257,263]
    assert [t['pid'] for t in before['FT05']['inventory']]==[257,263]
    h=load(root/'boundaries','vod-headers',[f'H{i:02}' for i in range(1,12)])
    for v in h.values():
        v['etag']=None if v['etagBytes'] is None else bytes(v['etagBytes']).decode('ascii')
    assert [h[k]['etag'] for k in ('H01','H02','H03','H04','H05','H11')]==['"strong-a"','','W/"weak-a"','"strong-b"','"strong-a"','"strong-b"']
    assert all(h[k]['accepted'] for k in ('H01','H02','H03','H04','H05','H11'))
    assert all(not h[f'H{i:02}']['accepted'] for i in range(6,11))
    assert h['H08']['cancelCalls']==1
    cp=load(root/'boundaries','curpos-consumer',[f'C{i:02}' for i in range(1,6)])
    assert [x['startSec'] for x in cp.values()]==[0,0,4,0,12]
    return {'directed':{'red':red,'green':green,'refactor':refactor},
            'followups':{'red':before,'refactor':after},
            'pmt_regression':{'cases':expected,'publications_observed':4,'repeat_no_new_publication_log':True},
            'audio_controls':controls,'A09':audio['A09'],
            'fragmented_pmt':fragment,'ts_proxy_cases':14,'player_controls':10,
            'headers':h,'curpos_consumers':cp,
            'limits':['dobles de transporte, archivos, Video y Task; no ejecución nativa',
                      'H04/H11 requieren adjudicación y representación nativa de cabeceras',
                      'CP05 conserva búsqueda positiva previa; sin transmisión HTTP',
                      'A02-A05 directos conservados; se corrige la ruta efectiva del menú',
                      'la elección del proxy existente no se sustituye por otra política']}

if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('root',type=Path)
    a=p.parse_args();print(json.dumps(verify(a.root),indent=2,sort_keys=True,ensure_ascii=False))
