import {settingsMember} from "./settings_source_locator.mjs";
/** Contrasta el texto de Ajustes con roAppInfo sintético, sin dispositivo. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [source, brs] = process.argv.slice(2);
const read = (name) => readFileSync(join(source, name), "utf8");
const fixture = (name) => readFileSync(new URL("../../../tests/roku/" + name, import.meta.url), "utf8");
const xml = readFileSync(settingsMember(source,"SettingsScreen.xml"),"utf8");
const settings = readFileSync(settingsMember(source,"SettingsScreen.brs"),"utf8");
const reused = /<AppIdentityLabel id="appVersion"/.test(xml);
if (xml.includes('id="categoryPanel7"')) {
  assert.match(xml, /id="appVersion" translation="\[1300,950\]" width="548" horizAlign="right" color="0xA4DEFFB3"/);
} else {
  assert.match(xml, /id="appVersion" translation="\[830,965\]" width="900" horizAlign="right" color="0xA4DEFFB3"/);
}
const routine = (code, name) => {
  const match = code.match(new RegExp("^sub " + name + "\\([^\\n]*\\n[\\s\\S]*?^end sub", "m"));
  assert.ok(match, name);
  return match[0];
};
let parts;
if (reused) {
  assert.doesNotMatch(xml, /AppTitleVersionLabel\.brs/);
  assert.doesNotMatch(settings, /FindNode\("appVersion"\)/);
  assert.match(read("components/AppIdentityLabel.xml"), /extends="Label"/);
  parts = [
    routine(read("components/AppIdentityLabel.brs"), "init").replace("sub init()", "sub InitIdentityView()"),
    "sub PresentSettingsIdentity(label as Object, settings as Object)\nm.top = label\nInitIdentityView()\nend sub",
  ];
} else {
  assert.match(xml, /<Label id="appVersion"/);
  const stubbed = fixture("SettingsConnectionTests.brs").split("sub Main()")[0]
    .replace(/^function ReadAppTitleVersionLabel\([^\n]*\n[\s\S]*?^end function\n/m, "");
  parts = [
    routine(settings, "OnSettingsShown"),
    routine(settings, "ShowConnectionSnapshot"),
    stubbed,
    "sub PresentSettingsIdentity(label as Object, settings as Object)\nm.top = settings\nOnSettingsShown({GetData:FixtureVisibility,shown:true})\nend sub",
  ];
}
const sandbox = mkdtempSync(join(tmpdir(), "xpr-settings-identity-"));
try {
  writeFileSync(join(sandbox, "manifest"), "title=Identity view test\nmajor_version=1\n");
  const file = join(sandbox, "probe.brs");
  writeFileSync(file, [
    ...parts.map((body) => body.replaceAll('CreateObject("roAppInfo")', "FixtureAppInfo()")
      .replaceAll('CreateObject("roDeviceInfo")', "FixtureNetwork()")),
    read("source/AppTitleVersionLabel.brs"),
    fixture("SettingsIdentityViewTests.brs"),
    fixture("check_value.brs"),
  ].join("\n"));
  const result = spawnSync(resolve(brs), ["-r", sandbox, file], { encoding: "utf8", timeout: 15000 });
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  assert.equal(result.stdout.match(/^PASS /gm)?.length, 3);
  assert.match(result.stdout, /FAILURES= 0\s*$/);
} finally {
  rmSync(sandbox, { recursive: true, force: true });
}
