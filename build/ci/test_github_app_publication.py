"""Verifica el orden de la publicación sin credenciales reales."""

from contextlib import contextmanager
import unittest
from unittest.mock import patch

import github_app_publication as publication


class PublicationTest(unittest.TestCase):
    def setUp(self):
        self.pin = "a" * 40
        self.head = "b" * 40
        self.events = []
        self.env = dict(GITHUB_REPOSITORY="jcg-admin/XpertvPortRoku",
                        GITHUB_REF="refs/heads/ci/workflow-publication",
                        GITHUB_EVENT_NAME="push", GITHUB_SHA=self.pin,
                        XPR_WORKFLOW_PUBLISHER_SHA=self.pin)

    def prepare(self, controller, publisher=None):
        self.assertEqual(controller, self.pin)
        self.assertNotIn("XPR_WORKFLOW_APP_PRIVATE_KEY", self.env)
        self.events.append("prepare")
        record = {"head": self.head, "anchor": "c" * 40, "target": publication.TARGET,
                  "action": "would_publish", "manifest_sha256": "d" * 64, "published": False}
        if publisher is not None:
            publisher("synthetic-quarantine", record)
        return record

    def publish(self, quarantine, receipt, transport):
        self.events.append("publish")
        self.assertEqual((quarantine, receipt["head"], transport),
                         ("synthetic-quarantine", self.head, "synthetic_transport"))
        return "published"

    @contextmanager
    def transport(self, token, head):
        self.assertEqual((token, head), ("synthetic_token", self.head))
        yield "synthetic_transport"

    @contextmanager
    def token(self, client, installation, repository, key):
        self.events.append("mint")
        self.assertEqual((client, installation, repository, key),
                         ("Iv1.fixture", 14, 1493210976, b"synthetic_key"))
        try:
            yield "synthetic_token"
        finally:
            self.events.append("revoke")

    def stage_environment(self, receipt):
        self.env.update(XPR_WORKFLOW_APP_PRIVATE_KEY="synthetic_key",
                        XPR_GITHUB_APP_CLIENT_ID="Iv1.fixture",
                        XPR_GITHUB_APP_INSTALLATION_ID="14",
                        XPR_EXPECTED_PUBLICATION_RECEIPT=receipt)

    def test_verify_and_stage_order(self):
        with patch.object(publication, "installation_token", self.token):
            receipt = publication.run_stage("verify", self.env, self.prepare, self.publish, self.transport)
            self.assertEqual(self.events, ["prepare"])
            self.events.clear()
            self.stage_environment(receipt)
            self.assertEqual(publication.run_stage("stage", self.env, self.prepare, self.publish, self.transport), receipt)
            self.assertEqual(self.events, ["prepare", "mint", "publish", "revoke"])

    def test_mismatched_receipt_or_pin_denies_without_token(self):
        with patch.object(publication, "installation_token", self.token):
            self.stage_environment("{}")
            with self.assertRaises(publication.PublicationError):
                publication.run_stage("stage", self.env, self.prepare, self.publish, self.transport)
            self.assertEqual(self.events, ["prepare"])
            self.events.clear()
            self.stage_environment("{}")
            self.env["GITHUB_SHA"] = "c" * 40
            with self.assertRaises(publication.PublicationError):
                publication.run_stage("stage", self.env, self.prepare, self.publish, self.transport)
            self.assertEqual(self.events, [])

    def test_verify_rejects_credentials_and_transport_failure_revokes(self):
        self.stage_environment("{}")
        with self.assertRaises(publication.PublicationError):
            publication.run_stage("verify", self.env, self.prepare, self.publish, self.transport)
        self.assertEqual(self.events, [])
        self.env.pop("XPR_WORKFLOW_APP_PRIVATE_KEY", None)
        self.env.pop("XPR_EXPECTED_PUBLICATION_RECEIPT", None)
        receipt = publication.run_stage("verify", self.env, self.prepare, self.publish, self.transport)
        self.stage_environment(receipt)
        self.events.clear()
        def failing(*args):
            self.events.append("publish")
            raise RuntimeError("synthetic_token")
        with patch.object(publication, "installation_token", self.token):
            with self.assertRaisesRegex(publication.PublicationError, "^Scoped publication failed$"):
                publication.run_stage("stage", self.env, self.prepare, failing, self.transport)
        self.assertEqual(self.events, ["prepare", "mint", "publish", "revoke"])

    def test_retry_with_exact_remote_head_does_not_mint(self):
        expected = publication.run_stage("verify", self.env, self.prepare, self.publish, self.transport)
        self.stage_environment(expected)
        self.events.clear()

        def retry(controller, publisher=None):
            record = self.prepare(controller)
            record["action"] = "already_present"
            publisher("synthetic-quarantine", record)
            return record

        with patch.object(publication, "installation_token", self.token):
            actual = publication.run_stage("stage", self.env, retry, self.publish, self.transport)
        self.assertEqual(actual, expected)
        self.assertEqual(self.events, ["prepare"])
