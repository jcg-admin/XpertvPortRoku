"""Emite y revoca un token de instalación, sólo para uso en memoria."""

import base64
from contextlib import contextmanager
import datetime as dt
import json
from pathlib import Path
import re
import subprocess
import tempfile
import time
import urllib.request

REPOSITORY = "jcg-admin/XpertvPortRoku"
REPOSITORY_ID = 1493210976
PERMISSIONS = {"contents": "write", "workflows": "write"}
API = "https://api.github.com"
MAX_RESPONSE = 256 * 1024


class TokenError(RuntimeError):
    """Indica una falla redactada del intermediario."""


class RejectRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        raise TokenError("GitHub API redirect rejected")


def request(method, path, bearer, payload=None):
    if not (method == "DELETE" and path == "/installation/token"
            or method == "POST" and re.fullmatch(r"/app/installations/[1-9][0-9]*/access_tokens", path)):
        raise TokenError("Unapproved GitHub API endpoint")
    if method == "POST" and payload != {"repository_ids": [REPOSITORY_ID], "permissions": PERMISSIONS}:
        raise TokenError("Unapproved GitHub App issuance scope")
    headers = {"Authorization": f"Bearer {bearer}", "Accept": "application/vnd.github+json",
               "Content-Type": "application/json", "X-GitHub-Api-Version": "2022-11-28"}
    data = None if payload is None else json.dumps(payload).encode()
    opener = urllib.request.build_opener(urllib.request.ProxyHandler({}), RejectRedirect())
    try:
        with opener.open(urllib.request.Request(API + path, data, headers, method=method),
                         timeout=15) as response:
            if method == "DELETE" and response.status == 204:
                return None
            if method == "POST" and response.status == 201:
                raw = response.read(MAX_RESPONSE + 1)
                if len(raw) <= MAX_RESPONSE:
                    return json.loads(raw)
    except (OSError, ValueError):
        raise TokenError("GitHub installation token request failed") from None
    raise TokenError("Unrecognized GitHub installation token response")


def encode(raw):
    return base64.urlsafe_b64encode(raw).rstrip(b"=")


def app_jwt(client_id, private_key):
    if (type(client_id) is not str or not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9.]{0,63}", client_id)
            or type(private_key) is not bytes or not 0 < len(private_key) <= 16384
            or not private_key.startswith((b"-----BEGIN RSA PRIVATE KEY-----",
                                           b"-----BEGIN PRIVATE KEY-----"))):
        raise TokenError("Invalid GitHub App signing input")
    now = int(time.time())
    claims = {"iat": now - 60, "exp": now + 240, "iss": client_id}
    signing_input = encode(b'{"alg":"RS256","typ":"JWT"}') + b"." + encode(json.dumps(claims).encode())
    try:
        with tempfile.TemporaryDirectory(prefix="xpr-app-sign-") as work:
            # El archivo sólo contiene encabezado y claims públicos; la llave viaja por stdin.
            message = Path(work, "claims")
            message.write_bytes(signing_input)
            signed = subprocess.run(["/usr/bin/openssl", "dgst", "-sha256", "-sign",
                                     "/dev/stdin", str(message)], input=private_key,
                                    stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, check=True,
                                    env={"PATH": "/usr/bin:/bin", "LANG": "C"}, timeout=10).stdout
    except (OSError, subprocess.SubprocessError):
        raise TokenError("GitHub App JWT signing failed") from None
    return (signing_input + b"." + encode(signed)).decode("ascii")


def verify_scope(record, repository_id, issued):
    allowed = dict(PERMISSIONS, metadata="read")
    repos = record.get("repositories")
    if (record.get("permissions") not in (PERMISSIONS, allowed)
            or type(repos) is not list or len(repos) != 1 or type(repos[0]) is not dict
            or type(repos[0].get("id")) is not int or repos[0]["id"] != repository_id
            or repos[0].get("full_name") != REPOSITORY):
        raise TokenError("GitHub installation token scope rejected")
    try:
        expires = dt.datetime.fromisoformat(record["expires_at"].replace("Z", "+00:00"))
        if not dt.datetime.now(dt.timezone.utc) < expires <= issued + dt.timedelta(seconds=3660):
            raise ValueError
    except (KeyError, TypeError, AttributeError, ValueError):
        raise TokenError("GitHub installation token expiration rejected") from None


@contextmanager
def installation_token(client_id, installation_id, repository_id, private_key):
    """Entrega el token al publicador confiable en el mismo proceso y lo revoca al salir.

    El publicador valida primero su contexto y autorización; elimina del
    entorno la llave PEM protegida antes de llamar este administrador.
    No debe exportar, imprimir, devolver ni persistir el token. El bloque
    comprende sólo operaciones previamente verificadas de duración acotada.
    No otorga autoridad para publicar ni modifica referencias por sí mismo.
    """
    if any(type(value) is not int or not 0 < value < 2**63
           for value in (installation_id, repository_id)):
        raise TokenError("Invalid GitHub App installation or repository identity")
    if repository_id != REPOSITORY_ID:
        raise TokenError("Unapproved GitHub repository identity")
    issued = dt.datetime.now(dt.timezone.utc)
    jwt = app_jwt(client_id, private_key)
    del private_key
    record = request("POST", f"/app/installations/{installation_id}/access_tokens", jwt,
                     {"repository_ids": [repository_id], "permissions": PERMISSIONS})
    del jwt
    token = record.get("token") if type(record) is dict else None
    if type(token) is not str or not re.fullmatch(r"[A-Za-z0-9_.-]{8,2048}", token):
        raise TokenError("GitHub installation token response lacked a usable token")
    try:
        verify_scope(record, repository_id, issued)
        yield token
    finally:
        request("DELETE", "/installation/token", token)
