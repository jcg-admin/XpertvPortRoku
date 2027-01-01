import assert from "node:assert/strict";
import { runDirectedBrs } from "./directed_brs.mjs";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

const [source, brs, phase = "green"] = process.argv.slice(2);
assert.ok(source && brs && ["red", "green", "geometry-red"].includes(phase));
const read = path => readFileSync(join(source, path), "utf8");
const menu = read("components/VideoPlayer/VideoPlayer.brs");
const routines = ["RenderPlayerMenu", "RenderTrackPanel"].map(name => {
    const matches = [...menu.matchAll(new RegExp(`^sub ${name}\\([^\\n]*\\n[\\s\\S]*?^end sub\\r?$`, "gmi"))];
    assert.equal(matches.length, 1, name);
    return matches[0][0];
});
const theme = read("source/VisualTheme.brs").split("\n").filter(line => /^function THEME_(ACCENT|ACCENT_LT|MUTED)\(/.test(line));
const fixtures = ["PlayerMenuFocusFixture.brs", "check_value.brs"].map(name => readFileSync(new URL("../../../tests/roku/" + name, import.meta.url), "utf8"));
const dir = mkdtempSync(join(tmpdir(), "xpr-player-menu-focus-"));
try {
    const program = join(dir, "probe.brs");
    writeFileSync(program, [...routines, ...theme, ...fixtures, "function CheckMenuGeometry() as Boolean\nreturn " + (phase !== "red") + "\nend function"].join("\n"));
    const result = runDirectedBrs(brs, ["-r", dir, program], { encoding: "utf8", timeout: 15000 });
    assert.ifError(result.error);
    assert.equal(result.status, 0, result.stderr);
    assert.equal(result.stderr, "");
    process.stdout.write(result.stdout);
    const marks = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map(match => match[1]);
    const expected = phase === "red" ? ["FAIL", "FAIL", "FAIL", "FAIL", "PASS", "FAIL", "FAIL", "PASS", "FAIL", "PASS", "PASS"] : Array(10).fill("PASS").concat(phase === "geometry-red" ? ["FAIL","FAIL","FAIL","PASS","FAIL"] : Array(5).fill("PASS"), "PASS","PASS","PASS");
    assert.deepEqual(marks, expected);
    assert.match(result.stdout, phase === "red" ? /FAILURES= 7\s*$/ : phase === "geometry-red" ? /FAILURES= 4\s*$/ : /FAILURES= 0\s*$/);
} finally {
    rmSync(dir, { recursive: true, force: true });
}
