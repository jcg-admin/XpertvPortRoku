import argparse, hashlib, json, re, subprocess
from collections import Counter
from pathlib import Path
parser = argparse.ArgumentParser(description="Audit current Roku case oracles.")
parser.add_argument("--repository", type=Path, default=Path.cwd())
parser.add_argument("--output", type=Path, required=True)
args = parser.parse_args()
ROOT = args.repository
HEAD = 'dea42692e2e05c8492ccd7365780d7a6afed00f7'
MANIFEST = 'doc/project-management/planning/quality/execution-populations.json'
def blob(revision, path):
    return subprocess.check_output(['git', '-C', ROOT, 'show', f'{revision}:{path}'])
def enclosing(lines):
    name = ''
    index = {}
    for line_no, text in enumerate(lines, 1):
        method = re.match(r'\s*(?:sub|function)\s+(\w+)', text, re.I)
        if method:
            name = method[1]
        case = re.search(r'(?i)\b(?:check_value|assertequal)\("([^"]+)"', text)
        if case:
            assert case[1] not in index
            index[case[1]] = (line_no,name,text.strip())
    return index
groups = {
 'manifest': ('hls_playlist_basics','doc/architecture/media.rst',29,'XPR-PBI-ASIS-R01'),
 'check_origin_restart': ('hls_same_origin_rewind_vs_replacement','doc/project-management/planning/backlog/product-backlog.json',None,'XPR-PBI-ASIS-R01'),
 'check_discontinuities': ('hls_discontinuity_and_window_retention','doc/architecture/media.rst',29,'XPR-PBI-ASIS-R01'),
 'check_origin_failover': ('hls_origin_retry_failover_restoration','doc/project-management/planning/backlog/product-backlog.json',None,'XPR-PBI-ASIS-R01'),
 'check_live_owner': ('live_proxy_readiness_and_owner','doc/architecture/player-integration.rst',22,None),
 'check_video_states': ('vod_seek_and_reproduction_states','doc/architecture/player-integration.rst',124,'XPR-PBI-ASIS-R02'),
 'check_late_playing': ('foreign_playing_and_cancellation','doc/architecture/session-race.rst',320,'XPR-PBI-ASIS-R02'),
 'check_start_reply': ('bridge_session_request_and_reply','doc/architecture/media.rst',20,'XPR-PBI-ASIS-R02'),
 'check_stop_reply': ('bridge_stop_request_and_reply','doc/architecture/session-race.rst',137,'XPR-PBI-ASIS-R02'),
 'check_transport_failures': ('bridge_error_and_timeout','doc/architecture/media.rst',20,'XPR-PBI-ASIS-R02'),
 'emit_session_results': ('bridge_response_validation','doc/architecture/media.rst',20,'XPR-PBI-ASIS-R02'),
 'check_pending_stop': ('stop_before_sid','doc/architecture/session-race.rst',320,'XPR-PBI-ASIS-R02'),
 'check_replacement': ('replacement_and_targeted_stop','doc/architecture/session-race.rst',137,'XPR-PBI-ASIS-R02'),
 'check_session_failure': ('terminal_failure_and_retained_reply','doc/architecture/player-integration.rst',168,'XPR-PBI-ASIS-R02'),
 'check_missing_sid': ('sidless_acceptance_and_stop_boundary','doc/architecture/session-race.rst',236,'XPR-PBI-ASIS-R02'),
 'check_waiting_owner': ('successor_pending_ownership','doc/architecture/session-race.rst',408,'XPR-PBI-ASIS-R02'),
 'check_late_success': ('retained_reply_after_success_and_stop','doc/architecture/session-race.rst',408,'XPR-PBI-ASIS-R02'),
 'check_video_during_replacement': ('video_event_during_successor_pending','doc/architecture/player-integration.rst',168,'XPR-PBI-ASIS-R02'),
 'check_video_after_rejection': ('terminal_rejection_and_fresh_retry','doc/architecture/player-integration.rst',168,'XPR-PBI-ASIS-R02'),
 'check_stopped_failure': ('rejected_session_stop','doc/architecture/player-integration.rst',168,'XPR-PBI-ASIS-R02'),
 'check_epoch_after_pending_stop': ('stop_epoch_and_canceled_owner','doc/architecture/session-race.rst',320,'XPR-PBI-ASIS-R02'),
 'check_video_tracks': ('native_track_double_preference','doc/architecture/audio.rst',68,'XPR-PBI-ASIS-R05'),
 'check_proxy_transfer': ('ts_transfer_inventory_and_fallback','doc/architecture/audio.rst',109,'XPR-PBI-ASIS-R05'),
 'check_audio_route': ('audio_selection_producer_delegation','doc/architecture/audio.rst',109,'XPR-PBI-ASIS-R05'),
 'check_admission': ('ts_proxy_request_admission','doc/architecture/ts-proxy.rst',22,'XPR-PBI-ASIS-R03'),
 'check_selection': ('ts_pmt_integrity_and_ordinal','doc/architecture/ts-proxy.rst',124,'XPR-PBI-ASIS-R03'),
 'check_program_ownership': ('ts_pat_pmt_ownership','doc/architecture/ts-proxy.rst',242,'XPR-PBI-ASIS-R03'),
 'check_transport_codec': ('video_codec_probe_and_capability_double','doc/architecture/player-integration.rst',22,None),
 'check_container_labels': ('codec_container_sample_classification','doc/architecture/player-integration.rst',22,None),
 'check_transport_alignment': ('codec_program_ownership_and_alignment','doc/architecture/player-integration.rst',22,None),
 'audio_language_priority': ('audio_language_preference_and_manual_override','doc/architecture/audio.rst',41,'XPR-PBI-ASIS-R05'),
 'audio_request': ('ts_proxy_request_admission','doc/architecture/ts-proxy.rst',22,'XPR-PBI-ASIS-R03'),
 'audio_language': ('audio_token_and_language_classification','doc/architecture/audio.rst',41,'XPR-PBI-ASIS-R05'),
 'audio_http': ('ts_upstream_http_and_range_grammar','doc/architecture/ts-proxy.rst',30,'XPR-PBI-ASIS-R03'),
 'bridge_transport_main': ('bridge_missing_host_or_response','doc/architecture/media.rst',20,'XPR-PBI-ASIS-R02')
}
rec03 = {'PMT before PAT ignored','Other PMT PID ignored','Partial packet withheld','Owner publishes inventory'}
rec05 = {'Old owner same generation','Old error keeps successor loading','Current owner old generation','Previous SID ignored while waiting','Successor retains ownership','Late result leaves SID','Late result leaves URL','Late result cannot replay','Current node cannot admit stale epoch','Stale epoch leaves retry subscribed','Fresh epoch cannot admit canceled node'}
def new_link(suite,label):
    if suite=='track_selection' and label in rec03:
        return 'REC-03','doc/requirements/functional-requirements.rst#* - REC-03','Contrasta publicación de inventario únicamente para la PMT gobernada por PAT válida y completa; no certifica salida audible.'
    if suite in ('session_ownership','session_delivery') and label in rec05:
        return 'REC-05','doc/requirements/functional-requirements.rst#* - REC-05','Discriminante local de no admisión de propietario o época anterior preservando el sucesor; sin SceneGraph ni transporte nativo.'
    return None
