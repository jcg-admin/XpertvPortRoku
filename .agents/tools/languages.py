"""WS19. Compila y prueba el sondeo con material local y sin ejecutar los EXE."""
import os
import shlex
import shutil
import subprocess
import tempfile
from pathlib import Path

from audio import APP, arguments, check, run, tone, tracks

HARNESS = r"""
using System;
using System.Collections.Generic;
using System.Text;
using System.Text.RegularExpressions;
using System.Diagnostics;
using System.Threading;
class Contract {
    string ffmpegPath;
    bool CanStart(long owner, Stopwatch clock) { return owner == 1 && clock.ElapsedMilliseconds < 15500; }
    // TRACKS
    public static void Main(string[] args) {
        var bridge = new Contract { ffmpegPath = args[0] };
        if (args[1] == "probe") {
            Console.WriteLine(bridge.ProbeAudioTracks(args[2], new Dictionary<string,string>(), "",
                              long.Parse(args[3]), Stopwatch.StartNew()));
        } else {
            Console.WriteLine(AudioMap(Console.In.ReadToEnd(), args[2]));
        }
    }
}
"""


def compile_test(tmp, sdk):
    source = (APP / "installer/XuperTvBridge.cs").read_text()
    subset = source[source.index("private sealed class AudioTrack"):source.index("private void HandleClient(")]
    (tmp / "Contract.cs").write_text(HARNESS.replace("// TRACKS", subset))
    (tmp / "Contract.runtimeconfig.json").write_text(
        '{"runtimeOptions":{"tfm":"net8.0","framework":{"name":"Microsoft.NETCore.App","version":"8.0.0"}}}')
    compiler = sdk.parent / "sdk/8.0.428/Roslyn/bincore/csc.dll"
    refs = sdk.parent / "packs/Microsoft.NETCore.App.Ref"
    subprocess.run([sdk, compiler, "-nologo", "-langversion:5", "-out:Contract.dll",
                    *("-r:" + str(dll) for dll in refs.glob("8.*/ref/net8.0/*.dll")), "Contract.cs"],
                   cwd=tmp, env=dict(os.environ, TMPDIR=str(tmp)), check=True, timeout=30)


def main(tmp):
    sdk = Path(shutil.which("dotnet") or "/tmp/xpr-csharp/dotnet").resolve()
    compile_test(tmp, sdk)

    def execute(*params, lines=""):
        return subprocess.check_output([sdk, "Contract.dll", shutil.which("ffmpeg"), *params],
                                       cwd=tmp, input=lines, text=True, timeout=10).strip()

    def expect(lines, hints, expected):
        mapping = execute("parse", hints, lines=lines)
        if expected is None:
            check(mapping == "-map 0:a?", mapping)
        else:
            check(mapping == " ".join(
                f"-map 0:a:{i}? -disposition:a:{j} {'default' if not j else '0'}" +
                (f" -metadata:s:a:{j} language={lang}" if lang else "")
                for j, (i, lang) in enumerate(expected)), mapping)
        print("Mapa", expected if expected is not None else "alterno", "OK")

    expect("", "", None)
    expect("Stream #0:0: Video: h264\nStream #0:1(foo) extra: Audio: aac", "", None)
    expect("Stream #0:1[0x110](und): Audio: aac\nStream #0:2: Audio: aac", "en,es",
           [(1, "spa"), (0, "eng")])
    expect("Stream #0:1(eng): Audio: aac\nStream #0:2: Audio: aac\n  title : Español latino",
           "es,", [(1, "spa"), (0, "eng")])
    expect("Stream #0:1: Audio: aac\n  language : ja\nStream #0:2: Audio: aac\n handler_name : Castellano",
           "", [(1, "spa"), (0, "jpn")])
    expect("Stream #0:1(eng): Audio: aac\n title : American English\nStream #0:2(x): Audio: aac",
           "", [(0, "eng"), (1, "")])
    expect("\n".join(f"Stream #0:{i+1}({lang}): Audio: aac" for i, lang in
                     enumerate(["pt", "fr", "es-es", "es", "en", "es-419", "eng", "ja", "de", "it"])), "",
           [(5, "spa"), (3, "spa"), (2, "spa"), (4, "eng"), (6, "eng"),
            (1, "fra"), (7, "jpn"), (8, "deu"), (9, "ita"), (0, "por")])

    run(tmp, "ffmpeg", "-v", "error", "-f", "lavfi", "-i", "testsrc2=s=160x96:r=24:d=4",
        "-f", "lavfi", "-i", "sine=f=440:r=48000:d=4", "-f", "lavfi", "-i", "sine=f=880:r=48000:d=4",
        "-map", "0:v", "-map", "1:a", "-map", "2:a", "-metadata:s:a:0", "language=eng",
        "-metadata:s:a:1", "language=spa", "-c:v", "libx264", "-c:a", "aac", "input.ts")
    check(execute("probe", "input.ts", "0") == "-map 0:a?", "Cancelación")
    check(execute("probe", "missing.ts", "1") == "-map 0:a?", "Archivo ausente")
    mapping = execute("probe", "input.ts", "1")
    flags = arguments(False)
    position = flags.index("0:a?")
    flags[position-1:position+1] = shlex.split(mapping)
    run(tmp, "ffmpeg", "-v", "error", "-i", "input.ts", *flags)
    languages = [s["tags"]["language"] for s in tracks(tmp, "index.m3u8")]
    frequencies = [tone(tmp, "index.m3u8", i) for i in range(2)]
    check(languages == ["spa", "eng"], languages)
    check(abs(frequencies[0] - 880) < 4 and abs(frequencies[1] - 440) < 4, frequencies)
    print("Cancelación previa y archivo ausente OK")
    print("MPEG-TS eng/spa -> HLS", languages, frequencies, "Hz")


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as tmp:
        main(Path(tmp))
