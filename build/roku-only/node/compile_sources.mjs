/** Compila BrightScript de producción sin staging, ZIP ni despliegue. */
import { spawnSync } from "node:child_process";
import { createHash } from "node:crypto";
import { lstatSync, mkdtempSync, readdirSync, readFileSync, realpathSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join, relative, resolve } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";
import { parseArgs } from "node:util";

const here = dirname(fileURLToPath(import.meta.url));
const root = resolve(here, "../../..");
const profile = join(here, "compile-profile.json");
const publishedLock = join(root, "build/toolchain/bsc/package-lock.json");
const expectedKeys = ["copyToStaging", "createPackage", "deploy", "node", "purpose", "schema"];

export function validatePolicy(policy) {
  if (!policy || Object.keys(policy).sort().join() !== expectedKeys.join()
      || policy.schema !== "xpr_roku_source_compile_v1" || policy.purpose !== "source_validation"
      || policy.node !== "22.16.0" || policy.createPackage !== false
      || policy.copyToStaging !== false || policy.deploy !== false) {
    throw new Error("Source validation requires package, staging and deployment to be disabled");
  }
}

export function compilerArgs(config) {
  // Sólo se usa una configuración escrita y controlada por este ejecutor.
  return ["--project", config, "--create-package=false", "--copy-to-staging=false",
    "--deploy=false", "--diagnostic-level=warn", "--noColor"];
}

export function verifyLock(expected, actual) {
  if (!expected.equals(actual)) throw new Error("Installed toolchain lock differs from the repository");
  const installed = JSON.parse(expected).packages["node_modules/brighterscript"];
  if (!installed?.integrity || installed.version !== "0.73.9") {
    throw new Error("Unexpected BrighterScript lock identity");
  }
  return installed.version;
}

export function flags(argv) {
  const { values } = parseArgs({
    args: argv,
    options: {
      source: { type: "string", default: join(root, "xupertv-roku") },
      toolchain: { type: "string" },
    },
    strict: true,
  });
  if (!values.toolchain) throw new Error("Pass --toolchain with the locked BSC installation directory");
  return values;
}

function invoke(compiler, args, cwd) {
  const result = spawnSync(process.execPath, [compiler, ...args], {
    cwd,
    encoding: "utf8",
    timeout: 120_000,
    maxBuffer: 8 * 1024 * 1024,
    env: { ...process.env, NODE_OPTIONS: "", NODE_PATH: "" },
  });
  if (result.error) throw result.error;
  if (result.status !== 0 || result.stderr || /\b(?:warning|error) BS\d+/i.test(result.stdout)) {
    throw new Error(`BrighterScript rejected source validation:\n${result.stdout}\n${result.stderr}`);
  }
  return result.stdout.trim();
}

export function validateSourceRoot(path) {
  const source = realpathSync(path);
  const manifest = lstatSync(join(source, "manifest"));
  const sourceDir = lstatSync(join(source, "source"));
  const components = lstatSync(join(source, "components"));
  if ([manifest, sourceDir, components].some((entry) => entry.isSymbolicLink())) {
    throw new Error("Symbolic links are not admitted in the Roku source tree");
  }
  if (!manifest.isFile() || !sourceDir.isDirectory() || !components.isDirectory()) {
    throw new Error("Expected a complete Roku source root");
  }
  const pending = ["source", "components"];
  while (pending.length) {
    const current = pending.pop();
    for (const entry of readdirSync(join(source, current), { withFileTypes: true })) {
      if (entry.isSymbolicLink()) {
        throw new Error("Symbolic links are not admitted in the Roku source tree");
      }
      if (entry.isDirectory()) pending.push(join(current, entry.name));
      else if (!entry.isFile()) throw new Error("Unexpected Roku source file type");
    }
  }
  return source;
}

export function compileSources(options) {
  const policy = JSON.parse(readFileSync(profile, "utf8"));
  validatePolicy(policy);
  if (process.versions.node !== policy.node) {
    throw new Error(`Expected Node ${policy.node}; found ${process.versions.node}`);
  }
  const source = validateSourceRoot(options.source);
  const toolchain = realpathSync(options.toolchain);
  const lock = readFileSync(publishedLock);
  const compilerVersion = verifyLock(lock, readFileSync(join(toolchain, "package-lock.json")));
  const pkg = join(toolchain, "node_modules/brighterscript");
  const pkgInfo = JSON.parse(readFileSync(join(pkg, "package.json"), "utf8"));
  const compiler = realpathSync(join(pkg, "dist/cli.js"));
  if (pkgInfo.name !== "brighterscript" || pkgInfo.version !== compilerVersion
      || relative(pkg, compiler) !== join("dist", "cli.js")
      || invoke(compiler, ["--version"], source) !== compilerVersion) {
    throw new Error("Installed compiler does not match the pinned profile");
  }
  const workspace = mkdtempSync(join(tmpdir(), "xpr-brighterscript-source-validation-"));
  try {
    const config = join(workspace, "bsconfig.json");
    writeFileSync(config, JSON.stringify({
      rootDir: source, plugins: [], createPackage: false, copyToStaging: false, deploy: false,
    }), { flag: "wx" });
    invoke(compiler, compilerArgs(config), workspace);
  } finally {
    rmSync(workspace, { recursive: true, force: true });
  }
  return {
    scope: "bright_script_source_compile", compile: "PASS", node: policy.node,
    brighterscript: compilerVersion, lock_sha256: createHash("sha256").update(lock).digest("hex"),
    package_generated: false, staging_written: false, deploy: false, physical: "NOT_RUN",
  };
}

if (process.argv[1] && import.meta.url === pathToFileURL(resolve(process.argv[1])).href) {
  try {
    console.log(JSON.stringify(compileSources(flags(process.argv.slice(2))), null, 2));
  } catch (error) {
    console.error(error.message);
    process.exitCode = 2;
  }
}
