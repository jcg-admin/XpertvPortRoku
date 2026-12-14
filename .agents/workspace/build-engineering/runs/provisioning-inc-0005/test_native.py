"""Contratos de aprovisionamiento independiente; fixtures no productivos."""
import os
from pathlib import Path
import subprocess
import tempfile
import unittest
import shutil
import hashlib
import json

ROOT = Path(os.environ['XPR_TEST_ROOT'])

class NativeTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        shutil.copytree(ROOT/'build', self.root/'build')
        shutil.copyfile(ROOT/'global.json', self.root/'global.json')
        self.tools = self.root/'private'
        self.home = self.root/'home'
        self.home.mkdir()
        self.bin = self.root/'bin'
        self.bin.mkdir()
        for name in ('bash', 'dirname', 'python3', 'uname'):
            (self.bin/name).symlink_to(shutil.which(name))
        self.env = dict(os.environ, PATH=str(self.bin), HOME=str(self.home),
                        XPR_TOOLS=str(self.tools), XPR_CACHE=str(self.tools/'cache'))
        self.env.pop('DOTNET_ROOT', None)
        self.env['XPR_TEST_LOG'] = str(self.root/'called')
        # Receptores dobles: probar despacho, nunca instalar producto.
        for file in ('acquire_x02.py', 'offline_provision.py'):
            (self.root/'build/toolchain'/file).write_text(
                'import os,sys,json\nfrom pathlib import Path\n'
                'Path(os.environ["XPR_TEST_LOG"]).write_text(json.dumps(sys.argv))\n'
                'sys.exit(int(os.environ.get("XPR_FIXTURE_RC", "0")))\n')

    def invoke(self, script, *args):
        return subprocess.run([str(self.bin/'bash'), str(self.root/'build'/script), *args],
                              env=self.env, cwd=self.root, text=True, capture_output=True)

    def sdk(self, root, version='8.0.428', good=True):
        root.mkdir(parents=True)
        exe = root/'dotnet'
        exe.write_text('#!/bin/sh\ncase "$1" in\n--version) echo '+version+';;\n--list-sdks) echo "'+version+' ['+str(root/'sdk')+']";;\n--list-runtimes) echo "fixture runtime";;\n--info) echo fixture;;\nesac\n')
        exe.chmod(0o755)
        lines=[]
        for name in ('csc.dll','Microsoft.CodeAnalysis.CSharp.dll'):
            p=root/'sdk/8.0.428/Roslyn/bincore'/name
            p.parent.mkdir(parents=True,exist_ok=True)
            p.write_bytes(name.encode())
            digest=hashlib.sha256(p.read_bytes()).hexdigest() if good else '0'*64
            lines.append(f'{digest}  {p.relative_to(root)}')
        (self.root/'build/toolchain/compiler.sha256').write_text('\n'.join(lines)+'\n')
        return root

    def test_dotnet_outside_path(self):
        root=self.sdk(self.home/'.dotnet')
        p=self.invoke('provision.sh','--discover','dotnet_and_net48')
        self.assertEqual(p.returncode,0,p.stderr)
        self.assertEqual(json.loads(p.stdout)['dotnet']['selected']['root'],str(root))

    def test_env_preserves_explicit_dotnet(self):
        root=self.sdk(self.home/'custom-dotnet'); self.env['DOTNET_ROOT']=str(root)
        p=subprocess.run([str(self.bin/'bash'),'-c','source build/env.sh; printf "%s" "$DOTNET_ROOT"'],cwd=self.root,env=self.env,capture_output=True,text=True)
        self.assertEqual(p.stdout,str(root))

    def test_incompatible_sdk_not_selected(self):
        root=self.sdk(self.home/'.dotnet',version='9.0.100')
        p=self.invoke('provision.sh','--discover','dotnet_and_net48')
        self.assertEqual(p.returncode,0,p.stderr)
        self.assertIsNone(json.loads(p.stdout)['dotnet']['selected'])

    def test_wrong_compiler_not_selected(self):
        self.sdk(self.home/'.dotnet',good=False)
        p=self.invoke('provision.sh','--discover','dotnet_and_net48')
        self.assertEqual(p.returncode,0,p.stderr)
        self.assertIsNone(json.loads(p.stdout)['dotnet']['selected'])

    def test_dotnet_acquisition_no_node(self):
        p=self.invoke('provision.sh','--acquire-lot','dotnet_and_net48','payload','--report','report.json')
        self.assertEqual(p.returncode,0,p.stderr)
        self.assertEqual(json.loads((self.root/'called').read_text())[3:5],['acquire','dotnet_and_net48'])

    def test_brs_no_dotnet(self):
        p=self.invoke('node-tools.sh','--offline-lot','brs','payload','approval','dest','--approval-sha256','a'*64)
        self.assertEqual(p.returncode,0,p.stderr)
        self.assertEqual(json.loads((self.root/'called').read_text())[1], 'brs')

    def test_bsc_independent(self):
        p=self.invoke('node-tools.sh','--acquire-lot','bsc','payload','--report','report.json')
        self.assertEqual(p.returncode,0,p.stderr)
        self.assertEqual(json.loads((self.root/'called').read_text())[3:5],['acquire','bsc'])

    def test_network_failure_propagated(self):
        self.env['XPR_FIXTURE_RC']='2'
        p=self.invoke('provision.sh','--acquire-lot','brs','payload','--report','report.json')
        self.assertEqual(p.returncode,2)
        self.assertTrue((self.root/'called').exists())

    def test_legacy_install_fails_closed(self):
        p=self.invoke('node-tools.sh',str(self.root/'dest'))
        self.assertNotEqual(p.returncode,0)
        self.assertFalse((self.root/'dest').exists())
        self.assertFalse((self.root/'called').exists())

    def test_node_rejects_other_lot(self):
        p=self.invoke('node-tools.sh','--offline-lot','dotnet_and_net48','payload','approval','dest')
        self.assertEqual(p.returncode,2)
        self.assertFalse((self.root/'called').exists())

    def test_verify_not_install(self):
        p=self.invoke('provision.sh','--verify-lot','brs','payload','--report','report.json')
        self.assertEqual(p.returncode,0,p.stderr)
        self.assertEqual(json.loads((self.root/'called').read_text())[3:5],['verify','brs'])

    def test_approval_failure_propagated(self):
        self.env['XPR_FIXTURE_RC']='1'
        p=self.invoke('provision.sh','--offline-lot','brs','payload','approval','dest','--approval-sha256','0'*64)
        self.assertEqual(p.returncode,1)
        self.assertTrue((self.root/'called').exists())

if __name__ == '__main__':
    unittest.main(verbosity=2)