m=json.loads(blob(HEAD,MANIFEST))
campaign=next(c for c in m['campaigns'] if c['campaign'].endswith('/roku'))
revision=campaign['revision']
existing={(item['suite'],item['label']):item for item in m['individual_links'] if item['campaign']==campaign['campaign']}
rows=[]; links=[]
for suite in campaign['suites']:
    name=suite['suite']
    log=blob(m['evidence_commit'],suite['log'])
    assert hashlib.sha256(log).hexdigest()==suite['sha256']
    code=blob(revision,suite['test_source']).decode().splitlines()
    index=enclosing(code)
    suite_count=0
    labels=[]
    assert blob(m['evidence_commit'], suite['exit_status']).strip()==b'0'
    assert log.decode().splitlines().count('FAILURES= 0')==1
    for n,line in enumerate(log.decode().splitlines(),1):
        if not line.startswith('PASS '):
            assert not line.startswith(('FAIL ','NOT_RUN '))
            continue
        suite_count+=1
        value=line[5:]
        packet=json.loads(value) if value.startswith('{') else {'label':value}
        label=packet['label']
        labels.append(label)
        source_row=index.get(label)
        if source_row is None:
            suffix=next((s for s in (' timeout epoch',' timeout',' cancel count') if label.endswith(s)),None)
            assert name=='bridge_transport' and suffix, (name,label)
            row_no,row=next((number,text) for number,text in enumerate(code,1) if 'action + "' + suffix + '"' in text)
            source_row=(row_no,'check_transport_failures',row.strip())
        row_no,method,oracle=source_row
        if name=='audio':
            section='audio_request' if label.startswith('request') else ('audio_language' if label.startswith('audio') else 'audio_http')
        elif method=='Main':
            section={'manifest':'manifest', 'audio_language_priority':name, 'bridge_transport':'bridge_transport_main', 'codec_capabilities':'check_transport_codec'}[name]
        else:
            section=method
        group,authority,authority_line,pbi=groups[section]
        if authority_line:
            authority+=f':{authority_line}'
        else:
            authority+=f'#{pbi}'
        row={'campaign':campaign['campaign'],'run_revision':revision,'suite':name,'label':label,'result':'PASS',
             'evidence_path':suite['log'],'evidence_line':n,'oracle_path':suite['test_source'],'oracle_line':row_no,
             'oracle':oracle,'technical_discriminant':group,'context_authority':authority}
        if 'expected' in packet:
            row.update(expected=packet['expected'],actual=packet['actual'])
        if (name,label) in existing:
            row.update(disposition='preserve_existing_individual_link',existing=existing[name,label])
        elif (result:=new_link(name,label)):
            req,req_authority,bound=result
            link=dict(campaign=campaign['campaign'],suite=name,label=label,authority=req_authority,bound=bound,requirement=req,pbi=pbi)
            row.update(disposition='propose_individual_candidate_requirement',candidate=link)
            links.append(link)
        else:
            row.update(disposition='retain_campaign_context',reason='Oráculo local preservado; este caso no autoriza cumplimiento individual de un requisito gestionado.')
        rows.append(row)
    assert suite_count==campaign['population_contract'][name]
    assert len(set(labels))==suite_count
    assert hashlib.sha256(json.dumps(labels,ensure_ascii=False).encode()).hexdigest()==suite['labels_sha256']
assert len(rows)==362 and len({(i['campaign'],i['suite'],i['evidence_line']) for i in rows})==362
assert len(existing)==sum(r['disposition'].startswith('preserve') for r in rows)
result={'review_head':HEAD,'run_revision':revision,'evidence_revision':m['evidence_commit'],'total':len(rows),
        'dispositions':dict(Counter(r['disposition'] for r in rows)), 'groups':dict(Counter(r['technical_discriminant'] for r in rows)),
        'bound':'Solo caracterización local en brs con dobles; no ejecución de Roku OS, reproducción física, red real, OTA, BLD07 ni aceptación. No se suma bridge-wire.',
        'cases':rows,'proposed_links':links}
args.output.write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n')
print(result['dispositions'])
