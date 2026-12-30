"""Prueba la custodia del token sin acceso a GitHub."""

import datetime as dt
import subprocess
import unittest
from unittest.mock import patch

import github_app_token as broker


class InstallationTokenTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.key = subprocess.check_output(
            ["/usr/bin/openssl", "genpkey", "-algorithm", "RSA",
             "-pkeyopt", "rsa_keygen_bits:2048"], stderr=subprocess.DEVNULL)

    def run_case(self, mutation=None, fail_consumer=False):
        token = "synthetic_installation_token"
        record = dict(token=token, permissions={"contents": "write", "workflows": "write", "metadata": "read"},
                      repositories=[{"id": 12, "full_name": broker.REPOSITORY}],
                      expires_at=(dt.datetime.now(dt.timezone.utc) + dt.timedelta(hours=1)).isoformat())
        if mutation:
            record.update(mutation)
        with patch.object(broker, "request", side_effect=[record, None]) as request:
            try:
                with broker.installation_token("Iv23fixture", 34, 12, self.key) as secret:
                    self.assertFalse(mutation)
                    self.assertEqual(secret, token)
                    if fail_consumer:
                        raise RuntimeError("Synthetic consumer failed")
            finally:
                self.assertEqual(request.call_args_list[-1].args[:3],
                                 ("DELETE", "/installation/token", token))
                self.assertEqual(request.call_args_list[0].args[3],
                                 {"repository_ids": [12], "permissions": {"contents": "write", "workflows": "write"}})

    def test_success_and_consumer_failure_revoke(self):
        self.run_case()
        with self.assertRaisesRegex(RuntimeError, "consumer"):
            self.run_case(fail_consumer=True)

    def test_wrong_scope_and_excessive_expiry_revoke(self):
        for mutation in ({"repositories": [{"id": 12, "full_name": "someone/repo"}]},
                         {"permissions": {"contents": "write", "workflows": "write", "actions": "write"}},
                         {"expires_at": "2099-01-01T00:00:00Z"}):
            with self.subTest(mutation=mutation), self.assertRaises(broker.TokenError):
                self.run_case(mutation)

    def test_signer_failure_never_requests_token(self):
        failure = subprocess.CalledProcessError(1, ["/usr/bin/openssl"])
        with patch.object(broker.subprocess, "run", side_effect=failure) as signer:
            with patch.object(broker, "request") as api:
                with self.assertRaisesRegex(broker.TokenError, "signing failed"):
                    with broker.installation_token("Iv1.fixture", 34, 12, self.key):
                        self.fail("Unreachable consumer")
                api.assert_not_called()
            self.assertEqual(signer.call_args.kwargs["input"], self.key)
            self.assertNotIn(self.key, signer.call_args.args[0])
            self.assertNotIn("XPR_GITHUB_APP_PRIVATE_KEY", signer.call_args.kwargs["env"])
