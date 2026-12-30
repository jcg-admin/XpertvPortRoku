"""Prueba la custodia del token sin acceso a GitHub."""

import base64
import datetime as dt
import json
from pathlib import Path
import sys
import tempfile
import urllib.error
import subprocess
import unittest
from unittest.mock import patch

import github_app_token as broker


@unittest.skipUnless(sys.platform.startswith("linux"), "Linux protected publisher only")
class InstallationTokenTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.key = subprocess.check_output(
            ["/usr/bin/openssl", "genpkey", "-algorithm", "RSA",
             "-pkeyopt", "rsa_keygen_bits:2048"], stderr=subprocess.DEVNULL)

    def run_case(self, mutation=None, fail_consumer=False):
        token = "synthetic_installation_token"
        record = dict(token=token, permissions={"contents": "write", "workflows": "write", "metadata": "read"},
                      repositories=[{"id": 1493210976, "full_name": broker.REPOSITORY}],
                      expires_at=(dt.datetime.now(dt.timezone.utc) + dt.timedelta(hours=1)).isoformat())
        if mutation:
            record.update(mutation)
        with patch.object(broker, "request", side_effect=[record, None]) as request:
            try:
                with broker.installation_token("Iv23fixture", 34, 1493210976, self.key) as secret:
                    self.assertFalse(mutation)
                    self.assertEqual(secret, token)
                    if fail_consumer:
                        raise RuntimeError("Synthetic consumer failed")
            finally:
                self.assertEqual(request.call_args_list[-1].args[:3],
                                 ("DELETE", "/installation/token", token))
                self.assertEqual(request.call_args_list[0].args[3],
                                 {"repository_ids": [1493210976], "permissions": {"contents": "write", "workflows": "write"}})

    def test_success_and_consumer_failure_revoke(self):
        self.run_case()
        with self.assertRaisesRegex(RuntimeError, "consumer"):
            self.run_case(fail_consumer=True)

    def test_wrong_scope_and_excessive_expiry_revoke(self):
        for mutation in ({"repositories": [{"id": 1493210976, "full_name": "someone/repo"}]},
                         {"permissions": {"contents": "write", "workflows": "write", "actions": "write"}},
                         {"expires_at": "2099-01-01T00:00:00Z"}):
            with self.subTest(mutation=mutation), self.assertRaises(broker.TokenError):
                self.run_case(mutation)

    def test_signer_failure_never_requests_token(self):
        failure = subprocess.CalledProcessError(1, ["/usr/bin/openssl"])
        with patch.object(broker.subprocess, "run", side_effect=failure) as signer:
            with patch.object(broker, "request") as api:
                with self.assertRaisesRegex(broker.TokenError, "signing failed"):
                    with broker.installation_token("Iv1.fixture", 34, 1493210976, self.key):
                        self.fail("Unreachable consumer")
                self.assertFalse(api.called)
            self.assertEqual(signer.call_args.kwargs["input"], self.key)
            self.assertNotIn(self.key, signer.call_args.args[0])
            self.assertNotIn("XPR_GITHUB_APP_PRIVATE_KEY", signer.call_args.kwargs["env"])

    def test_denied_repository_never_signs_or_mints(self):
        with patch.object(broker, "app_jwt") as signer, patch.object(broker, "request") as api:
            with self.assertRaises(broker.TokenError):
                with broker.installation_token("Iv1.fixture", 34, 12, self.key):
                    self.fail("Unreachable consumer")
            self.assertFalse(signer.called)
            self.assertFalse(api.called)

    def test_signature_and_claims(self):
        def decode(part):
            return base64.urlsafe_b64decode(part + "=" * (-len(part) % 4))

        with patch.object(broker.time, "time", return_value=1700000000):
            jwt = broker.app_jwt("Iv1.fixture", self.key)
        header, claims, signature = jwt.split(".")
        self.assertEqual(json.loads(decode(header)), {"alg": "RS256", "typ": "JWT"})
        self.assertEqual(json.loads(decode(claims)),
                         {"iat": 1699999940, "exp": 1700000240, "iss": "Iv1.fixture"})
        public = subprocess.check_output(["/usr/bin/openssl", "pkey", "-pubout"], input=self.key)
        with tempfile.TemporaryDirectory() as tmp:
            pub = Path(tmp, "pub.pem")
            sig = Path(tmp, "sig")
            pub.write_bytes(public)
            sig.write_bytes(decode(signature))
            result = subprocess.run(["/usr/bin/openssl", "dgst", "-sha256", "-verify",
                                     str(pub), "-signature", str(sig)],
                                    input=f"{header}.{claims}".encode(), capture_output=True)
            self.assertEqual(result.returncode, 0, result.stderr)

    def test_protocol_errors_do_not_echo_credentials(self):
        sentinel = "synthetic_token_DO_NOT_ECHO"
        handler = broker.RejectRedirect()
        with self.assertRaisesRegex(broker.TokenError, "^GitHub API redirect rejected$"):
            handler.redirect_request(None, None, 302, sentinel, {}, "https://example.invalid/" + sentinel)
        with patch.object(broker.urllib.request, "build_opener") as factory:
            factory.return_value.open.side_effect = urllib.error.HTTPError(
                "https://api.github.com/" + sentinel, 403, sentinel, {}, None)
            with self.assertRaisesRegex(broker.TokenError, "^GitHub installation token request failed$") as result:
                broker.request("DELETE", "/installation/token", sentinel)
            self.assertNotIn(sentinel, str(result.exception))
            proxies = factory.call_args.args[0]
            self.assertEqual(proxies.proxies, {})
