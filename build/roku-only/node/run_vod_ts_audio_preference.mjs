import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";

const [source, brs, phase] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green"].includes(phase));
const player = readFileSync(join(source, "components/VideoPlayer/VideoPlayer.brs"), "utf8");
function routine(name) {
  const matches = [...player.matchAll(new RegExp(`^(sub|function) ${name}\\([^\\n]*\\n[\\s\\S]*?^end \\1\\r?$`, "gm"))];
  assert.equal(matches.length, 1, name);
  return matches[0][0];
}
const dir = mkdtempSync(join(tmpdir(), "xpr-ts-preference-"));
try {
  const entry = join(dir, "Probe.brs");
  writeFileSync(entry, [
    routine("LaunchVodStream"), routine("VodVariantAudioTokens"),
    readFileSync(join(source, "components/VideoPlayer/audio/VodAudioPreference.brs"), "utf8"),
    readFileSync(join(source, "source/ChannelUtilities.brs"), "utf8"),
    ...["VodTsAudioPreferenceFixture.brs", "check_value.brs"].map(name =>
      readFileSync(new URL("../../../tests/roku/" + name, import.meta.url), "utf8")),
  ].join("\n"));
  const result = runDirectedBrs(brs, ["-r", dir, entry], {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row => row[1]);
  assert.deepEqual(outcomes, phase === "red"
    ? ["PASS","FAIL","FAIL","PASS","PASS","PASS"] : Array(6).fill("PASS"));
  assert.match(result.stdout, new RegExp(`FAILURES= ${phase === "red" ? 2 : 0}\\s*$`));
} finally {
  rmSync(dir, {recursive:true, force:true});
}
