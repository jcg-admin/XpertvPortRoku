"""Restaura el perfil privado ya autorizado en coord-0024, sin activarlo.

Esta entrada específica no sustituye el aprovisionamiento adjudicado ni
emite aprobaciones de licencia, anfitrión o activación. Sólo permite la
reproducción del expediente y perfil expresamente autorizados para W03.
"""
import argparse
import json
from pathlib import Path
import shutil
import tempfile
import os

import offline_provision as op
from acquire_x02 import open_original, safe_path, selected, verify, sha

RECEIPT_SHA256 = '3226f4274c41777632dd83db80500984eaa54189c9384d82811865add3192b0f'
PLAN_SHA256 = 'aad422c0183828d9c55ad0a6907e03717d9eea559ad0a9a0c1b39ba3718f2c2e'


def restore(lot, payload, receipt_path, receipt_sha256, dest):
    if lot not in ('brs', 'bsc'):
        raise ValueError('La restauración privada sólo cubre brs y bsc')
    if receipt_sha256 != RECEIPT_SHA256:
        raise ValueError('Identidad de recibo no adjudicada por coord-0024')
    receipt = op.load_approval(receipt_path, receipt_sha256)
    if sha(op.PLAN) != PLAN_SHA256:
        raise ValueError('Inventario histórico distinto')
    plan = json.loads(op.PLAN.read_bytes())
    index = {row['payload_path']: row for row in receipt['packages']}
    if len(index) != len(receipt['packages']) or len(index) != 248:
        raise ValueError('Cobertura de recibo distinta')
    rows = selected(plan, [lot])
    expected = {row['file'] for row in rows}
    if expected != {name for name, row in index.items() if lot in row['lots']}:
        raise ValueError('Cobertura del lote distinta')
    host = op.observe_host(lot)
    if (host['platform'] != 'linux-x86_64' or host['os_id'] != 'debian' or
            host['os_version'] != '13' or host['libc'] != ['glibc', '2.41'] or
            any(value is None for value in host['tools'].values())):
        raise ValueError('Anfitrión fuera de la restauración acreditada')
    op.require_version(['node', '--version'], 'v22.16.0')
    op.require_version(['npm', '--version'], '10.9.2')
    dest = safe_path(dest.absolute().parent, dest.name)
    if dest.exists() or dest.is_relative_to(op.ROOT):
        raise ValueError('Se requiere destino privado nuevo')
    with tempfile.TemporaryDirectory(prefix='xpr-private-node-') as directory:
        stage = Path(directory)
        for row in rows:
            source = index[row['file']]
            if (source['sha512'] != row['hashes']['sha512'] or
                    source['url'] != row['url']):
                raise ValueError('Identidad declarada del original distinta')
            target = safe_path(stage, row['file'])
            target.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
            with open_original(payload, row['file']) as original:
                with target.open('xb') as copied:
                    shutil.copyfileobj(original, copied)
            observed = verify(row, stage)
            if observed['sha256'] != source['observed_sha256']:
                raise ValueError('SHA-256 de recibo incorrecto')
        result = op.restore_node(lot, stage, rows, dest, dict(os.environ), op.OP_NODE)
    disposition = {**result, 'receipt_sha256': receipt_sha256,
                   'plan_sha256': PLAN_SHA256, 'host': host,
                   'state': 'private_diagnostic_restored_not_admitted',
                   'custody_license_approval': 'pending',
                   'activation_approval': 'pending'}
    (dest / 'private-restore.json').write_text(json.dumps(disposition, indent=2) + '\n')
    return disposition


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('lot', choices=['brs', 'bsc'])
    parser.add_argument('payload', type=Path)
    parser.add_argument('receipt', type=Path)
    parser.add_argument('dest', type=Path)
    parser.add_argument('--receipt-sha256', required=True)
    args = parser.parse_args()
    restore(args.lot, args.payload.absolute(), args.receipt.absolute(),
            args.receipt_sha256, args.dest.absolute())


if __name__ == '__main__':
    main()
