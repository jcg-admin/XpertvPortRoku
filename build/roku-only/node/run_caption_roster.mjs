/** Ejecuta el contrato de selección de subtítulos sobre las fuentes completas. */
import assert from "node:assert/strict";
import {mkdtempSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join, resolve} from "node:path";
import {fileURLToPath} from "node:url";
import {runDirectedBrs} from "./directed_brs.mjs";

const [source, brs, phase = "green"] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green", "restore-red", "restore-green", "override-red", "override-green", "roster-confirmation-red", "roster-confirmation-green","overtaken-red","same-language-red", "regional-red", "regional-green", "retired-red", "retired-green"].includes(phase));
const tests = fileURLToPath(new URL("../../../tests/roku/", import.meta.url));
const work = mkdtempSync(join(tmpdir(), "xpr-caption-roster-"));
try {
  writeFileSync(join(work, "manifest"), "title=Caption Selection Fixture\nmajor_version=1\n");
  const phaseFile = join(work, "CaptionRestorePhase.brs");
  writeFileSync(phaseFile, `function CheckCaptionRegionalRestore() as Boolean\nreturn ${phase.startsWith("regional-")}\nend function\nfunction CheckCaptionRestore() as Boolean\nreturn ${phase.startsWith("restore-")}\nend function\nfunction CheckCaptionRemember() as Boolean\nreturn ${phase === "restore-green"}\nend function\nfunction CheckCaptionOverride() as Boolean\nreturn ${phase.startsWith("override-")}\nend function\nfunction CheckOvertakenCaption() as Boolean\nreturn ${phase === "roster-confirmation-green" || phase === "overtaken-red"}\nend function\nfunction CheckCaptionRosterConfirmation() as Boolean\nreturn ${(phase.startsWith("roster-confirmation-") || phase === "overtaken-red")}\nend function\nfunction CheckSameLanguageCaptions() as Boolean\nreturn ${phase === "green" || phase === "same-language-red"}\nend function\nfunction CheckRendererRetirement() as Boolean\nreturn ${phase.startsWith("retired-")}\nend function\n`);
  const files = [
    phaseFile, join(tests, "check_value.brs"),
    resolve(source, "source/ChannelUtilities.brs"),
    resolve(source, "components/VideoPlayer/subtitles/CaptionTrackSelection.brs"),
    join(tests, "CaptionRosterShapeTests.brs"),
  ];
  const run = runDirectedBrs(brs, ["-r", work, ...files], {encoding:"utf8", timeout:15000});
  assert.ifError(run.error);
  assert.equal(run.status, 0, run.stderr);
  assert.equal(run.stderr, "");
  process.stdout.write(run.stdout);
  const outcomes = [...run.stdout.matchAll(/^(PASS|FAIL) (\{.*\})$/gm)].map(
    ([, status, row]) => [status, JSON.parse(row).label]);
  assert.equal(outcomes.length, phase === "green" || phase === "same-language-red" ? 30 : phase === "restore-green" ? 38 : phase === "restore-red" ? 31 : phase.startsWith("override-") ? 33 : (phase === "roster-confirmation-green" || phase === "overtaken-red") ? 46 : phase === "roster-confirmation-red" ? 40 : phase.startsWith("regional-") ? 32 : phase.startsWith("retired-") ? 37 : 28);
  const expected = phase === "retired-red" ? ["Renderer error before terminal notice cannot confirm captions","Renderer error cannot refresh the caption menu","Stopped renderer cannot restore a prior caption choice","Stopped renderer offers no native or external caption rows","Finished renderer before controller transition rejects native choice","Retired renderer cannot turn off the global system caption mode"] : phase === "overtaken-red" ? ["Late effective notice cannot confirm an overtaken caption","Overtaken caption cannot override successor","System Off before its notice cannot confirm effective caption","External overlay cannot confirm effective native caption","Retired effective caption cannot confirm the new request"] : phase === "regional-red" ? ["Equivalent regional caption aliases restore only the requested track","Equivalent caption language candidates are ambiguous"] : phase === "same-language-red" ? ["Equal native caption labels are visually distinguishable"] : phase === "red" ? [
    "System selected native track is active without local request",
    "System caption mode On does not report Off",
    "System Off overrides a previous native selection",
    "Remembered native track is not displayed as active when disabled",
    "Conditional caption mode keeps the system track selected",
    "Mute caption mode keeps the system track selected",
    "External overlay does not also mark a native track",
  ] : phase === "restore-red" ? ["Owned effective caption confirms selected language even with menu closed","Confirmed caption is restored on successor without changing conditional mode","System Off revokes restoration without writing another track"] : phase === "override-red" ? ["New matching requested and effective caption revokes app ownership","Superseded caption preference cannot overwrite next owned source or mode"] : phase === "roster-confirmation-red" ? ["Owned late caption roster confirms the effective ID and language", "Confirmed caption is restored without changing conditional mode"] : [];
  assert.deepEqual(outcomes.filter(([status]) => status === "FAIL").map(([, label]) => label), expected);
  assert.match(run.stdout, new RegExp("FAILURES= *" + expected.length + "\\s*$"));
} finally {
  rmSync(work, {recursive:true, force:true});
}
