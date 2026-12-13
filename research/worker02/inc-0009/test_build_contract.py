"""Pruebas estáticas y discriminantes de las entradas declarativas."""
import ast
import hashlib
import json
import tempfile
import unittest
import xml.etree.ElementTree as ET
import zipfile
from pathlib import Path

from build_recipe import ROOT, BASE, blob, inspect, sha, ManagedImage, CHANNEL
from stage_sdk import project, stage, validate_project

REV = '8599c5ec5c7964354010552d0cd44871ddff28b4'
PROFILE = json.loads(blob(REV, 'build/profile.json'))


class BuildContracts(unittest.TestCase):
    def test_pe_header_evidence(self):
        evidence = json.loads(blob(BASE, 'research/runs/exec04/rebuild.json'))
        for key, name in [('Bridge', 'XuperTV-Puente-PC.exe'),
                          ('Installer', 'XuperTV-Instalador.exe')]:
            data = blob(BASE, name)
            row = inspect(data)
            self.assertEqual(row['sha256'], evidence[key]['original'])
            self.assertEqual(row['entry_name'], 'Main')
            self.assertEqual(row['debug_directory'], [0, 0])
            self.assertEqual(row['clr_flags'], 1)
            self.assertEqual(row['subsystem'], 2)
            self.assertEqual(row['methods'], evidence[key]['historical']['metrics']['methods'])
            self.assertEqual(row['sections'], evidence[key]['historical']['pe']['sections'])
            self.assertEqual(row['manifest_resources'], int(key == 'Installer'))

    def test_direct_recipe_staging_parity(self):
        # Ejecutar sólo las funciones de staging ya inspeccionadas, no
        # importar dependencias CLR ni llamar compile_forms/generate.
        import subprocess
        source = blob(REV, 'build/candidates.py').decode()
        tree = ast.parse(source)
        names = {'require', 'run', 'sha', 'describe', 'stage'}
        functions = ast.Module(body=[node for node in tree.body
                                     if isinstance(node, ast.FunctionDef) and node.name in names],
                               type_ignores=[])
        scope = {'ROOT': ROOT, 'CHANNEL': ROOT / CHANNEL,
                 'PROFILE': PROFILE, 'hashlib': hashlib, 'subprocess': subprocess}
        exec(compile(functions, '<verified-stage>', 'exec'), scope)
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            old = root / 'direct'
            scope['stage'](old, REV)
            # Es un fixture mínimo de empaquetado, no Channel.zip productivo.
            fixture = root / 'fixture.zip'
            with zipfile.ZipFile(fixture, 'w') as zf:
                zf.writestr('manifest', 'major_version=2\nminor_version=0\nbuild_version=50\n')
            first = stage(REV, 'optimized', root / 'sdk-a', fixture, sha(fixture.read_bytes()))
            second = stage(REV, 'optimized', root / 'sdk-b', fixture, sha(fixture.read_bytes()))
            self.assertEqual(first, second)
            config = ET.parse(root / "sdk-a" / "NuGet.Config").getroot()
            self.assertEqual([x.tag for x in config.find("packageSources")], ["clear"])
            for key in ('Bridge', 'Installer'):
                name = f'XuperTv{key}.cs'
                self.assertEqual((old/'installer'/name).read_bytes(), (root/'sdk-a'/key/name).read_bytes())
            # Comparar el Version.cs producido por compile_forms sin ejecutar
            # el compilador: evaluar exclusivamente la expresión de escritura.
            compile_forms = next(x for x in tree.body if isinstance(x, ast.FunctionDef) and x.name == 'compile_forms')
            call = next(x for x in ast.walk(compile_forms) if isinstance(x, ast.Call)
                        and isinstance(x.func, ast.Attribute) and x.func.attr == 'write_text'
                        and isinstance(x.func.value, ast.Name) and x.func.value.id == 'info')
            direct_version = eval(compile(ast.Expression(call.args[0]), '<version-expression>', 'eval'),
                                  {'PROFILE': PROFILE, 'revision': REV})
            for key in ('Bridge', 'Installer'):
                self.assertEqual((root/'sdk-a'/key/'Version.cs').read_bytes(), direct_version.encode())
            self.assertEqual((root/'sdk-a'/'Installer'/'Channel.zip').read_bytes(), fixture.read_bytes())
            self.assertFalse((root/'sdk-a'/'Bridge'/'Channel.zip').exists())

    def test_project_variants_and_mutations(self):
        mutations = 0
        for key in ('Bridge', 'Installer'):
            for config in ('optimized', 'diagnostic'):
                good = project(key, PROFILE, config)
                self.assertTrue(validate_project(good, key, PROFILE, config))
                for field, value in [('LangVersion','latest'), ('GenerateAssemblyInfo','true'),
                                     ('EnableDefaultItems','true'), ('DebugType','portable'),
                                     ('Prefer32Bit','true'), ('Optimize', 'false' if config=='optimized' else 'true')]:
                    with self.subTest(key=key, config=config, field=field):
                        node = ET.fromstring(good)
                        node.find('PropertyGroup/'+field).text = value
                        with self.assertRaises(ValueError):
                            validate_project(ET.tostring(node), key, PROFILE, config)
                        mutations += 1
                node = ET.fromstring(good)
                node.find('ItemGroup').remove(node.find('ItemGroup/Reference'))
                with self.assertRaises(ValueError):
                    validate_project(ET.tostring(node), key, PROFILE, config)
                mutations += 1
                if key == 'Installer':
                    node = ET.fromstring(good)
                    node.find('ItemGroup/EmbeddedResource/LogicalName').text = 'Channel.zip'
                    with self.assertRaises(ValueError):
                        validate_project(ET.tostring(node), key, PROFILE, config)
                    mutations += 1
        self.assertEqual(mutations, 30)
        print('30 mutaciones de declaraciones rechazadas')

    def test_channel_identity_and_independence(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            # Bridge se prepara sin dependencia de un ZIP ni paquete net48.
            manifest = stage(REV, 'diagnostic', root/'bridge-first')
            self.assertIsNone(manifest['channel'])
            self.assertFalse((root/'bridge-first'/'Installer'/'Channel.zip').exists())
            path = root/'historical.zip'
            path.write_bytes(ManagedImage(blob(BASE, 'XuperTV-Instalador.exe')).single_resource())
            with self.assertRaisesRegex(ValueError, 'Identidad ZIP'):
                stage(REV, 'optimized', root/'wrong-hash', path, '0'*64)
            with self.assertRaisesRegex(ValueError, 'Versión del ZIP'):
                stage(REV, 'optimized', root/'wrong-version', path, sha(path.read_bytes()))
            self.assertFalse((root/'wrong-hash').exists())
            self.assertFalse((root/'wrong-version').exists())


if __name__ == '__main__':
    unittest.main(verbosity=2)
