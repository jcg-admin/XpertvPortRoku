"""Prueba del menú BrightScript con grupos de audio HLS sintéticos."""
import json
from pathlib import Path

from roku.source_locator import current, revision_bytes
import re
import tempfile

from audio import APP, BRS, ROOT, check, run
from groups import test

BASE = "5650277f8bdb12a88536b7eaa0b4b86912c12211"
PLAYER = APP / "components/5ac93.brs"
NAMES = """SingleLangName LangName AudioTokenPenalty AutoSelectSpanishAudio
OnAvailableAudioTracks GetActiveAudioTrackId GetAudioChoices VodVariantLabel
ApplyAudioChoice ApplySubItemChoice GetSubListForMode QuickCycleRow""".split()

PROGRAM = """
function VideoHasField(key as String) as Boolean
    return key = "audioTrack"
end function
sub FlashAV(label as String)
    m.lastLabel = label
end sub
sub RenderPlayerMenu()
    m.renders = m.renders + 1
end sub
sub SwitchVodVariantByIndex(index as Integer)
    m.chosen = index
end sub
sub Main()
    m.menuOpen = true
    m.renders = 0
    m.osdMode = "vod"
    m.vodVariants = []
    tr = FIXTURE
    m.video = {content:{}, availableAudioTracks:tr, audioTrack:"T3", HasField:VideoHasField}
    OnAvailableAudioTracks({})
    print "@auto=" + m.video.audioTrack
    items = GetAudioChoices()
    print "@size=" + items.Count().ToStr()
    for each item in items
        print "@name=" + item.trackId + "/" + item.label
    end for
    for i = 1 to 6
        QuickCycleRow("audio", 1)
        print "@cycle=" + m.video.audioTrack
    end for
    QuickCycleRow("audio", -1)
    m.autoAudioPicked = false
    OnAvailableAudioTracks({})
    print "@manual=" + m.video.audioTrack
    m.video.audioTrack = "gone"
    opts = GetAudioChoices()
    if opts[0].active and not opts[5].active then print "@unknown=first"
    m.video.availableAudioTracks = [tr[0], {}, tr[4]]
    m.video.audioTrack = "T1"
    QuickCycleRow("audio", 1)
    print "@missing=" + m.video.audioTrack
    m.video.availableAudioTracks = [tr[0], tr[0], tr[5]]
    m.video.audioTrack = "T1"
    QuickCycleRow("audio", 1)
    print "@duplicate=" + m.video.audioTrack
    m.video.availableAudioTracks = [tr[2]]
    m.vodVariants = [{mediaCode:"a",audioInfo:"eng"}, {mediaCode:"a",audioInfo:"eng"}, {mediaCode:"b",audioInfo:"fra"}]
    m.vodVariantIdx = 0
    QuickCycleRow("audio", 1)
    print "@variant=" + m.chosen.ToStr()
    m.vodVariants = []
    m.video.availableAudioTracks = []
    opts = GetAudioChoices()
    print "@none=" + opts[0].kind
    m.video.availableAudioTracks = tr
    m.video.audioTrack = "T3"
    m.video.content = invalid
    m.manualAudioSet = false
    m.autoAudioPicked = false
    m.renders = 0
    OnAvailableAudioTracks({})
    print "@stopped=" + m.video.audioTrack + "/" + m.renders.ToStr()
    m.video.content = {}
    m.video.audioTrack = "T3"
    m.autoAudioPicked = false
    m.video.availableAudioTracks = [tr[2], tr[4]]
    OnAvailableAudioTracks({data:tr})
    print "@stale=" + m.video.audioTrack
    m.video.availableAudioTracks = [tr[2], tr[4], tr[1]]
    OnAvailableAudioTracks({})
    print "@late=" + m.video.audioTrack
end sub
"""


def evaluate(tmp, source, fixture, revision):
    methods = []
    for name in ["SafeStr", *NAMES]:
        text = current(APP, "source/d29a3.brs").read_text() if name == "SafeStr" else source
        piece, = re.findall(rf"^(?:function|sub) {name}\(.*?^end (?:function|sub)\b", text, re.M | re.S)
        methods.append(piece)
    (tmp / "selector.brs").write_text("\n".join(methods) + PROGRAM.replace("FIXTURE", json.dumps(fixture)))
    lines = run(tmp, BRS, "selector.brs").decode().splitlines()
    out = {}
    for line in lines:
        if line.startswith("@"):
            tag, value = line[1:].split("=", 1)
            out.setdefault(tag, []).append(value)
    print(revision, out)
    expected = dict(unknown=["first"], auto=["T1"], size=["6"], cycle=["T2", "T3", "T4", "T5", "T6", "T1"],
                    manual=["T6"], missing=["T5"], duplicate=["T6"], variant=["2"], none=["none"],
                    stopped=["T3/0"], stale=["T3"], late=["T2"])
    check(len(out["name"]) == 6 and out["name"][4:] == ["T5/Français", "T6/Português"], out)
    bad = [key for key, value in expected.items() if out.get(key) != value]
    print("Diferencias", bad)
    return bad


def main(tmp):
    test(tmp)
    master = (tmp / "6/master.m3u8").read_text()
    fixture = []
    for line in master.splitlines():
        if not line.startswith("#EXT-X-MEDIA:"):
            continue
        lang = line.split('LANGUAGE="')[1].split('"')[0]
        field = "TrackName" if len(fixture) == 5 else "Track"
        fixture.append({field: "T" + str(len(fixture) + 1), "Language": lang})
    check(len(fixture) == 6, fixture)
    print("brs", run(tmp, BRS, "--version").decode().strip())
    before = revision_bytes(ROOT, BASE, "components/5ac93.brs").decode()
    old = evaluate(tmp, before, fixture, BASE)
    new = evaluate(tmp, current(APP, "components/5ac93.brs").read_text(), fixture, "actual")
    check(old == ["missing", "duplicate", "stopped"] and not new, (old, new))


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as tmp:
        main(Path(tmp))
