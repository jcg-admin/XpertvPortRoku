import {settingsMember} from "./settings_source_locator.mjs";
/** Reproduce la entrada de configuración sin leer una red real. */
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [source, brs, phase] = process.argv.slice(2);
assert.ok(["red", "green"].includes(phase));
const settings = readFileSync(settingsMember(source,"SettingsScreen.brs"), "utf8");
const capabilities = readFileSync(join(source, "source/HardwareCapabilities.brs"), "utf8");
const open = settings.match(/^sub OpenBridgeDialog\(\)[\s\S]*?^end sub/m)?.[0];
assert.ok(open);
const fallback = capabilities.match(/^function PcBridge_DefaultHost\(\)[\s\S]*?^end function/m)?.[0];
const parts = [open.replace('CreateObject("roSGNode", "StandardKeyboardDialog")', "FixtureKeyboard()")];
if (open.includes("PcBridge_DefaultHost")) {
    assert.ok(fallback);
    parts.push(fallback);
}
for (const path of ["SettingsBridgeExampleTests.brs", "check_value.brs"]) {
    parts.push(readFileSync(new URL("../../../tests/roku/" + path, import.meta.url), "utf8"));
}
const dir = mkdtempSync(join(tmpdir(), "xpr-bridge-example-"));
try {
    const probe = join(dir, "probe.brs");
    writeFileSync(join(dir, "manifest"), "title=Bridge settings model\nmajor_version=1\n");
    writeFileSync(probe, parts.join("\n"));
    const result = spawnSync(resolve(brs), ["-r", dir, probe], { encoding: "utf8", timeout: 15000 });
    assert.ifError(result.error);
    assert.equal(result.status, 0, result.stderr);
    assert.equal(result.stderr, "");
    process.stdout.write(result.stdout);
    const cases = [...result.stdout.matchAll(/^(PASS|FAIL) \{/gm)].map((r) => r[1]);
    assert.deepEqual(cases, phase === "red" ? ["FAIL","PASS","PASS","PASS","PASS"] : Array(5).fill("PASS"));
    assert.match(result.stdout, new RegExp(`FAILURES= ${phase === "red" ? 1 : 0}\\s*$`));
} finally {
    rmSync(dir, { recursive: true, force: true });
}
