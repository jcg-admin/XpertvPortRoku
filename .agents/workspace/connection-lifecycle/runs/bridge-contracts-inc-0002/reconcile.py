"""Concilia adjudicación con evidencias del padre; no vuelve a leer los EXE."""
import argparse
from collections import Counter
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
HERE = Path(__file__).resolve().parent
KEYS = ('component', 'artifact_sha256', 'token', 'signature', 'cil_sha256')
PLANS = {
 'Bridge': {
 '06000002': ('N01,N02', 'STA: constructor, Load y FormClosing; cerrar durante BeginSetup; UI intacta o retiro.'),
 '06000006': ('N03', 'Arranque, bind fallido y arranque duplicado; comprobar único listener y estado visible.'),
 '06000007': ('N03,X01-05', 'Detener/reiniciar con AcceptLoop anterior bloqueado; verificar retiro de productor y listener.'),
 '06000008': ('N01,N03', 'Cerrar con sesión pendiente; hilos, socket y directorio retirados.'),
 '06000009': ('N03', 'Intercalar StopServer/StartServer con AcceptTcpClient; no consumir listener sucesor desde ciclo viejo.'),
 '0600000b': ('X01-01..10', 'Barrera antes de SendJson; cliente pierde respuesta; comprobar SID/epoch/recursos; no usar stop global.'),
 '0600000d': ('A01', 'Ejecutar clasificación histórica y actual con tags conflictivos, es-MX, es-ES, und y pistas sin etiqueta.'),
 '0600001a': ('B01', 'Deserializar diccionario, null, escalares, valores repetidos y cultura; comprobar headers exactos.'),
 '0600001f': ('N02', 'SetStreamLabel con callback encolado antes de cierre; no tocar control destruido.'),
 '06000021': ('N02', 'AppendLog con líneas simultáneas y cierre; comprobar orden, scroll y límites del control.'),
 '06000023': ('N01', 'Callback FormClosing llama ShutdownAll una vez y no deja productor ni listener.'),
 '06000028': ('A02', 'Comparador histórico: empate de prioridades; estabilidad por ordinal y transitividad.'),
 '0600002a': ('A01', 'Construcción AudioTrackInfo: campos y valores iniciales; reconciliar tipo mantenible AudioTrack.'),
 '0600002b': ('N03', 'DisplayClass15: identidad de captura por iteración; evitar cliente de otra generación.'),
 '0600002c': ('N03', 'Callback AcceptLoop: dos clientes concurrentes, propiedad individual y EOF.'),
 '0600003f': ('A03', 'DisplayClass20: recuperar campos/capturas desde evidencia B-R y contrastar con flujo ProbeAudioTracks.'),
 '06000040': ('A03', 'DisplayClass22: inicialización de captura, comprobar identidad de proceso y reporte por sondeo.'),
 '06000041': ('A03', 'Callback de sondeo: bloqueo de tubería y retiro, sin contaminar reporte sucesor.'),
 '06000042': ('A03', 'DisplayClass25: inicialización de reporte, límite y bandera complete por instancia.'),
 '06000043': ('A03', 'DataReceived: EOF, overflow 65536, callback tardío; verificar fallback y aislamiento.'),
 }, 'Installer': {
 '06000013': ('N04,N05', 'MainForm constructor: STA, versión integrada y eventos; cierre con tarea pendiente.'),
 '06000014': ('N04,N05', 'InitializeUi: controles, eventos, estados iniciales y selección; sin ejecutar instalación real.'),
 '06000019': ('N05', 'Log: llamada desde worker, despacho a STA y cierre con callback pendiente.'),
 '0600001a': ('N05', 'SetBusy: alternar progreso, operación obsoleta y cierre; no reactivar UI retirada.'),
 '06000033': ('N04', 'Main: STA, configuración visual y ciclo real de formulario en VM aislada.'),
 '06000036': ('N04', 'Callback InitializeUi histórico: reconstruir captura y evento exacto desde B-R; probar en STA.'),
 '0600003a': ('N04', 'Constructor estático: valores por defecto, recurso y orden de inicialización; preservar versión efectiva.'),
 }}


def digest(p):
    return hashlib.sha256(p.read_bytes()).hexdigest()


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--assignment', type=Path, required=True)
    parser.add_argument('--disposition', type=Path, required=True)
    args = parser.parse_args()
    a = json.loads(args.assignment.read_bytes())
    c = json.loads(args.disposition.read_bytes())
    p = json.loads((ROOT/'research/runs/worker02/inc-0001/method_contracts.json').read_bytes())
    def key(row): return tuple(row[k] for k in KEYS)
    def index(rows):
        result = {key(r): r for r in rows}
        assert len(result) == len(rows) == 164
        return result
    ai, ci, pi = map(index, (a['method_population'], c['methods'], p['rows']))
    assert ai.keys() == ci.keys() == pi.keys()
    assert digest(args.assignment) == c['direction_sha256']
    counts = Counter(); priority = []; remaining = []
    for k, row in ci.items():
        baseline, parent = ai[k], pi[k]
        assert row['level_at_baseline'] == baseline['level_at_baseline'] == parent['level_effective']
        assert row['contract_at_baseline'] == baseline['contract_at_baseline'] == parent['historical_evidence']
        level = parent['level_effective']
        unit = row['coordination_priority_unit']
        item = {name: row[name] for name in KEYS}
        item.update(level_effective=level, parent_contract=parent['historical_evidence'],
                    parent_evidence='research/runs/worker02/inc-0001/method_contracts.json',
                    historical_cil_identity='inherited_verified_not_rerun',
                    coordination_priority_unit=unit, promotion=False)
        if unit:
            assert level == 5
            ids, plan = PLANS[row['component']][row['token']]
            item.update(case_ids=ids, discriminating_plan=plan,
                        historical_source_owner=row['source_owner_exec05'],
                        historical_call_count=len(parent['calls']),
                        historical_calls=parent['calls'],
                        disposition='prepared_not_executed_csharp',
                        csharp_runtime_executed=False)
            if row['component']=='Bridge' and row['token']=='0600000b':
                item['new_evidence']=['x01-red.log','x01-green.log','bridge-probe-generation.json']
            if row['component']=='Bridge' and row['token'] in ('06000041','06000043'):
                item['new_evidence']=['independent.log: FFmpeg subprocess, not historical callback']
            priority.append(item); counts['priority_L5']+=1
        else:
            counts['remaining_L5' if level==5 else 'preserve_L6']+=1
            item['disposition']='preserved_no_new_execution'
            remaining.append(item)
    assert counts == {'priority_L5':27,'remaining_L5':103,'preserve_L6':34}
    (HERE/'method-priority-results.json').write_text(json.dumps({
        'assignment_sha256':digest(args.assignment), 'disposition_sha256':digest(args.disposition),
        'counts':dict(counts), 'priority':priority,'remaining':remaining,
        'new_csharp_executed':0,'new_promotions':0}, indent=2,ensure_ascii=False)+'\n')
    print('Identidades conciliadas 164; prioridades 27; restantes 103; preservados 34')


if __name__ == '__main__': main()
