import {settingsMember} from "./settings_source_locator.mjs";
/** Ejecuta los borrados productivos con resultados de registro controlados. */
import assert from "node:assert/strict";
import {runDirectedBrs} from "./directed_brs.mjs";
import { mkdtempSync, readFileSync, rmSync, writeFileSync, statSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [input, second, phase] = process.argv.slice(2);
const staged = statSync(input).isDirectory();
const interpreter = staged ? second : input;
const file = staged ? settingsMember(input,"SettingsScreen.brs") : second;
assert.ok(["red", "green", "transaction-red", "boundary-red"].includes(phase));
const code = readFileSync(file, "utf8");
function routine(name) {
    const matches = [...code.matchAll(new RegExp(
        `^(sub|function) ${name}\\([^\\n]*\\n[\\s\\S]*?^end \\1\\r?$`, "gmi"))];
    assert.equal(matches.length, 1, name);
    return matches[0][0].replace('CreateObject("roRegistrySection", "jglcustoms")', "FixtureRegistry()");
}

const parts = ["ClearLocalHistory", "ClearLocalFavorites", "OnConfirmChoice", "CloseConfirm"].map(routine);
parts.push(`function IncludeScopedCancellationFeedback() as Boolean\nreturn ${phase==="green"}\nend function`);
for (const name of ["DeleteLocalKeys", "PrepareScopedRemoval", "ClearScopedCollections", "ScopedRemovalMatches", "RecoverScopedRemoval", "UnchangedScopedCollectionsMatch"]) if (code.includes("function "+name+"(")) parts.push(routine(name));
const root = mkdtempSync(join(tmpdir(), "xpr-settings-storage-"));
try {
    const program = join(root, "test.brs");
    const fixture = readFileSync(new URL("../../../tests/roku/SettingsStorageTests.brs", import.meta.url), "utf8");
    const transaction = readFileSync(new URL("../../../tests/roku/SettingsStorageTransactionTests.brs", import.meta.url), "utf8");
    writeFileSync(join(root, "manifest"), "title=Settings storage tests\nmajor_version=1\n");
    const run = (source, count, expectedFailures) => {
        writeFileSync(program, [...parts, source, readFileSync(new URL("../../../tests/roku/check_value.brs", import.meta.url), "utf8")].join("\n"));
        const result = runDirectedBrs(interpreter, ["-r", root, program], { encoding: "utf8", timeout: 15000 });
        assert.ifError(result.error);
        assert.equal(result.status, 0, result.stderr);
        process.stdout.write(result.stdout);
        if (phase === "boundary-red") {
            assert.match(result.stderr,/Argument 's' must be of type String, but received Invalid/);
            assert.equal([...result.stdout.matchAll(/^FAIL \{/gm)].length,4);
            return;
        }
        assert.equal(result.stderr, "");
        const outcomes = [...result.stdout.matchAll(/^(PASS|FAIL) (\{.*\})$/gm)];
        assert.equal(outcomes.length, count);
        const failures=outcomes.filter(([,kind])=>kind==="FAIL");
        assert.equal(failures.length, expectedFailures);
        assert.match(result.stdout,new RegExp(`FAILURES= ${failures.length}\\s*$`));
    };
    if (phase === "green" || phase === "red") run(fixture, phase === "green" ? 15 : 13, phase === "red" ? 8 : 0);
    if (phase === "green" || phase === "transaction-red") run(fixture.replace("sub Main()", "sub LegacyMain()") + "\n" + transaction, 17, phase === "transaction-red" ? 5 : 0);
    if (phase === "green" || phase === "boundary-red") run(fixture.replace("sub Main()", "sub LegacyMain()") + "\n" + readFileSync(new URL("../../../tests/roku/SettingsStorageRemovalBoundaryTests.brs",import.meta.url),"utf8"),5,0);
} finally {
    rmSync(root, { recursive: true, force: true });
}
