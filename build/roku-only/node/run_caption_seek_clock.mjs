import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";

const [source, brs, phase] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green"].includes(phase));
const subtitles = readFileSync(join(source, "components/VideoPlayer/subtitles/ApplicationSubtitles.brs"), "utf8");
const render = subtitles.match(/^sub RenderSubAt\([^\n]*\n[\s\S]*?^end sub\r?$/mi)?.[0];
assert.ok(render);
const parts = [render, ...["CaptionSeekClockFixture.brs", "../../../tests/roku/check_value.brs"].map(
  name => readFileSync(new URL(name, name.startsWith("..") ? import.meta.url : new URL("./", import.meta.url)), "utf8"))];
const dir = mkdtempSync(join(tmpdir(), "xpr-caption-seek-"));
try {
  const program = join(dir, "probe.brs");
  writeFileSync(program, parts.join("\n"));
  const result = runDirectedBrs(brs, ["-r", dir, program], {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row => row[1]);
  assert.deepEqual(outcomes, phase === "red"
    ? ["PASS","FAIL","FAIL","FAIL","FAIL","PASS","FAIL","PASS","PASS","PASS"]
    : Array(10).fill("PASS"));
  console.log(`SUMMARY ${phase} ${outcomes.filter(x => x === "PASS").length} PASS ${outcomes.filter(x => x === "FAIL").length} FAIL`);
} finally {
  rmSync(dir, {recursive:true, force:true});
}
