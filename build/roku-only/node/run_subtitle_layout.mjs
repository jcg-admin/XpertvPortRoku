/** Verifica la geometría SRT cuando aparecen o desaparecen los controles VOD. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [source, brs, phase] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green"].includes(phase));
const read = name => readFileSync(join(source, "components", name), "utf8");
const xml = read("VideoPlayer/VideoPlayer.xml");
assert.match(xml, /<Label id="subShadow" translation="\[142,812\]" width="1636" height="156"/);
assert.match(xml, /<Poster id="vodCoverFrame"[^>]*translation="\[64,676\]"/);
const routine = read("VideoPlayer/subtitles/ApplicationSubtitles.brs").match(
  /^sub OnVodOsdVisibilityChanged\([^\r\n]*\)[\s\S]*?^end sub\b/m);
if (phase === "green") {
  assert.ok(routine);
  assert.match(read("VideoPlayer/VideoPlayer.brs"),
    /m\.osd\.ObserveField\("visible", "OnVodOsdVisibilityChanged"\)/);
}
const brsCode = [
  `function HasCaptionLayout() as Boolean\n    return ${Boolean(routine)}\nend function`,
  routine?.[0] ?? "",
  readFileSync(new URL("SubtitleLayoutFixture.brs", import.meta.url), "utf8"),
  readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8"),
].join("\n");
const work = mkdtempSync(join(tmpdir(), "xpr-caption-layout-"));
try {
  writeFileSync(join(work, "manifest"), "title=Subtitle layout\nmajor_version=1\n");
  const program = join(work, "Layout.brs");
  writeFileSync(program, brsCode);
  const result = spawnSync(resolve(brs), ["-r", work, program], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const actual = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(match => match[1]);
  const expected = phase === "green" ? Array(5).fill("PASS") : ["PASS", "FAIL", "PASS", "FAIL", "PASS"];
  assert.deepEqual(actual, expected);
} finally {
  rmSync(work, {recursive:true, force:true});
}
