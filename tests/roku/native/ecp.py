"""Cliente ECP LAN limitado a un equipo de prueba y a rutas oficiales previstas."""
import http.client
import ipaddress
import re
import socket
from xml.etree import ElementTree as ET

from provenance import NativeError

KEYS = frozenset(("Home", "Back", "Up", "Down", "Left", "Right", "Select",
                  "Play", "Rev", "Fwd", "InstantReplay", "Info"))
STATES = {"play": "playing", "playing": "playing", "pause": "paused",
          "paused": "paused", "buffering": "buffering", "none": "idle",
          "stop": "stopped", "stopped": "stopped", "finished": "finished",
          "error": "error", "close": "closed", "closed": "closed"}
VIDEO = {"avc", "h264", "h.264", "mpeg4_10", "avc1", "mpeg4_15",
         "hevc", "h265", "h.265", "hvc1", "hev1", "av1", "av01",
         "vp8", "vp9", "mpeg2", "mpeg2_video", "mpeg1", "mpeg4_2"}
AUDIO = {"aac", "ac3", "ac-3", "ec3", "ec-3", "eac3", "opus", "vorbis", "mp3", "flac", "pcm", "none"}
CONTAINER = {"hls", "dash", "ts", "mpegts", "mp4", "mov", "mkv", "webm", "fmp4", "mp3", "aac"}


def local_target(text):
    """No descubre equipos ni admite URL, DNS o direcciones públicas."""
    try:
        addr = ipaddress.IPv4Address(text)
    except ValueError:
        raise NativeError("expected_private_ipv4") from None
    ranges = ("10.0.0.0/8", "172.16.0.0/12", "192.168.0.0/16")
    if not any(addr in ipaddress.IPv4Network(block) for block in ranges):
        raise NativeError("expected_private_ipv4")
    return str(addr)


def local_port(host, port):
    try:
        with socket.create_connection((host, port), timeout=1.5):
            return True
    except OSError:
        return False


def parse_xml(raw):
    if b"<!DOCTYPE" in raw.upper() or b"<!ENTITY" in raw.upper():
        raise NativeError("unsafe_ecp_xml")
    try:
        return ET.fromstring(raw)
    except ET.ParseError:
        raise NativeError("invalid_ecp_xml") from None


def known(text, choices):
    value = (text or "").lower().strip()
    return value if value in choices else None


def milliseconds(text):
    text = (text or "").strip()
    match = re.fullmatch(r"(\d{1,12})(?:\s*(ms|s))?", text)
    if match:
        return int(match[1]) * (1000 if match[2] == "s" else 1)
    return None


def media_fields(xml):
    node = xml if xml.tag == "player" else xml.find("player")
    if node is None:
        raise NativeError("missing_player_node")
    fmt = node.find("format")
    attrs = fmt.attrib if fmt is not None else {}
    raw_error = node.findtext("error-code") or node.get("error-code") or ""
    error = int(raw_error) if re.fullmatch(r"-?\d{1,9}", raw_error) else None
    return {"state": STATES.get(node.get("state", "").lower(), "unknown"),
            "position_ms": milliseconds(node.findtext("position")),
            "duration_ms": milliseconds(node.findtext("duration")),
            "video": known(attrs.get("video"), VIDEO), "audio": known(attrs.get("audio"), AUDIO),
            "container": known(attrs.get("container"), CONTAINER), "error_code": error}


class Ecp:
    def __init__(self, host):
        self.host = local_target(host)

    def _call(self, method, path):
        conn = http.client.HTTPConnection(self.host, 8060, timeout=2)
        try:
            conn.request(method, path, body=b"" if method == "POST" else None)
            res = conn.getresponse()
            if not 200 <= res.status <= 299:
                raise NativeError(f"ecp_http_{res.status}")
            raw = res.read(262145)
            if len(raw) > 262144:
                raise NativeError("ecp_body_limit")
            return raw
        except (OSError, http.client.HTTPException):
            raise NativeError("ecp_transport_unavailable") from None
        finally:
            conn.close()

    def active(self):
        root = parse_xml(self._call("GET", "/query/active-app"))
        app = root.find("app")
        if root.tag != "active-app" or app is None or not app.get("id"):
            raise NativeError("unexpected_active_app_response")
        if app.get("id") != "dev":
            return {"development_slot": False, "version": None}
        version = app.get("version") or ""
        return {"development_slot": True,
                "version": version if re.fullmatch(r"\d{1,5}\.\d{1,5}\.\d{1,8}", version) else None}

    def has_development_slot(self):
        root = parse_xml(self._call("GET", "/query/apps"))
        if root.tag != "apps":
            raise NativeError("unexpected_apps_response")
        return any(app.get("id") == "dev" for app in root.findall("app"))

    def media(self):
        return media_fields(parse_xml(self._call("GET", "/query/media-player")))

    def launch(self):
        self._call("POST", "/launch/dev")

    def press(self, key):
        if key not in KEYS:
            raise NativeError("unapproved_key")
        self._call("POST", "/keypress/" + key)
