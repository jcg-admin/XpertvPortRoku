import assert from "node:assert/strict";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
import {runDirectedBrs} from "./directed_brs.mjs";

const [source, brs, mode = "native-box"] = process.argv.slice(2);
assert.ok(source && brs && ["native-box", "alias-box"].includes(mode));
const extract = (path, name) => {
  const code = readFileSync(join(source, path), "utf8");
  const match = code.match(new RegExp("^function " + name +
    "\\([^\\n]*\\)[\\s\\S]*?^end function", "m"));
  assert.ok(match, name);
  if (mode === "native-box") return match[0];
  const changed = match[0].replace(/LCase\(Type\((contentId|value)\)\)/,
    "LCase(FixtureIdentityType($1))");
  assert.notEqual(changed, match[0], "The Type alias seam must be explicit");
  return changed;
};
const sourceCode = [
  extract("components/HomeScreen/HomeScreen.brs", "HasPlayableEpisodeId"),
  extract("source/VodSeasonPresentation.brs", "VodEpisodeDeclaredSeasonId"),
  readFileSync(new URL("../../../tests/roku/VodEpisodeIdentityFixture.brs", import.meta.url), "utf8"),
  readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8")
];
const work = mkdtempSync(join(tmpdir(), "xpr-vod-episode-id-"));
try {
  const file = join(work,"Probe.brs");
  writeFileSync(file, sourceCode.join("\n"));
  const result = runDirectedBrs(brs, ["-r", work, file], {encoding:"utf8",timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row => row[1]);
  assert.deepEqual(outcomes, Array(7).fill("PASS"));
} finally {
  rmSync(work, {recursive:true,force:true});
}
