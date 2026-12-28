/** Ejecuta selección y propiedad de temporadas con tareas sintéticas. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
const [source, brs] = process.argv.slice(2);
assert.ok(source && brs);
const read = path => readFileSync(join(source, path), "utf8");
const home = read("components/HomeScreen.brs");
const helper = (code, name) => {
  const match = code.match(new RegExp("^(sub|function) " + name +
    "\\([^\\n]*\\)[\\s\\S]*?^end \\1", "m"));
  assert.ok(match, name);
  return match[0];
};
const names = ["BuildVodSeasons", "EpisodeSeasonKey", "OnVodDetailResp", "OnVodDetailError",
  "TakeVodDetailTask", "RetireVodDetailTask", "StartVodDetailRequest", "HasPlayableEpisodeId",
  "HandleVodDetailKey", "OpenVodEpisodeDetail", "ReturnToVodSeriesDetail", "StartVodDetailPlayback", "CloseVodDetail", "IsLocked"];
const helpers = ["EnterVodSeasonEpisodes", "CancelVodSeasonRequest", "FinishVodSeasonResponse", "IsAvailableVodSeasonRow"];
const code = [
  ...names.map(name => helper(home, name)),
  ...helpers.filter(name => home.includes(name + "(")).map(name => helper(home, name)),
  read("source/VodSeasonPresentation.brs"),
  ...["VodRawValue","VodTextValue"].map(name => helper(read("source/VodMetadataPresentation.brs"),name)),
  helper(read("source/ChannelUtilities.brs"),"SafeStr"),
  ...["VodSeasonIdsFixture.brs","check_value.brs"].map(name =>
    readFileSync(new URL("../../../tests/roku/" + name, import.meta.url), "utf8")),
];
const work = mkdtempSync(join(tmpdir(), "xpr-season-ids-"));
try {
  const file = join(work, "Probe.brs");
  writeFileSync(file, code.join("\n"));
  const result = spawnSync(resolve(brs), ["-r", work, file], {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  assert.deepEqual([...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row => row[1]), Array(10).fill("PASS"));
  assert.match(result.stdout, /^FAILURES= 0\s*$/m);
} finally { rmSync(work, {recursive:true, force:true}); }
