"""Reconcilia las autoridades de coord-0031; no recibe originales ni concede permisos."""
import argparse
from collections import Counter
import json
from pathlib import Path
import tomllib
from qualification import digest, reconcile, trace_notices


def build(root, dest):
    names = {
        'plan': 'build/toolchain/x02-lots.json',
        'npm': 'research/runs/coord-0024/npm-complete-receipt.json',
        'dotnet': 'research/runs/coord-0031/dotnet-lot-receipt.json',
        'licenses': 'research/runs/coord-0025/npm-license-inventory.json',
        'followup': 'research/worker03/inc-0012/evidence/notice-followup.json',
        'decisions': 'research/runs/coord-0031/direction-decisions.json',
        'brs': 'research/worker03/inc-0012/evidence/brs-admission-proposal-v2.json',
        'bsc': 'research/worker03/inc-0012/evidence/bsc-admission-proposal-v2.json',
    }
    raws = {key:(root/path).read_bytes() for key,path in names.items()}
    expected = {'plan':'aad422c0183828d9c55ad0a6907e03717d9eea559ad0a9a0c1b39ba3718f2c2e',
                'npm':'3226f4274c41777632dd83db80500984eaa54189c9384d82811865add3192b0f',
                'decisions':'2df6803532f3be72482be2a24f8ea6a49f4db082c4194073feeba4adb59690e3',
                'brs':'c0fd5bd9086e77664c4e38e2d234e54ae4e2f8d9e799662505611ae128b6e1e4',
                'bsc':'063d5bc457b3d00ce94d9a40ee8d98b2e46adfb5d0849d08d9e01bcab5c2a9f1'}
    if any(digest(raws[key]) != value for key,value in expected.items()):
        raise ValueError('Autoridad distinta')
    d={key:json.loads(raw) for key,raw in raws.items()}
    entries, available=reconcile(d['plan'],d['npm'],d['dotnet'])
    notices=trace_notices(d['licenses'],d['npm'],d['followup'],d['decisions'],{k:d[k] for k in ('brs','bsc')})
    sources={k:{'path':names[k],'sha256':digest(v)} for k,v in raws.items()}
    lock_path=root/'uv.lock'; lock=tomllib.loads(lock_path.read_text()); packages={p['name']:p for p in lock['package']}
    group_names={'python_analysis':'analysis','python_diagnostics':'diagnostics','python_docs':'docs'}
    direct=tomllib.loads((root/'pyproject.toml').read_text())['dependency-groups']
    direct_names={g:{r.split('=')[0].split('>')[0].split('<')[0] for r in values} for g,values in direct.items()}
    rows=[]
    for name in sorted(entries.keys()-available):
        row=entries[name]; lot=row['lots'][0]
        item={**row,'state':'no_verified_receipt_in_current_authorities',
              'access_condition':'acquisition_and_custody_require_separate_disposition',
              'host_dependencies':d['plan']['host_dependencies'][lot]}
        if row['kind']=='wheel':
            package=packages[row['package']]; matches=[w for w in package['wheels'] if w['url']==row['url'] and w['hash']=='sha256:'+row['hashes']['sha256'] and w['size']==row['size']]
            if len(matches)!=1 or package['version']!=row['version']:
                raise ValueError('Rueda no conciliada con uv.lock')
            group=group_names[lot]; item.update(dependency_role='direct' if row['package'] in direct_names[group] else 'transitive',
                lock_dependencies=package.get('dependencies',[]),consumer=group,
                priority_reason='group restoration requires every selected wheel; interpreter and uv profile also pending')
            if row['package']=='packaging':
                item['additional_consumer']='independent tag verification for all Python groups'
        else:
            version='9.1.0.7988' if lot=='ilspy' else '1.2025.4'
            item.update(version=version,consumer='managed decompilation' if lot=='ilspy' else 'diagram generation',dependency_role='direct',priority_reason='independent consumer, requires host tools and admission')
        rows.append(item)
    result={'sources':sources,'uv_lock_sha256':digest(lock_path.read_bytes()),'historical_total':len(entries),
            'verified_by_prior_receipt':len(available),'remaining':len(rows),'by_lot':dict(Counter(x['lots'][0] for x in rows)),
            'remaining_rows':rows,'limits':'No new acquisition; lack of verified receipt is not proof of absence in all storage.'}
    for name,data in [('A04-license-matrix.json',{'sources':sources,'counts':dict(Counter(x['state'] for x in notices)),'rows':notices,'legal_approval':False}),('A05-remaining-distributions.json',result)]:
        (dest/name).write_text(json.dumps(data,indent=2,ensure_ascii=False)+'\n')
    print(json.dumps({'licenses':dict(Counter(x['state'] for x in notices)),'distribution_counts':result['by_lot'],'remaining':len(rows)},indent=2))

if __name__=='__main__':
    p=argparse.ArgumentParser(); p.add_argument('root',type=Path); p.add_argument('dest',type=Path); a=p.parse_args(); build(a.root,a.dest)
