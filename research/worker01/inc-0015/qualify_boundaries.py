"""Reutiliza los recorridos de inc-0014 y añade T06 y H04 adjudicados."""
import argparse
import hashlib
import json
from pathlib import Path
import subprocess
import sys

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
PRIOR = HERE.parent / 'inc-0014'
sys.path.insert(0, str(PRIOR))
from probe_transitions import prepare, MEDIA
from prepare_boundaries import prepare as prepare_headers
from check_transitions import psi


def run(brs, folder, name):
    r = subprocess.run([str(brs), '--root', str(folder), str(folder/(name+'.brs'))], cwd=folder, capture_output=True, timeout=45)
    (folder/(name+'.log')).write_bytes(r.stdout)
    (folder/(name+'.err')).write_bytes(r.stderr)
    (folder/(name+'.exit')).write_text(str(r.returncode)+'\n')
    assert r.returncode == 0 and not r.stderr, (name, r.stderr)
    return [json.loads(x[1:]) for x in r.stdout.decode().splitlines() if x.startswith('@')]


def build(folder, brs):
    prepare(ROOT, 'worktree', folder)
    transport = (folder/'transport.brs').read_bytes()
    video = (HERE.parent/'inc-0007/originals/a.ts').read_bytes()[:564]
    sec = psi.section(video[376:564]); assert sec[0] == 2
    assert sec[12] == 2  # MPEG-2 video, sin audio en este fixture.
    extra = MEDIA.array('videoOnly', video).encode()
    main = MEDIA.routine(transport,'Main')
    main = main.replace(b'    StreamCase([forward, reverse, remaining], ["T01", "T03", "T05"])', extra+b'''    StreamCase([remaining, remaining], ["T06", "T06-repeat"])
    StreamCase([videoOnly, videoOnly, forward, videoOnly], ["T07", "T07-repeat", "T08", "T09"])
    StreamCase([remaining], ["T10-failed-send"])''')
    transport = transport.replace(MEDIA.routine(transport,'Main'), main)
    transport = transport.replace(b'    print "@" + FormatJson({id: m.ids.Shift(), packet: packet, tracks: tracks, selected: m.topref.selectedAudioIdx})\n    return amount',b'''    id = m.ids.Shift()
    delivered = amount
    if id = "T10-failed-send" then delivered = 0
    print "@" + FormatJson({id: id, packet: packet, tracks: tracks, selected: m.topref.selectedAudioIdx, observed: m.topref.detectedTracksJson <> "", delivered: delivered})
    if delivered = 0 then return -1
    return amount''')
    transport = transport.replace(b'send: writeObserved, isException: noEvent}',b'send: writeObserved, isException: noEvent, eWouldBlock: noEvent}')
    (folder/'transport.brs').write_bytes(transport)
    t = run(brs,folder,'transport')
    assert [r['id'] for r in t] == ['T06','T06-repeat','end','T07','T07-repeat','T08','T09','end','T10-failed-send','end']
    assert [r['consumed'] for r in t if r['id']=='end']==[1128,2256,564]
    assert [r['failed'] for r in t if r['id']=='end']==[False,False,True]
    media = [r for r in t if r['id']!='end']
    # El consumidor recibe únicamente reportes emitidos, no inventarios fabricados.
    menu = (folder/'menu.brs').read_bytes()
    lines=['sub Main()']
    for r in media:
        if r['id']=='T10-failed-send': continue
        if r['id'] in ('T06','T07'):
            lines += ['    InitMenu()', '    m.video.availableAudioTracks = []', '    m.tsSelectable = true', '    m.vodVariants = [{audioInfo:"spa|spa",mediaCode:"synthetic"}]', '    RenderPlayerMenu()']
        if r['observed']:
            raw=json.dumps(r['tracks'],separators=(',',':')).replace('"','""')
            lines += [f'    raw = "{raw}"',f'    m.tsProxyTask.selectedAudioIdx = {r["selected"]}', '    m.tsProxyTask.detectedTracksJson = raw', '    OnTsProxyTracks(NewEvent(m.tsProxyTask, raw))']
        lines += [f'    print "@" + FormatJson({{id:"{r["id"]}", inventory:m.tsAudioTracks, choices:GetAudioChoices(), selected:m.tsActiveAudioIdx}})']
        if r['id'] in ('T06','T07'):
            lines += ['    handled = HandleMenuKey("OK")', f'    print "@" + FormatJson({{id:"{r["id"]}-OK", launches:m.launches, manual:m.manualAudioSet}})']
    lines+=['end sub','']
    menu=menu.replace(MEDIA.routine(menu,'Main'),'\n'.join(lines).encode())
    (folder/'menu.brs').write_bytes(menu)
    m=run(brs,folder,'menu')
    expected={'T06':([263],0),'T06-repeat':([263],0),'T07':([], -1),'T07-repeat':([], -1),'T08':([257,263],0),'T09':([], -1),'T10-failed-send':([263],0)}
    tests={}
    for r in media:
        pid,idx=expected[r['id']]
        section=psi.section(bytes(r['packet'])); assert section is not None
        tracks=[x['pid'] for x in r['tracks']]
        tests[r['id']]=bool(r['observed'] and tracks==pid and r['selected']==idx and r['delivered']==(0 if r['id']=='T10-failed-send' else 564))
    for r in m:
        if r['id'].endswith('-OK'):
            tests['menu-'+r['id']]=r['launches']==0 and not r['manual']
        else:
            ids=expected[r['id']][0]
            tests['menu-'+r['id']]=r['inventory'] is not None and [x['pid'] for x in r['inventory']]==ids and sum(x['kind']=='tsidx' for x in r['choices'])==(2 if len(ids)>1 else 0)
    # Un reporte de PMT procesada puede preceder al envío exitoso.
    tests['processed-not-delivered']=t[-2]['delivered']==0 and t[-1]['failed']
    (folder/'audio-results.json').write_text(json.dumps({'tests':tests,'passed':sum(tests.values()),'total':len(tests),'transport':t,'menu':m},indent=2)+'\n')
    h=folder/'headers';prepare_headers(ROOT,h)
    path=h/'vod-headers.brs'; raw=path.read_bytes()
    anchor=b'    HeaderCase("H05-identical-case-variants", h, 206, 1000, -1)'
    raw=raw.replace(anchor,anchor+b'''\n    h["ETag"] = Chr(34) + "strong-b" + Chr(34)
    HeaderCase("H12-conflict-swapped", h, 206, 1000, -1)
    h["ETag"] = Chr(34) + "Strong-a" + Chr(34)
    HeaderCase("H13-case-sensitive-value", h, 206, 1000, -1)''')
    path.write_bytes(raw)
    values=run(brs,h,'vod-headers'); assert len(values)==13
    expected_accept={'H01','H02','H03','H05','H11'}
    checks={r['id']: r['accepted']==(r['id'].split('-')[0] in expected_accept) for r in values}
    assert next(r for r in values if r['id'].startswith('H08'))['cancelCalls']==1
    (folder/'header-results.json').write_text(json.dumps({'tests':checks,'passed':sum(checks.values()),'total':len(checks),'observations':values},indent=2)+'\n')
    print(json.dumps({'audio': [sum(tests.values()),len(tests)],'headers':[sum(checks.values()),len(checks)]}))

if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('brs',type=Path);p.add_argument('folder',type=Path);a=p.parse_args();build(a.folder,a.brs)
