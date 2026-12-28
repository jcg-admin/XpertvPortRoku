import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [source, interpreter, phase, ffmpeg] = process.argv.slice(2);
assert.ok(source && interpreter && ["red", "green", "media-green"].includes(phase));
assert.equal(Boolean(ffmpeg), phase === "media-green");
const original = readFileSync(join(source, "components/HomeScreen/CodecProbeTask/CodecProbeTask.brs"), "utf8");
const routines = [...original.matchAll(/^function (DetectCodecFromBytes|ParseMpegTsCodec|Bmff\w+)\([^\n]*\)[\s\S]*?^end function/gm)];
assert.ok(routines.length >= 2);
const fixtures = ["BinaryCodecEvidenceTests.brs", "transport_packets.brs", "check_value.brs"]
  .map(name => readFileSync(new URL("../../../tests/roku/" + name, import.meta.url), "utf8"));
const box = (kind, ...parts) => {
  const bytes = Buffer.concat(parts);
  const header = Buffer.alloc(8);
  header.writeUInt32BE(bytes.length + 8);
  header.write(kind, 4, "ascii");
  return Buffer.concat([header, bytes]);
};
const entry = (kind, config, size) => {
  const payload = Buffer.alloc(78);
  payload.writeUInt16BE(1, 6);
  const record = Buffer.alloc(size);
  record[0] = 1;
  return box(kind, payload, box(config, record));
};
const movie = sample => box("moov", box("trak", box("mdia", box("minf",
  box("stbl", box("stsd", Buffer.from([0,0,0,0,0,0,0,1]), sample))))));
const ftyp = box("ftyp", Buffer.from("isom"), Buffer.alloc(4));
const padding = box("free", Buffer.alloc(380, 46));
const avc = entry("avc3", "avcC", 7);
const hevc = entry("hev1", "hvcC", 23);
const complete = sample => Buffer.concat([ftyp, movie(sample), padding]);
const binary = [complete(avc), complete(hevc),
  Buffer.concat([Buffer.from("<html>{avc1}</html>"), padding]),
  Buffer.concat([box("ftyp", Buffer.from("avc1"), Buffer.alloc(4)), padding]),
  complete(box("hev1", Buffer.from("fake"))),
  Buffer.concat([ftyp, padding, movie(avc).subarray(0, 85)])];
const dir = mkdtempSync(join(tmpdir(), "xpr-binary-codec-"));
try {
  if (ffmpeg) {
    const movie = join(dir, "silent-fixture.mp4");
    const render = spawnSync(resolve(ffmpeg), [
      "-hide_banner", "-loglevel", "error", "-f", "lavfi", "-i", "color=c=blue:s=96x64:r=5:d=1",
      "-an", "-c:v", "libx264", "-threads", "1", "-pix_fmt", "yuv420p", "-movflags", "+faststart", movie,
    ], {encoding: "utf8", timeout: 15000});
    assert.ifError(render.error);
    assert.equal(render.status, 0, render.stderr);
    const prefix = readFileSync(movie).subarray(0, 65536);
    binary.push(prefix);
  }
  const binaryFixtures = `function BinaryFixtures() as Object\nreturn ${JSON.stringify(binary.map(row => [...row]))}\nend function`;
  const program = join(dir, "Probe.brs");
  writeFileSync(program, [...routines.map(row => row[0].replace("ba.ToAsciiString()", "FixtureAscii(ba)")), binaryFixtures, ...fixtures].join("\n"));
  const result = spawnSync(resolve(interpreter), ["-r", dir, program], {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const rows = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(m => m[1]);
  assert.deepEqual(rows, phase === "red" ? ["PASS","PASS","FAIL","FAIL","FAIL","FAIL","PASS","PASS","PASS"] : Array(ffmpeg ? 10 : 9).fill("PASS"));
} finally {
  rmSync(dir,{recursive:true,force:true});
}
