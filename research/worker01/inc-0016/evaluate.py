"""Admite observaciones completas; distingue oráculos de caracterización."""
import argparse
import hashlib
import json
from pathlib import Path
import sys

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / 'inc-0014'))
from check_transitions import psi
from prepare import PARENT, CHANNEL, source

GROUPS = {
    'seek': ['SK01-threshold', 'SK01-capture', 'SK01-invalid', 'SK01-consecutive',
             'SK02-first', 'SK02-repeat', 'SK03-bridge', 'SK03-direct-after',
             'SK03-bridge-after-direct', 'SK04-stop-late', 'SK04-channel-late',
             'SK04-content-late', 'SK05-retire', 'SK05-fallback',
             'SK05-timer-repeat', 'SK05-playing-after-fallback',
             'SK05-bridge-error', 'SK05-old-bridge-after-new',
             'SK05-new-intent', 'SK05-untagged-playing'],
    'task': ['AT01-retired-same-gen', 'AT01-retired-gen', 'AT02-stale-json',
             'AT02-current', 'AT02-repeat', 'AT03-invalid', 'AT03-outside',
             'AT03-minus-one', 'AT03-in-range', 'AT03-before-mixed',
             'AT03-mixed-old-json', 'AT03-coherent-after',
             'AT04-duplicate-ready', 'AT04-error-then-late', 'AT04-stop-then-late',
             'AT05-observed-before-error', 'AT05-after-error',
             'AS03-new-producer', 'AS03-late', 'AS03-empty',
             'AS04-new-producer-confirm', 'AS04-second-confirm',
             'AS04-same-list-new-producer', 'AS04-ts-second-confirm'],
    'barrier': ['AT02-change-during-read', 'AT02-stable-after-barrier'],
    'transport': ['AS01-first', 'AS01-reorder', 'AS01-repeat', 'AS01-restore', 'end',
                  'AS02-first', 'AS02-disappear', 'AS02-zero', 'AS02-multiple',
                  'end', 'AT05-partial', 'end'],
}


def require(condition, reason):
    if not condition:
        raise ValueError(reason)


def sha(raw):
    return hashlib.sha256(raw).hexdigest()


def verify_bytes(raw, expected, name):
    require(sha(raw) == expected, 'identity: '+name)


def verify_fixture(repo, path, name, identity):
    raw = (repo/'research/worker01'/path).read_bytes()
    verify_bytes(raw, identity['sha256'], name+' fixture')
    verify_bytes(raw[:564], identity['prefix_sha256'], name+' prefix')


def verify_programs(repo, programs):
    manifest = json.loads((programs/'manifest.json').read_text())
    require(manifest['revision'] == PARENT, 'parent revision')
    require(set(manifest['programs']) == {n+'.brs' for n in GROUPS}, 'program inventory')
    sources = {CHANNEL+p for p in ('components/5ac93.brs',
               'components/Tasks/TsAudioProxy.brs', 'source/d29a3.brs',
               'source/b540f.brs')}
    require(set(manifest['sources']) == sources, 'source inventory')
    fixtures = {'forward':'inc-0011/audio-originals/forward.ts',
                'reverse':'inc-0011/audio-originals/reverse.ts',
                'remaining':'inc-0012/audio-originals/remaining.ts'}
    require(set(manifest['fixtures']) == set(fixtures), 'fixture inventory')
    for name, path in fixtures.items():
        verify_fixture(repo, path, name, manifest['fixtures'][name])
    verify_bytes((repo/'research/worker01/inc-0007/originals/a.ts').read_bytes(),
                 manifest['video_fixture_sha256'], 'video fixture')
    for path, expected in manifest['sources'].items():
        verify_bytes(source(repo, path, PARENT), expected, path+' Git')
        verify_bytes((repo/path).read_bytes(), expected, path+' worktree')
    for name, expected in manifest['programs'].items():
        verify_bytes((programs/name).read_bytes(), expected, name)
    return manifest


def rows(folder, name):
    require((folder/(name+'.exit')).read_text().strip() == '0', name+' exit')
    require(not (folder/(name+'.err')).read_bytes(), name+' stderr')
    data = [json.loads(line[1:]) for line in (folder/(name+'.log')).read_text().splitlines() if line.startswith('@')]
    require([r['id'] for r in data] == GROUPS[name], name+' incomplete, duplicate or out-of-order observations')
    return data


