"""Transporte offline experimental; no integración con Roku ni medios externos."""

from fractions import Fraction
import json
import os
import stat
from pathlib import Path
import re
import subprocess

from engine_contract import OUTPUT, accepted_result, parse_request
from verify_software_transcode import read_streams, sha256_file
from run_synthetic_media_matrix import check_tone


class FileSession:
    """Ejecuta el adaptador BRS en pasos con buzones privados de prueba."""

    def __init__(self, root, brs):
        self.root = root
        self.brs = brs
        self.state = {"generation": 0, "phase": "idle"}
        self.media = Path(__file__).resolve().parents[1]
        (root / "manifest").write_text("title=Engine offline fixture\nmajor_version=1\n")

    def step(self, action, **fields):
        request = dict(action=action, adapter=self.state, job_id="fixture-job",
                       generation=self.state["generation"], **fields)
        (self.root / "inbox.json").write_text(json.dumps(request), encoding="utf-8")
        with (self.root / "outbox.json").open("w", encoding="utf-8") as output:
            subprocess.run([self.brs, "-r", str(self.root),
                            str(self.media / "scenegraph/EngineLifecycle.brs"),
                            str(self.media / "engine/LifecycleHandoff.brs")],
                           stdout=output, check=True, timeout=10)
        reply = json.loads((self.root / "outbox.json").read_text(encoding="utf-8"))
        self.state = reply["adapter"]
        return reply

    def event(self, event):
        path = self.root / "worker-event.json"
        path.write_text(json.dumps(event), encoding="utf-8")
        return self.step("event", event=json.loads(path.read_text(encoding="utf-8")))


MAX_PROGRESS_BYTES = 64 * 1024
PROGRESS_END = re.compile(rb"(?m)^progress=continue\r?\n")
OUTPUT_TIME = re.compile(rb"(?m)^out_time_us=([0-9]{1,12})\r?$")


def latest_progress_time(path):
    """Lee una cola acotada y descarta el prefijo que puede estar cortado."""
    try:
        descriptor = os.open(path, os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK)
    except OSError:
        return None
    with os.fdopen(descriptor, "rb") as stream:
        info = os.fstat(stream.fileno())
        if not stat.S_ISREG(info.st_mode):
            return None
        offset = max(0, info.st_size - MAX_PROGRESS_BYTES)
        stream.seek(offset)
        sample = stream.read(info.st_size - offset)
    ends = list(PROGRESS_END.finditer(sample))
    if not ends or (offset and len(ends) < 2):
        return None
    # Si hay prefijo parcial, el último bloque sólo es completo si se
    # observó también la terminación del registro anterior.
    start = ends[-2].end() if len(ends) > 1 else 0
    times = list(OUTPUT_TIME.finditer(sample[start:ends[-1].start()]))
    if len(times) != 1:
        return None
    return int(times[0][1])


def validate_fixture_output(output, duration):
    """Coteja parámetros y audio observado del fixture lógico, no su etiqueta."""
    if output.is_symlink() or not output.is_file():
        raise ValueError("Expected the owned regular artifact")
    tracks = read_streams("ffprobe", output)
    if [(t["codec_type"], t["codec_name"]) for t in tracks] != [
            ("video", "h264"), ("audio", "aac")]:
        raise ValueError("Unexpected observed output tracks")
    video, audio = tracks
    frames = int(video["nb_read_frames"])
    if ((video["width"], video["height"], video["pix_fmt"]) != (160, 90, "yuv420p")
            or Fraction(video["avg_frame_rate"]) != 20
            or Fraction(video["start_time"]) != 0 or Fraction(video["duration"]) != duration
            or frames != duration * 20):
        raise ValueError("Unexpected observed video fixture")
    if (audio["sample_rate"], audio["channels"]) != ("44100", 1):
        raise ValueError("Unexpected observed AAC fixture")
    if Fraction(audio["start_time"]) != 0 or Fraction(audio["duration"]) != duration:
        raise ValueError("Unexpected observed AAC duration")
    pcm = subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-xerror",
                          "-i", str(output), "-map", "0:a:0", "-t", "1",
                          "-ac", "1", "-ar", "48000", "-f", "s16le", "pipe:1"],
                         check=True, stdin=subprocess.DEVNULL, capture_output=True,
                         timeout=10).stdout
    check_tone(pcm, 440)
    return frames


