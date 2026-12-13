"""Conecta las observaciones de transporte con el consumidor real del menú."""
import argparse
import json
from pathlib import Path
from probe_transitions import MEDIA


def prepare(phase, output):
    menu = (phase/'menu.brs').read_bytes()
    records = [json.loads(line[1:]) for line in
               (phase/'transport.log').read_text().splitlines()
               if line.startswith('@')]
    assert [x['id'] for x in records] == ['T01','T03','T05','end']
    main = '''sub Main()
    InitMenu()
    m.video.availableAudioTracks = []
    m.tsSelectable = true
    m.vodVariants = [{audioInfo:"spa|spa",mediaCode:"synthetic"}]
    print "@" + FormatJson({id:"F01", choices:GetAudioChoices()})
    m.tsProxyTask.detectedTracksJson = RemainingJson()
    OnTsProxyTracks(NewEvent(m.tsProxyTask, RemainingJson()))
    print "@" + FormatJson({id:"F02", choices:GetAudioChoices()})
    InitMenu()
    m.video.availableAudioTracks = []
    m.tsSelectable = true
'''
    for record in records[:-1]:
        raw = json.dumps(record['tracks'],separators=(',',':')).replace('"','""')
        main += f'''    raw = "{raw}"
    m.tsProxyTask.detectedTracksJson = raw
    m.tsProxyTask.selectedAudioIdx = {record['selected']}
    OnTsProxyTracks(NewEvent(m.tsProxyTask, raw))
    print "@" + FormatJson({{id:"F{record['id']}", inventory:m.tsAudioTracks, selected:m.tsActiveAudioIdx}})
'''
    main += 'end sub\n'
    output.write_bytes(menu.replace(MEDIA.routine(menu, 'Main'),main.encode()))

if __name__ == '__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('phase',type=Path);p.add_argument('output',type=Path)
    a=p.parse_args();prepare(a.phase,a.output)
