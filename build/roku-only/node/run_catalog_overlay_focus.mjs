import {addLivePreviewOwnerFixture} from "./live_preview_owner_fixture.mjs";
import {sceneMember} from "./scene_source_locator.mjs";
import assert from "node:assert/strict";
import { runDirectedBrs } from "./directed_brs.mjs";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

const [source, brs] = process.argv.slice(2);
const home = readFileSync(join(source, "components/HomeScreen/HomeScreen.brs"), "utf8");
const callbacks = ["OnHalt", "ClosePlayer", "ClearFavoritesMemory", "ResetEmptyFavoritesView", "IsViewingFavorites"].map(name => {
  const match = home.match(new RegExp("^(sub|function) " + name + "\\([^\\n]*\\)[\\s\\S]*?^end (sub|function)", "m"));
  assert.ok(match, name);
  return match[0];
});
const fixtures = new URL("../../../tests/roku/", import.meta.url);
const root = mkdtempSync(join(tmpdir(), "xpr-overlay-focus-"));
try {
  writeFileSync(join(root, "manifest"), "title=Catalog overlay focus\nmajor_version=1\n");
  const entry = join(root, "probe.brs");
  writeFileSync(entry, [...callbacks,
    readFileSync(sceneMember(source,"SceneOverlayNavigation.brs"), "utf8"),
    ...["CatalogOverlayFocusFixture.brs", "check_value.brs"].map(
      name => readFileSync(new URL(name, fixtures), "utf8"))
  ].join("\n"));addLivePreviewOwnerFixture(entry);
  const result = runDirectedBrs(brs, ["-r", root, entry], {encoding: "utf8", timeout: 15000});
  console.log(result.stdout);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  assert.deepEqual([...result.stdout.matchAll(/^(PASS|FAIL) /gm)].map(row => row[1]),
    ["PASS", "PASS", "PASS", "PASS", "PASS"]);
} finally {
  rmSync(root, {recursive: true, force: true});
}
