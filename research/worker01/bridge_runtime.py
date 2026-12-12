"""Arnés pendiente: ejecuta el callback real con efectos SceneGraph simulados."""
import os
import subprocess
import tempfile
from pathlib import Path
from test_contracts import PLAYER, routine

MOCK = '''
function SafeStr(value)
    if value = invalid then return ""
    return value
end function
sub ClosePlayerMenu()
end sub
sub SetVodPlaybackState(value)
    m.vodPlaybackState = value
end sub
sub StopTsProxy()
end sub
sub StopVodDurTask()
end sub
sub ResetSubContent()
end sub
sub StopPcBridge()
    m.stops = m.stops + 1
    m.sentSid = m.bridgeSid
    m.sentHost = m.bridgeSessionHost
end sub
function StopData()
    return "stop"
end function
sub Main()
    for each sid in ["", "known"]
        m.vodGen = 1
        m.liveGen = 1
        m.video = {}
        m.bridgeTask = {}
        m.bridgeUsed = true
        m.bridgeSid = sid
        m.bridgeSessionHost = "producer-A"
        m.stops = 0
        m.sentSid = ""
        m.sentHost = ""
        OnControlChanged({GetData:StopData})
        print "@" + FormatJson([m.stops,m.sentSid,m.sentHost,m.bridgeTask = invalid])
    end for
end sub
'''


def main():
    import json
    brs = os.environ.get('BRS', str(PLAYER.parents[3] / '.xpr/node_modules/.bin/brs'))
    with tempfile.TemporaryDirectory() as tmp:
        path = Path(tmp) / 'probe.brs'
        path.write_text(routine(PLAYER, 'OnControlChanged') + '\n' + MOCK)
        result = subprocess.check_output([brs, str(path)], text=True, timeout=20)
    actual = [json.loads(line[1:]) for line in result.splitlines() if line.startswith('@')]
    assert actual == [[0, '', '', True], [1, 'known', 'producer-A', True]], actual
    print(result)


if __name__ == '__main__':
    main()
