/** Ejecuta los borrados productivos con resultados de registro controlados. */
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import { mkdtempSync, readFileSync, rmSync, writeFileSync, statSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [input, second, phase] = process.argv.slice(2);
const staged = statSync(input).isDirectory();
const interpreter = staged ? second : input;
const file = staged ? join(input, "components/SettingsScreen.brs") : second;
assert.ok(["red", "green"].includes(phase));
const code = readFileSync(file, "utf8");
function routine(name) {
    const matches = [...code.matchAll(new RegExp(
        `^(sub|function) ${name}\\([^\\n]*\\n[\\s\\S]*?^end \\1\\r?$`, "gmi"))];
    assert.equal(matches.length, 1, name);
    return matches[0][0].replace('CreateObject("roRegistrySection", "jglcustoms")', "FixtureRegistry()");
}

const parts = ["ClearLocalHistory", "ClearLocalFavorites"].map(routine);
if (code.includes("function DeleteLocalKeys(")) parts.push(routine("DeleteLocalKeys"));
const root = mkdtempSync(join(tmpdir(), "xpr-settings-storage-"));
try {
    const program = join(root, "test.brs");
    writeFileSync(join(root, "manifest"), "title=Settings storage tests\nmajor_version=1\n");
    writeFileSync(program, [...parts, ...["SettingsStorageTests.brs", "check_value.brs"].map(
        name => readFileSync(new URL("../../../tests/roku/" + name, import.meta.url), "utf8"))].join("\n"));
    const result = runDirectedBrs(interpreter, ["-r", root, program], { encoding: "utf8", timeout: 15000 });
    assert.ifError(result.error);
    assert.equal(result.status, 0, result.stderr);
    assert.equal(result.stderr, "");
    process.stdout.write(result.stdout);
    const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) (\{.*\})$/gm)];
    assert.equal(outcomes.length, 9);
    assert.deepEqual(outcomes.filter(([, kind]) => kind === "FAIL").map(([, , data]) => JSON.parse(data).label),
        phase === "red" ? ["partial history deletion is not reported as complete",
            "failed favorites deletion is not reported as complete", "explicit favorites clear removes scoped favorites"] : []);
    assert.match(result.stdout, new RegExp(`FAILURES= ${phase === "red" ? 3 : 0}\\s*$`));
} finally {
    rmSync(root, { recursive: true, force: true });
}
