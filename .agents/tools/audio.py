"""WS06 y WS09. Contratos locales de audio, selección y puente."""
import array
import json
import re
import shlex
import shutil
import subprocess
import tempfile
from pathlib import Path

from desktop_source_layout import desktop_source_path
from roku.source_locator import current

from project_management_source_paths import HISTORICAL_APP

ROOT = Path(__file__).resolve().parents[2]
APP = ROOT / "xupertv-roku"
BRS = ROOT.parent / ".xpr/node_modules/.bin/brs"


def run(cwd, *args):
    return subprocess.check_output(args, cwd=cwd, timeout=40)


def check(condition, detail):
    if not condition:
        raise ValueError(detail)


def tracks(tmp, path):
    raw = run(tmp, "ffprobe", "-v", "error", "-show_streams", "-of", "json", path)
    streams = json.loads(raw)["streams"]
    check([s["codec_name"] for s in streams if s["codec_type"] == "video"] == ["h264"], path)
    return [s for s in streams if s["codec_type"] == "audio"]


def tone(tmp, path, index):
    pcm = run(tmp, "ffmpeg", "-v", "error", "-i", path, "-map", f"0:a:{index}",
              "-ss", "0.5", "-t", "1", "-ac", "1", "-ar", "16000", "-f", "s16le", "-")
    samples = array.array("h", pcm)
    check(len(samples) == 16000, len(samples))
    return sum(a <= 0 < b for a, b in zip(samples, samples[1:]))


def encoder_declarations(bridge):
    """Selecciona el bloque productivo exacto en el árbol activo o histórico."""
    companion = bridge.with_name("BridgeEncoderArguments.cs")
    if companion.is_file():
        source = companion.read_text(encoding="utf-8-sig")
        stop = source.rindex("\n    }")
    else:
        source = bridge.read_text(encoding="utf-8-sig")
        stop = source.index("private bool LaunchTranscode(")
    start = source.index("private static string BuildVideoEncoderArguments(")
    return source[start:stop]


def current_arguments(bridge, tmp):
    """Compila sólo el constructor puro y usa exclusivamente su salida local."""
    program = (
        "using System; using System.Collections.Generic; using System.IO; using System.Text;\n"
        "class Contract { public static void Main() { "
        'Console.WriteLine(BuildTranscodeArguments(".", "input.ts", '
        'new Dictionary<string, string>(), "libx264", 0, "-map 0:a?")); }\n'
        + encoder_declarations(bridge) + "\n}"
    )
    executable = shutil.which("dotnet")
    check(executable is not None, "Se requiere el SDK .NET 8.0.428 en PATH")
    sdk = Path(executable).resolve().parent
    check(run(tmp, executable, "--version").decode().strip() == "8.0.428", "Identidad del SDK")
    compiler = sdk / "sdk/8.0.428/Roslyn/bincore/csc.dll"
    refs = sorted((sdk / "packs/Microsoft.NETCore.App.Ref").glob("8.*/ref/net8.0"))
    check(len(refs) == 1, "Referencias net8.0 ambiguas o ausentes")
    with tempfile.TemporaryDirectory(dir=tmp) as folder:
        work = Path(folder)
        (work / "Contract.cs").write_text(program)
        (work / "Contract.runtimeconfig.json").write_text(json.dumps({
            "runtimeOptions": {"tfm": "net8.0", "framework": {
                "name": "Microsoft.NETCore.App", "version": "8.0.0",
            }},
        }))
        run(work, executable, compiler, "-nologo", "-langversion:5", "-out:Contract.dll",
            *("-r:" + str(dll) for dll in sorted(refs[0].glob("*.dll"))), "Contract.cs")
        command = shlex.split(run(work, executable, "Contract.dll").decode())
    check(command.count("-i") == 1, "Se requiere una entrada local")
    position = command.index("-i")
    check(command[position + 1:position + 2] == ["input.ts"], "Entrada inesperada")
    output = command[position + 2:]
    check(output[-1:] == ["./index.m3u8"], "Lista de salida inesperada")
    check(output.count("-hls_segment_filename") == 1, "Nombre de segmentos ambiguo")
    segment = output.index("-hls_segment_filename")
    check(output[segment + 1:segment + 2] == ["./seg_%05d.ts"], "Segmentos de salida inesperados")
    print("Actual BuildTranscodeArguments", shlex.join(output))
    return output