class FixtureWorker:
    """Gestiona un solo proceso propio mediante PID retenido en Popen."""

    def __init__(self, root, intent, *, paced, predecessor=None):
        self.request = parse_request(dict(version=1, output=OUTPUT, fixture_id="lavfi-local",
                                          job_id=intent["job_id"], audio_ids=["tone"],
                                          subtitle_ids=[]))
        self.job_id = self.request["job_id"]
        self.generation = intent["generation"]
        if type(self.generation) is not int or self.generation < 1:
            raise ValueError("Invalid worker generation")
        recovering = intent.get("action") == "recover-start"
        self.require_intent(intent, "recover-start" if recovering else "start")
        if recovering and (
            predecessor is None or not predecessor.released or predecessor.job_id != self.job_id
            or predecessor.generation + 1 != self.generation
            or predecessor.root != root
        ):
            raise ValueError("Recovery requires the released predecessor")
        self.root = root
        self.attempt_dir = root / f"attempt-{self.generation}.mp4"
        self.attempt_dir.mkdir(mode=0o700)
        self.output = self.attempt_dir / "output.mp4"
        self.released = False
        self.settled = False
        self.duration = 20 if paced else 1
        self.progress_path = self.attempt_dir / "progress.txt"
        self.last_progress = 0
        duration = str(self.duration)
        try:
            self.child = subprocess.Popen(
                ["ffmpeg", "-nostdin", "-v", "error", "-n", "-stats_period", "0.5",
                 "-progress", str(self.progress_path),
                 *(["-re"] if paced else []), "-f", "lavfi",
                 "-i", f"testsrc2=size=160x90:rate=20:duration={duration}",
                 "-f", "lavfi", "-i", f"sine=frequency=440:duration={duration}",
                 "-c:v", "libx264", "-threads", "1", "-c:a", "aac", str(self.output)],
                stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
            )
        except OSError:
            self.attempt_dir.rmdir()
            raise

    def require_intent(self, intent, action):
        if intent != dict(action=action, job_id=self.job_id, generation=self.generation):
            raise ValueError("Wrong worker intent owner or action")

    def event(self, kind, **fields):
        return dict(job_id=self.job_id, generation=self.generation, kind=kind,
                    progress=100 if kind == "ready" else 0, **fields)

    def progress(self):
        """Lee solo registros completos y nunca equipara progreso con ready."""
        if self.settled or self.child.poll() is not None:
            return None
        timestamp = latest_progress_time(self.progress_path)
        if timestamp is None:
            return None
        percentage = min(99, timestamp * 100 // (self.duration * 1_000_000))
        if percentage <= self.last_progress:
            return None
        self.last_progress = percentage
        return dict(self.event("progress"), progress=percentage)

    def stop(self):
        if self.child.poll() is None:
            self.child.terminate()
        try:
            self.child.wait(timeout=2)
        except subprocess.TimeoutExpired:
            self.child.kill()
            self.child.wait(timeout=2)
        self.output.unlink(missing_ok=True)
        self.progress_path.unlink(missing_ok=True)

    def cancel(self, intent):
        self.require_intent(intent, "cancel")
        if self.settled:
            raise ValueError("Worker already settled")
        self.stop()
        self.settled = True
        return self.event("cancelled")

    def finish(self, timeout=15):
        if self.settled:
            raise ValueError("Worker already settled")
        self.settled = True
        try:
            if self.child.wait(timeout=timeout):
                raise ValueError("FFmpeg did not complete")
            frames = validate_fixture_output(self.output, self.duration)
            receipt = accepted_result(self.request, dict(
                {key: value for key, value in self.request.items() if key != "fixture_id"}, state="ready", artifact_sha256=sha256_file(self.output),
                decoded_video_frames=frames, runtime="linux-host",
            ))
        except (subprocess.SubprocessError, OSError, ValueError, KeyError, TypeError, ZeroDivisionError):
            self.stop()
            return self.event("failed")
        return self.event("ready", receipt=receipt)

    def release(self, intent):
        self.require_intent(intent, "release")
        if not self.settled or self.released:
            raise ValueError("Worker is not releasable")
        self.stop()
        self.attempt_dir.rmdir()
        self.released = True
        return self.event("released")

    def __enter__(self):
        return self

    def __exit__(self, *_):
        if not self.released:
            self.stop()
            self.attempt_dir.rmdir()
