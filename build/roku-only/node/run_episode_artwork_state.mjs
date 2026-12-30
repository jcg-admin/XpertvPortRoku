/** Ejercita miniaturas de episodios en la ficha real, sin abrir URLs. */
import assert from "node:assert/strict";
import { runDirectedBrs } from "./directed_brs.mjs";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

const [source,brs]=process.argv.slice(2);
assert.ok(source && brs);
const read=p=>readFileSync(join(source,p),"utf8");
const routine=(code,name)=>{
  const match=code.match(new RegExp("^(sub|function) "+name+"\\([^\\n]*\\)[\\s\\S]*?^end \\1","m"));
  assert.ok(match,name);
  return match[0];
};
const home=read("components/HomeScreen/HomeScreen.brs");
const geometry=read("components/HomeScreen/VodDetailLayout.brs");
const theme=read("source/VisualTheme.brs");
const code=[
  ...["RenderVodDetail","RenderVodSeriesDetail","CloseVodDetail","EpisodeNumberText","HasPlayableEpisodeId"].map(n=>routine(home,n)),
  ...["VodPanoramicSources","ResolveVodDetailLayout","ResolveVodEpisodeCardViewport","VodEpisodeCardGeometry"].map(n=>routine(geometry,n)),
  read("source/VodMetadataPresentation.brs"),
  routine(read("source/ChannelUtilities.brs"),"SafeStr"),
  routine(theme,"Tern"),
  ...theme.split("\n").filter(line=>/^function THEME_/.test(line)),
  read("components/HomeScreen/CatalogPosterArtwork.brs").replaceAll('CreateObject("roSGNode", "Timer")',"FakeEpisodeTimer()"),
  ...["EpisodeArtworkStateFixture.brs","check_value.brs"].map(n=>readFileSync(new URL("../../../tests/roku/"+n,import.meta.url),"utf8")),
];
const temp=mkdtempSync(join(tmpdir(),"xpr-episode-artwork-"));
try {
  const file=join(temp,"Probe.brs");
  writeFileSync(file,code.join("\n"));
  const result=runDirectedBrs(brs,["-r",temp,file],{encoding:"utf8",timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status,0,result.stderr);
  assert.equal(result.stderr,"");
  process.stdout.write(result.stdout);
  assert.equal(result.stdout.match(/^PASS \{/gm)?.length,19);
  assert.doesNotMatch(result.stdout,/^FAIL \{/m);
} finally { rmSync(temp,{recursive:true,force:true}); }
