"""Corrige exclusivamente la observacion anidada de los casos CurPos emitidos."""
import hashlib
import json
import subprocess
import tempfile
from pathlib import Path
import argparse


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('programs', type=Path)
    p.add_argument('brs', type=Path)
    p.add_argument('logs', type=Path)
    p.add_argument('result', type=Path)
    a = p.parse_args()
    manifest = json.loads((a.programs/'manifest.json').read_text())
    cases = []
    for case in manifest['cases']:
        name=case['id']; original=(a.programs/(name+'.brs')).read_bytes()
        assert hashlib.sha256(original).hexdigest()==case['sha256']
        raw=(a.logs/(name+'.log')).read_text(); stderr=(a.logs/(name+'.stderr')).read_text(); rc=int((a.logs/(name+'.exit')).read_text())
        item=dict(id=name,input_expression=case['input_expression'],original_program_sha256=case['sha256'],original_exit_code=rc,original_stdout=raw,original_stderr=stderr)
        if stderr or rc or not raw:
            item.update(classification='interpreter_type_incompatibility' if 'Attempting to return value of type' in stderr else 'execution_error',corrected_execution='not_repeated')
        else:
            before=b'FormatJson({startSec: result})'; after=b'{startSec: result}'; assert original.count(before)==1
            fixed=original.replace(before,after)
            with tempfile.TemporaryDirectory() as tmp:
                prog=Path(tmp)/(name+'.brs');prog.write_bytes(fixed)
                run=subprocess.run([str(a.brs),'--root',tmp,str(prog)],cwd=tmp,capture_output=True,text=True,timeout=30)
            (a.logs/(name+'-structured.log')).write_text(run.stdout)
            (a.logs/(name+'-structured.stderr')).write_text(run.stderr)
            (a.logs/(name+'-structured.exit')).write_text(str(run.returncode)+'\n')
            if run.returncode or run.stderr:raise ValueError(name+' corrected observation failed')
            row=json.loads(run.stdout.strip()[1:]);assert row[0]==name and len(row)==6 and type(row[5]) is dict
            # Reconstruir literalmente la representacion antigua sin usarla como JSON aceptado.
            prefix=json.dumps(row[:5],ensure_ascii=False,separators=(',',':'))[:-1]
            nested=json.dumps(row[5],separators=(',',':'))
            assert raw.strip()=='@'+prefix+',"'+nested+'"]',name
            item.update(classification='observed_isolated_curpos',structured_program_sha256=hashlib.sha256(fixed).hexdigest(),structured_exit_code=run.returncode,structured_observation=row,lexical_startSec_admissible=(type(row[5]['startSec']) is int and 0<=row[5]['startSec']<=2147483647),old_representation_equal=True)
        cases.append(item)
    a.result.write_text(json.dumps({'scope':'CurPos aislado con posicion sintetica; sin conversion nativa ni politica de redondeo; CP10 no implica envio productivo', 'cases':cases},indent=2)+'\n')

if __name__=='__main__':main()
