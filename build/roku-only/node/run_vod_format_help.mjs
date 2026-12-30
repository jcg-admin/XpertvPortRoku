/** Verifica el texto y las acciones del error VOD con nodos sintéticos. */
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

const [source, brs, phase = "green"] = process.argv.slice(2);
assert.ok(["green", "timeout-red", "four-k-help", "denial-red", "denial-green", "focus-green"].includes(phase));
assert.ok(source && brs, "Usage: run_vod_format_help.mjs <source> <brs>");
const home = readFileSync(join(source, "components/HomeScreen/HomeScreen.brs"), "utf8");
const utils = readFileSync(join(source, "source/ChannelUtilities.brs"), "utf8");
const render = home.match(/^sub RenderVodErrorPanel\([^\n]*\)[\s\S]*?^end sub/m);
const safeStr = utils.match(/^function SafeStr\([^\n]*\)[\s\S]*?^end function/m);
assert.ok(render && safeStr);
const component = readFileSync(join(source, "components/HomeScreen/PlaybackErrorDialog/PlaybackErrorDialog.brs"), "utf8");
const xml = readFileSync(join(source, "components/HomeScreen/PlaybackErrorDialog/PlaybackErrorDialog.xml"), "utf8");
assert.match(xml, /<component name="PlaybackErrorDialog"/);
assert.match(xml, /<function name="SetPlaybackError"/);
for (const [, id] of component.matchAll(/FindNode\("([^"]+)"\)/g)) {
  assert.ok(xml.includes('id="' + id + '"'), id);
}
if (phase === "focus-green") {
  for (const id of ["retry","back"]) {
    const rect=xml.match(new RegExp('<Rectangle id="'+id+'Fill" translation="([^"]+)" width="(\\d+)" height="(\\d+)"'));
    const frame=xml.match(new RegExp('<FocusFrame id="'+id+'Focus" translation="([^"]+)" frameWidth="(\\d+)" frameHeight="(\\d+)"'));
    assert.ok(rect && frame,"Explicit rectangular focus "+id);
    assert.deepEqual(rect.slice(1),frame.slice(1));
  }
}
const help = readFileSync(join(source, "components/HomeScreen/PlaybackErrorDialog/HelpContent.brs"), "utf8");
const work = mkdtempSync(join(tmpdir(), "xpr-vod-format-help-"));
try {
  const program = join(work, "Probe.brs");
  const fixtures = ["VodFormatHelpFixture.brs", "check_value.brs"].map(name =>
    readFileSync(new URL("../../../tests/roku/" + name, import.meta.url), "utf8"));
  writeFileSync(program, [`function IncludeErrorFocus() as Boolean\nreturn ${phase === "focus-green"}\nend function`, `function IncludeAccessHelp() as Boolean\nreturn ${phase.startsWith("denial-")}\nend function`, `function IncludeFourKHelp() as Boolean\nreturn ${phase === "four-k-help"}\nend function`, render[0], safeStr[0], help, component, ...fixtures].join("\n"));
  const result = runDirectedBrs(brs, ["-r", work, program], {encoding:"utf8", timeout:15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  assert.deepEqual([...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(row => row[1]),
    [...Array(9).fill("PASS"), ...Array(3).fill(phase === "timeout-red" ? "FAIL" : "PASS"), ...Array(phase === "focus-green" ? 2 : 0).fill("PASS"), ...Array(phase === "four-k-help" ? 3 : 0).fill("PASS"), ...Array(phase.startsWith("denial-") ? 1 : 0).fill(phase === "denial-red" ? "FAIL" : "PASS")]);
  assert.match(result.stdout, new RegExp("^FAILURES= " + (phase === "timeout-red" ? 3 : phase === "denial-red" ? 1 : 0) + "\\s*$", "m"));
} finally {
  rmSync(work, {recursive:true, force:true});
}
