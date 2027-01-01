/** Ejecuta el propietario SceneGraph real sin conexión al proveedor. */
import assert from "node:assert/strict";
import {mkdtempSync,readFileSync,rmSync,writeFileSync} from "node:fs";
import {join} from "node:path";
import {tmpdir} from "node:os";
import {runDirectedBrs} from "./directed_brs.mjs";

const [source,brs]=process.argv.slice(2);
const read=path=>readFileSync(join(source,path),"utf8");
const xml=read("components/SearchScreen/SearchRequestOwner.xml");
const homeXml=read("components/HomeScreen/HomeScreen.xml");
const catalog=read("components/HomeScreen/SearchCatalog.brs");
const adapter=read("components/HomeScreen/SearchRequestOwnerAdapter.brs");
assert.match(xml,/<component name="SearchRequestOwner" extends="Group">/);
assert.match(xml,/id="control"[^>]*onChange="OnSearchControl"/);
assert.match(xml,/name="ConfigureSearchRequest"/);
assert.match(homeXml,/pkg:\/components\/HomeScreen\/SearchRequestOwnerAdapter\.brs/);
assert.match(adapter,/CreateChild\("SearchRequestOwner"\)/);
assert.match(adapter,/RemoveChild\(owner\)/);
assert.doesNotMatch(catalog,/Api_OpTask\("search"/);
assert.match(catalog,/wireQuery = m\.searchQuery\s+if m\.searchAlternateQuery <> invalid then wireQuery = m\.searchAlternateQuery\s+m\.searchTask = CreateSearchRequestOwner\(wireQuery, page, m\.searchViewScope, m\.searchViewCatalogContext\)/);
assert.match(catalog,/m\.searchQuery = term\s+m\.searchAlternateQuery = invalid/);
assert.match(catalog,/if admission\.emptyConfirmed = true and page = 1 and m\.searchAlternateQuery = invalid and m\.searchViewScopeBound = true and not SearchViewContextChanged\(\)/);
assert.match(catalog,/if alternate <> m\.searchQuery\s+m\.searchAlternateQuery = alternate\s+LoadSearchPage\(1\)/);
const root=mkdtempSync(join(tmpdir(),"xpr-search-screen-owner-"));
try {
 const script=join(root,"probe.brs");
 const fixture=name=>readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8");
 writeFileSync(script,[read("source/VodCatalogPageNumber.brs"),read("components/SearchScreen/SearchRequestOwner.brs"),fixture("SearchScreenOwnerFixture.brs"),fixture("check_value.brs")].join("\n"));
 const result=runDirectedBrs(brs,["-r",root,script],{encoding:"utf8",timeout:15000});
 assert.ifError(result.error);assert.equal(result.status,0,result.stderr);assert.equal(result.stderr,"");
 process.stdout.write(result.stdout);
 assert.equal(result.stdout.match(/^PASS /gm)?.length,39);
 assert.doesNotMatch(result.stdout,/^FAIL /m);
 const routine = name => {
   const match=catalog.match(new RegExp("^(sub|function) "+name+"\\([^\\n]*\\)[\\s\\S]*?^end \\1","m"));
   assert.ok(match,name);return match[0];
 };
 const common=fixture("SearchScreenOwnerFixture.brs").split("sub Main()")[0];
 // brs ejecuta un único ámbito global; en este doble de dos nodos se
 // enlazan las llamadas internas a su propia instancia, como hace SceneGraph.
 const bound=read("components/SearchScreen/SearchRequestOwner.brs")
   .replace(/^(\s+)(StartSearchTransport|RetireSearchTransport)\(/gm,"$1m.$2(")
   .replace(/(if not )TakeSearchTransport\(/g,"$1m.TakeSearchTransport(")
   .replace(/(task = )Api_OpTask\(/g,"$1m.Api_OpTask(")
   .replace(/(if (?:not )?)SearchTransportContextCurrent\(/g,"$1m.SearchTransportContextCurrent(")
   .replace(/= (CurrentPortalCatalogContext|CurrentWatchScope)\(/g,"= m.$1(");
 writeFileSync(script,[read("source/VodCatalogPageNumber.brs"),bound,adapter,
   ...["LoadSearchPage","TakeOwnedSearchTask","RetireSearchTask"].map(routine),
   common,fixture("SearchScreenBridgeFixture.brs"),fixture("check_value.brs")].join("\n"));
 const bridge=runDirectedBrs(brs,["-r",root,script],{encoding:"utf8",timeout:15000});
 assert.ifError(bridge.error);assert.equal(bridge.status,0,bridge.stderr);assert.equal(bridge.stderr,"");
 process.stdout.write(bridge.stdout);
 assert.equal(bridge.stdout.match(/^PASS /gm)?.length,20);
 assert.doesNotMatch(bridge.stdout,/^FAIL /m);

} finally {rmSync(root,{recursive:true,force:true});}
