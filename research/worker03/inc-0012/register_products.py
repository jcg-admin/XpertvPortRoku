"""Reusa el registrador vigente, fijando procedencia sólo de nuevas entradas."""
import argparse, hashlib, importlib.util, json
from pathlib import Path


def register(root, plan):
    root=root.resolve()
    spec=importlib.util.spec_from_file_location('registration',root/'research/register_workspace_products.py')
    module=importlib.util.module_from_spec(spec); spec.loader.exec_module(module)
    path=root/module.MANIFEST
    previous=json.loads(path.read_text())
    result=module.register(root,plan)
    current=json.loads(path.read_text())
    n=len(previous['artifacts'])
    assert current['artifacts'][:n]==previous['artifacts']
    for record in current['artifacts'][n:]:
        record['role']='evidencia propuesta W03 inc-0012'
        record['provenance']=plan['provenance']
    path.write_text(json.dumps(current,indent=2,ensure_ascii=False)+'\n')
    result['sha256']=hashlib.sha256(path.read_bytes()).hexdigest()
    return result

if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('root',type=Path);p.add_argument('plan',type=Path);p.add_argument('--plan-sha256',required=True)
    a=p.parse_args();raw=a.plan.read_bytes()
    if hashlib.sha256(raw).hexdigest()!=a.plan_sha256:p.error('Plan no adjudicado')
    print(json.dumps(register(a.root,json.loads(raw)),indent=2))
