"""Integra callbacks y menús del reproductor en brs con nodos sintéticos."""
from hashlib import sha256
import json
from pathlib import Path
import re
import tempfile

import os, sys
sys.path.insert(0, os.environ["XPR_RESEARCH"])
from audio import APP, BRS, check, run

NAMES = """StopTsProxy OnTsProxyReady OnTsProxyTracks OnTsProxyError
VodVariantAudioTokens AudioTokenPenalty AutoSelectSpanishAudio
GetActiveAudioTrackId GetAudioChoices SingleLangName LangName
VodQualityShort VodQualityOptionLabel GetQualityChoices VodTrackHeight
VodTrackNumber ApplyAudioChoice LaunchVodStream VodAudioPenalty""".split()

PROGRAM = """
function MockEvent(id, gen, data)
    node = {id:id, generation:gen, proxyUrl:"local", selectedAudioIdx:1,
        isSameNode:function(other)
            return m.id = other.id
        end function
        UnobserveField:sub(name)
        end sub
    }
    return {node:node, data:data,
        GetRoSGNode:function()
            return m.node
        end function
        GetData:function()
            return m.data
        end function
    }
end function
sub PlayUrl(url, headers, live, fmt)
    m.played = url
end sub
sub StopVodDurTask()
end sub
sub StartTsAudioProxy(url, headers, audio, target)
    m.played = "proxy"
end sub
function HasField(key)
    return key = "audioTrack"
end function
function CurPos()
    return 42
end function
sub FlashAV(label)
end sub
sub PlayVodUrlAt(idx)
    m.played = idx
end sub
sub Main()
    m.vodGen = 7
    m.played = "-"
    m.tsActiveAudioIdx = 0
    current = MockEvent(2,7,true)
    m.tsProxyTask = current.node
    for each evt in [MockEvent(1,7,true),MockEvent(2,6,true)]
        OnTsProxyReady(evt)
        evt.data = "[]"
        OnTsProxyTracks(evt)
        OnTsProxyError(evt)
        print "@" + FormatJson([m.played,m.tsActiveAudioIdx,m.tsAudioTracks = invalid])
    end for
    OnTsProxyReady(current)
    current.data = FormatJson([{lang:"eng"},{lang:"spa"}])
    current.node.detectedTracksJson = current.data
    OnTsProxyTracks(current)
    print "@" + FormatJson([m.played,m.tsActiveAudioIdx,m.tsAudioTracks.Count()])
    m.vodDirectUrl = "direct"
    current.data = "timeout"
    OnTsProxyError(current)
    current.data = true
    OnTsProxyReady(current)
    print "@" + FormatJson([m.played,current.node.stopReq,current.node.control,m.tsProxyTask = invalid])
    m.osdMode = "vod"
    m.vodVariants = [{audioInfo:"eng|es-mx",mediaCode:"a",height:360}]
    m.vodVariantIdx = 0
    m.vodUrlIdx = 3
    m.vodDuration = 100
    m.video = {hasField:HasField,audioTrack:"a",availableAudioTracks:[]}
    LaunchVodStream("https://example.invalid/file",invalid,"ts")
    print "@" + FormatJson([m.tsSelectable,GetAudioChoices()[0].kind])
    LaunchVodStream("http://example.invalid/file",invalid,"ts")
    choices = GetAudioChoices()
    print "@" + FormatJson([m.played,choices.Count(),choices[1].kind])
    ApplyAudioChoice(choices[1])
    print "@" + FormatJson([m.manualAudioSet,m.vodTargetAudioIdx,m.pendingVodSeek,m.played])
    m.video.availableAudioTracks = [{Id:"a",Language:"eng"},{Id:"b",Language:"und"}]
    AutoSelectSpanishAudio()
    print "@" + FormatJson([m.video.audioTrack])
    m.manualAudioSet = false
    AutoSelectSpanishAudio()
    print "@" + FormatJson([m.video.audioTrack,GetAudioChoices()[1].trackId])
    m.vodVariants.Push({audioInfo:"spa",mediaCode:"b",height:1080})
    items = GetQualityChoices()
    print "@" + FormatJson([VodTrackHeight({},{},"360p"),items[0].height,items[1].active])
end sub
"""
EXPECTED = [["-", 0, True], ["-", 0, True], ["local", 1, 2],
            ["direct", True, "STOP", True], [False, "none"], ["proxy", 2, "tsidx"],
            [True, 1, 42, 3], ["a"], ["b", "b"], [360, 1080, True]]


def main():
    player = (APP / "components/5ac93.brs").read_text()
    print("5ac93.brs SHA-256", sha256(player.encode()).hexdigest())
    code = []
    for name in ["SafeStr", *NAMES]:
        src = (APP / "source/d29a3.brs").read_text() if name == "SafeStr" else player
        method, = re.findall(rf"^(?:function|sub) {name}\(.*?^end (?:function|sub)\b",
                             src, re.M | re.S)
        code.append(method)
    with tempfile.TemporaryDirectory() as tmp:
        Path(tmp, "player.brs").write_text("\n".join(code) + PROGRAM)
        lines = run(tmp, BRS, "player.brs").decode().splitlines()
    actual = [json.loads(line[1:]) for line in lines if line.startswith("@")]
    for index, row in enumerate(actual, 1):
        print(index, row)
    check(actual == EXPECTED, actual)


if __name__ == "__main__":
    main()
