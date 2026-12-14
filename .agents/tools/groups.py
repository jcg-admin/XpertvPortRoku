"""Contrato de audio local sobre seis pistas y listas HLS alternativas."""
import os
import shlex
import shutil
import subprocess
import tempfile
import time
from pathlib import Path

import languages
from audio import arguments, check, run, tone, tracks


def fixture(tmp):
    sources, maps = [], []
    for i, language in enumerate(("por", "eng", "spa", "", "spa", "fra")):
        sources.extend(["-f", "lavfi", "-i", f"sine=f={400+i*100}:r=48000:d=3"])
        maps.extend(["-map", f"{i+1}:a"])
        if language:
            maps.extend([f"-metadata:s:a:{i}", "language=" + language])
    run(tmp, "ffmpeg", "-v", "error", "-f", "lavfi", "-i", "testsrc2=s=160x96:r=24:d=3",
        *sources, "-map", "0:v", *maps, "-c:v", "libx264", "-c:a", "aac", "-ac:a:2", "6",
        "-g", "48", "source.ts")
    audio = tracks(tmp, "source.ts")
    check(len({a["id"] for a in audio}) == 6 and audio[2]["channels"] == 6, audio)
    print("Entrada PID", [a["id"] for a in audio], "canales", [a["channels"] for a in audio])


def probe(tmp, sdk):
    # El reloj sustituye únicamente la autorización de inicio de la sesión.
    original = languages.HARNESS
    languages.HARNESS = original.replace(
        "owner == 1 && clock.ElapsedMilliseconds < 15500",
        "clock.ElapsedMilliseconds < owner")
    try:
        check(languages.HARNESS != original, "Revisar arnés del reloj")
        languages.compile_test(tmp, sdk)
    finally:
        languages.HARNESS = original
    # Registrar sólo el PID del proceso de esta prueba. exec conserva el PID.
    launcher = tmp / "launcher"
    launcher.write_text('#!/bin/sh\necho "$$" > child.pid\nexec ffmpeg "$@"\n')
    launcher.chmod(0o700)
    cmd = [sdk, "Contract.dll", launcher, "probe"]
    os.mkfifo(tmp / "waiting.ts")
    for cutoff in (800, 15500):
        (tmp / "child.pid").unlink(missing_ok=True)
        start = time.monotonic()
        with subprocess.Popen([*cmd, "waiting.ts", str(cutoff)], cwd=tmp,
                              stdout=subprocess.PIPE, text=True) as proc:
            child = None
            pid = tmp / "child.pid"
            while proc.poll() is None and time.monotonic() - start < 4:
                if pid.exists():
                    value = pid.read_text().strip()
                    if value.isdecimal():
                        path = Path("/proc", value)
                        try:
                            if (path / "comm").read_text().strip() == "ffmpeg":
                                child = path
                                break
                        except FileNotFoundError:
                            pass
                time.sleep(.02)
            output, _ = proc.communicate(timeout=5)
        elapsed = time.monotonic() - start
        check(proc.returncode == 0 and output.strip() == "-map 0:a?", output)
        check(child and not child.exists(), "FFmpeg pendiente o no observado")
        check(.8 <= elapsed < 2.5 if cutoff == 800 else 2.5 <= elapsed < 5, elapsed)
        print("Cancelación" if cutoff == 800 else "Expiración", "FFmpeg observado y retirado, mapa alterno")
    mapping = shlex.split(run(tmp, *cmd, "source.ts", "15500").decode())
    selected = [mapping[i+1] for i, option in enumerate(mapping) if option == "-map"]
    check(selected == [f"0:a:{i}?" for i in (2, 4, 1, 3, 5, 0)], mapping)
    print("Sondeo .NET", selected)
    return mapping


def test(tmp):
    print(run(tmp, "ffmpeg", "-version").decode().splitlines()[0])
    fixture(tmp)
    mapping = probe(tmp, Path(shutil.which("dotnet")).resolve())
    print("Plantilla previa a sustituir el mapa")
    flags = arguments(False)
    pos = flags.index("0:a?")
    flags[pos-1:pos+1] = mapping
    run(tmp, "ffmpeg", "-v", "error", "-i", "source.ts", *flags)
    media = tracks(tmp, "index.m3u8")
    check(len(media) == 6 and all(a["channels"] == 2 for a in media), media)
    check("#EXT-X-MEDIA:" not in (tmp / "index.m3u8").read_text(), "Lista simple")
    freqs = [tone(tmp, "index.m3u8", i) for i in range(6)]
    expected = [600, 800, 500, 700, 900, 400]
    check(all(abs(a-b) <= 4 for a, b in zip(freqs, expected)), freqs)
    print("Actual 6 audios estéreo, lista simple", freqs, "Hz")

    # Contraste experimental basado en contratos, sin ejecutar código histórico.
    for count in (4, 6):
        target = tmp / str(count)
        target.mkdir()
        variants = ["v:0,agroup:main"]
        streams = []
        for i, language in enumerate(("spa", "spa", "eng", "und", "fra", "por")[:count]):
            streams.extend(["-map", f"0:a:{i}"])
            variants.append(f"a:{i},agroup:main,default:{'yes' if not i else 'no'},language:{language}")
        run(target, "ffmpeg", "-v", "error", "-i", tmp / "index.m3u8", "-map", "0:v",
            *streams, "-c", "copy", "-f", "hls", "-hls_time", "2", "-hls_playlist_type", "event",
            "-master_pl_name", "master.m3u8", "-var_stream_map", " ".join(variants),
            "-hls_segment_filename", "chunk_%v_%03d.ts", "variant_%v.m3u8")
        master = (target / "master.m3u8").read_text()
        lines = [s for s in master.splitlines() if s.startswith("#EXT-X-MEDIA:")]
        check(len(lines) == count and master.count("DEFAULT=YES") == 1 and "DEFAULT=YES" in lines[0], master)
        check(len(tracks(target, "master.m3u8")) == count, master)
        codes = [s.split('LANGUAGE="')[1].split('"')[0] for s in lines]
        check(codes == ["spa", "spa", "eng", "und", "fra", "por"][:count], codes)
        observed = []
        for i, line in enumerate(lines):
            name = f"variant_{i+1}.m3u8"
            check(f'URI="{name}"' in line and "#EXT-X-ENDLIST" in (target / name).read_text(), line)
            observed.append(tone(target, name, 0))
        check(all(abs(a-b) <= 4 for a, b in zip(observed, expected)), observed)
        print("Control agrupado", count, "idiomas", codes,
              "Hz", observed, "omitidos", expected[count:])


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as folder:
        test(Path(folder))
