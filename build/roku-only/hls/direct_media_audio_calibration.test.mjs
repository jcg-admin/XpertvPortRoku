import assert from "node:assert/strict";
import {spawnSync} from "node:child_process";
import {fileURLToPath} from "node:url";
import test from "node:test";

const brs = process.env.XPR_DIRECT_MEDIA_TEST_BRS;
const runner = fileURLToPath(new URL("run_direct_media.mjs", import.meta.url));

test("distinguishes decoded calibration PCM from the silent AAC control",
  {skip: !brs}, () => {
    const result = spawnSync(process.execPath, [
      runner, brs, process.env.XPR_DIRECT_MEDIA_TEST_FFMPEG || "ffmpeg",
      process.env.XPR_DIRECT_MEDIA_TEST_FFPROBE || "ffprobe",
    ], {encoding: "utf8", timeout: 90000});
    assert.ifError(result.error);
    assert.equal(result.status, 0, result.stderr);
    const receipt = JSON.parse(result.stdout);
    const audio = receipt.audioCalibration;
    assert.ok(audio, "Expected separate decoded AAC calibration evidence");
    assert.equal(audio.scope, "ffmpeg_loopback_pcm_not_roku_audio");
    assert.equal(audio.codec, "aac");
    assert.equal(audio.sampleRateHz, 48000);
    assert.equal(audio.silent.nonzeroSamples, 0);
    assert.equal(audio.silent.peakAbs, 0);
    assert.ok(audio.silent.samples > 0);
    assert.ok(audio.tone.samples >= 24000);
    assert.ok(audio.tone.nonzeroSamples > 0 && audio.tone.peakAbs > 128);
    assert.ok(receipt.requests.some(row =>
      row.path === "/calibration.m4a" && row.status === 200 && row.bytes > 0));
    assert.equal(receipt.copyRemux.identical_decoded_video_frames, 48);
    assert.equal(receipt.native_video_node, "NOT_RUN");
    assert.equal(receipt.physical, "NOT_RUN");
  });