def arguments(original, tmp=None):
    path = APP / "installer/XuperTvBridge.cs"
    if not original:
        bridge = desktop_source_path(ROOT, "bridge")
        if tmp is not None:
            return current_arguments(bridge, tmp)
        with tempfile.TemporaryDirectory() as folder:
            return current_arguments(bridge, Path(folder))
    src = run(ROOT, "git", "show", "69f16dbf8b92c69e951904a8552827864980c98d:" +
              str(path.relative_to(ROOT)).replace("xupertv-roku", HISTORICAL_APP, 1)).decode()
    method = src.split("private bool LaunchTranscode(", 1)[1].split("ProcessStartInfo psi", 1)[0]
    encoder, = re.findall(r'vEncArgs = (".*libx264.*");', method)
    output, = re.findall(r'("-map .*") \+\s+("-f hls .*")', method)
    args = "".join(map(json.loads, output)).format("", "", "", json.loads(encoder),
                                                  "seg_%05d.ts", "index.m3u8", "-map 0:a?")
    print("69f16db LaunchTranscode", args)
    return shlex.split(args)


def bridge(tmp):
    previous = arguments(True, tmp)
    current = arguments(False, tmp)
    for languages in [("eng", "spa"), ("spa", "eng"), ("spa",), ()]:
        inputs = []
        for lang in languages:
            hz = 440 if lang == "eng" else 880
            inputs.extend(["-f", "lavfi", "-i", f"sine=f={hz}:r=48000:d=5"])
        mapping = []
        tags = []
        for i, lang in enumerate(languages):
            mapping.extend(["-map", f"{i + 1}:a"])
            tags.extend([f"-metadata:s:a:{i}", "language=" + lang])
        run(tmp, "ffmpeg", "-v", "error", "-y", "-f", "lavfi", "-i",
            "testsrc2=s=160x96:r=24:d=5", *inputs, "-map", "0:v", *mapping, *tags,
            "-c:v", "libx264", "-g", "48", "-c:a", "aac", "-f", "mpegts", "input.ts")
        source = tracks(tmp, "input.ts")
        check(tuple(s["tags"]["language"] for s in source) == languages, "Idiomas")
        check(len({s["id"] for s in source}) == len(languages), "PID")
        check(all(s["channels"] == 1 for s in source), "Entrada mono")
        frequencies = [tone(tmp, "input.ts", i) for i in range(len(languages))]
        for version, args, expected in [("69f16db", previous, languages[:1]),
                                        ("Actual", current, languages)]:
            with tempfile.TemporaryDirectory(dir=tmp) as directory:
                work = Path(directory)
                run(work, "ffmpeg", "-v", "error", "-protocol_whitelist", "file",
                    "-i", tmp / "input.ts", *args)
                playlist = (work / "index.m3u8").read_text()
                segments = [line for line in playlist.splitlines() if line and not line.startswith("#")]
                check("#EXT-X-ENDLIST" in playlist and "#EXT-X-PLAYLIST-TYPE:EVENT" in playlist, "HLS")
                check(segments == ["seg_00000.ts", "seg_00001.ts", "seg_00002.ts"], segments)
                check((work / segments[0]).stat().st_size > 2048, "Inicio del puente")
                for segment in segments + ["index.m3u8"]:
                    target = tracks(work, segment)
                    check(tuple(s["tags"]["language"] for s in target) == expected, (version, segment, expected))
                    check(all(s["codec_name"] == "aac" and s["channels"] == 2 for s in target), segment)
                observed = [tone(work, "index.m3u8", i) for i in range(len(expected))]
                check(all(abs(hz - frequencies[i]) <= 3 for i, hz in enumerate(observed)), observed)
                print("D-03", version, languages, frequencies, "Hz ->", len(segments),
                      "segmentos", expected, observed, "Hz")


