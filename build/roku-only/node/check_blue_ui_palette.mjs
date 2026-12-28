/** Comprueba acentos azules, contraste de texto y ausencia de morados o rosas. */
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { test } from "node:test";

const source = process.argv[2] ?? "xupertv-roku";
const read = path => readFileSync(join(source, path), "utf8");
const theme = read("source/VisualTheme.brs");
function color(name) {
  const match = theme.match(new RegExp(`^function ${name}\\(\\).*?"0x([0-9A-F]{6})[0-9A-F]{2}"`, "mi"));
  assert.ok(match, name);
  return match[1];
}
function rgb(hex) {
  return [0, 2, 4].map(offset => Number.parseInt(hex.slice(offset, offset + 2), 16) / 255);
}
function luminance(hex) {
  const [r, g, b] = rgb(hex).map(v => v <= 0.04045 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4);
  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
}
function contrast(a, b) {
  const values = [luminance(a), luminance(b)].sort((x, y) => y - x);
  return (values[0] + 0.05) / (values[1] + 0.05);
}
function isPurpleOrPink(hex) {
  const [r, g, b] = rgb(hex);
  const max = Math.max(r, g, b);
  const delta = max - Math.min(r, g, b);
  if (max < 0.10 || delta / max < 0.20) return false;
  const family = max === r ? (g - b) / delta : max === g ? 2 + (b - r) / delta : 4 + (r - g) / delta;
  const hue = (family * 60 + 360) % 360;
  return hue >= 260 && hue <= 338;
}
test("The shared theme has blue accents with readable text", () => {
  for (const name of ["THEME_ACCENT", "THEME_ACCENT_LT", "THEME_ACCENT2"]) {
    const [r, g, b] = rgb(color(name));
    assert.ok(b > g && g > r, name);
  }
  assert.ok(contrast(color("THEME_TEXT"), color("THEME_ACCENT")) >= 4.5);
  assert.ok(contrast(color("THEME_ACCENT_LT"), color("THEME_SURFACE")) >= 4.5);
});
for (const path of ["components/HomeScreen/HomeScreen.brs", "components/HomeScreen/HomeScreen.xml",
  "components/VideoPlayer/VideoPlayer.brs", "components/VideoPlayer/VideoPlayer.xml"]) {
  test(`${path} has no purple or pink literals`, () => {
    const unexpected = [...new Set([...read(path).matchAll(/0x([0-9A-F]{6})[0-9A-F]{2}\b/gi)]
      .filter(match => isPurpleOrPink(match[1])).map(match => match[0]))].sort();
    assert.deepEqual(unexpected, []);
  });
}
