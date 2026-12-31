/** Verifica la restauración real de favoritos con un registro sintético. */
import {restrictionShape} from "./vod_restriction_fixture.mjs";
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
const [source, brs] = process.argv.slice(2);
assert.ok(source && brs, "Usage: run_favorite_storage.mjs <source> <brs>");
function read(path, names) {
  const sourceCode = readFileSync(join(source, path), "utf8");
  return names.map(name => {
    const matched = sourceCode.match(new RegExp(
      "^(sub|function) " + name + "\\([^\\r\\n]*\\)[\\s\\S]*?^end \\1", "m"));
    assert.ok(matched, name);
    return matched[0].replace('CreateObject("roRegistrySection", "jglcustoms")', "FixtureRegistry()");
  });
}
const home = "components/HomeScreen/HomeScreen.brs";
const names = ["FavLoad", "ReadFavoriteGroups", "ItemCode", "IsLocked"];
if (/^function HasValidCatalogIdentity\(/m.test(readFileSync(join(source, home), "utf8"))) {
  names.push("HasValidCatalogIdentity");
}
if (/^function RecoverFavoriteStorage\(/m.test(readFileSync(join(source,home),"utf8"))) names.push("FavoriteStorageMatches","RecoverFavoriteStorage","PersistFavoriteStorage");
const code = [
  ...read(home, names),
  ...read("source/ChannelUtilities.brs", ["SafeStr"]),
  ...read("source/WatchPersistence/WatchPersistenceContext.brs", ["IsWatchScope"]),
  ...["FavoriteStorageFixture.brs", "check_value.brs"].map(name =>
    readFileSync(new URL("../../../tests/roku/" + name, import.meta.url), "utf8")),
];
if(readFileSync(join(source,home),"utf8").includes("ProjectLiveFavoriteDescriptor(")) {
  code.push(readFileSync(join(source,"components/HomeScreen/LiveFavorites.brs"),"utf8"),
    restrictionShape(readFileSync(join(source,"source/ProtocolAndParentalControls.brs"),"utf8"),readFileSync(join(source,home),"utf8")),...read("source/WatchPersistence/WatchPersistenceContext.brs",["WatchContextId"]),
    ...read("components/HomeScreen/VodMetadataCache.brs",["VodCacheArtwork"]));
}
const lab = mkdtempSync(join(tmpdir(), "xpr-favorite-storage-"));
try {
  const probe = join(lab, "Probe.brs");
  writeFileSync(probe, code.join("\n"));
  const result = runDirectedBrs(brs, ["-r", lab, probe], {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  assert.deepEqual([...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row => row[1]),
    ["PASS", "PASS", "PASS"]);
  assert.match(result.stdout, /^FAILURES= 0\s*$/m);
} finally {
  rmSync(lab, {recursive:true, force:true});
}
