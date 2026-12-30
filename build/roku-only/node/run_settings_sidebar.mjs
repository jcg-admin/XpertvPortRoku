/** Verifica navegación de categorías de Ajustes con nodos sintéticos. */
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join, resolve} from "node:path";
const [source, brs] = process.argv.slice(2);
const code = readFileSync(join(source, "components/SettingsScreen.brs"), "utf8");
const names = ["onKeyEvent", "HandleSettingsActionKey", "HighlightSettings"];
const sections = names.map(name => code.match(new RegExp("^(sub|function) "+name+"\\([^\\r\\n]*\\)[\\s\\S]*?^end \\1","m"))?.[0]).filter(Boolean);
const helper = readFileSync(join(source, "source/SettingsOptionNavigation.brs"), "utf8");
const files = ["SettingsSidebarFixture.brs", "check_value.brs"].map(name => readFileSync(new URL("../../../tests/roku/"+name,import.meta.url),"utf8"));
const lab = mkdtempSync(join(tmpdir(),"xpr-settings-sidebar-"));
try {
  const script = join(lab,"Test.brs");
  writeFileSync(script,[...sections,helper,...files].join("\n"));
  const result = runDirectedBrs(brs,["-r",lab,script],{encoding:"utf8",timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status,0,result.stderr);
  assert.equal(result.stderr,"");
  console.log(result.stdout.trim());
  assert.deepEqual([...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(m=>m[1]),Array(21).fill("PASS"));
} finally { rmSync(lab,{recursive:true,force:true}); }