def pids(row):
    return None if row['tracks'] is None else [t['pid'] for t in row['tracks']]


def audio_pid(row):
    packet = bytes(row['packet'])
    require(len(packet) == 188 and packet[0] == 71, 'TS packet length')
    sec = psi.section(packet)
    require(sec is not None and sec[0] == 2, 'PMT required')
    cursor = 12 + (int.from_bytes(sec[10:12], 'big') & 4095)
    result = []
    while cursor < len(sec)-4:
        end = cursor + 5 + (int.from_bytes(sec[cursor+3:cursor+5], 'big') & 4095)
        require(end <= len(sec)-4, 'ES length')
        if sec[cursor] == 15:
            result.append(int.from_bytes(sec[cursor+1:cursor+3], 'big') & 8191)
        cursor = end
    require(cursor == len(sec)-4 and len(result) <= 1, 'ES inventory')
    return result[0] if result else None


def evaluate(repo, programs, logs):
    manifest = verify_programs(repo, programs)
    data = {n: rows(logs, n) for n in GROUPS}
    r = {v['id']: v for records in data.values() for v in records if v['id'] != 'end'}
    ends = [v for v in data['transport'] if v['id'] == 'end']
    media = {v['id']: audio_pid(v) for v in data['transport'] if v['id'] != 'end'}
    for name, pid in media.items():
        v = r[name]
        require(v['observed'] and [x['idx'] for x in v['tracks']] == list(range(len(v['tracks']))), name+' inventory')
        require((pid is None and v['selected'] == -1 and not v['tracks']) or
                (pid is not None and 0 <= v['selected'] < len(v['tracks']) and v['tracks'][v['selected']]['pid'] == pid), name+' prepared PMT/report concordance')
    cases = {}

    def record(name, check, kind, oracle, result, limit, next_step):
        require(check, name+' oracle failed')
        cases[name] = {'execution':'complete', 'disposition':kind, 'oracle':oracle,
                       'result':result, 'limit':limit, 'next':next_step,
                       'records':[key for key in r if key.startswith(name+'-')]}

    def values(ids, key):
        return [r[n][key] for n in ids]

    sk1 = GROUPS['seek'][:4]
    record('SK01', values(sk1,'pending') == [0,4,4,9] and values(sk1,'launches') == [1,2,2,3], 'PASS',
           'Frontera existente >3; variante inválida no inicia ni modifica seek.',
           'Captura [0,4,4,9]; tres solicitudes de reproducción.', 'No acredita posición física.', 'Preservar regresión; semántica de intención anterior no generalizada.')
    record('SK02', values(['SK02-first','SK02-repeat'],'seek') == [12,-777] and values(['SK02-first','SK02-repeat'],'pending') == [0,0], 'PASS',
           'Una intención positiva se consume una vez.', 'Primera asignación seek=12; la segunda no escribe (sentinela -777).', 'Sentinela del doble, no seek nativo.', 'Correlacionar intento y evento nativo cuando exista esa frontera.')
    record('SK03', values(['SK03-bridge','SK03-direct-after','SK03-bridge-after-direct'],'startSec') == [12,12,0] and values(['SK03-bridge','SK03-direct-after','SK03-bridge-after-direct'],'seek') == [-777,-777,12] and all(r[n]['pending']==0 for n in GROUPS['seek'][6:9]), 'PASS',
           'El consumo en Bridge o Video elimina la misma intención; contrato startSec no negativo.', 'Bridge recibe 12 una vez; Bridge posterior a Video recibe 0.', 'Payload Task observado; sin HTTP ni Desktop.', 'Preservar X01 deshabilitada y L01–L07 pendientes.')
    sk4 = GROUPS['seek'][9:12]
    record('SK04', all(r[n]['generation']==9 and r[n]['pending']==0 and r[n]['seek']==-777 and r[n]['owner'] is None for n in sk4), 'PASS_SEEK_SCOPE',
           'STOP, nuevo canal y contenido invalidan el seek previo.', 'Tres resets correctos; un playing sin atribución puede cambiar el estado VOD a PLAYBACK_PLAYING.', 'La entrega tardía del mismo Video es inyección; estado nativo no acreditado.', 'Adjudicar procedencia y transición de estado separadamente.')
    record('SK05', values(['SK05-retire','SK05-fallback','SK05-timer-repeat','SK05-playing-after-fallback'],'pending') == [12,12,12,0] and r['SK05-timer-repeat']['launches']==1 and r['SK05-playing-after-fallback']['seek']==12 and r['SK05-bridge-error']['state']=='PLAYBACK_FAILED' and r['SK05-old-bridge-after-new']['launches']==0 and r['SK05-new-intent']['pending']==19 and r['SK05-untagged-playing']['seek']==19 and r['SK05-untagged-playing']['pending']==0, 'CHARACTERIZED',
           'Timer vigente consume una vez; respuesta Bridge retirada no inicia; observar evento Video sin procedencia.', 'Fallback conserva 12 hasta playing; error Bridge no restaura seek; nueva intención 19 consumida por playing sin identidad de intento.', 'No se puede distinguir evento nuevo de uno tardío del mismo Video; no adjudica restauración tras error.', 'Adjudicar conservación tras error y correlación de evento Video; sin nueva política.')
    record('AT01', all(pids(r[n])==[263,257] and r[n]['selected']==1 and r[n]['plays']==[] and r[n]['owner'].startswith('task-') and r[n]['duration']==70 for n in GROUPS['task'][:2]), 'PASS',
           'Nodo retirado o generación anterior no modifica sucesor.', 'ready/error/tracks retirados no alteran reproducción; duración anterior no se adopta.', 'Dobles de Task; no entrega nativa.', 'Preservar guardas de nodo y generación.')
    record('AT02', pids(r['AT02-stale-json'])==[257,263] and pids(r['AT02-current'])==[263,257] and r['AT02-current']['selected']==1 and all(r['AT02-current'][k]==r['AT02-repeat'][k] for k in r['AT02-current'] if k!='id') and pids(r['AT02-change-during-read'])==[257,263] and pids(r['AT02-stable-after-barrier'])==[263,257], 'PASS',
           'JSON anterior y cambio detectado por segunda lectura se rechazan; reporte estable es aceptado.', 'Rechazo del anterior y del intercalado instrumentado; duplicado conserva estado.', 'Barrera sustituye una lectura de índice únicamente; no afirma intercalado nativo.', 'Preservar doble lectura y separar atomicidad de AT03.')
    record('AT03', all(pids(r[n])==[257,263] and r[n]['selected']==0 for n in ['AT03-invalid','AT03-outside']) and r['AT03-minus-one']['selected']==-1 and pids(r['AT03-in-range'])==[263,257] and r['AT03-in-range']['selected']==0 and r['AT03-before-mixed']['selected']==1 and pids(r['AT03-mixed-old-json'])==[257,263] and r['AT03-mixed-old-json']['selected']==0 and pids(r['AT03-coherent-after'])==[263], 'CHARACTERIZED',
           'invalid y fuera de intervalo se rechazan; probar índice compatible con lista anterior y -1 no vacío.', 'Par anterior/índice nuevo se admite en intercalado hipotético; -1 con lista no vacía se admite; reporte nuevo restaura concordancia.', 'Campos simulados en orden explícito; sin prueba de atomicidad o calendario nativo.', 'Adjudicar evidencia de coherencia/versionado si la entrega nativa confirma el intercalado.')
    record('AT04', r['AT04-duplicate-ready']['plays']==['http://current.invalid']*2 and r['AT04-error-then-late']['plays']==['http://current.invalid']*2+['http://direct.invalid'] and r['AT04-stop-then-late']['plays']==['http://current.invalid']*2+['http://direct.invalid','http://new.invalid'] and r['AT04-stop-then-late']['owner']=='none', 'CHARACTERIZED',
           'Error/stop retiran propietario y rechazan eventos posteriores; observar ready duplicado.', 'Dos ready vigentes provocan dos PlayUrl; fallback una vez y ninguna reproducción por retirados.', 'Invocaciones sintéticas; idempotencia de ready no adjudicada.', 'Determinar posibilidad de ready repetido y contrato de reproducción idempotente.')
    record('AT05', ends[-1]['consumed']==564 and ends[-1]['accepted']==188 and ends[-1]['calls']==2 and ends[-1]['failed'] and media['AT05-partial']==263 and pids(r['AT05-partial'])==pids(r['AT05-observed-before-error'])==[263] and r['AT05-observed-before-error']['selected']==r['AT05-partial']['selected']==0 and r['AT05-after-error']['owner']=='none' and r['AT05-after-error']['tracks'] is None and r['AT05-after-error']['plays']==['http://direct.invalid'], 'PASS',
           'Reporte procesado no es acuse de entrega; error vigente retira el proxy y aplica fallback existente.', '564 consumidos, 188 aceptados por doble, -1 segundo envío; reporte coincide con consumidor y se retira ante error.', 'PMT del tercer paquete no fue aceptada; error notificado por doble separado, no cadena de red nativa.', 'Preservar diferencia procesamiento/entrega; validar la propagación nativa.')
    record('AS01', [media[n] for n in ['AS01-first','AS01-reorder','AS01-repeat','AS01-restore']]==[263,257,257,263] and all(r[n]['selected']==1 for n in GROUPS['transport'][:4]) and ends[0]['accepted']==2256 and not ends[0]['failed'], 'CHARACTERIZED',
           'Conservar política existente por ordinal solicitado; observar PID ante reordenación/repetición.', 'Ordinal 1 permanece; PID preparado 263→257→257→263 con CRC válido.', 'PID no es identidad universal; no acredita continuidad audible.', 'Adjudicar política de continuidad de pista activa; no cambiarla localmente.')
    record('AS02', [media[n] for n in GROUPS['transport'][5:9]]==[257,263,None,263] and values(GROUPS['transport'][5:9],'selected')==[1,0,-1,1] and ends[1]['accepted']==2256 and not ends[1]['failed'], 'CHARACTERIZED',
           'Conservar algoritmo adjudicado para inventarios de varias, una y cero pistas.', 'Índices 1→0→-1→1; PID 257→263→ninguno→263; todos los CRC válidos.', 'No establece fallback nuevo ni selección audible.', 'Adjudicar intención manual cuando la pista desaparece.')
    record('AS03', r['AS03-new-producer']['serial']==2 and r['AS03-new-producer']['tracks'] is None and r['AS03-late']['tracks'] is None and r['AS03-late']['manual'] and r['AS03-empty']['tracks']==[] and r['AS03-empty']['selected']==-1 and r['AS03-empty']['target']==1 and not r['AS03-late']['plays'], 'CHARACTERIZED',
           'Reemplazo retira callbacks viejos, distingue inventario desconocido/vacío; observar manual y objetivo.', 'Serial avanza, selección manual/objetivo 1 permanecen; aviso retirado no altera sucesor.', 'No acredita que el objetivo siga identificando la pista original en el nuevo productor.', 'Adjudicar continuidad de intención entre productores.')
    record('AS04', not r['AS04-new-producer-confirm']['manual'] and r['AS04-new-producer-confirm']['submode']=='audio' and r['AS04-second-confirm']['chosen']=='native-a' and r['AS04-second-confirm']['manual'] and not r['AS04-same-list-new-producer']['manual'] and r['AS04-same-list-new-producer']['launches']==0 and r['AS04-ts-second-confirm']['launches']==1 and r['AS04-ts-second-confirm']['manual'], 'PASS',
           'Una opción presentada en otro contexto no se confirma silenciosamente; nueva confirmación válida sí aplica.', 'Nuevo productor con lista cambiada o idéntica exige otro OK; la segunda confirmación aplica.', 'No reclasifica A02–A05 directos ni A09; PlayVodUrlAt es doble.', 'Preservar regresión del menú.')
    require(len(cases)==14, 'contract coverage')
    # Los oráculos no adjudican políticas nuevas; una caracterización no es RED.
    return {'revision':PARENT, 'executed_contracts':len(cases),
            'observation_records':sum(map(len,data.values())),
            'pass_scope':sum(v['disposition'].startswith('PASS') for v in cases.values()),
            'characterized':sum(v['disposition']=='CHARACTERIZED' for v in cases.values()),
            'new_product_red':0, 'native_execution':False,
            'source_identities':manifest['sources'], 'program_identities':manifest['programs'],
            'log_identities':{f.name:sha(f.read_bytes()) for f in sorted(logs.glob('*')) if f.is_file() and f.name.split('.')[0] in GROUPS},
            'prepared_pmt_audio_pid':media, 'observations':data,'cases':cases}


if __name__ == '__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('repo',type=Path);p.add_argument('programs',type=Path)
    p.add_argument('logs',type=Path);p.add_argument('output',type=Path)
    a=p.parse_args(); result=evaluate(a.repo.resolve(),a.programs,a.logs)
    a.output.write_text(json.dumps(result,indent=2,sort_keys=True)+'\n')
    print({k:result[k] for k in ('executed_contracts','observation_records','pass_scope','characterized')})
