import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [source, brs, phase] = process.argv.slice(2);
assert.ok(source && brs && ["red", "red-zero-bound", "green", "source-red", "source"].includes(phase));
const progress = readFileSync(join(source, "components/VideoPlayer/vod/VodProgressPresentation.brs"), "utf8");
const transport = readFileSync(join(source, "components/VideoPlayer/PlaybackTransportControls.brs"), "utf8");
const routines = ["SeekBy", "SyncVodDurationFromVideo"].map((name) => {
  const found = [...(name === "SeekBy" ? transport : progress).matchAll(new RegExp(`^sub ${name}\\([^\\n]*\\n[\\s\\S]*?^end sub\\r?$`, "gm"))];
  assert.equal(found.length, 1, name);
  return found[0][0];
});
const root = new URL("../../../", import.meta.url);
const stage = mkdtempSync(join(tmpdir(), "xpr-vod-seek-direction-"));
try {
  const program = join(stage, "Probe.brs");
  writeFileSync(join(stage, "manifest"), "title=Seek direction\nmajor_version=1\n");
  writeFileSync(program, [...routines, ...["VodSeekDirectionTests.brs", "check_value.brs"]
    .map((name) => readFileSync(new URL(`tests/roku/${name}`, root), "utf8").replace("source-test-mode", String(phase.startsWith("source"))))].join("\n"));
  const result = spawnSync(resolve(brs), ["-r", stage, program], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const marks = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((match) => match[1]);
  const expected = [
    ...Array(3).fill(phase === "red" ? "FAIL" : "PASS"),
    ...Array(3).fill("PASS"),
    !phase.startsWith("red") ? "PASS" : "FAIL",
    "PASS",
    !phase.startsWith("red") ? "PASS" : "FAIL",
  ];
  if (phase.startsWith("source")) expected.push(phase === "source-red" ? "FAIL" : "PASS", "PASS");
  assert.deepEqual(marks, expected);
  const fails = expected.filter((mark) => mark === "FAIL").length;
  assert.match(result.stdout, new RegExp(`^FAILURES= ${fails}\\s*$`, "m"));
  console.log(`SUMMARY ${phase} ${expected.length - fails} PASS ${fails} FAIL`);
} finally {
  rmSync(stage, {recursive: true, force: true});
}
