import assert from "node:assert/strict";
import {spawnSync} from "node:child_process";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join, resolve} from "node:path";

const [source, brs, phase] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green", "format-red", "format-green", "cdn-red", "cdn-green", "contrast-green", "duplicate-red", "duplicate-green", "no-content-red", "no-content-green", "zero-length-red", "zero-length-green", "late-red", "late-green"].includes(phase));
const tmp = mkdtempSync(join(tmpdir(), "xpr-vod-probe-type-"));
try {
  let code = readFileSync(source, "utf8");
  for (const [before, after] of [
    ['CreateObject("roTimespan")', '{TotalMilliseconds:Elapsed,owner:m}'],
    ['CreateObject("roUrlTransfer")', 'FakeTransfer()'],
    ['CreateObject("roMessagePort")', '{}'],
    ['wait(remaining, port)', 'FixtureWait()'],
    ['type(msg) <> "roUrlEvent"', 'msg.synthetic <> true'],
  ]) {
    assert.equal(code.split(before).length, 2);
    code = code.replace(before, after);
  }
  const contrast = phase === "contrast-green";
  const player = contrast ? readFileSync(resolve(source, "../../VideoPlayer.brs"), "utf8") : "";
  const format = contrast ? player.match(/^function StreamFormatForUrl\([^\n]*\)[\s\S]*?^end function/m)?.[0] : "";
  if (contrast) assert.ok(format);
  const script = join(tmp, "Probe.brs");
  writeFileSync(script, [code, format, `function CheckObservedFormats() as Boolean
return ${phase.startsWith("format-")}
end function
function CheckCdnSignal() as Boolean
return ${phase.startsWith("cdn-")}
end function
function CheckMimeContrast() as Boolean
return ${contrast}
end function
function CheckDuplicateMime() as Boolean
return ${phase.startsWith("duplicate-")}
end function
function CheckNoContent() as Boolean
return ${phase.startsWith("no-content-")}
end function
function CheckZeroLength() as Boolean
return ${phase.startsWith("zero-length-")}
end function
function CheckLateCompletion() as Boolean
return ${phase.startsWith("late-")}
end function`, ...["VodProbeTypeFixture.brs", "../../../tests/roku/check_value.brs"].map(
    path => readFileSync(new URL(path, import.meta.url), "utf8"))].join("\n"));
  const result = spawnSync(resolve(brs), ["-r", tmp, script], {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  assert.doesNotMatch(result.stdout, /fixture-secret|fixture-private\.invalid|fixture-one|fixture-two|contrast-fixture\.invalid/);
  if (phase.startsWith("cdn-")) {
    const diagnostic = result.stdout.split("CDN_FIXTURE_BEGIN\n")[1];
    assert.ok(diagnostic);
    const prefix = "XPR_VOD_TRACE ";
    const rows = diagnostic.split("\n").filter(line => line.startsWith(prefix)).map(line => JSON.parse(line.slice(prefix.length)));
    assert.deepEqual(rows, phase === "cdn-red" ? [] : [
      {stage:"cdn", http_status:206, mime:"mp4"},
      {stage:"cdn", http_status:401, mime:"unknown"},
      {stage:"cdn", http_status:200, mime:"non_media"},
      {stage:"cdn", http_status:200, mime:"non_media"},
    ]);
    console.log(phase === "cdn-red" ? "CDN sanitized response signal: MISSING (expected RED)" : "CDN sanitized response signal: PASS");
  }
  if (contrast) {
    const diagnostic = result.stdout.split("MIME_CONTRAST_BEGIN\n")[1];
    assert.ok(diagnostic);
    const prefix = "XPR_VOD_TRACE ";
    const rows = diagnostic.split("\n").filter(line => line.startsWith(prefix)).map(line => JSON.parse(line.slice(prefix.length)));
    assert.deepEqual(rows, [
      {stage:"cdn", http_status:206, mime:"hls"},
      {stage:"cdn", http_status:200, mime:"unknown"},
      {stage:"cdn", http_status:401, mime:"unknown"},
      {stage:"cdn", http_status:403, mime:"unknown"},
    ]);
  }
  process.stdout.write(result.stdout);
  assert.deepEqual([...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row=>row[1]),
    [...Array(4).fill(phase === "red" ? "FAIL" : "PASS"), "PASS", "PASS", ...(phase.startsWith("format-") ? Array(8).fill(phase === "format-red" ? "FAIL" : "PASS") : []), ...(phase.startsWith("cdn-") ? Array(4).fill("PASS") : []), ...(contrast ? Array(4).fill("PASS") : []), ...(phase.startsWith("duplicate-") ? [...Array(5).fill(phase === "duplicate-red" ? "FAIL" : "PASS"), ...Array(4).fill("PASS")] : []), ...(phase.startsWith("no-content-") ? Array(4).fill(phase === "no-content-red" ? "FAIL" : "PASS") : []), ...(phase.startsWith("zero-length-") ? [...Array(3).fill(phase === "zero-length-red" ? "FAIL" : "PASS"), ...Array(3).fill("PASS")] : []), ...(phase.startsWith("late-") ? ["PASS", phase === "late-red" ? "FAIL" : "PASS", "PASS", "PASS"] : [])]);
} finally {
  rmSync(tmp, {recursive:true, force:true});
}
