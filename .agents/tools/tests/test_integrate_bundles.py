"""Comprueba el flujo sobre repositorios y bundles Git locales reales."""

import hashlib
import importlib.util
import json
import os
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

TOOL = Path(__file__).resolve().parents[1] / "integrate_bundles.py"
LF_CHECKOUT = ("core.autocrlf=false", "core.eol=lf", "core.safecrlf=false")
ENV = dict(os.environ, GIT_AUTHOR_NAME="Nestor Monroy",
           GIT_AUTHOR_EMAIL="46802445+NestorMonroy@users.noreply.github.com",
           GIT_COMMITTER_NAME="jcg-admin",
           GIT_COMMITTER_EMAIL="169318663+jcg-admin@users.noreply.github.com")


class IntegrateBundlesTests(unittest.TestCase):
    def setUp(self):
        temporary = TemporaryDirectory(prefix="bundle contract ")
        self.addCleanup(temporary.cleanup)
        self.root = Path(temporary.name)
        home = self.root / "home"
        home.mkdir()
        self.env = {key: value for key, value in ENV.items()
                    if not key.startswith("GIT_") or key.startswith(("GIT_AUTHOR_", "GIT_COMMITTER_"))}
        self.env.update(HOME=str(home), USERPROFILE=str(home), XDG_CONFIG_HOME=str(home),
                        GIT_CONFIG_NOSYSTEM="1", GIT_CONFIG_GLOBAL=str(home / ".gitconfig"))
        self.source = self.root / "source"
        self.source.mkdir()
        self.git(self.source, "init", "-q", "-b", "main")
        for setting in LF_CHECKOUT:
            key, value = setting.split("=", 1)
            self.git(self.source, "config", "--local", key, value)
        self.base = self.commit("base", "Add the original source")
        self.local = self.root / "local"
        self.clone_fixture(self.local, settings=LF_CHECKOUT)
        self.one = self.commit("one", "Add the first increment")
        self.bundle("one.bundle", self.base)
        self.two = self.commit("two", "Add the second increment")
        self.bundle("two.bundle", self.one)
        self.bundle("combined.bundle", self.base)
        self.complete = self.root / "manifest.json"

    def git(self, repo, *args):
        return subprocess.check_output(["git", "-C", str(repo), *args],
                                       env=self.env, text=True, stderr=subprocess.PIPE).strip()

    def clone_fixture(self, destination, branch="main", settings=()):
        options = [item for setting in settings for item in ("--config", setting)]
        self.git(self.root, "clone", "-q", "-b", branch, *options,
                 str(self.source), str(destination))

    def plumbing(self, *args, data):
        return subprocess.run(
            ["git", "-C", str(self.source), *args], input=data, env=self.env,
            capture_output=True, check=True, timeout=15,
        ).stdout.strip()

    def commit(self, path, subject):
        file = self.source / path
        file.parent.mkdir(exist_ok=True, parents=True)
        file.write_bytes((path + "\n").encode("utf-8"))
        self.git(self.source, "add", "--", path)
        self.git(self.source, "commit", "-qm", subject, "-m", "Preserve a verifiable test fixture.")
        return self.git(self.source, "rev-parse", "HEAD")

    def bundle(self, name, base):
        self.git(self.source, "bundle", "create", str(self.root / name), "main", "^" + base)

    def entry(self, name, base, head):
        return {"path": name, "sha256": hashlib.sha256((self.root / name).read_bytes()).hexdigest(),
                "base": base, "head": head}

    def manifest(self, entries=None, target=None):
        if entries is None:
            entries = [self.entry("two.bundle", self.one, self.two),
                       self.entry("one.bundle", self.base, self.one)]
        self.complete.write_text(json.dumps({
            "schema": "xpr_git_bundle_chain_v1", "base": self.base,
            "target": target or self.two, "bundles": entries,
        }))

    def invoke(self, mode, expected=0):
        result = subprocess.run(
            [sys.executable, "-B", str(TOOL), mode, "--repo", str(self.local),
             "--manifest", str(self.complete)],
            capture_output=True, env=self.env, text=True, timeout=45,
        )
        self.assertEqual(result.returncode, expected, result.stdout + result.stderr)
        return json.loads(result.stdout) if not expected else result.stderr

    def test_global_autocrlf_checkout_and_apply(self):
        home = self.env["HOME"]
        self.git(self.root, "config", "--global", "core.autocrlf", "true")
        self.git(self.source, "branch", "start", self.base)
        self.local = self.root / "local-crlf"
        self.clone_fixture(self.local, branch="start")
        tracked = self.local / "base"
        self.assertIn(b"\r\n", tracked.read_bytes())
        self.assertFalse(self.git(self.local, "status", "--porcelain"))
        os.utime(tracked, (1, 1))
        self.manifest()
        self.env.pop("GIT_CONFIG_GLOBAL")
        self.env.update(GIT_CONFIG_COUNT="1", GIT_CONFIG_KEY_0="core.autocrlf",
                        GIT_CONFIG_VALUE_0="false", HOME=home)
        self.assertEqual(self.invoke("plan")["status"], "ready")
        self.assertEqual(self.invoke("apply")["status"], "applied")
        self.assertIn(b"\r\n", (self.local / "two").read_bytes())
        self.env.pop("GIT_CONFIG_COUNT")
        self.env.pop("GIT_CONFIG_KEY_0")
        self.env.pop("GIT_CONFIG_VALUE_0")
        self.assertFalse(self.git(self.local, "status", "--porcelain"))
        (self.local / "two").write_bytes(b"edited\r\n")
        self.assertIn("dirty", self.invoke("plan", 2))

    def test_global_autocrlf_false_flows(self):
        self.git(self.root, "config", "--global", "core.autocrlf", "false")
        self.git(self.source, "branch", "start", self.base)
        self.local = self.root / "local-global-lf"
        self.clone_fixture(self.local, branch="start")
        self.env.pop("GIT_CONFIG_GLOBAL")
        self.manifest()
        self.assertEqual(self.invoke("apply")["status"], "applied")
        self.assertNotIn(b"\r", (self.local / "two").read_bytes())

    def test_system_checkout_config_is_read_only_by_allowlist_lookup(self):
        self.local = self.root / "local-system-config"
        self.clone_fixture(self.local)
        spec = importlib.util.spec_from_file_location("integrator_fixture", TOOL)
        module = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(module)
        system = self.root / "system.gitconfig"
        system.write_bytes(b"[core]\n    autocrlf = true\n")
        actual_run = subprocess.run
        examined = []

        def simulate_installed_git_binary(command, **kwargs):
            env = kwargs["env"]
            self.assertNotIn("GIT_CONFIG_SYSTEM", env)
            self.assertNotIn("GIT_CONFIG_COUNT", env)
            if command[1] == "config":
                self.assertNotIn("GIT_CONFIG_NOSYSTEM", env)
                examined.append(command[-1])
                # El doble hace que Git real lea un archivo de sistema sintético.
                env["GIT_CONFIG_SYSTEM"] = str(system)
            else:
                self.assertEqual(env["GIT_CONFIG_NOSYSTEM"], "1")
            return actual_run(command, **kwargs)

        with patch.dict(os.environ, self.env, clear=True), \
             patch.dict(os.environ, {"GIT_CONFIG_SYSTEM": "injected",
                                     "GIT_CONFIG_COUNT": "1",
                                     "GIT_CONFIG_KEY_0": "core.autocrlf",
                                     "GIT_CONFIG_VALUE_0": "false"}), \
             patch.object(module.subprocess, "run", side_effect=simulate_installed_git_binary):
            options = module.verified_checkout_options(self.local)
            self.assertEqual(options, ("-c", "core.autocrlf=true"))
            self.assertEqual(examined, ["core.autocrlf", "core.eol", "core.safecrlf"])
            module.current_checkout(self.local, options)

    def test_out_of_order_plan_and_fast_forward(self):
        self.manifest()
        refs = self.git(self.local, "show-ref")
        self.assertEqual(self.invoke("plan")["status"], "ready")
        self.assertEqual(self.git(self.local, "show-ref"), refs)
        self.assertEqual(self.git(self.local, "rev-parse", "HEAD"), self.base)
        self.assertEqual(self.invoke("apply")["status"], "applied")
        self.assertEqual(self.git(self.local, "rev-parse", "HEAD"), self.two)
        self.assertEqual(self.invoke("apply")["status"], "already_integrated")
        for name in ("base", "one", "two"):
            self.assertEqual((self.local / name).read_bytes(), (name + "\n").encode())
            os.utime(self.local / name, (1, 1))
        self.assertFalse(self.git(self.local, "status", "--porcelain"))

    def test_duplicate_and_overlapping_bundles(self):
        one = self.entry("one.bundle", self.base, self.one)
        self.manifest([self.entry("combined.bundle", self.base, self.two), one, dict(one)])
        report = self.invoke("plan")
        self.assertEqual(report["target"], self.two)
        self.assertIn("duplicate", [item["status"] for item in report["bundles"]])

    def test_missing_chain_and_checksum_fail_without_moving_head(self):
        second = self.entry("two.bundle", self.one, self.two)
        self.manifest([second])
        self.assertIn("prerequisite", self.invoke("apply", 2))
        second["sha256"] = "0" * 64
        self.manifest([second])
        self.assertIn("sha256", self.invoke("plan", 2))
        self.assertEqual(self.git(self.local, "rev-parse", "HEAD"), self.base)

    def test_dirty_and_divergent_are_rejected(self):
        self.manifest()
        stray = self.local / "stray"
        stray.write_bytes(b"untracked")
        self.assertIn("dirty", self.invoke("apply", 2))
        self.git(self.local, "add", "stray")
        self.git(self.local, "commit", "-qm", "Add divergent content", "-m", "Keep work separate.")
        self.assertIn("divergent", self.invoke("apply", 2))

    def test_casefold_collision_blocks_apply(self):
        self.git(self.source, "config", "--local", "core.ignorecase", "true")
        payload = self.plumbing("hash-object", "-w", "--stdin", data=b"fixture\n")
        first = self.plumbing("mktree", "-z", data=b"100644 blob " + payload + b"\tfirst.txt\0")
        second = self.plumbing("mktree", "-z", data=b"100644 blob " + payload + b"\tsecond.txt\0")
        existing = subprocess.check_output(
            ["git", "-C", str(self.source), "ls-tree", "-z", self.two], env=self.env,
        )
        tree = self.plumbing(
            "mktree", "-z",
            data=existing + b"040000 tree " + first + b"\tModule\0"
            + b"040000 tree " + second + b"\tmodule\0",
        ).decode("ascii")
        target = self.git(self.source, "commit-tree", tree, "-p", self.two, "-m",
                          "Add case-distinct tree entries", "-m",
                          "Keep paths independent of filesystem casing.")
        self.git(self.source, "update-ref", "refs/heads/collision", target)
        paths = self.git(self.source, "ls-tree", "-r", "--name-only", target).splitlines()
        self.assertEqual({path for path in paths if path.casefold().startswith("module/")},
                         {"Module/first.txt", "module/second.txt"})
        self.git(self.source, "bundle", "create", str(self.root / "collision.bundle"),
                 "refs/heads/collision", "^" + self.base)
        self.manifest([self.entry("collision.bundle", self.base, target)], target)
        for mode in ("plan", "apply"):
            with self.subTest(mode=mode):
                self.assertIn("casefold collision", self.invoke(mode, 2))
                self.assertEqual(self.git(self.local, "rev-parse", "HEAD"), self.base)
                self.assertFalse(self.git(self.local, "status", "--porcelain"))

    def test_git_gate_rejects_invalid_message(self):
        target = self.commit("invalid", "invalid git gate subject")
        self.bundle("bad-gate.bundle", self.base)
        self.manifest([self.entry("bad-gate.bundle", self.base, target)], target)
        self.env["PYTHONIOENCODING"] = "cp1252"
        detail = json.loads(self.invoke("apply", 2))["detail"]
        self.assertIn("Git Gate failed", detail)
        self.assertIn("El asunto debe comenzar con mayúscula", detail)
        self.assertIn("Revisión humana pendiente", detail)
        self.assertEqual(self.git(self.local, "rev-parse", "HEAD"), self.base)

    def test_scope_rejects_an_off_chain_tip(self):
        self.git(self.source, "switch", "-qc", "side", self.base)
        detached = self.commit("side", "Add an unrelated branch")
        bundle = self.root / "side.bundle"
        self.git(self.source, "bundle", "create", str(bundle), "refs/heads/side", "^" + self.base)
        self.manifest([self.entry("combined.bundle", self.base, self.two),
                       self.entry("side.bundle", self.base, detached)])
        self.assertIn("scope diverges", self.invoke("apply", 2))
        self.assertEqual(self.git(self.local, "rev-parse", "HEAD"), self.base)

    def test_apply_starts_at_intermediate_and_preserves_ahead_commits(self):
        self.git(self.local, "fetch", "-q", str(self.root / "one.bundle"), "main")
        self.git(self.local, "merge", "--ff-only", "FETCH_HEAD")
        self.manifest()
        self.assertEqual(self.invoke("apply")["original_head"], self.one)
        self.assertEqual(self.git(self.local, "rev-parse", "HEAD"), self.two)
        ahead = self.local / "ahead.txt"
        ahead.write_bytes(b"new local work")
        self.git(self.local, "add", ahead.name)
        self.git(self.local, "commit", "-qm", "Add later local work", "-m", "Keep new local work.")
        later = self.git(self.local, "rev-parse", "HEAD")
        self.assertEqual(self.invoke("apply")["status"], "already_integrated")
        self.assertEqual(self.git(self.local, "rev-parse", "HEAD"), later)

    def discovery(self, mode, target=None, expected=0):
        args = [sys.executable, "-B", str(TOOL), mode, "--repo", str(self.local),
                "--bundle-dir", str(self.root)]
        if target:
            args += ["--target", target]
        result = subprocess.run(args, capture_output=True, env=self.env, text=True, timeout=45)
        self.assertEqual(result.returncode, expected, result.stdout + result.stderr)
        return json.loads(result.stdout) if not expected else result.stderr

    def test_discovery_accepts_head_and_short_target(self):
        (self.root / "combined.bundle").unlink()
        self.git(self.source, "bundle", "create", str(self.root / "head.bundle"), "HEAD", "^" + self.one)
        report = self.discovery("plan", self.two[:7])
        self.assertEqual(report["target"], self.two)
        self.assertEqual(report["sha256_authority"], "calculated_no_external_manifest")
        self.assertEqual(self.git(self.local, "rev-parse", "HEAD"), self.base)
        self.assertEqual(self.discovery("apply", self.two[:7])["status"], "applied")

    def test_discovery_requires_a_target_for_divergent_tips(self):
        self.git(self.source, "switch", "-qc", "alternative", self.base)
        self.commit("alternate", "Add an alternate destination")
        self.git(self.source, "bundle", "create", str(self.root / "alt.bundle"), "HEAD", "^" + self.base)
        self.assertIn("divergent", self.discovery("plan", expected=2))
        report = self.discovery("plan", self.two[:7])
        self.assertEqual(report["target"], self.two)
        self.assertIn("extra_off_target", [row["status"] for row in report["bundles"]])

    def test_discovery_reports_missing_prerequisite(self):
        (self.root / "one.bundle").unlink()
        (self.root / "combined.bundle").unlink()
        self.assertIn("prerequisite", self.discovery("plan", expected=2))
        self.assertIn("incomplete", self.discovery("plan", self.two[:7], expected=2))

    def test_unadvertised_target_and_branch_are_rejected(self):
        self.manifest([self.entry("one.bundle", self.base, self.two)])
        self.assertIn("advertised", self.invoke("plan", 2))
        self.manifest([self.entry("one.bundle", self.base, self.one)])
        self.assertIn("incomplete", self.invoke("plan", 2))


if __name__ == "__main__":
    unittest.main()
