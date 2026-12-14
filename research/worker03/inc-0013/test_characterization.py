"""Pruebas nuevas del código activo y de los controles propuestos.

Todos los documentos de prueba son sintéticos, no operativos. Los dobles
impiden ejecutar herramientas del producto o conceder autorizaciones reales.
"""
import copy
import hashlib
import io
import json
import os
from pathlib import Path
import subprocess
import sys
import tarfile
import tempfile
import unittest
from unittest.mock import patch

from qualification import digest, load_document, require_scope, reconcile, trace_notices, verify_manifest

ROOT = Path(os.environ['XPR_TEST_INTEGRATED']).resolve()
sys.path.insert(0, str(ROOT / 'build/toolchain'))
sys.path.insert(0, str(ROOT / 'research/worker03/inc-0012/evidence'))
import acquire_x02 as ac
import offline_provision as op
import native_activation as na
import private_node_restore as pn
import audit_inputs as ai


def read(rel):
    return json.loads((ROOT / rel).read_bytes())


def authorities():
    return (read('build/toolchain/x02-lots.json'),
            read('research/runs/coord-0024/npm-complete-receipt.json'),
            read('research/runs/coord-0031/dotnet-lot-receipt.json'))


def notice_authorities():
    return (read('research/runs/coord-0025/npm-license-inventory.json'),
            authorities()[1], read('research/worker03/inc-0012/evidence/notice-followup.json'),
            read('research/runs/coord-0031/direction-decisions.json'),
            {lot: read('research/worker03/inc-0012/evidence/'+lot+'-admission-proposal-v2.json')
             for lot in ('brs','bsc')})


