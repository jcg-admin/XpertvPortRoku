import {settingsMember} from "./settings_source_locator.mjs";
/** Verifica conteos locales sin devolver títulos ni modificar el registro. */
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import {mkdtempSync, readFileSync, writeFileSync, rmSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
const [source, brs, phase="green"] = process.argv.slice(2);
assert.ok(["green","boundary-red","view-red"].includes(phase));
const temp = mkdtempSync(join(tmpdir(), "xpr-settings-storage-diagnostic-"));
try {
  const program = join(temp, "Probe.brs");
  const read = name => readFileSync(new URL("../../../tests/roku/" + name, import.meta.url), "utf8");
  const code = readFileSync(settingsMember(source,"SettingsStoragePresentation.brs"),"utf8");
  const legacy = read("SettingsStorageDiagnosticFixture.brs");
  function run(body, count, failed) {
    writeFileSync(program,[code,body,read("check_value.brs")].join("\n"));
    const result = runDirectedBrs(brs,["-r",temp,program],{encoding:"utf8",timeout:15000});
    assert.ifError(result.error);
    assert.equal(result.status,0,result.stderr);
    console.log(result.stdout.trim());
    if (phase === "boundary-red") {
      assert.match(result.stderr,/Argument 's' must be of type String, but received Invalid/);
      assert.equal([...result.stdout.matchAll(/^FAIL \{/gm)].length,5);
      return;
    }
    assert.equal(result.stderr,"");
    assert.equal([...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].length,count);
    assert.equal([...result.stdout.matchAll(/^FAIL \{/gm)].length,failed);
    assert.match(result.stdout,new RegExp("FAILURES= "+failed));
  }
  if (phase === "green") run(legacy,11,0);
  if (phase !== "view-red") run(legacy.replace("sub Main()", "sub LegacyMain()")+"\n"+read("SettingsStorageBoundaryTests.brs"),6,0);
  if (phase !== "boundary-red") {
    const settings = readFileSync(settingsMember(source,"SettingsScreen.brs"),"utf8");
    const routines = ["RefreshSettingsStorage","ShowTemporaryCacheResult"].map(name => {
      const match = settings.match(new RegExp("^sub "+name+"\\([^\\r\\n]*\\)[\\s\\S]*?^end sub","m"));
      assert.ok(match,name);
      return match[0].replace('CreateObject("roRegistrySection", "jglcustoms")',"SampleStorageRegistry()");
    });
    run(legacy.replace("sub Main()", "sub LegacyMain()")+"\n"+routines.join("\n")+"\n"+read("SettingsStorageViewTests.brs"),3,phase === "view-red" ? 3 : 0);
  }
} finally { rmSync(temp, {recursive: true, force: true}); }
