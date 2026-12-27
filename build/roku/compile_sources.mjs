/** Compila BrightScript de producción sin staging, ZIP ni despliegue. */
import { spawnSync } from "node:child_process";
import { createHash } from "node:crypto";
import { lstatSync, mkdtempSync, readdirSync, readFileSync, realpathSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join, relative, resolve } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";
import { parseArgs } from "node:util";

const here = dirname(fileURLToPath(import.meta.url));
const root = resolve(here, "../..");
const profile = join(here, "compile-profile.json");
const publishedLock = join(root, "build/toolchain/bsc/package-lock.json");
// Conserva los mismos globs del BrighterScript fijado; ahora son explícitos.
const compileGlobs = ["source/**/*.*", "components/**/*.*", "images/**/*.*", "locale/**/*", "manifest"];
const sourceDirectories = ["source", "components", "images", "locale"];
const compileOptions = { files: compileGlobs, plugins: [], createPackage: false,
  copyToStaging: false, deploy: false };
const hash = (bytes) => createHash("sha256").update(bytes).digest("hex");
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

function inspectSourceRoot(path) {
  const source = realpathSync(path);
  const manifest = lstatSync(join(source, "manifest"));
  if (manifest.isSymbolicLink()) {
    throw new Error("Symbolic links are not admitted in the Roku source tree");
  }
  if (!manifest.isFile()) throw new Error("Expected a complete Roku source root");
  const paths = ["manifest"];
  const pending = [];
  for (const name of sourceDirectories) {
    const entry = lstatSync(join(source, name), { throwIfNoEntry: false });
    if (!entry && (name === "images" || name === "locale")) continue;
    if (entry?.isSymbolicLink()) {
      throw new Error("Symbolic links are not admitted in the Roku source tree");
    }
    if (!entry?.isDirectory()) throw new Error("Expected a complete Roku source root");
    pending.push(name);
  }
  while (pending.length) {
    const current = pending.pop();
    for (const entry of readdirSync(join(source, current), { withFileTypes: true })) {
      const name = `${current}/${entry.name}`;
      if (entry.isSymbolicLink()) {
        throw new Error("Symbolic links are not admitted in the Roku source tree");
      }
      if (entry.isDirectory()) pending.push(name);
      else if (entry.isFile()) paths.push(name);
      else throw new Error("Unexpected Roku source file type");
    }
  }
  return { source, paths: paths.sort() };
}

export function validateSourceRoot(path) {
  return inspectSourceRoot(path).source;
}

function snapshot(path, profileDigest) {
  const { source, paths } = inspectSourceRoot(path);
  // Cubre las entradas de los globs y todos los archivos regulares en sus raíces.
  const members = paths.map((name) => [name, hash(readFileSync(join(source, name)))]);
  const settings = [profileDigest, compileOptions, compilerArgs("<generated-config>")];
  return { source, files: members.length, digest: hash(JSON.stringify([settings, members])) };
}

export function compileSources(options) {
  const profileBytes = readFileSync(profile);
  const policy = JSON.parse(profileBytes);
  const profileDigest = hash(profileBytes);
  validatePolicy(policy);
  if (process.versions.node !== policy.node) {
    throw new Error(`Expected Node ${policy.node}; found ${process.versions.node}`);
  }
  const inputs = snapshot(options.source, profileDigest);
  const { source } = inputs;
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
      rootDir: source, ...compileOptions,
    }), { flag: "wx" });
    invoke(compiler, compilerArgs(config), workspace);
  } finally {
    rmSync(workspace, { recursive: true, force: true });
  }
  const after = snapshot(options.source, profileDigest);
  if (after.source !== source || inputs.digest !== after.digest) {
    throw new Error("Roku compile inputs changed during source validation");
  }
  return {
    compile_input_sha256: inputs.digest, compile_input_files: inputs.files,
    compile_input_globs: compileGlobs, compile_profile_sha256: profileDigest,
    scope: "bright_script_source_compile", compile: "PASS", node: policy.node,
    brighterscript: compilerVersion, lock_sha256: hash(lock),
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
