"""Comprueba la recepción de custodia sin reabrir la integración histórica."""

from pathlib import Path
import sys
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import integrate_bundles_publish as target
import test_integrate_bundles_publish as publication_tests


class DotReceptionTest(unittest.TestCase):
    ROOT = Path.cwd()
    INTEGRATION = target.RECOVERED_MERGE
    HISTORICAL_REF = "refs/heads/xpr-integration-03651b0d"
    ZERO = "0" * 40

    def setUp(self):
        self.dirty = False
        self.descends_from_recovery = True
        self.branch = "develop"
        self.calls = []

    def git(self, *args):
        self.calls.append(args)
        if args[0] == "branch":
            return self.branch
        if args[0] == "status":
            return " M changed" if self.dirty else ""
        if args[0] == "rev-parse":
            return target.DELIVERY_HEAD if args[-1] == target.DELIVERY_REF else self.INTEGRATION
        if args[0] == "cat-file":
            return "commit"
        if args[0] == "merge-base":
            if args[2] == target.RECOVERED_MERGE and not self.descends_from_recovery:
                raise ValueError("Recovered merge is not an ancestor")
            return ""
        raise AssertionError(args)

    def verify(self, destination, head, upstream=None, source=None):
        upstream = self.ZERO if upstream is None else upstream
        source = destination if source is None else source
        record = f"{source} {head} {destination} {upstream}\n".encode()
        with patch.object(target, "publication_commands", return_value=(self.git, {})), \
                patch.object(target, "verify_publication_range") as gate:
            target.verify_pre_push(self.ROOT, record)
        return gate

    def test_exact_delivery_retains_its_own_base(self):
        gate = self.verify(target.DELIVERY_REF, target.DELIVERY_HEAD)
        gate.assert_called_once_with(self.git, {}, target.DELIVERY_BASE, target.DELIVERY_HEAD)

    def test_delivery_uses_checkout_and_immutable_recovered_merge(self):
        self.branch = "develop"
        gate = self.verify(target.DELIVERY_REF, target.DELIVERY_HEAD)
        gate.assert_called_once_with(self.git, {}, target.DELIVERY_BASE,
                                     target.DELIVERY_HEAD)
        self.assertIn(("merge-base", "--is-ancestor", target.RECOVERED_MERGE,
                       self.INTEGRATION), self.calls)
        self.assertNotIn(("rev-parse", "--verify", self.HISTORICAL_REF),
                         self.calls)

    def test_rejects_updates_deletion_wrong_tip_and_unknown_branch(self):
        for ref, head, upstream in (
            (target.DELIVERY_REF, target.DELIVERY_HEAD, "b" * 40),
            (self.HISTORICAL_REF, self.INTEGRATION, "b" * 40),
            (target.DELIVERY_REF, self.ZERO, self.ZERO),
            (target.DELIVERY_REF, "b" * 40, self.ZERO),
            ("refs/heads/main", target.DELIVERY_HEAD, self.ZERO),
            ("refs/heads/test", target.DELIVERY_HEAD, self.ZERO),
        ):
            with self.subTest(ref=ref, head=head, upstream=upstream):
                with self.assertRaises(ValueError):
                    self.verify(ref, head, upstream)

    def test_rejects_different_worktree_and_dirty_checkout(self):
        self.branch = "main"
        with self.assertRaisesRegex(ValueError, "clean integration"):
            self.verify(target.DELIVERY_REF, target.DELIVERY_HEAD)
        self.branch = "develop"
        self.dirty = True
        with self.assertRaisesRegex(ValueError, "clean integration"):
            self.verify(target.DELIVERY_REF, target.DELIVERY_HEAD)

    def test_name_cannot_substitute_for_missing_ancestry(self):
        self.descends_from_recovery = False
        with self.assertRaisesRegex(ValueError, "not an ancestor"):
            self.verify(target.DELIVERY_REF, target.DELIVERY_HEAD)

    def test_rejects_historical_integration_creation(self):
        with self.assertRaisesRegex(ValueError, "creation is not authorized"):
            self.verify(self.HISTORICAL_REF, self.INTEGRATION)

    def test_rejects_wrong_source_ref(self):
        with self.assertRaises(ValueError):
            self.verify(target.DELIVERY_REF, target.DELIVERY_HEAD,
                        source="refs/heads/main")


class DotOtaRelocationTest(unittest.TestCase):
    setUp = publication_tests.PublicationRetirementTest.setUp
    git = publication_tests.PublicationRetirementTest.git
    write = publication_tests.PublicationRetirementTest.write
    commit = publication_tests.PublicationRetirementTest.commit
    LEGACY = publication_tests.PublicationRetirementTest.LEGACY

    def test_exact_historical_ota_move_is_permitted_only_once(self):
        self.write(target.OTA_SOURCE, b"fixture historical source\n")
        base = self.commit("Record public legacy source")
        blob = self.git("rev-parse", base + ":" + target.OTA_SOURCE).encode()
        destination = self.repo / target.OTA_DESTINATION
        destination.parent.mkdir(parents=True)
        (self.repo / target.OTA_SOURCE).rename(destination)
        head = self.commit("Relocate original source bytes")
        with patch.object(target, "OTA_BLOB", blob):
            with self.assertRaises(ValueError):
                target.check_publication_paths(self.git, base, head)
            with patch.object(target, "OTA_MOVE_COMMIT", head):
                target.check_publication_paths(self.git, base, head)
                destination.write_bytes(b"modified source\n")
                changed = self.commit("Change the historical source")
                with self.assertRaises(ValueError):
                    target.check_publication_paths(self.git, base, changed)


    def test_exact_move_survives_two_parent_integration(self):
        self.write(target.OTA_SOURCE, b"fixture historical source\n")
        base = self.commit("Record public legacy source")
        blob = self.git("rev-parse", base + ":" + target.OTA_SOURCE).encode()
        self.git("switch", "-q", "-c", "delivery")
        destination = self.repo / target.OTA_DESTINATION
        destination.parent.mkdir(parents=True)
        (self.repo / target.OTA_SOURCE).rename(destination)
        delivery = self.commit("Relocate original source bytes")
        self.git("switch", "-q", "-c", "integration", base)
        self.write("doc/references/example.pdf", b"fixture reference")
        published = self.commit("Keep the published reference")
        self.git("merge", "--no-ff", "-m", "Integrate recovered source", delivery)
        merged = self.git("rev-parse", "HEAD")
        with patch.multiple(target, OTA_BLOB=blob, OTA_MOVE_COMMIT=delivery,
                            PUBLISHED_HEAD=published, DELIVERY_HEAD=delivery):
            target.check_publication_paths(self.git, published, merged)
        with patch.multiple(target, OTA_BLOB=blob, OTA_MOVE_COMMIT=delivery,
                            PUBLISHED_HEAD=base, DELIVERY_HEAD=delivery):
            with self.assertRaises(ValueError):
                target.check_publication_paths(self.git, published, merged)


if __name__ == "__main__":
    unittest.main()
