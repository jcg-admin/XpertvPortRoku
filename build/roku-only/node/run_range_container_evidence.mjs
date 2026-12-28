import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [source, interpreter, phase, ffmpeg] = process.argv.slice(2);
assert.ok(source && interpreter && ["red", "green", "media-red", "media-green", "fragment-tail-red", "fragment-tail-green", "sync-collision-red", "sync-collision-green"].includes(phase));
const fragmentTail = phase.startsWith("fragment-tail-");
const syncCollision = phase.startsWith("sync-collision-");
assert.equal(Boolean(ffmpeg), phase.startsWith("media-") || fragmentTail || syncCollision);

const original = readFileSync(join(source, "components/HomeScreen/CodecProbeTask/CodecProbeTask.brs"), "utf8");
const routines = [...original.matchAll(/^function (DetectCodecFromBytes|ParseMpegTsCodec|Bmff\w+)\([^\n]*\)[\s\S]*?^end function/gm)];
assert.ok(routines.length >= 2);
const fixtures = ["RangeContainerEvidenceTests.brs", "transport_packets.brs", "check_value.brs"]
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
const tfhd = box("tfhd", Buffer.from([0,0,0,0,0,0,0,1]));
const trun = box("trun", Buffer.from([0,0,0,0,0,0,0,1]));
const fragment = box("moof", box("traf", tfhd, trun));
const fragmentInit = box("moov", box("mvex", box("trex", Buffer.from([0,0,0,0,0,0,0,1]), Buffer.alloc(16))));
const binary = [complete(avc), Buffer.concat([ftyp, fragmentInit]),
  Buffer.concat([fragment, box("mdat", Buffer.from([1]))]), fragment,
  Buffer.concat([Buffer.from("<html>avc1</html>"), padding]), Buffer.from("ftypavc1"),
  Buffer.concat([box("styp", Buffer.from("msdh"), Buffer.alloc(4)), fragment, box("mdat", Buffer.from([1]))])];
const core = original.includes("function BmffRangeEvidence(")
  ? "" : "function BmffRangeEvidence(ba as Object) as Object\nreturn {codec:DetectCodecFromBytes(ba), container:\"unknown\", structure:\"none\"}\nend function";
const dir = mkdtempSync(join(tmpdir(), "xpr-container-evidence-"));
try {
  if (ffmpeg) {
    const render = spawnSync(resolve(ffmpeg), [
      "-nostdin", "-v", "error", "-f", "lavfi", "-i", "color=c=blue:s=96x64:r=5:d=1",
      "-an", "-c:v", "libx264", "-threads", "1", "-f", "hls",
      "-hls_segment_type", "fmp4", "-hls_time", "1", "fixture.m3u8",
    ], {cwd: dir, encoding: "utf8", timeout: 15000});
    assert.ifError(render.error);
    assert.equal(render.status, 0, render.stderr);
    const media = readFileSync(join(dir, "fixture0.m4s"));
    assert.equal(media.toString("ascii", 4, 8), "styp");
    const typeSize = media.readUInt32BE(0);
    assert.equal(media.toString("ascii", typeSize + 4, typeSize + 8), "sidx");
    binary.push(media, media.subarray(0, media.length - 1));
    if (fragmentTail) {
      const sidxSize = media.readUInt32BE(typeSize);
      const moof = typeSize + sidxSize;
      assert.equal(media.toString("ascii", moof + 4, moof + 8), "moof");
      const moofSize = media.readUInt32BE(moof);
      const mdat = moof + moofSize;
      assert.equal(media.toString("ascii", mdat + 4, mdat + 8), "mdat");
      const damagedChild = Buffer.alloc(8);
      damagedChild.writeUInt32BE(16, 0);
      damagedChild.write("free", 4, "ascii");
      const damaged = Buffer.concat([media.subarray(0, mdat), damagedChild, media.subarray(mdat)]);
      damaged.writeUInt32BE(moofSize + damagedChild.length, moof);
      const referenceOffset = moof - 12;
      damaged.writeUInt32BE(damaged.readUInt32BE(referenceOffset) + damagedChild.length, referenceOffset);
      binary.push(damaged);
    }
  }
  if (syncCollision) {
    const render = spawnSync(resolve(ffmpeg), [
      "-nostdin", "-v", "error", "-f", "lavfi", "-i", "color=c=blue:s=96x64:r=5:d=1",
      "-an", "-c:v", "libx264", "-threads", "1",
      "-movflags", "empty_moov+frag_keyframe+default_base_moof+skip_trailer", "fixture.mp4",
    ], {cwd: dir, encoding: "utf8", timeout: 15000});
    assert.ifError(render.error);
    assert.equal(render.status, 0, render.stderr);
    const mp4 = readFileSync(join(dir, "fixture.mp4"));
    assert.equal(mp4.toString("ascii", 4, 8), "ftyp");
    const offset = mp4.readUInt32BE(0);
    assert.equal(mp4.toString("ascii", offset + 4, offset + 8), "moov");
    assert.ok(offset + 8 < 188);
    const opaque = Buffer.alloc(377);
    for (const sync of [0, 188, 376]) opaque[sync] = 0x47;
    // La caja free no cambia offsets relativos al moof.
    const collision = Buffer.concat([mp4.subarray(0, offset), box("free", opaque), mp4.subarray(offset)]);
    writeFileSync(join(dir, "collision.mp4"), collision);
    const decode = spawnSync(resolve(ffmpeg), [
      "-nostdin", "-xerror", "-v", "error", "-i", "collision.mp4",
      "-map", "0:v:0", "-frames:v", "1", "-f", "null", "-",
    ], {cwd: dir, encoding: "utf8", timeout: 15000});
    assert.ifError(decode.error);
    assert.equal(decode.status, 0, decode.stderr);
    binary.push(mp4, collision);
  }
  const binaryFixtures = `function BinaryFixtures() as Object\nreturn ${JSON.stringify(binary.map(row => [...row]))}\nend function`;
  const program = join(dir, "Probe.brs");
  writeFileSync(program, [...routines.map(row => row[0].replace("ba.ToAsciiString()", "FixtureAscii(ba)")), binaryFixtures, core, ...fixtures].join("\n"));
  const result = spawnSync(resolve(interpreter), ["-r", dir, program], {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const rows = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(m => m[1]);
  assert.deepEqual(rows, phase === "red" ? ["FAIL","FAIL","FAIL","PASS","PASS","PASS","FAIL","FAIL","PASS"] : [...Array(9).fill("PASS"), ...(ffmpeg ? [phase === "media-red" ? "FAIL" : "PASS", "PASS"] : []), ...(fragmentTail ? [phase === "fragment-tail-red" ? "FAIL" : "PASS"] : []), ...(syncCollision ? ["PASS", phase === "sync-collision-red" ? "FAIL" : "PASS"] : [])]);
} finally {
  rmSync(dir,{recursive:true,force:true});
}
