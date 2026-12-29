"""Controla que una integración no oculte historia lateral ni deltas."""

from copy import deepcopy
import hashlib
import json
from pathlib import Path
import subprocess
import tempfile
import unittest

MODULE = Path(__file__).with_name("reviewed_git_genealogy.py").resolve()


class GenealogyTest(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.repo = Path(directory.name)
        self.git("init", "--quiet")
        empty = self.git("mktree", data=b"")
        self.base = self.git("commit-tree", empty)
        self.left_blob = self.git("hash-object", "-w", "--stdin", data=b"left\n")
        self.side_blob = self.git("hash-object", "-w", "--stdin", data=b"side\n")
        left_tree = self.tree([("left.txt", self.left_blob)])
        side_tree = self.tree([("side.txt", self.side_blob)])
        merge_tree = self.tree([("left.txt", self.left_blob), ("side.txt", self.side_blob)])
        self.left = self.git("commit-tree", left_tree, "-p", self.base)
        self.side = self.git("commit-tree", side_tree, "-p", self.base)
        self.head = self.git("commit-tree", merge_tree, "-p", self.left, "-p", self.side)
        left_change = self.add("left.txt", self.left_blob, b"left\n")
        side_change = self.add("side.txt", self.side_blob, b"side\n")
        def entry(oid, tree, edges):
            return dict(oid=oid, tree=tree, sha256=self.sha(self.raw("cat-file", "commit", oid)), edges=edges)
        self.record = dict(version=1, base=self.left, head=self.head, commits=[
            entry(self.side, side_tree, [dict(parent=self.base, changes=[side_change])]),
            entry(self.head, merge_tree, [dict(parent=self.left, changes=[side_change]),
                                         dict(parent=self.side, changes=[left_change])])])

    @staticmethod
    def sha(data):
        return hashlib.sha256(data).hexdigest()

    def raw(self, *args, data=b"fixture\n"):
        return subprocess.check_output(["git", "-c", "user.name=Fixture", "-c",
                                        "user.email=fixture@example.invalid", *args],
                                       cwd=self.repo, input=data)

    def git(self, *args, data=b"fixture\n"):
        return self.raw(*args, data=data).decode().strip()

    def tree(self, entries):
        raw = "".join(f"100644 blob {oid}\t{path}\n" for path, oid in entries).encode()
        return self.git("mktree", data=raw)

    def add(self, path, oid, data):
        return dict(path=path, status="A", old=None,
                    new=dict(mode="100644", oid=oid, sha256=self.sha(data), size=len(data)))

    def verify(self, record):
        manifest = self.repo / "review.json"
        raw = json.dumps(record).encode()
        manifest.write_bytes(raw)
        return subprocess.run(["python3", str(MODULE), str(self.repo), str(manifest),
                               self.sha(raw), self.left, self.head], capture_output=True)

    def test_lateral_parent_and_both_edge_deltas_are_verified(self):
        result = self.verify(self.record)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn(b"VERIFIED_LOCAL_GENEALOGY", result.stdout)

    def test_rejects_hidden_commit_swapped_edges_and_different_content(self):
        for failure in ("hidden", "swapped", "content", "omitted"):
            with self.subTest(failure=failure):
                altered = deepcopy(self.record)
                commits = altered["commits"]
                edges = commits[-1]["edges"]
                if failure == "hidden":
                    commits.pop(0)
                elif failure == "swapped":
                    edges.reverse()
                elif failure == "content":
                    edges[1]["changes"][0]["new"]["sha256"] = "a" * 64
                else:
                    edges[1]["changes"] = []
                result = self.verify(altered)
                self.assertEqual(result.returncode, 2, result.stderr)
                self.assertEqual(result.stdout, b"")
                self.assertIn({ "hidden": b"reachability", "swapped": b"parents",
                                 "content": b"edge delta", "omitted": b"edge delta"}[failure], result.stderr)
