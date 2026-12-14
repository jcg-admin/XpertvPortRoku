"""Prepara propuestas separadas; nunca emite autorizaciones."""
import argparse
import hashlib
import json
from pathlib import Path


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def write(path, value):
    path.write_text(json.dumps(value, ensure_ascii=False, indent=2)+'\n')


def prepare(base, integrated):
    evidence = base/'evidence'
    previous = integrated/'research/worker03/inc-0011/evidence'
    disposition = integrated/'research/runs/coord-0027/license-disposition.json'
    decisions = json.loads(disposition.read_text())
    trees = json.loads((evidence/'private-tree-reverification.json').read_text())
    abi = json.loads((evidence/'host-abi-current.json').read_text())
    provenance = evidence/'host-provenance.json'
    assert json.loads(provenance.read_text())['host_snapshot'] == abi['host']
    for lot in ('brs','bsc'):
        old = previous/(lot+'-admission-proposal.json')
        proposal = json.loads(old.read_text())
        if proposal['hosts'][lot]['snapshot'] != abi['host']:
            raise ValueError('Anfitrión cambiado')
        if not all(trees[lot][key] for key in ('matches_adjudicated_tree','matches_adjudicated_lock','host_matches_prior')):
            raise ValueError('Instalación privada cambiada')
        proposal.update(id='XPR-W03-INC0012-'+lot.upper()+'-ADMISSION-PROPOSAL',
                        state='pending_external_adjudication',
                        authority_not_issued=True,
                        previous_proposal_sha256=sha(old),
                        host_provenance_evidence_sha256=sha(provenance),
                        notice_disposition_evidence_sha256=sha(evidence/'notice-followup.json'),
                        coord0027_license_disposition_sha256=sha(disposition),
                        private_tree_reverification_sha256=sha(evidence/'private-tree-reverification.json'),
                        receipt_is_not_host_provenance=True)
        record = proposal['hosts'][lot]
        record['previous_provenance_reference_sha256'] = record['provenance_evidence_sha256']
        record['provenance_evidence_sha256'] = sha(provenance)
        record['abi_evidence_sha256'] = sha(evidence/'host-abi-current.json')
        record['disposition']='pending_direction_review'
        for path, row in decisions['notices'].items():
            if lot not in row['lots']:
                continue
            entry=proposal['entries'][path]
            entry['license']=row['license']
            entry['notice_status']=row['disposition']
            entry['notice_reference']= ['package/README.md'] if row['disposition']=='original_README_notice_verified' else entry['notice_reference']
            entry['disposition']='pending_direction_review'
        proposal['activation'][lot]['disposition']='pending_direction_review'
        proposal['activation'][lot]['existing_private_tree_reverified']=True
        proposal['activation'][lot]['new_destination_reverification_required']=True
        proposal['unresolved_notice_paths']=[path for path,row in decisions['notices'].items() if lot in row['lots'] and row['disposition']=='pending_exact_notice']
        proposal['requested_decisions']={'internal_use':'pending','redistribution':'pending','host':'pending','normal_installation':'pending','activation':'pending'}
        proposal['limits'] += ['Host origin evidence now references the matching Node archive and installed files; signature and native library origin not established.','Existing private tree observation is not authorization for another destination. No normal installation or activation executed.']
        write(evidence/(lot+'-admission-proposal-v2.json'),proposal)


if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('base',type=Path)
    parser.add_argument('integrated',type=Path)
    args=parser.parse_args()
    prepare(args.base,args.integrated)
