"""Pruebas acotadas: archivos sintéticos privados, sin procesos ni red."""
import json, os, sys, tempfile, unittest
from pathlib import Path
from unittest.mock import patch
BASE=Path(__file__).resolve().parents[1]
ROOT=BASE/'synthetic-tmp'
ROOT.mkdir(exist_ok=True)
tempfile.tempdir=str(ROOT)
sys.dont_write_bytecode=True
sys.path[:0]=[str(BASE/'lab/build/toolchain'),str(BASE/'repo/research/worker03/inc-0019'),str(BASE/'repo/research/worker03/inc-0018')]
blocked=[]

def within(path,dirfd=None):
    if isinstance(path,int):
        return Path(os.readlink(f'/proc/self/fd/{path}')).resolve().is_relative_to(ROOT)
    p=Path(os.fsdecode(path))
    if not p.is_absolute() and isinstance(dirfd,int) and dirfd>=0:
        p=Path(os.readlink(f'/proc/self/fd/{dirfd}'))/p
    return p.resolve().is_relative_to(ROOT)

def deny(event,args):
    if event in {'subprocess.Popen','os.system','os.exec','os.posix_spawn','os.fork','os.forkpty','os.spawn'} or event.startswith('socket.'):
        blocked.append(event); raise PermissionError('Proceso/red no autorizado: '+event)
    if event=='open':
        path,mode,flags=args
        if flags & (os.O_WRONLY|os.O_RDWR|os.O_CREAT|os.O_TRUNC|os.O_APPEND) and not within(path):
            blocked.append(event);raise PermissionError('Escritura fuera del ámbito')
    elif event in {'os.mkdir','os.remove','os.rmdir','os.chmod','os.chown','os.truncate','os.utime'}:
        if not within(args[0],args[-1] if event in {'os.mkdir','os.remove','os.rmdir','os.chmod','os.chown','os.utime'} else None):
            blocked.append(event);raise PermissionError('Mutación fuera del ámbito')
    elif event=='os.rename':
        if not within(args[0],args[2]) or not within(args[1],args[3]):
            blocked.append(event);raise PermissionError('Rename fuera del ámbito')
    elif event in {'os.link','os.symlink'}:
        blocked.append(event);raise PermissionError('Enlace no autorizado')

# Importar módulos previamente revisados (sin ejecutar sus entradas CLI).
import test_single_staging as tests
import offline_provision as op
import native_activation as activation
sys.addaudithook(deny)
# Controles negativos del perímetro: eventos sintéticos, sin iniciar operaciones.
for event,args in [('subprocess.Popen',('sentinel',)),('socket.connect',('sentinel',)),('open',('/outside-synthetic-scope','w',os.O_WRONLY))]:
    try: sys.audit(event,*args)
    except PermissionError: pass
    else: raise AssertionError(event)
print('GUARD_CONTROL_PASS',json.dumps(blocked),flush=True)
blocked.clear()
# Hipótesis: las rutas representativas conservan sus oráculos incluso si
# el ambiente rechaza de forma independiente toda ejecución de procesos.
names=['test_cli_single_stage','test_direct_single_stage','test_check_only_zero_stage','test_cli_probe_failure_cleanup','test_host_denial_zero_stage','test_partial_destination_not_reported_as_completed','test_caller_supplied_snapshot_protocol_rejected','test_license_pending_after_probe']
result=unittest.TextTestRunner(verbosity=2).run(unittest.TestSuite(tests.SingleStagingTests(n) for n in names))
print('STAGING_RESULT',json.dumps({'tests':result.testsRun,'failures':len(result.failures),'errors':len(result.errors),'blocked_events':blocked,'temporary_children':list(map(str,ROOT.iterdir()))}),flush=True)
if not result.wasSuccessful() or blocked or list(ROOT.iterdir()): raise SystemExit(1)
