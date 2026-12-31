"""Prueba la construcción técnica con fuentes sintéticas, nunca el producto real."""

from hashlib import sha256
import os
import subprocess
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

from embedded_archive_guard import HOST_MEMBERS
from embedded_outer_readiness import inner_handoff
from embedded_technical_build import (
    compose_archives, isolated_tool_environment, require_toolchain,
    require_unused_version, verify_revision, require_no_grafts,
)
from test_embedded_archive_guard import LIBRARY_MANIFEST, MANIFEST, ROOT_XML
from zipfile import ZipFile
from io import BytesIO


class TechnicalBuildTest(unittest.TestCase):
    def setUp(self):
        self.revision = "1" * 40
        self.version = "2.0.57"
        self.host = {name: b"fixture" for name in HOST_MEMBERS}
        self.host["manifest"] = MANIFEST
        self.host["source/Main.brs"] = b'scene = "BootstrapScene"\n'
        self.library = {
            "manifest": LIBRARY_MANIFEST,
            "components/LibraryRoot.xml": ROOT_XML,
            "components/MainScene.brs": b"' fixture\n",
        }
        digest = sha256(self.host["source/Main.brs"]).hexdigest()
        self.host_compile = dict(source_revision=self.revision, project="xupertv-app",
                                 entry_scene="BootstrapScene", compile="PASS", runtime="NOT_RUN",
                                 package_generated=False, library_archive_present=False,
                                 tracked_main_sha256=digest, compiled_main_sha256=digest,
                                 entry_transform="identity")

    def test_composes_actual_nested_bytes_deterministically_without_admission(self):
        args = (self.host, self.library, self.host_compile, self.revision, self.version)
        inner, outer, proof = compose_archives(*args)
        self.assertEqual((inner, outer, proof), compose_archives(*args))
        with ZipFile(BytesIO(outer)) as package:
            self.assertEqual(package.read("lib/xupertv-lib.zip"), inner)
        self.assertEqual(proof["authorization"], "NOT_CONFERRED")
        self.assertEqual(proof["physical"], "NOT_RUN")
        self.assertFalse(proof["published"])

    def test_rejects_mismatched_manifest_or_bootstrap(self):
        for library, compile_record in (
            ({**self.library, "manifest": LIBRARY_MANIFEST.replace(b"57", b"56")}, self.host_compile),
            (self.library, {**self.host_compile, "compile": "FAIL"}),
            (self.library, {**self.host_compile, "source_revision": "2" * 40}),
        ):
            with self.subTest(library=library.keys(), compile_record=compile_record), self.assertRaises(ValueError):
                compose_archives(self.host, library, compile_record, self.revision, self.version)

    def test_version_must_advance_and_not_exist_in_registry_or_tags(self):
        schema = "xpr_roku_lab_builds_v1"
        require_unused_version("2.0.58", "2.0.57",
                               {"schema": schema, "builds": [{"version": "2.0.57"}]}, [])
        for version, previous, registry, tags in (
            ("2.0.57", "2.0.57", {"builds": []}, []),
            ("2.0.56", "2.0.57", {"builds": []}, []),
            ("2.0.58", "2.0.57", {"builds": [{"version": "2.0.58"}]}, []),
            ("2.0.58", "2.0.57", {"builds": [{"version": "2.0.59"}]}, []),
            ("2.0.58", "2.0.57", {"builds": []}, ["v2.0.58"]),
            ("02.0.58", "2.0.57", {"builds": []}, []),
            ("2.0.58", "2.0.57", {}, []),
        ):
            if "builds" in registry:
                registry["schema"] = schema
            with self.subTest(version=version, tags=tags), self.assertRaises(ValueError):
                require_unused_version(version, previous, registry, tags)

    def test_technical_receipt_cannot_be_used_as_historical_admission(self):
        receipt = dict(
            scope="roku_private_inner_library_build", role="xupertv-lib",
            revision=self.revision, recipe_revision="2" * 40, version=self.version,
            sha256="a" * 64, bytes=1, members=1, recipe_sha256="b" * 64,
            contract_sha256="c" * 64, source_plan_sha256="d" * 64,
            archive_verified=True, authorization="NOT_CONFERRED", runtime="NOT_RUN",
            host_package_generated=False, published=False,
        )
        approved = dict(revision=self.revision, version=self.version,
                        library_sha256="a" * 64, source_plan_sha256="d" * 64)
        with self.assertRaisesRegex(ValueError, "receipt differs"):
            inner_handoff(receipt, approved, outer_digest="e" * 64, library_size=1)

    def test_toolchain_requires_private_direct_inputs(self):
        with TemporaryDirectory() as directory:
            root = Path(directory)
            with self.assertRaisesRegex(ValueError, "Missing pinned"):
                require_toolchain(root)
            root.chmod(0o755)
            with self.assertRaisesRegex(ValueError, "owner-only"):
                require_toolchain(root)
            root.chmod(0o700)
            (root / "link").symlink_to("/dev/null")
            with self.assertRaisesRegex(ValueError, "symlinks"):
                require_toolchain(root)

    def test_isolates_injected_environment_and_restores_it(self):
        with patch.dict(os.environ, {"GIT_GRAFT_FILE": "injected", "NODE_OPTIONS": "injected"}):
            with TemporaryDirectory() as directory:
                with isolated_tool_environment(Path(directory)) as env:
                    self.assertNotIn("NODE_OPTIONS", env)
                    self.assertEqual(env["GIT_GRAFT_FILE"], os.devnull)
                    self.assertEqual(env["GIT_NO_LAZY_FETCH"], "1")
                self.assertEqual(os.environ["GIT_GRAFT_FILE"], "injected")

    def test_graft_check_uses_actual_common_dir_under_isolation(self):
        with TemporaryDirectory() as directory:
            repo = Path(directory)
            subprocess.run(["git", "init", "-q", str(repo)], check=True)
            with patch("embedded_technical_build.ROOT", repo):
                require_no_grafts()
                grafts = repo / ".git/info/grafts"
                grafts.write_text("invalid graft fixture\n")
                with self.assertRaisesRegex(ValueError, "Git grafts"):
                    require_no_grafts()
                grafts.unlink()
                grafts.symlink_to(repo / "missing")
                with self.assertRaisesRegex(ValueError, "Git grafts"):
                    require_no_grafts()

    def test_source_version_cannot_regress_behind_an_intermediate_commit(self):
        with TemporaryDirectory() as directory:
            repo = Path(directory)
            identity = dict(os.environ, GIT_AUTHOR_NAME="Fixture Author",
                            GIT_AUTHOR_EMAIL="author@example.invalid",
                            GIT_COMMITTER_NAME="Fixture Committer",
                            GIT_COMMITTER_EMAIL="committer@example.invalid")

            def local_git(*args):
                return subprocess.check_output(["git", *args], cwd=repo,
                                               env=identity, text=True).strip()

            def commit_version(version):
                for name in ("xupertv-app", "xupertv-lib"):
                    manifest = repo / name / "src/manifest"
                    manifest.parent.mkdir(parents=True, exist_ok=True)
                    manifest.write_text("major_version=2\nminor_version=0\n"
                                        f"build_version={version}\n")
                local_git("add", "--all")
                local_git("commit", "-qm", "Version fixture")
                return local_git("rev-parse", "HEAD")

            local_git("init", "-q")
            registry = repo / "doc/project-management/planning/quality/roku-lab-builds.json"
            registry.parent.mkdir(parents=True)
            registry.write_text('{"schema":"xpr_roku_lab_builds_v1","builds":[]}')
            gate = repo / ".agents/tools/git_gate.py"
            gate.parent.mkdir(parents=True)
            gate.write_text("# Synthetic fixture: no production admission.\n")
            previous = commit_version(75)
            advanced = commit_version(77)
            with (patch.dict(os.environ, {"XPR_EXECUTION_LANE": "private"}),
                  patch("embedded_technical_build.ROOT", repo),
                  patch("embedded_technical_build.HISTORICAL_MERGE", previous),
                  patch("embedded_technical_build.git_recipe_files", return_value={})):
                self.assertEqual(verify_revision(advanced, previous, "2.0.77")["version"], "2.0.77")
                local_git("commit", "--allow-empty", "-qm", "Documentation fixture")
                unchanged = local_git("rev-parse", "HEAD")
                self.assertEqual(verify_revision(unchanged, previous, "2.0.77")["version"], "2.0.77")
                regressed = commit_version(76)
                with self.assertRaisesRegex(ValueError, "previously committed source version"):
                    verify_revision(regressed, previous, "2.0.76")

                # Una genealogía lateral puede no tener el árbol dividido.
                local_git("switch", "-qc", "candidate", unchanged)
                local_git("switch", "-qc", "lateral", previous)
                local_git("rm", "xupertv-app/src/manifest", "xupertv-lib/src/manifest")
                local_git("commit", "-qm", "Absent manifest fixture")
                local_git("switch", "-q", "candidate")
                local_git("merge", "--no-ff", "-s", "ours", "-m", "Merge absent fixture", "lateral")
                merged = local_git("rev-parse", "HEAD")
                self.assertEqual(verify_revision(merged, previous, "2.0.77")["version"], "2.0.77")
                local_git("switch", "-q", "lateral")
                commit_version(78)
                local_git("switch", "-q", "candidate")
                local_git("merge", "--no-ff", "-s", "ours", "-m", "Merge higher fixture", "lateral")
                merged = local_git("rev-parse", "HEAD")
                with self.assertRaisesRegex(ValueError, "previously committed source version"):
                    verify_revision(merged, previous, "2.0.77")

                # La referencia anterior no puede ocultar un retroceso más antiguo.
                local_git("switch", "-qc", "post-regression", previous)
                commit_version(79)
                stale_previous = commit_version(76)
                candidate = commit_version(77)
                with self.subTest(history="prior rollback"):
                    with self.assertRaisesRegex(ValueError, "previously committed source version"):
                        verify_revision(candidate, stale_previous, "2.0.77")
                recovered = commit_version(80)
                self.assertEqual(verify_revision(recovered, stale_previous, "2.0.80")["version"], "2.0.80")

                local_git("switch", "-qc", "anchor-regression", previous)
                stale_previous = commit_version(73)
                candidate = commit_version(74)
                with self.subTest(history="anchor included"):
                    with self.assertRaisesRegex(ValueError, "previously committed source version"):
                        verify_revision(candidate, stale_previous, "2.0.74")

    def test_public_lane_and_short_revision_are_rejected_before_build(self):
        with patch.dict(os.environ, {"XPR_EXECUTION_LANE": "public"}):
            with self.assertRaisesRegex(ValueError, "private technical"):
                verify_revision(self.revision, "2" * 40, self.version)
        with patch.dict(os.environ, {"XPR_EXECUTION_LANE": "private"}):
            with self.assertRaisesRegex(ValueError, "exact source"):
                verify_revision(self.revision[:8], "2" * 40, self.version)


if __name__ == "__main__":
    unittest.main()
