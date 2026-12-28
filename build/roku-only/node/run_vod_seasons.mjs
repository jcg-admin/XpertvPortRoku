import {rokuHarnessURL} from "./roku_harness_source.mjs";
/** Ejecuta agrupación productiva de temporadas con episodios sintéticos. */
import assert from "node:assert/strict";
import {spawnSync} from "node:child_process";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join, resolve} from "node:path";

const [interpreter, phase] = process.argv.slice(2);
assert.ok(["before", "after", "provider-episode"].includes(phase));
const root = new URL("../../../", import.meta.url);
const read = (name) => readFileSync(rokuHarnessURL(name, root), "utf8");
const home = "roku:/components/HomeScreen/HomeScreen";
const projection = "roku:/source/VodSeasonPresentation.brs";
function routine(path, name) {
  const found = read(path).match(new RegExp("^(sub|function) " + name
    + "\\([^\\r\\n]*\\)[\\s\\S]*?^end \\1", "m"));
  assert.ok(found, name);
  return found[0];
}
const metadata = "roku:/source/VodMetadataPresentation.brs";
const metadataSource = rokuHarnessURL(metadata, root, {optional:true}) !== undefined ? metadata : home + ".brs";
const program = ["BuildVodSeasons", "EpisodeSeasonKey"].map((name) => routine(home + ".brs", name));
program.push(...["VodTextValue", "VodRawValue"].map((name) => routine(metadataSource, name)));
program.push(routine("roku:/source/ChannelUtilities.brs", "SafeStr"));
const providerEpisode = phase === "provider-episode";
program.push(`function IncludeProviderEpisodeCase() as Boolean\nreturn ${providerEpisode}\nend function`);
if (providerEpisode) {
  program.push(routine(home + ".brs", "EpisodeNumberText"));
  for (const renderer of ["RenderVodSeriesDetail", "RenderVodPlayableDetail"]) {
    assert.match(routine(home + ".brs", renderer), /EpisodeNumberText\(/);
  }
}
if (phase !== "before") {
  assert.match(read(home + ".xml"), /uri="pkg:\/source\/VodSeasonPresentation\.brs"/);
  program.push(routine(projection, "BuildVodSeasonGroups"));
}
const lab = mkdtempSync(join(tmpdir(), "xpr-season-presentation-"));
try {
  writeFileSync(join(lab, "manifest"), "title=Season presentation\nmajor_version=1\n");
  const entry = join(lab, "Test.brs");
  writeFileSync(entry, [...program, read("tests/roku/VodSeasonsTests.brs"),
    read("tests/roku/check_value.brs")].join("\n"));
  const result = spawnSync(resolve(interpreter), ["-r", lab, entry], {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  console.log(result.stdout.trim());
  assert.deepEqual([...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((row) => row[1]), Array(providerEpisode ? 14 : 10).fill("PASS"));
} finally {
  rmSync(lab, {recursive: true, force: true});
}
