import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import { existsSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

function routine(data, symbol) {
  const pattern = new RegExp(`^(sub|function) ${symbol}\\([^\\n]*\\n[\\s\\S]*?^end \\1\\r?$`, "gmi");
  const matches = [...data.matchAll(pattern)];
  assert.equal(matches.length, 1, symbol);
  return matches[0][0];
}

const [source, brs, phase = "green"] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green", "bounds-red", "bounds-green", "phases-red", "phases-green", "menu-red", "menu-green", "foreground-red", "foreground-green", "rebuffer-red", "rebuffer-green", "percentage-green"].includes(phase), "Usage: node run_playback_status_projection.mjs SOURCE BRS [red|green]");
const read = (path) => readFileSync(join(source, path), "utf8");
const player = read("components/VideoPlayer/PlaybackStatusProjection.brs");
const layout = read("components/VideoPlayer/VideoViewportLayout.brs");
const bounds = phase.startsWith("bounds-");
const spinnerNode = read("components/VideoPlayer/VideoPlayer.xml").match(/<LoadingIndicator id="spinner"[^>]*>/)?.[0];
const clip = spinnerNode?.match(/clippingRect="(\[[^"]+\])"/)?.[1] ?? "invalid";
const initialSpinner = spinnerNode?.match(/translation="(\[[^"]+\])"/)?.[1] ?? "invalid";
const overlayNode = read("components/VideoPlayer/VideoPlayer.xml").match(/<PlaybackStatusOverlay id="playbackStatus"[^>]*>/)?.[0];
const initialBand = overlayNode?.match(/translation="(\[[^"]+\])"/)?.[1] ?? "invalid";
const overlayPaths = ["components/VideoPlayer/PlaybackStatusOverlay.xml", "components/PlaybackStatusOverlay.xml"];
const matchingOverlays = overlayPaths.filter((path) => existsSync(join(source, path)));
assert.equal(matchingOverlays.length, 1, "Expected one playback overlay definition");
const overlay = read(matchingOverlays[0]);
const band = overlay.match(/<Rectangle width="(\d+)" height="(\d+)"/);
assert.ok(band);
const phases = phase.startsWith("phases-");
const hasHintAlias = /<field id="hint"[^>]*alias="hintLabel.text"/.test(overlay) && /<Label id="hintLabel"/.test(overlay);
const fixture = readFileSync(new URL("PlaybackStatusProjectionFixture.brs", import.meta.url), "utf8");
const menu = phase.startsWith("menu-");
const foreground = phase.startsWith("foreground-");
const playerMenu = phases || menu || foreground ? read("components/VideoPlayer/VideoPlayer.brs") : "";
const rebuffer = phase.startsWith("rebuffer-");
const percent = phase === "percentage-green";
const parts = [
  `function CheckBufferingPercentage() as Boolean\nreturn ${percent}\nend function`,
  ...(percent ? [player.includes("sub OnVideoBufferingStatus(") ? routine(player, "OnVideoBufferingStatus") : "sub OnVideoBufferingStatus(event as Object)\nend sub", routine(read("components/VideoPlayer/VideoPlayer.brs"), "ObserveVideoRenderer")] : []),
  `function CheckEstablishedRebuffer() as Boolean\nreturn ${rebuffer}\nend function`,
  ...(phases || menu || foreground ? [routine(playerMenu, "OpenPlayerMenu"), routine(playerMenu, "ClosePlayerMenu"),
    "sub RenderPlayerMenu()\nend sub", "sub RetireOsdTimer()\nend sub",
    "function Tern(condition as Boolean, yes as String, no as String) as String\nif condition then return yes\nreturn no\nend function"] : []),
  `function CheckForegroundOwner() as Boolean\nreturn ${foreground}\nend function`,
  `function CheckMenuOverlay() as Boolean\nreturn ${menu}\nend function`,
  `function CheckExpandedPhases() as Boolean\nreturn ${phases}\nend function`,
  `function HasOverlayHintField() as Boolean\nreturn ${hasHintAlias}\nend function`,
  `function CheckBounds() as Boolean\nreturn ${bounds}\nend function`,
  `function SpinnerClip() as Dynamic\nreturn ${clip}\nend function`,
  `function InitialSpinner() as Dynamic\nreturn ${initialSpinner}\nend function`,
  `function InitialBand() as Dynamic\nreturn ${initialBand}\nend function`,
  `function BandSize() as Object\nreturn [${band[1]},${band[2]}]\nend function`,
  routine(player, "OnStatusMessage"),
  routine(player, "SetPlaybackUiState"),
  ...(player.includes("sub RefreshPlaybackForeground(") ? [routine(player, "RefreshPlaybackForeground")] : []),
  ...["OnDisplayMode", "ApplyScreenFormat"].map((symbol) => routine(layout, symbol)), routine(readFileSync(join(source, "source/ScreenModePreference.brs"),"utf8"),"ScreenFormats"),
  "function ScreenModePreference() as Integer\nif m.screenModeIdx = invalid then return 0\nreturn m.screenModeIdx\nend function",
  phases || menu || foreground ? fixture.replace(routine(fixture, "ClosePlayerMenu"), "") : fixture,
  readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8"),
];
const dir = mkdtempSync(join(tmpdir(), "xpr-playback-status-projection-"));
try {
  const program = join(dir, "probe.brs");
  writeFileSync(program, parts.join("\n"));
  const result = runDirectedBrs(brs, ["-r", dir, program], {encoding: "utf8", timeout: 15000});
  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stderr, "");
  process.stdout.write(result.stdout);
  const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((match) => match[1]);
  const expected = phase === "red" ? [...Array(8).fill("PASS"), "FAIL", "FAIL", "PASS", "FAIL", "PASS"] : Array(13).fill("PASS");
  if (bounds) expected.push(...(phase === "bounds-red"
    ? ["FAIL", "FAIL", "FAIL", "FAIL", "PASS", "PASS", "PASS"] : Array(7).fill("PASS")));
  if (phases) expected.push(...(phase === "phases-red"
    ? ["PASS", "FAIL", "FAIL", "FAIL", "FAIL", "FAIL", "FAIL", "FAIL", "FAIL"] : Array(9).fill("PASS")));
  if (menu) expected.push(...(phase === "menu-red" ? ["FAIL","FAIL","FAIL","PASS","FAIL","PASS"] : Array(6).fill("PASS")));
  if (foreground) expected.push(...(phase === "foreground-red"
    ? ["FAIL", "FAIL", "FAIL", "PASS", "PASS"] : Array(5).fill("PASS")));
  if (rebuffer) expected.push("PASS", "PASS", phase === "rebuffer-red" ? "FAIL" : "PASS", ...Array(6).fill("PASS"));
  if (percent) expected.push(...Array(17).fill("PASS"));
  assert.deepEqual(outcomes, expected);
  const fails = expected.filter((state) => state === "FAIL").length;
  assert.equal(result.stdout.trim().split(/\r?\n/).at(-1), "FAILURES= " + fails);
  console.log(`SUMMARY ${expected.length - fails} PASS ${fails} FAIL`);
} finally {
  rmSync(dir, {recursive: true, force: true});
}
