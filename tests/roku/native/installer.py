"""Cliente LAN para el instalador de desarrollo; no borra ni reintenta."""
import http.client
import ipaddress
import math
import re
import secrets
import urllib.error
import urllib.request
from html.parser import HTMLParser

_LAN = tuple(ipaddress.IPv4Network(n) for n in ("10.0.0.0/8", "172.16.0.0/12", "192.168.0.0/16"))
_SUCCESS = frozenset({"install success", "installation successful", "application installed successfully"})
_MAX_REPLY = 128 * 1024
_MAX_PACKAGE = 32 * 1024 * 1024


class _NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        return None


class _Results(HTMLParser):
    """Lee exclusivamente los campos de estado de la página Roku."""
    def __init__(self):
        super().__init__()
        self.active = None
        self.values = []

    def handle_starttag(self, tag, attrs):
        if tag == "font" and (dict(attrs).get("color") or "").casefold() == "red":
            self.active = []

    def handle_data(self, data):
        if self.active is not None:
            self.active.append(data)

    def handle_endtag(self, tag):
        if tag == "font" and self.active is not None:
            self.values.append(" ".join("".join(self.active).split()).casefold().rstrip("."))
            self.active = None


def _installed(document):
    parser = _Results()
    parser.feed(document.decode("utf-8", errors="replace"))
    parser.close()
    return any(value in _SUCCESS for value in parser.values) and not any(
        re.search(r"\b(fail(?:ed|ure)?|error|not|invalid|unsuccessful)\b", value)
        for value in parser.values
    )


def install(host: str, package_bytes: bytes, password: str, *, replace: bool, timeout: float = 15) -> str:
    """Devuelve sólo un código fijo. El llamador valida dispositivo/ZIP y permiso."""
    try:
        addr = ipaddress.IPv4Address(host) if isinstance(host, str) else None
        if not (
            addr is not None and any(addr in n for n in _LAN)
            and isinstance(package_bytes, bytes) and package_bytes.startswith(b"PK\x03\x04")
            and len(package_bytes) <= _MAX_PACKAGE
            and isinstance(password, str) and password and not any(ord(c) < 32 or ord(c) == 127 for c in password)
            and isinstance(timeout, (int, float)) and math.isfinite(timeout) and 0 < timeout <= 60
        ):
            return "invalid_input"
    except (ValueError, TypeError, OverflowError):
        return "invalid_input"
    if replace is not True:
        # Install puede reemplazar; el protocolo no garantiza un slot vacío.
        return "replacement_not_authorized"
    url = f"http://{addr}/plugin_install"
    client = urllib.request.build_opener(urllib.request.ProxyHandler({}), _NoRedirect())
    try:
        with client.open(urllib.request.Request(url, method="GET"), timeout=timeout):
            return "unexpected_challenge"
    except urllib.error.HTTPError as error:
        with error:
            if error.code != 401:
                return "unavailable"
            challenges = error.headers.get_all("WWW-Authenticate", [])
    except (OSError, http.client.HTTPException, ValueError):
        return "unavailable"
    digest_headers = [h[7:] for h in challenges if h[:7].casefold() == "digest "]
    if len(digest_headers) != 1:
        return "unsupported_auth"
    try:
        challenge = urllib.request.parse_keqv_list(urllib.request.parse_http_list(digest_headers[0]))
        for key in ("realm", "nonce", "opaque", "algorithm"):
            if key in challenge and any(ord(c) < 32 or ord(c) > 126 or c in ('"', "\\") for c in challenge[key]):
                return "unsupported_auth"
        if not challenge.get("realm") or not challenge.get("nonce"):
            return "unsupported_auth"
        manager = urllib.request.HTTPPasswordMgr()
        manager.add_password(challenge["realm"], url, "rokudev", password)
        # Delega Digest a urllib, pero no registra su handler de reintento.
        auth = urllib.request.HTTPDigestAuthHandler(manager)
        boundary = secrets.token_hex(24)
        while boundary.encode("ascii") in package_bytes:
            boundary = secrets.token_hex(24)
        body = (
            f'--{boundary}\r\nContent-Disposition: form-data; name="mysubmit"\r\n\r\nInstall\r\n'
            f'--{boundary}\r\nContent-Disposition: form-data; name="archive"; filename="app.zip"\r\n'
            'Content-Type: application/zip\r\n\r\n'
        ).encode("ascii") + package_bytes + f"\r\n--{boundary}--\r\n".encode("ascii")
        request = urllib.request.Request(
            url, data=body, method="POST",
            headers={"Content-Type": f"multipart/form-data; boundary={boundary}", "Connection": "close"},
        )
        authorization = auth.get_authorization(request, challenge)
        if not authorization:
            return "unsupported_auth"
        request.add_unredirected_header("Authorization", "Digest " + authorization)
    except (OSError, ValueError, KeyError, TypeError, UnicodeError):
        return "unsupported_auth"
    try:
        # Tras emitir este POST toda respuesta adversa es terminal; nunca se reenvía.
        with client.open(request, timeout=timeout) as reply:
            if reply.status != 200:
                return "review"
            document = reply.read(_MAX_REPLY + 1)
            if len(document) > _MAX_REPLY:
                return "review"
            return "installed" if _installed(document) else "review"
    except urllib.error.HTTPError as error:
        with error:
            return "authentication_failed" if error.code in (401, 403) else "review"
    except (OSError, http.client.HTTPException, ValueError, AssertionError):
        return "review"
