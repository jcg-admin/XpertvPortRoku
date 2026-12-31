import {settingsMember} from "./settings_source_locator.mjs";
/** Contrasta el texto productivo con los datos de dispositivo sintéticos. */
import assert from "node:assert/strict";
import {mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
import {runDirectedBrs} from "./directed_brs.mjs";

const [source, brs, phase="green"] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green", "capability-red"].includes(phase));
const read = path => readFileSync(join(source, path), "utf8");
function routine(code, name) {
  const match = code.match(new RegExp("^(function|sub) " + name +
    "\\([^\\r\\n]*\\)[\\s\\S]*?^end \\1", "m"));
  assert.ok(match, name);
  return match[0];
}
const fixture = name => readFileSync(new URL("../../../tests/roku/" + name, import.meta.url), "utf8");
const screen = readFileSync(settingsMember(source,"SettingsScreen.brs"),"utf8");
const hardware = read("source/HardwareCapabilities.brs");
const utilities = read("source/ChannelUtilities.brs");
const work = mkdtempSync(join(tmpdir(), "xpr-device-presentation-"));
try {
  const program = join(work, "probe.brs");
  const legacy = [
    routine(screen, "OnSettingsShown").replaceAll('CreateObject("roDeviceInfo")', "FixtureNetwork()"),
    routine(screen, "CodecMarkColor"),
    ...["Hardware_Mark", "HardwareSupportStatusText"].map(name => routine(hardware, name)),
    routine(utilities, "SafeStr"),
    routine(read("source/VisualTheme.brs"), "Tern"),
    readFileSync(settingsMember(source,"SettingsCodecPresentation.brs"),"utf8"),
    fixture("SettingsDevicePresentationTests.brs"),
    fixture("check_value.brs")
  ];
  if (phase !== "capability-red") {
  writeFileSync(program,legacy.join("\n"));
  const result = runDirectedBrs(brs, ["-r", work, program], {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) (\{.*\})$/gm)].map(
    ([, state, data]) => [state, JSON.parse(data).label]);
  assert.equal(outcomes.length, 17);
  assert.deepEqual(outcomes.map(([state]) => state), Array(17).fill(phase === "red" ? "FAIL" : "PASS"));
  const xml = readFileSync(settingsMember(source,"SettingsScreen.xml"),"utf8");
  const attributes = id => {
    const element = xml.match(new RegExp('<(?:Label|Rectangle) id="' + id + '" ([^>]+)>'));
    assert.ok(element, id);
    return Object.fromEntries([...element[1].matchAll(/([A-Za-z]+)="([^"]*)"/g)].map(([, k, v]) => [k, v]));
  };
  const info = attributes("deviceInfo");
  const audio = attributes("audioCapability");
  const optionWidths = [0,1,2,3].map(index => attributes("opt" + index).width);
  const layout = [
    Number(info.height) >= 90,
    Number(audio.width) >= (xml.includes('id="categoryPanel1"') ? 1200 : 1400),
    new Set(optionWidths).size === 1,
  ];
  assert.deepEqual(layout, Array(3).fill(phase === "green"));
  console.log("DEVICE_LAYOUT " + layout.map(ok => ok ? "PASS" : "FAIL").join(" "));
  }
  if (phase !== "red") {
    writeFileSync(program, [...["Hardware_Decode","Hardware_CodecSupported","Hardware_VariantSupported","HardwareSupportStatusText"].map(name=>routine(hardware,name)),
      routine(hardware,"Hardware_Detect").replace('CreateObject("roDeviceInfo")',"ProbeDevice()"),
      routine(utilities,"SafeStr"),readFileSync(settingsMember(source,"SettingsCodecPresentation.brs"),"utf8"),
      fixture("SettingsCapabilityBoundaryTests.brs"),fixture("check_value.brs")].join("\n"));
    const result = runDirectedBrs(brs,["-r",work,program],{encoding:"utf8",timeout:15000});
    assert.ifError(result.error);
    assert.equal(result.status,0,result.stderr);
    assert.equal(result.stderr,"");
    process.stdout.write(result.stdout);
    const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) (\{.*\})$/gm)].map(([,state])=>state);
    assert.equal(outcomes.length,15);
    assert.equal(outcomes.filter(state=>state==="FAIL").length,phase==="capability-red"?8:0);
  }
} finally {
  rmSync(work, {recursive:true, force:true});
}
