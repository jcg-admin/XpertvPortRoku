"""Comprueba la integración candidata sobre preimagen real, sin instalar."""
import os
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

import offline_provision as target


class CandidateTests(unittest.TestCase):
    def test_group_selection_and_private_environment(self):
        for lot, group in [('python_analysis','analysis'), ('python_diagnostics','diagnostics'), ('python_docs','docs')]:
            with self.subTest(group=group), tempfile.TemporaryDirectory() as tmp:
                root = Path(tmp)
                for name in ('pyproject.toml','uv.lock','.python-version'):
                    (root/name).write_text(name)
                dest=root/'new'
                dest.mkdir()
                with patch.object(target,'ROOT',root), patch.object(target,'run') as run:
                    target.verify_locked_group(lot,dest,dest/'venv', {'VIRTUAL_ENV':'foreign','PYTHONHOME':'foreign','PYTHONPATH':'foreign'})
                command=run.call_args_list[0].args[0]
                env=run.call_args_list[0].kwargs['env']
                self.assertEqual(command[command.index('--only-group')+1],group)
                self.assertTrue({'--locked','--offline','--no-build','--no-python-downloads'} <= set(command))
                self.assertEqual(env['UV_PROJECT_ENVIRONMENT'],str(dest/'venv'))
                self.assertEqual(env['UV_CACHE_DIR'],str(dest/'cache'))
                self.assertFalse({'VIRTUAL_ENV','PYTHONHOME','PYTHONPATH'} & env.keys())
                self.assertEqual((dest/'locked-project'/'uv.lock').read_text(),'uv.lock')
                self.assertEqual(run.call_count,2)

    def test_changed_lock_fails(self):
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp)
            for name in ('pyproject.toml','uv.lock','.python-version'):
                (root/name).write_text(name)
            dest=root/'new'; dest.mkdir()
            def alter(*args, **kwargs):
                (dest/'locked-project'/'uv.lock').write_text('changed')
            with patch.object(target,'ROOT',root), patch.object(target,'run',side_effect=alter):
                with self.assertRaisesRegex(ValueError,'Autoridad Python alterada'):
                    target.verify_locked_group('python_analysis',dest,dest/'venv',{})

    def test_locked_failure_is_not_success(self):
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp)
            for name in ('pyproject.toml','uv.lock','.python-version'):
                (root/name).write_text(name)
            dest=root/'new'; dest.mkdir()
            with patch.object(target,'ROOT',root), patch.object(target,'run',side_effect=RuntimeError('locked failure')) as run:
                with self.assertRaisesRegex(RuntimeError,'locked failure'):
                    target.verify_locked_group('python_analysis',dest,dest/'venv',{})
                self.assertEqual(run.call_count,1)

if __name__ == '__main__':
    unittest.main()
