/** Impide regresar a Python en tests/roku durante la migración. */
import { readdirSync, readFileSync } from "node:fs";
import { join, resolve } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";
import { parseArgs } from "node:util";

const testRoot = fileURLToPath(new URL("../../../tests/roku", import.meta.url));
const snapshot = new URL("legacy_python_snapshot.json", import.meta.url);
const isPython = (name) => /\.py$/i.test(name);

export function enumeratePython(root) {
  const result = [];
  function visit(current, prefix) {
    for (const entry of readdirSync(current, { withFileTypes: true })) {
      const relative = prefix + entry.name;
      if (entry.isSymbolicLink()) throw new Error("symbolic_link_in_roku_tests");
      if (entry.isDirectory()) visit(join(current, entry.name), relative + "/");
      else if (isPython(relative)) result.push(relative);
    }
  }
  visit(root, "");
  return result.sort();
}

function normalizedSnapshot(policy) {
  if (policy?.schema !== "xpr_roku_legacy_python_v1"
      || !/^[a-f0-9]{40}$/.test(policy.baseline ?? "")
      || !Array.isArray(policy.paths)
      || policy.paths.some((p) => typeof p !== "string" || !isPython(p)
        || p.includes("\\") || p.split("/").some((s) => !s || s === "." || s === ".."))
      || policy.paths.join("\0") !== [...new Set(policy.paths)].sort().join("\0")) {
    throw new Error("invalid_legacy_python_snapshot");
  }
  return new Set(policy.paths);
}

export function evaluate(root, policy, { strict = false } = {}) {
  const actual = enumeratePython(root);
  const pinned = strict ? new Set() : normalizedSnapshot(policy);
  const present = new Set(actual);
  return {
    mode: strict ? "strict_no_python" : "legacy_snapshot",
    python_count: actual.length,
    unexpected: actual.filter((f) => !pinned.has(f)),
    stale: [...pinned].filter((f) => !present.has(f)),
  };
}

if (process.argv[1] && import.meta.url === pathToFileURL(resolve(process.argv[1])).href) {
  try {
    const {values} = parseArgs({ options: { "no-python": { type: "boolean", default: false } }, strict: true });
    const policy = values["no-python"] ? null : JSON.parse(readFileSync(snapshot, "utf8"));
    const result = evaluate(testRoot, policy, { strict: values["no-python"] });
    console.log(JSON.stringify(result, null, 2));
    if (result.unexpected.length || result.stale.length) process.exitCode = 1;
  } catch (error) {
    console.error("Roku Python guard could not validate the source inventory");
    process.exitCode = 2;
  }
}
