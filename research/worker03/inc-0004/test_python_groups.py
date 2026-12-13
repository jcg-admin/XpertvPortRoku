"""Contratos dirigidos sobre el plan y lock auténticos, no instalaciones."""
import copy
import json
import os
from pathlib import Path
import tomllib
import unittest

from python_groups import audit, locked_command

ROOT = Path(os.environ['XPR_INTEGRATED'])
PLAN = json.loads((ROOT / 'build/toolchain/x02-lots.json').read_text())
LOCK = tomllib.loads((ROOT / 'uv.lock').read_text())
PROJECT = tomllib.loads((ROOT / 'pyproject.toml').read_text())


class GroupTests(unittest.TestCase):
    def test_authentic_groups(self):
        result = audit(PLAN, LOCK, PROJECT)
        self.assertEqual([len(result[g]) for g in ('analysis', 'diagnostics', 'docs')], [4, 2, 29])

    def test_missing_transitive_dependency(self):
        plan = copy.deepcopy(PLAN)
        plan['lots']['python_docs']['files'] = [p for p in plan['lots']['python_docs']['files'] if not p.startswith('wheels/urllib3-')]
        with self.assertRaises(ValueError):
            audit(plan, LOCK, PROJECT)

    def test_hash_mismatch(self):
        plan = copy.deepcopy(PLAN)
        next(r for r in plan['entries'] if r.get('package') == 'dnfile')['hashes']['sha256'] = '0' * 64
        with self.assertRaises(ValueError):
            audit(plan, LOCK, PROJECT)

    def test_incompatible_tag(self):
        plan = copy.deepcopy(PLAN)
        lock = copy.deepcopy(LOCK)
        row = next(r for r in plan['entries'] if r.get('package') == 'psutil')
        before = row['file']
        name = 'psutil-7.2.2-cp313-cp313-win_amd64.whl'
        old_url = row['url']
        row['file'] = 'wheels/' + name
        row['url'] = old_url.rsplit('/', 1)[0] + '/' + name
        plan['lots']['python_diagnostics']['files'] = [row['file'] if f == before else f for f in plan['lots']['python_diagnostics']['files']]
        package = next(p for p in lock['package'] if p['name'] == 'psutil')
        next(w for w in package['wheels'] if w['url'] == old_url)['url'] = row['url']
        with self.assertRaisesRegex(ValueError, 'tag'):
            audit(plan, lock, PROJECT)

    def test_locked_commands_isolate_groups(self):
        for group in ('analysis', 'diagnostics', 'docs'):
            cmd, env = locked_command(group, ROOT, Path('/tmp/xpr-group/venv'), '/usr/bin/python3.12')
            self.assertEqual(cmd[cmd.index('--only-group') + 1], group)
            self.assertTrue({'--locked', '--offline', '--no-build', '--no-python-downloads'} <= set(cmd))
            self.assertEqual(env['UV_PROJECT_ENVIRONMENT'], '/tmp/xpr-group/venv')
            self.assertEqual(cmd[cmd.index('--python') + 1], '/usr/bin/python3.12')
        with self.assertRaises(ValueError):
            locked_command('all', ROOT, Path('/tmp/venv'), 'python3.12')

    def test_project_requirement_disagreement(self):
        project = copy.deepcopy(PROJECT)
        project['dependency-groups']['analysis'][0] = 'dncil==1.0.3'
        with self.assertRaises(ValueError):
            audit(PLAN, LOCK, project)


if __name__ == '__main__':
    unittest.main()
