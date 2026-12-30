import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

function routine(data, symbol) {
  const pattern = new RegExp(`^(sub|function) ${symbol}\\([^\\n]*\\n[\\s\\S]*?^end \\1\\r?$`, "gmi");
  const matches = [...data.matchAll(pattern)];
  assert.equal(matches.length, 1, symbol);
  return matches[0][0];
}

const [source, brs, phase = "green"] = process.argv.slice(2);
assert.ok(source && brs, "Usage: node run_native_audio_preference.mjs SOURCE BRS");
const read = (path) => readFileSync(join(source, path), "utf8");
const audio = read("components/VideoPlayer/audio/NativeAudioPreference.brs");
const player = read("components/VideoPlayer/VideoPlayer.brs");
const metadata = read("components/VideoPlayer/audio/VodAudioPreference.brs");
const standardFixture = readFileSync(new URL("NativeAudioPreferenceFixture.brs", import.meta.url), "utf8");
const shapeFixture = new URL("../../../tests/roku/NativeAudioRosterShapeTests.brs", import.meta.url);
const effective = phase === "effective";
const numeric = phase.startsWith("numeric-");
const shape = phase === "shape" || numeric;
const duplicates = phase.startsWith("duplicates-");
const regionalConflict = phase.startsWith("regional-conflict-");
const foreign = phase.startsWith("foreign-");
const mixedRank = phase.startsWith("mixed-rank-");
const anchor = phase.startsWith("anchor-");
const language = phase.startsWith("language-");
const parts = [
  'function AudioLanguagePreference() as String\nreturn "automatic"\nend function',
  `function CheckNumericAudioIdentity() as Boolean\nreturn ${numeric}\nend function`,
  `function CheckMixedRankTags() as Boolean\nreturn ${mixedRank}\nend function`,
  `function CheckExplicitRosterLanguages() as Boolean\nreturn ${language}\nend function`,
  `function CheckAudioRosterAnchor() as Boolean\nreturn ${anchor}\nend function`,
  `function CheckForeignAudioConflict() as Boolean\nreturn ${foreign}\nend function`,
  `function CheckRegionalAudioConflict() as Boolean\nreturn ${regionalConflict}\nend function`,
  `function CheckDuplicateAudioCandidates() as Boolean\nreturn ${duplicates}\nend function`,
  ...(audio.includes("function NativeAudioLanguageRank(") ? [routine(audio, "NativeAudioLanguageRank")] : []),
  ...["OnAvailableAudioTracks", "AutoSelectSpanishAudio", "NativeAudioOrdinalMetadataMatches"]
    .filter((name) => name !== "NativeAudioOrdinalMetadataMatches" || audio.includes("function NativeAudioOrdinalMetadataMatches("))
    .map((name) => routine(audio, name)),
  ...["GetActiveAudioTrackId",
    "VodVariantAudioTokens"].map((name) => routine(player, name)),
  ...["AudioTokenPenalty", "SplitVodAudioMetadata"].map((name) => routine(metadata, name)),
  routine(read("source/ChannelUtilities.brs"), "SafeStr"),
  read("source/NativeAudioTracks.brs"),
  ...(effective ? [
    ...["GetAudioChoices", "VodMenuSourcePending", "VodVariantLabel", "LangName", "SingleLangName",
      "OnAudioFormat", "OwnsVideoFormatEvent"].map(name => routine(player, name)),
    standardFixture.split("sub Main()")[0],
    readFileSync(new URL("EffectiveNativeAudioFixture.brs", import.meta.url), "utf8"),
  ] : []),
  ...(shape ? [routine(player, "GetAudioChoices"),
    ...(player.includes("function VodMenuSourcePending(") ? [routine(player, "VodMenuSourcePending")] : []),
    standardFixture.split("sub Main()")[0], readFileSync(shapeFixture, "utf8")] : effective ? [] : [standardFixture]),
  readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8"),
];
const dir = mkdtempSync(join(tmpdir(), "xpr-native-audio-preference-"));
try {
  const program = join(dir, "probe.brs");
  writeFileSync(program, parts.join("\n"));
  const result = spawnSync(resolve(brs), ["-r", dir, program], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((match) => match[1]);
  if (effective) {
    assert.deepEqual(outcomes, Array(6).fill("PASS"));
    assert.match(result.stdout, /^FAILURES= 0\s*$/m);
    assert.equal((result.stdout.match(/^\[XuperAudio\] /gm) ?? []).length, 1);
  } else if (shape) {
    assert.deepEqual(outcomes, [...Array(7).fill("PASS"), ...(numeric ? [phase === "numeric-red" ? "FAIL" : "PASS", "PASS", "PASS"] : [])]);
    assert.match(result.stdout, new RegExp(`FAILURES= ${phase === "numeric-red" ? 1 : 0}\\s*$`));
  } else {
    assert.ok(["red", "red-preinstall", "red-language", "red-roster", "red-region", "red-tie", "red-ordinal-conflict", "green", "duplicates-red", "duplicates-green", "regional-conflict-red", "regional-conflict-green", "foreign-red", "foreign-green", "anchor-red", "anchor-green", "language-red", "language-green", "mixed-rank-red", "mixed-rank-green"].includes(phase));
    const profile = phase === "red-ordinal-conflict" || duplicates || regionalConflict || foreign || mixedRank || anchor || language ? "green" : phase;
    const expected = [...Array(8).fill("PASS"),
      profile === "red-preinstall" ? "FAIL" : "PASS",
      (profile === "green" || profile === "red-region" || profile === "red-tie") || profile === "red-language" || profile === "red-roster" ? "PASS" : "FAIL",
      profile === "red-preinstall" ? "FAIL" : "PASS",
      ...Array(2).fill((profile === "green" || profile === "red-region" || profile === "red-tie") || profile === "red-roster" ? "PASS" : "FAIL"),
      (profile === "green" || profile === "red-region" || profile === "red-tie") ? "PASS" : "FAIL", (profile === "green" || profile === "red-region" || profile === "red-tie") ? "PASS" : "FAIL",
      ...Array(2).fill(profile === "green" || profile === "red-tie" ? "PASS" : "FAIL"),
      profile === "green" ? "PASS" : "FAIL", "PASS"];
    if (mixedRank) expected.push("PASS", ...Array(2).fill(phase === "mixed-rank-red" ? "FAIL" : "PASS"), "PASS");
    else if (language) expected.push("PASS", phase === "language-red" ? "FAIL" : "PASS", "PASS", "PASS");
    else if (anchor) expected.push("PASS", ...Array(2).fill(phase === "anchor-red" ? "FAIL" : "PASS"));
    else if (foreign) expected.push("PASS", phase === "foreign-red" ? "FAIL" : "PASS", "PASS");
    else if (regionalConflict) expected.push("PASS", phase === "regional-conflict-red" ? "FAIL" : "PASS", "PASS");
    else if (duplicates) expected.push("PASS", ...Array(2).fill(phase === "duplicates-red" ? "FAIL" : "PASS"));
    else if (phase === "green" || phase === "red-ordinal-conflict") expected.push(phase === "green" ? "PASS" : "FAIL");
    else expected.push("FAIL");
    assert.deepEqual(outcomes, expected);
    assert.match(result.stdout, new RegExp(`FAILURES= ${outcomes.filter(x => x === "FAIL").length}\\s*$`));
  }
  console.log(`SUMMARY ${phase} ${outcomes.filter(x => x === "PASS").length} PASS ${outcomes.filter(x => x === "FAIL").length} FAIL`);
} finally {
  rmSync(dir, {recursive: true, force: true});
}
