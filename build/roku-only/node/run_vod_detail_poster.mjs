/** Ejercita las rutas de arte VOD con nodos sintéticos; no abre imágenes. */
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
const [source, brs, mode] = process.argv.slice(2);
const reuse = mode === "reuse";
const deadline = mode === "deadline";
const panorama = !reuse && !deadline;
assert.ok(source && brs, "Usage: run_vod_detail_poster.mjs <source> <brs>");
const read = path => readFileSync(join(source, path), "utf8");
const artwork = read("components/HomeScreen/CatalogPosterArtwork.brs");
const home = read("components/HomeScreen/HomeScreen.brs");
const helper = "sub SetupVodDetailPoster(";
const usesDetailHelper = artwork.includes(helper);
for (const name of ["RenderVodPlayableDetail", "RenderVodSeriesDetail"]) {
  const body = home.match(new RegExp("^sub " + name + "\\([^\\n]*\\)[\\s\\S]*?^end sub", "m"));
  assert.ok(body, name);
  if (body[0].includes("RenderVodDetailArtwork(g,")) {
    const layout = read("components/HomeScreen/VodDetailLayout.brs");
    assert.match(layout, /SetupVodDetailPoster\(poster, layout\.item, layout\.detail,/);
  } else {
    assert.ok(body[0].includes(usesDetailHelper ? "SetupVodDetailPoster(poster, item, data," : "SetupPoster(poster, item,"));
  }
}
if (artwork.includes("sub RetireVodDetailPoster(")) {
  for (const name of ["RenderVodDetail", "CloseVodDetail", "StartVodPlayback"]) {
    const body = home.match(new RegExp("^sub " + name + "\\([^\\n]*\\)[\\s\\S]*?^end sub", "m"));
    assert.ok(body && body[0].includes("RetireVodDetailPoster()"), name);
  }
}
const baselineAdapter = `sub SetupVodDetailPoster(p as Object, item as Object, detail as Dynamic, w as Integer, h as Integer)
    SetupPoster(p, item, w, h, "scaleToFill")
end sub`;
const safeStr = read("source/ChannelUtilities.brs").match(/^function SafeStr\([^\n]*\)[\s\S]*?^end function/m);
assert.ok(safeStr);
const work = mkdtempSync(join(tmpdir(), "xpr-vod-detail-poster-"));
try {
  const script = join(work, "Probe.brs");
  const fixtures = ["VodDetailPosterFixture.brs", "check_value.brs"].map(name => {
    let fixture = readFileSync(new URL("../../../tests/roku/" + name, import.meta.url), "utf8");
    if (mode === "panorama-fallback-red" && name === "VodDetailPosterFixture.brs")
      fixture = fixture.replace(/    layout = ResolveVodDetailLayout\(item,\{contentId:"owned"[\s\S]*?(?=end sub\s*$)/,"");
    return fixture;
  });
  const extract = (code,name) => code.match(new RegExp("^(sub|function) " + name + "\\([^\\n]*\\)[\\s\\S]*?^end \\1","m"))[0];
  const reuseParts = reuse || deadline ? [extract(home,"RenderVodDetail"),read("components/HomeScreen/VodDetailLayout.brs"),extract(read("source/WatchPersistence/WatchPersistenceContext.brs"),"IsWatchScope"),extract(read("source/WatchPersistence/WatchPersistenceContext.brs"),"WatchContextId"),extract(read("components/HomeScreen/VodMetadataCache.brs"),"VodCacheArtwork")] : [];
  writeFileSync(script, [artwork.replaceAll('CreateObject("roSGNode", "Timer")',"FakeDetailArtworkTimer()"), safeStr[0], `function RequiresArtworkOwner() as Boolean\nreturn ${artwork.includes("if p.ownedVodDetail <> true then return")}\nend function`, `function IncludeArtworkReuse() as Boolean\nreturn ${reuse}\nend function`, `function IncludeArtworkDeadline() as Boolean\nreturn ${deadline}\nend function`, ...reuseParts, ...(panorama ? [read("components/HomeScreen/VodDetailLayout.brs")] : []), `function IncludePanoramaFallback() as Boolean\nreturn ${panorama}\nend function`, ...(usesDetailHelper ? [] : [baselineAdapter]), ...fixtures].join("\n"));
  const result = runDirectedBrs(brs, ["-r", work, script], {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  if (mode === "panorama-fallback-red") { assert.equal([...result.stdout.matchAll(/^FAIL /gm)].length,1); } else {
  assert.deepEqual([...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row => row[1]), Array(deadline ? 28 : reuse ? 27 : panorama ? 20 : 13).fill("PASS"));
  assert.match(result.stdout, /^FAILURES= 0\s*$/m);
  }
} finally {
  rmSync(work, {recursive:true, force:true});
}