def channel(tmp, fixed):
    path = APP / "components/5ac93.brs"
    player = current(APP, "components/5ac93.brs").read_text() if fixed else run(
        ROOT, "git", "show", "69f16dbf8b92c69e951904a8552827864980c98d:" + str(path.relative_to(ROOT)).replace("xupertv-roku", HISTORICAL_APP, 1)
    ).decode()
    functions = []
    for name in ("SafeStr", "Hardware_CodecSupported", "AudioTokenPenalty", "VodAudioPenalty",
                 "VodVariantScore", "AutoSelectSpanishAudio"):
        source = {"SafeStr": "source/d29a3.brs", "Hardware_CodecSupported": "source/19d6e.brs"}.get(name)
        code = current(APP, source).read_text() if source else player
        match, = re.findall(rf"^(?:function|sub) {name}\(.*?^end (?:function|sub)\b", code, re.M | re.S)
        functions.append(match)
    functions.append("""
function GetActiveAudioTrackId() as String
    return m.video.audioTrack
end function
function PcBridge_LoadHost() as String
    return m.bridge
end function
sub Main()
    m.bridge = ""
    hw = {hevc:false, avc:true}
    v = {height:1080, codec:"H.264/AVC", audioInfo:"spa"}
    print "@avc=" + VodVariantScore(v,hw,0).ToStr()
    v.height = 720
    print "@hd=" + VodVariantScore(v,hw,0).ToStr()
    v.height = 1080
    v.codec = "H.265/HEVC"
    print "@hevc=" + VodVariantScore(v,hw,0).ToStr()
    m.bridge = "fixture"
    print "@bridge=" + VodVariantScore(v,hw,0).ToStr()
    en = {Track:"1",Language:"eng",Name:"English"}
    es = {Track:"2",Language:"spa",Name:"Español"}
    m.video = {availableAudioTracks:[en,es],audioTrack:"1"}
    m.manualAudioSet = true
    AutoSelectSpanishAudio()
    print "@manual=" + m.video.audioTrack
    m.manualAudioSet = false
    m.autoAudioPicked = false
    AutoSelectSpanishAudio()
    print "@auto=" + m.video.audioTrack
    m.autoAudioPicked = false
    m.video.audioTrack = "1"
    m.video.availableAudioTracks = [en]
    AutoSelectSpanishAudio()
    m.video.availableAudioTracks = [en,es]
    AutoSelectSpanishAudio()
    print "@late=" + m.video.audioTrack
    m.autoAudioPicked = false
    m.video.audioTrack = "2"
    en.Name = "American English"
    AutoSelectSpanishAudio()
    print "@american=" + m.video.audioTrack
    m.autoAudioPicked = false
    en.Name = "English"
    fr = {Track:"3",Language:"fra",Name:"French"}
    m.video.audioTrack = "1"
    m.video.availableAudioTracks = [en,fr]
    AutoSelectSpanishAudio()
    m.video.availableAudioTracks = [en,fr,es]
    AutoSelectSpanishAudio()
    print "@later=" + m.video.audioTrack
    print "@latino=" + AudioTokenPenalty("Latino").ToStr()
    print "@es419=" + AudioTokenPenalty("es-419").ToStr()
end sub
""")
    (tmp / "test.brs").write_text("\n".join(functions))
    raw = run(tmp, BRS, "test.brs").decode()
    values = [line for line in raw.splitlines() if line.startswith("@")]
    print("Actual" if fixed else "69f16db", *values)
    expected = ["@avc=50", "@hd=200", "@hevc=20050", "@bridge=350", "@manual=1", "@auto=2"]
    expected += ["@late=2", "@american=2"] if fixed else ["@late=1", "@american=1"]
    expected += ["@later=2" if fixed else "@later=1", "@latino=0", "@es419=0"]
    check(values == expected, expected)


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as directory:
        tmp = Path(directory)
        for tool in ["ffmpeg", "ffprobe"]:
            print(run(tmp, tool, "-version").decode().splitlines()[0])
        print("brs", run(tmp, BRS, "--version").decode().strip())
        bridge(tmp)
        channel(tmp, False)
        channel(tmp, True)
