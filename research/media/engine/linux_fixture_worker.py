"""Transporte offline experimental; no integración con Roku ni medios externos."""

import json
from pathlib import Path
import re
import subprocess

from engine_contract import OUTPUT, accepted_result, parse_request
from verify_software_transcode import read_streams, sha256_file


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
        try:
            with self.progress_path.open("rb") as stream:
                sample = stream.read(MAX_PROGRESS_BYTES + 1)
        except FileNotFoundError:
            return None
        if len(sample) > MAX_PROGRESS_BYTES:
            return None
        ends = list(PROGRESS_END.finditer(sample))
        if not ends:
            return None
        start = ends[-2].end() if len(ends) > 1 else 0
        timestamp = OUTPUT_TIME.search(sample[start:ends[-1].start()])
        if timestamp is None:
            return None
        percentage = min(99, int(timestamp[1]) * 100 // (self.duration * 1_000_000))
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
            tracks = read_streams("ffprobe", self.output)
            if [(t["codec_type"], t["codec_name"]) for t in tracks] != [
                    ("video", "h264"), ("audio", "aac")]:
                raise ValueError("Unexpected observed output tracks")
            receipt = accepted_result(self.request, dict(
                {key: value for key, value in self.request.items() if key != "fixture_id"}, state="ready", artifact_sha256=sha256_file(self.output),
                decoded_video_frames=int(tracks[0]["nb_read_frames"]), runtime="linux-host",
            ))
        except (subprocess.SubprocessError, ValueError, KeyError):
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
