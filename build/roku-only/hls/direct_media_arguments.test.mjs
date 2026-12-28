import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { fileURLToPath } from "node:url";
import test from "node:test";

const runner = fileURLToPath(new URL("run_direct_media.mjs", import.meta.url));

test("reject incomplete or ambiguous multimedia pairs before launching tools", () => {
  for (const args of [
    ["brs.js", "unavailable ffmpeg.exe"],
    ["brs.js", "", "unavailable ffprobe.exe"],
    ["brs.js", "unavailable ffmpeg.exe", "unavailable ffprobe.exe", "extra"],
  ]) {
    const result = spawnSync(process.execPath, [runner, ...args], { encoding: "utf8", timeout: 5000 });
    assert.ifError(result.error);
    assert.notEqual(result.status, 0);
    assert.match(result.stderr, /Usage: run_direct_media/);
    assert.equal(result.stdout, "");
  }
});
