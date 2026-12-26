"""Prepara sólo en staging las marcas causales del LAB original; no empaqueta."""
import argparse
from hashlib import sha256
from io import BytesIO
import json
from pathlib import Path
import re
from zipfile import ZipFile

import sys
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from provenance import identify


def insert_marker(source, routine, anchor, marker):
    """Inserta después de guardas y antes del cambio de control pertinente."""
    pattern = rb"(?ms)^sub " + routine.encode() + rb"\([^\r\n]*\r?\n.*?^end sub"
    match, = re.finditer(pattern, source)
    before = match[0]
    anchor = anchor.encode()
    if before.count(anchor) != 1:
        raise ValueError("Unexpected LAB marker anchor: " + routine)
    after = before.replace(anchor, marker.encode() + b"\n" + anchor)
    return source[:match.start()] + after + source[match.end():]


PLAYER = (
    ("OnChannelCodeSet", '    m.video.control = "stop"', '    XprCause("stop_channel_change", m.liveGen, m.xprAttempt)'),
    ("OnControlChanged", '        m.video.control = "stop"', '        XprCause("stop_player_control", m.liveGen, m.xprAttempt)'),
    ("PlayUrl", '        m.video.control = "stop"', '        if isLive then XprCause("stop_terminal_reset", m.liveGen, m.xprAttempt)'),
    ("OnProxyReady", '    PlayUrl(url, m.streamHeaders)', '    XprCause("play_proxy_ready", m.liveGen, m.xprAttempt + 1)'),
    ("OnProxyError", '        PlayUrl(m.lastDirectUrl, m.streamHeaders)', '        XprCause("play_proxy_error_direct", m.liveGen, m.xprAttempt + 1)'),
    ("OnVideoState", '            PlayUrl(nextLiveUrl, nextLiveHeaders)', '            XprCause("play_video_alternate", m.liveGen, m.xprAttempt + 1)'),
)
HOME = (
    ("RecoveryWatch", '    t.control = "start"', '    XprCause("arm_" + kind, m.recoveryGeneration, 0)'),
    ("OnRecoveryWatch", '    RecoveryQueue("timeout_" + SafeStr(t.kind))', '    XprCause("fire_" + SafeStr(t.kind), m.recoveryGeneration, 0)'),
    ("RecoveryQueue", '    m.recoveryState = "RECOVERING"', '    XprCause("queue_" + reason, m.recoveryGeneration, 0)'),
    ("OnRecoveryTransition", '        PlayLiveItem(current, true)', '        XprCause("retry_channel", m.recoveryGeneration + 1, 0)'),
    ("OnRecoveryTransition", '            PlayLiveItem(idx, true)', '            XprCause("advance_channel", m.recoveryGeneration + 1, 0)'),
    ("OnRecoveryTransition", '    m.player.control = "stop"', '    XprCause("stop_recovery_exhausted", m.recoveryGeneration, 0)'),
    ("ClosePlayer", '    m.player.control = "stop"', '    XprCause("stop_close_view", m.recoveryGeneration, 0)'),
)


def stage_profile(archive, dest):
    """Rechaza cualquier identidad distinta del LAB autorizado 2.0.154."""
    identity, raw = identify(archive, "2.0.154")
    hook = Path(__file__).with_name("marks.brs").read_bytes()
    profiles = {"components/5ac93.brs": PLAYER, "components/17c82.brs": HOME}
    with ZipFile(BytesIO(raw)) as book:
        staged = {}
        for name in book.namelist():
            data = book.read(name)
            if name in profiles:
                for routine, anchor, marker in profiles[name]:
                    data = insert_marker(data, routine, anchor, marker)
                data += b"\n" + hook
            staged[name] = data
        dest.mkdir()
        for name, data in staged.items():
            path = dest / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(data)
        return {"input": identity, "staged_changes": {
            name: {"before": sha256(book.read(name)).hexdigest(), "after": sha256(staged[name]).hexdigest()}
            for name in profiles
        }, "installed": False, "packaged": False}


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("archive", type=Path)
    cli.add_argument("stage", type=Path)
    args = cli.parse_args()
    print(json.dumps(stage_profile(args.archive, args.stage), indent=2))
