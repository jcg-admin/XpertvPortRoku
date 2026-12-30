/** Ejecuta la selección manual real sin decodificador ni dispositivo. */
import assert from "node:assert/strict";
import { runDirectedBrs } from "./directed_brs.mjs";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

const [source, interpreter, phase] = process.argv.slice(2);
assert.ok(source && interpreter && ["red", "green", "menu-red", "menu-green", "route-red", "route-green", "ownership-red", "ownership-green"].includes(phase));
const code = readFileSync(join(source, "components/VideoPlayer/VideoPlayer.brs"), "utf8");
const ownership = phase.startsWith("ownership-");
const route = phase.startsWith("route-");
const menu = phase.startsWith("menu-") || route;
const method = code.match(/^sub ApplyAudioChoice\([^\n]*\n[\s\S]*?^end sub/m)?.[0];
assert.ok(method);
const preference = readFileSync(join(source, "components/VideoPlayer/audio/NativeAudioPreference.brs"), "utf8");
const selectedPreference = ["RememberNativeAudioRequest", "NativeAudioLanguageIdentity",
  "ConfirmNativeAudioPreference", "OwnsNativeAudioPreference"]
  .map(name => preference.match(new RegExp(`^(sub|function) ${name}\\([^\\n]*\\n[\\s\\S]*?^end \\1\r?$`, "mi"))?.[0])
  .filter(Boolean);
const read = (name) => readFileSync(new URL(name, import.meta.url), "utf8");
const work = mkdtempSync(join(tmpdir(), "xpr-native-audio-request-"));
try {
  const entry = join(work, "Probe.brs");
  writeFileSync(entry, [method, ...selectedPreference, `function CheckAudioRoutes() as Boolean\nreturn ${route}\nend function`, read("NativeAudioRequestFixture.brs"),
    `function CheckNativeAudioOwnership() as Boolean\nreturn ${ownership}\nend function`,
    readFileSync(join(source, "source/NativeAudioTracks.brs"), "utf8"),
    ...(menu ? [code.match(/^function GetAudioChoices\([^\n]*\n[\s\S]*?^end function/m)?.[0],
      read("NativeAudioMenuConfirmationFixture.brs")] : ["sub CheckMenuConfirmation()\nend sub"]),
    read("../../../tests/roku/check_value.brs")].join("\n"));
  const result = runDirectedBrs(interpreter, ["-r", work, entry],
    { encoding: "utf8", timeout: 15000 });
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const observed = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((row) => row[1]);
  assert.deepEqual(observed, phase === "red"
    ? ["FAIL", "FAIL", "PASS", "PASS", "PASS"] : [...Array(5).fill("PASS"), ...(ownership ? (phase === "ownership-red" ? ["FAIL", "FAIL", "PASS"] : Array(3).fill("PASS")) : []), ...(menu ? (phase === "menu-red"
      ? ["FAIL", "FAIL", "PASS", "PASS"] : Array(4).fill("PASS")) : []), ...(route ? (phase === "route-red"
      ? ["FAIL", "FAIL", "FAIL", "FAIL", "PASS", "PASS"] : Array(6).fill("PASS")) : []), ...(route ? ["PASS", "PASS"] : [])]);
} finally {
  rmSync(work, { recursive: true, force: true });
}
