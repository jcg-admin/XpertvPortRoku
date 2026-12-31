import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { existsSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
import { fileURLToPath } from "node:url";

function routine(data, symbol) {
  const pattern = new RegExp(`^(sub|function) ${symbol}\\([^\\n]*\\n[\\s\\S]*?^end \\1\\r?$`, "gmi");
  const matches = [...data.matchAll(pattern)];
  assert.equal(matches.length, 1, symbol);
  return matches[0][0];
}

const [source, brs, phase] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green", "owner-red", "owner-green", "owner-admission-red"].includes(phase),
  "Usage: node run_caption_switch.mjs SOURCE BRS green|red|owner-green|owner-red|owner-admission-red");
const read = (...names) => {
  const available = names.map((name) => join(source, name)).filter(existsSync);
  assert.equal(available.length, 1, "Missing or ambiguous source: " + names.join(", "));
  return readFileSync(available[0], "utf8");
};
const owner = join(source, "components/VideoPlayer/subtitles/CaptionTrackSelection.brs");
const captions = existsSync(owner) ? readFileSync(owner, "utf8") : read("components/VideoPlayer/VideoPlayer.brs");
const parts = [routine(captions, "ApplySubChoice"),
  readFileSync(new URL("caption_switch_fixture.brs", import.meta.url), "utf8"),
  readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8")];
for (const name of ["CaptionFieldText", "CaptionTrackId", "CaptionIdentityCounts", "CaptionRendererRetired",
  "NativeCaptionLanguageIdentity", "RememberNativeCaptionRequest", "OwnsNativeCaptionPreference", "ConfirmNativeCaptionPreference"]) {
  if (captions.includes("function " + name + "(") || captions.includes("sub " + name + "(")) parts.push(routine(captions, name));
}
parts.push(`function CheckCurrentNativeAdmission() as Boolean\nreturn ${phase === "owner-green" || phase === "owner-admission-red"}\nend function`);
const dir = mkdtempSync(join(tmpdir(), "xpr-caption-switch-"));
try {
  const fixture = parts[1];
  if (!phase.startsWith("owner-")) {
    parts[1] = fixture.replace(/    m.osdMode = "vod"[\s\S]*?(?=    print "FAILURES=")/, "");
  }
  const program = join(dir, "probe.brs");
  writeFileSync(program, parts.join("\n"));
  const result = spawnSync(resolve(brs), ["-r", dir, program], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((match) => match[1]);
  const owner = phase.startsWith("owner-");
  const fails = phase === "red" ? 1 : phase === "owner-red" || phase === "owner-admission-red" ? 2 : 0;
  assert.deepEqual(outcomes, phase === "owner-admission-red" ? [...Array(8).fill("PASS"),"FAIL","FAIL"] : phase === "red" ? ["FAIL", "PASS", "PASS", "PASS"] : [...Array(4).fill("PASS"), ...(owner ? [phase === "owner-red" ? "FAIL" : "PASS", phase === "owner-red" ? "FAIL" : "PASS", "PASS"] : []), ...(phase === "owner-green" ? Array(3).fill("PASS") : [])]);
  if (phase === "owner-admission-red") assert.deepEqual([...result.stdout.matchAll(/^FAIL (\{.*\})$/gm)].map(row=>JSON.parse(row[1]).label),[
    "Missing native ID cannot discard the active SRT request", "Ambiguous native ID cannot discard the active SRT request"
  ]);
  assert.match(result.stdout, new RegExp(`FAILURES= ${fails}\\s*$`));
  console.log(`SUMMARY ${phase} ${outcomes.length-fails} PASS ${fails} FAIL`);
} finally {
  rmSync(dir, {recursive: true, force: true});
}