class A02(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.base = Path(self.temp.name)
        self.fixture = self.base / 'authority.json'

    def test_missing_authority_file_no_effect(self):
        with self.assertRaises(FileNotFoundError):
            op.load_approval(self.fixture, '0'*64)
        self.assertEqual(list(self.base.iterdir()), [])

    def test_invalid_json_after_digest(self):
        self.fixture.write_bytes(b'{')
        with self.assertRaises(json.JSONDecodeError):
            op.load_approval(self.fixture, digest(b'{'))
        self.assertEqual(list(self.base.iterdir()), [self.fixture])

    def test_duplicate_json_keys_boundary(self):
        raw = b'{"state":"pending","state":"synthetic"}'
        self.fixture.write_bytes(raw)
        self.assertEqual(op.load_approval(self.fixture, digest(raw))['state'], 'synthetic')
        with self.assertRaisesRegex(ValueError, 'duplicada'):
            load_document(raw, digest(raw))

    def test_other_lot_and_wrong_profile_precede_version(self):
        with patch.object(op, 'require_version') as probe:
            for lot, profile in [('python_docs', op.OP_NODE), ('bsc', op.OP_NODE)]:
                with self.assertRaises(ValueError):
                    op.admit_profile(lot, {'hosts': {'brs': {'profile_id': op.OP_NODE}}}, profile)
            probe.assert_not_called()

    def test_normal_install_scope_not_bound_at_core(self):
        # Caracteriza el límite del núcleo, no autoriza su uso. El restaurador
        # sustituido sólo registra si se alcanzó; no crea ningún directorio.
        approval = {'synthetic_non_operational': True, 'requested_decisions': {
            'normal_installation':'pending', 'redistribution':'pending', 'activation':'pending'}}
        dest = self.base/'unbound'
        with patch.object(op,'check_host_approval',return_value={}), patch.object(op,'admit_profile'), \
             patch.object(op,'check_lot',return_value=[]), patch.object(op.platform,'libc_ver',return_value=('glibc','2.41')), \
             patch.object(op,'restore_node') as restore:
            with self.assertRaises(FileNotFoundError):
                # La escritura de profile.json falla porque el doble no instala.
                op.provision('brs',self.base,approval,dest,op.OP_NODE)
            restore.assert_called_once()
            self.assertEqual(restore.call_args.args[3],dest)
            self.assertFalse(dest.exists())

    def test_private_receipt_rejects_tampered_bytes_with_fixed_digest(self):
        # La identidad fijada se proporciona como parámetro, pero el documento
        # sintético no coincide. El gate real no observa el anfitrión.
        self.fixture.write_bytes(b'{"synthetic":true}')
        dest=self.base/'new'
        with patch.object(op,'observe_host') as host, patch.object(op,'restore_node') as restore:
            with self.assertRaisesRegex(ValueError,'adjudicación incorrecta'):
                pn.restore('brs', self.base, self.fixture, pn.RECEIPT_SHA256, dest)
            host.assert_not_called(); restore.assert_not_called()
        self.assertFalse(dest.exists())

    def test_normal_entry_gate_composition_with_pending_operation(self):
        # Documento sintético sin autoridad real. Se ejecutan los gates de
        # bytes, perfil y anfitrión; se sustituyen sólo las sondas externas y
        # el restaurador, que no instala ni escribe en el destino.
        original=self.base/'original'; original.write_bytes(b'fixture')
        plan={'required_unique':1,'entries':[{'file':'original','hashes':{'sha256':digest(b'fixture')}}],
              'lots':{'brs':{'files':['original']}}}
        planpath=self.base/'plan.json'; planpath.write_text(json.dumps(plan))
        snap={'platform':'linux-x86_64','os_id':'debian','os_version':'13','libc':['glibc','2.41'],
              'tools':{'node':{'path':'/fixture/node','sha256':'a'*64}, 'npm':{'path':'/fixture/npm','sha256':'b'*64}}}
        doc={'synthetic_non_operational':True,'plan_sha256':op.sha(planpath),
             'requested_decisions':{'internal_use':'approved','host':'approved','normal_installation':'pending',
                                    'redistribution':'pending','activation':'pending'},
             'entries':{'original':{'sha256':digest(b'fixture'),'disposition':'approved_for_internal_use',
                                    'license':'fixture','notice_reference':'fixture'}},
             'hosts':{'brs':{'disposition':'approved_for_installation','abi_evidence_sha256':'c'*64,
                       'provenance_evidence_sha256':'d'*64,'snapshot':snap,'profile_id':op.OP_NODE,
                       'profile_contract_sha256':op.PROFILE_CONTRACT_SHA256}}}
        self.fixture.write_text(json.dumps(doc)); dest=self.base/'new'
        argv=['offline_provision.py','brs',str(self.base),str(self.fixture),str(dest),
              '--approval-sha256',op.sha(self.fixture),'--profile',op.OP_NODE]
        with patch.object(op,'PLAN',planpath), patch.object(op,'observe_host',return_value=snap), \
             patch.object(op,'require_version'), patch.object(op.platform,'libc_ver',return_value=('glibc','2.41')), \
             patch.object(op,'restore_node') as restore, patch.object(sys,'argv',argv):
            with self.assertRaises(FileNotFoundError): op.main()
            restore.assert_called_once()
        self.assertFalse(dest.exists())

    def test_proposal_decisions_do_not_grant_activation(self):
        for lot in ('brs','bsc'):
            p=read('research/worker03/inc-0012/evidence/'+lot+'-admission-proposal-v2.json')
            with patch.object(na.subprocess,'check_output') as probe:
                with self.assertRaises(ValueError):
                    na.exports(p)
                probe.assert_not_called()

    def test_explicit_separation_and_scope_candidate(self):
        expected = {'lot':'fixture','profile':'fixture','dest':str(self.base/'new'),
                    'receipt_sha256':'1'*64,'lock_sha256':'2'*64,'tree_sha256':'3'*64}
        decisions = dict.fromkeys(('internal_use','redistribution','host','normal_installation','activation'),'pending')
        doc = {'decisions':decisions, 'bindings':expected.copy()}
        for k in ('internal_use','host','normal_installation'):
            decisions[k]='approved'
        self.assertTrue(require_scope(doc,'normal_installation',expected))
        for operation in ('activation','redistribution'):
            with self.assertRaisesRegex(ValueError,'Permiso'):
                require_scope(doc,operation,expected)
        for key in expected:
            altered = dict(expected); altered[key]='other'
            with self.assertRaisesRegex(ValueError,'ámbito'):
                require_scope(doc,'normal_installation',altered)
        del decisions['host']
        with self.assertRaisesRegex(ValueError,'incompletas'):
            require_scope(doc,'normal_installation',expected)


class A03(unittest.TestCase):
    def setUp(self):
        self.temp=tempfile.TemporaryDirectory(); self.addCleanup(self.temp.cleanup)
        self.base=Path(self.temp.name); self.root=self.base/'root'; self.root.mkdir()
        self.file=self.root/'node'; self.file.write_bytes(b'ABCD')
        self.row={'file':'node','size':4,'hashes':{'sha256':digest(b'ABCD')}}

    def test_mutation_during_descriptor_read_rejected(self):
        # El primer fstat es una barrera determinista antes de leer bytes.
        real=ac.os.fstat; seen=0
        def barrier(fd):
            nonlocal seen
            st=real(fd); seen+=1
            if seen==2:
                self.file.write_bytes(b'WXYZ')
            return st
        with patch.object(ac.os,'fstat',side_effect=barrier):
            with self.assertRaisesRegex(ValueError,'modificada|incorrecta'):
                ac.verify(self.row,self.root)
        self.assertEqual(self.file.read_bytes(),b'WXYZ')

    def test_stage_after_copy_isolated_from_source_replacement(self):
        # No se repite el caso histórico de modificación de contenido:
        # se sustituye el nombre por otro inode después de fijar el staging.
        plan={'required_unique':1,'entries':[self.row], 'lots':{'fixture':{'files':['node']}}}
        appr={'plan_sha256':'fixture','entries':{'node':{'sha256':self.row['hashes']['sha256'],
              'disposition':'approved_for_internal_use','license':'fixture','notice_reference':'fixture'}}}
        with op.verified_stage(plan,'fixture',self.root,appr,'fixture') as stage:
            replacement=self.root/'new'; replacement.write_bytes(b'WXYZ'); replacement.replace(self.file)
            self.assertEqual((stage/'node').read_bytes(),b'ABCD')
        self.assertFalse(stage.exists())

    def test_verify_to_use_path_swap_is_not_pinned(self):
        self.assertEqual(ac.verify(self.row,self.root)['sha256'],digest(b'ABCD'))
        replacement=self.root/'new'; replacement.write_bytes(b'WXYZ'); replacement.replace(self.file)
        # Oráculo: el nombre que utilizaría un consumidor ya no tiene los bytes.
        self.assertNotEqual(self.file.read_bytes(),b'ABCD')
        with self.assertRaisesRegex(ValueError,'Identidad'):
            ac.verify(self.row,self.root)

    def test_audit_permission_change_after_digest(self):
        archive=self.base/'fixture.tar'
        with tarfile.open(archive,'w') as t:
            m=tarfile.TarInfo('dist/node'); m.size=4; t.addfile(m,io.BytesIO(b'ABCD'))
        self.file.chmod(0o600)
        real=ai.file_sha
        def barrier(p):
            value=real(p)
            if p==self.file:
                p.chmod(0o666)
            return value
        with patch.object(ai,'file_sha',side_effect=barrier):
            result=ai.compare_node(archive,self.root,real(archive),'dist')
        self.assertTrue(result['matched'])
        self.assertEqual(result['writable_by_group_or_other'],1)

    def test_symlink_substituted_after_path_check_rejected(self):
        # Barrera justo después de safe_path, antes de abrir el descriptor.
        real=ac.safe_path
        def barrier(root,name):
            path=real(root,name)
            if path==self.file:
                external=self.base/'external'; external.write_bytes(b'ABCD')
                path.unlink(); path.symlink_to(external)
            return path
        with patch.object(ac,'safe_path',side_effect=barrier):
            with self.assertRaises(OSError): ac.verify(self.row,self.root)

    def test_directory_rename_after_open_pins_descriptor(self):
        # El descriptor abierto conserva el inode; no garantiza que la ruta
        # conserve su identidad para un consumidor que la reabra más tarde.
        with ac.open_original(self.root,'node') as stream:
            self.root.rename(self.base/'old'); self.root.mkdir()
            (self.root/'node').write_bytes(b'WXYZ')
            self.assertEqual(stream.read(),b'ABCD')
        self.assertEqual(self.file.read_bytes(),b'WXYZ')

    def test_activation_interval_executable_swap_observed_by_double(self):
        # El doble de subprocess lee bytes; nunca ejecuta el archivo sustituido.
        dest=self.base/'dest'; cli=dest/'node_modules/.bin/brs'; cli.parent.mkdir(parents=True)
        cli.write_bytes(b'ORIGINAL'); cli.chmod(0o700)
        node=self.base/'node'; node.write_bytes(b'NODE'); node.chmod(0o700)
        for name in ('package.json','package-lock.json'):
            (dest/name).write_text('{}')
        tree=op.node_tree_identity(dest)['sha256']
        record={'disposition':'qualified_for_activation','qualification_evidence_sha256':'a'*64,
                'profile_contract_sha256':op.PROFILE_CONTRACT_SHA256,'profile':op.OP_NODE,
                'root':str(dest),'executable':str(cli),'executable_sha256':digest(b'ORIGINAL'),
                'node':str(node),'node_sha256':digest(b'NODE'),'installed_tree_sha256':tree,'version':'0.45.0'}
        observed=[]
        def probe(args,**kwargs):
            path=Path(args[0])
            if path==node:
                replacement=cli.with_name('replacement'); replacement.write_bytes(b'CHANGED'); replacement.chmod(0o700); replacement.replace(cli)
                return 'v22.16.0'
            observed.append(path.read_bytes()); return '0.45.0'
        with patch.dict(os.environ,{'NODE_OPTIONS':'','NODE_PATH':''}), patch.object(na.subprocess,'check_output',side_effect=probe):
            exports=na.exports({'activation':{'brs':record}})
        self.assertIn('export BRS=',exports)
        self.assertEqual(observed,[b'CHANGED'])
        self.assertNotEqual(op.node_tree_identity(dest)['sha256'],tree)


class A04(unittest.TestCase):
    def test_authorities(self):
        rows=trace_notices(*notice_authorities())
        self.assertEqual(len(rows),248)
        self.assertEqual(sum(x['state']=='pending_exact_notice' for x in rows),6)
        self.assertEqual(next(x['license'] for x in rows if x['name']=='truncate-utf8-bytes'),'WTFPL')

    def test_duplicate_notice(self):
        a=list(notice_authorities()); a[0]['records'].append(a[0]['records'][0])
        with self.assertRaisesRegex(ValueError,'duplicada'): trace_notices(*a)

    def test_version_substitution(self):
        a=list(notice_authorities()); a[0]['records'][0]['version']='fixture'
        with self.assertRaisesRegex(ValueError,'Identidad'): trace_notices(*a)

    def test_generic_notice_not_a_version_specific_reference(self):
        a=list(notice_authorities()); a[0]['records'][0]['notice_candidates']=['MIT']
        with self.assertRaisesRegex(ValueError,'específica'): trace_notices(*a)

    def test_generic_package_notice_substituted(self):
        a=list(notice_authorities()); a[0]['records'][0]['notice_candidates']=['package/GENERIC-LICENSE']
        with self.assertRaisesRegex(ValueError,'no coincide'): trace_notices(*a)

    def test_missing_pending(self):
        a=list(notice_authorities()); a[2]['records'].pop()
        with self.assertRaisesRegex(ValueError,'Cobertura'): trace_notices(*a)

    def test_wtfpl_not_mit(self):
        a=list(notice_authorities()); r=next(x for x in a[2]['records'] if x['name']=='truncate-utf8-bytes'); r['license']='MIT'
        with self.assertRaisesRegex(ValueError,'Seguimiento'): trace_notices(*a)


class A05(unittest.TestCase):
    def test_exact_population(self):
        entries,available=reconcile(*authorities())
        self.assertEqual((len(entries),len(available),len(entries.keys()-available)),(287,250,37))

    def test_duplicate_original(self):
        p,n,d=authorities(); p['entries'].append(p['entries'][0])
        with self.assertRaisesRegex(ValueError,'duplicada'): reconcile(p,n,d)

    def test_missing_from_lot(self):
        p,n,d=authorities(); p['lots']['plantuml']['files']=[]
        with self.assertRaisesRegex(ValueError,'Cobertura'): reconcile(p,n,d)

    def test_wrong_receipt(self):
        p,n,d=authorities(); n['packages'][0]['sha512']='0'*128
        with self.assertRaisesRegex(ValueError,'Recibo npm'): reconcile(p,n,d)

    def test_duplicate_dotnet_receipt(self):
        p,n,d=authorities(); d['entries'].append(d['entries'][0])
        with self.assertRaisesRegex(ValueError,'duplicada'): reconcile(p,n,d)


class A06(unittest.TestCase):
    def setUp(self):
        self.temp=tempfile.TemporaryDirectory(); self.addCleanup(self.temp.cleanup)
        self.base=Path(self.temp.name); self.payload=self.base/'payload'; self.payload.mkdir()
        self.plan={'required_unique':2,'entries':[{'file':n,'size':4,'hashes':{'sha256':digest(n.encode()*4)}} for n in ('a','b')], 'lots':{'fixture':{'files':['a','b']}}}
        self.planfile=self.base/'plan.json'; self.report=self.base/'report.json'
    def cli(self):
        self.planfile.write_text(json.dumps(self.plan))
        p=subprocess.run([sys.executable,'-B',str(ROOT/'build/toolchain/acquire_x02.py'),str(self.planfile),str(self.payload),'verify','fixture','--report',str(self.report)],capture_output=True,text=True)
        return p, json.loads(self.report.read_bytes()) if self.report.exists() else None
    def test_partial_mixed_truncated(self):
        (self.payload/'a').write_bytes(b'aaaa'); (self.payload/'b').write_bytes(b'bb')
        p,r=self.cli(); self.assertEqual(p.returncode,2); self.assertEqual(r['verified'],1)
        self.assertEqual([x['status'] for x in r['entries']],['verified_bytes_only','failed']); self.assertEqual(r['license_approval'],'not_granted')
    def test_unexpected_file_boundary(self):
        for n in ('a','b'): (self.payload/n).write_bytes(n.encode()*4)
        (self.payload/'extra').write_bytes(b'fixture'); p,r=self.cli()
        self.assertEqual(p.returncode,0); self.assertNotIn('extra',[x['file'] for x in r['entries']]); self.assertEqual(r['installation'],'not_executed')
    def test_duplicate_entry_boundary(self):
        for n in ('a','b'): (self.payload/n).write_bytes(n.encode()*4)
        self.plan['entries'].append(copy.deepcopy(self.plan['entries'][0])); p,r=self.cli()
        self.assertEqual(p.returncode,0); self.assertEqual(r['verified'],2)
        with self.assertRaisesRegex(ValueError,'duplicada'): reconcile(self.plan,{}, {})
    def test_hash_absent_never_verified(self):
        (self.payload/'a').write_bytes(b'aaaa'); self.plan['entries'][0]['hashes']={}
        p,r=self.cli(); self.assertEqual(p.returncode,2); self.assertEqual(r['verified'],0)
        self.assertEqual(r['entries'][0]['status'],'failed')
    def test_invalid_path_has_failed_status(self):
        self.plan['entries'][0]['file']='../outside'; self.plan['lots']['fixture']['files'][0]='../outside'
        p,r=self.cli(); self.assertEqual(p.returncode,2)
        self.assertEqual(next(x['status'] for x in r['entries'] if x['file']=='../outside'),'failed')
        self.assertFalse((self.base/'outside').exists())

    def test_report_no_overwrite(self):
        self.report.write_bytes(b'previous'); self.planfile.write_text(json.dumps(self.plan))
        p=subprocess.run([sys.executable,'-B',str(ROOT/'build/toolchain/acquire_x02.py'),str(self.planfile),str(self.payload),'verify','fixture','--report',str(self.report)],capture_output=True)
        self.assertNotEqual(p.returncode,0); self.assertEqual(self.report.read_bytes(),b'previous')


class A07(unittest.TestCase):
    def test_manifest_differential_negatives(self):
        with tempfile.TemporaryDirectory() as d:
            root=Path(d); p=root/'a'; p.write_bytes(b'a'); rows=[{'path':'a','sha256':digest(b'a')}]
            self.assertEqual(verify_manifest(root,rows),1)
            p.write_bytes(b'b')
            with self.assertRaisesRegex(ValueError,'Identidad'): verify_manifest(root,rows)
            p.unlink()
            with self.assertRaisesRegex(ValueError,'Cobertura'): verify_manifest(root,rows)
            p.write_bytes(b'a'); (root/'extra').write_bytes(b'b')
            with self.assertRaisesRegex(ValueError,'Cobertura'): verify_manifest(root,rows)


if __name__=='__main__': unittest.main(verbosity=2)
