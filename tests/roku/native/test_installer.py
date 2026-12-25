import io
import unittest
from email.message import Message
from unittest.mock import patch
from urllib.error import HTTPError, URLError

import installer as module
HOST = "192.168.10.20"
DATA = b"PK\x03\x04fixture"
SECRET = "mock-only-secret"
CHALLENGE = 'Digest realm="mock", nonce="test-nonce", qop="auth", algorithm=MD5'


class Reply(io.BytesIO):
    status = 200


class TestInstaller(unittest.TestCase):
    def error(self, status, challenge=None):
        headers = Message()
        if challenge:
            headers["WWW-Authenticate"] = challenge
        return HTTPError("http://mock.invalid", status, "mock", headers, io.BytesIO())

    def perform(self, response, challenge=CHALLENGE):
        with patch.object(module.urllib.request, "build_opener") as build:
            client = build.return_value
            client.open.side_effect = [self.error(401, challenge), response]
            outcome = module.install(HOST, DATA, SECRET, replace=True)
            return outcome, [x.args[0] for x in client.open.call_args_list]

    def test_success_and_fields(self):
        result, reqs = self.perform(Reply(b'<font color="red">Install Success.</font>'))
        self.assertEqual(result, "installed")
        self.assertEqual([r.get_method() for r in reqs], ["GET", "POST"])
        self.assertNotIn("Authorization", reqs[0].headers)
        token = reqs[1].get_header("Authorization")
        self.assertTrue(token.startswith("Digest "))
        self.assertNotIn(SECRET, token)
        self.assertTrue(all(r.full_url == f"http://{HOST}/plugin_install" for r in reqs))
        self.assertIn(b'name="mysubmit"\r\n\r\nInstall\r\n', reqs[1].data)
        self.assertIn(b'name="archive"; filename="app.zip"', reqs[1].data)
        self.assertIn(DATA, reqs[1].data)

    def test_unknown_or_conflicting_body(self):
        for body in (b"200 Success", b'<font color="red">Application Received.</font>', b'<font color="red">Install Success.</font><font color="red">Error parsing manifest</font>'):
            with self.subTest(body=body):
                outcome, reqs = self.perform(Reply(body))
                self.assertEqual(outcome, "review")
                self.assertEqual(len(reqs), 2)

    def test_post_failure_has_no_replay(self):
        for failure, outcome in ((self.error(401, CHALLENGE), "authentication_failed"), (self.error(307), "review"), (self.error(503), "review"), (URLError("timeout"), "review")):
            with self.subTest(failure=failure):
                ver, reqs = self.perform(failure)
                self.assertEqual(ver, outcome)
                self.assertEqual([r.get_method() for r in reqs], ["GET", "POST"])

    def test_invalid_challenge_no_post(self):
        for value in ('Basic realm="mock"', 'Digest realm="mock"', 'Digest realm="mock", nonce="test", qop="auth-int"'):
            outcome, reqs = self.perform(None, value)
            self.assertEqual(outcome, "unsupported_auth")
            self.assertEqual(len(reqs), 1)

    def test_no_permission_and_bad_host_no_traffic(self):
        with patch.object(module.urllib.request, "build_opener") as build:
            self.assertEqual(module.install(HOST, DATA, SECRET, replace=False), "replacement_not_authorized")
            for host in ("1.1.1.1", "127.0.0.1", "192.168.1.2:80", "192.168.1.2/path", "roku.local"):
                self.assertEqual(module.install(host, DATA, SECRET, replace=True), "invalid_input")
            build.assert_not_called()

    def test_redirect_handler(self):
        redirect = module._NoRedirect()
        self.assertIsNone(redirect.redirect_request(None,None,307,None,None,"http://bad.invalid"))


if __name__ == "__main__":
    unittest.main(verbosity=2)
