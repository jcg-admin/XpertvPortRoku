import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdirSync, mkdtempSync, readFileSync, readdirSync, rmSync, writeFileSync } from "node:fs";
import { createRequire } from "node:module";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
import test from "node:test";
import { fileURLToPath } from "node:url";

const toolchain = process.env.XPR_BSC_TOOLCHAIN;
const runner = fileURLToPath(new URL("compile_sources.mjs", import.meta.url));
const compileSource = await import("./compile_sources.mjs");

function sourceFixture(program, fn, {
  image = "image-fixture", imageName = "logo.png", excludedData = "fixture data",
} = {}) {
  const root = mkdtempSync(join(tmpdir(), "xpr-source-compile-fixture-"));
  try {
    mkdirSync(join(root, "source"));
    mkdirSync(join(root, "components"));
    mkdirSync(join(root, "images"));
    writeFileSync(join(root, "images", imageName), image);
    mkdirSync(join(root, "rsc"));
    writeFileSync(join(root, "rsc", "excluded.dat"), excludedData);
    writeFileSync(join(root, "manifest"), "title=Fixture\nmajor_version=1\nminor_version=0\nbuild_version=0\n");
    writeFileSync(join(root, "source/main.brs"), program);
    // Si se leyera una configuración no autorizada, fallaría al cargar el plugin.
    writeFileSync(join(root, "bsconfig.json"), '{"plugins":["./nonexistent-plugin.js"]}');
    const before = readdirSync(root).sort();
    const output = spawnSync(process.execPath, [runner, "--toolchain", resolve(toolchain), "--source", root], {
      encoding: "utf8", timeout: 25_000,
    });
    if (output.error) throw output.error;
    fn(output);
    assert.deepEqual(readdirSync(root).sort(), before, "Source validation wrote output into the fixture");
  } finally {
    rmSync(root, { recursive: true, force: true });
  }
}

test("Real BSC compiles BrightScript without reading local plugins or creating artifacts",
  { skip: !toolchain && "Set XPR_BSC_TOOLCHAIN to the locked installation" }, () => {
    sourceFixture("sub Main()\n    print \"fixture\"\nend sub\n", (result) => {
      assert.equal(result.status, 0, result.stderr);
      const receipt = JSON.parse(result.stdout);
      assert.equal(receipt.compile, "PASS");
      assert.equal(receipt.package_generated || receipt.staging_written || receipt.deploy, false);
    });
  });

test("Real BSC rejects broken BrightScript without proceeding to packaging",
  { skip: !toolchain && "Set XPR_BSC_TOOLCHAIN to the locked installation" }, () => {
    sourceFixture("sub Main(\n", (result) => {
      assert.equal(result.status, 2);
      assert.match(result.stderr, /\bBS\d{4}\b/);
      assert.equal(result.stdout, "");
    });
  });

test("Real BSC receipts bind configured inputs across independent roots",
  { skip: !toolchain && "Set XPR_BSC_TOOLCHAIN to the locked installation" }, () => {
    function receipt(text, image) {
      let data;
      sourceFixture(`sub Main()\n    print "${text}"\nend sub\n`, (result) => {
        assert.equal(result.status, 0, result.stderr);
        data = JSON.parse(result.stdout);
        assert.match(data.compile_input_sha256, /^[a-f0-9]{64}$/);
        assert.equal(data.compile_input_files, 3);
      }, { image });
      return data;
    }
    const original = receipt("initial", "image-fixture");
    assert.deepEqual(original, receipt("initial", "image-fixture"));
    assert.notEqual(original.compile_input_sha256, receipt("changed", "image-fixture").compile_input_sha256);
    assert.notEqual(original.compile_input_sha256, receipt("initial", "asset-changed").compile_input_sha256);
  });

test("Real BSC receipt distinguishes paths and excludes unconfigured resources",
  { skip: !toolchain && "Set XPR_BSC_TOOLCHAIN to the locked installation" }, () => {
    function receipt(options) {
      let data;
      sourceFixture("sub Main()\nend sub\n", (result) => {
        assert.equal(result.status, 0, result.stderr);
        data = JSON.parse(result.stdout);
      }, options);
      return data;
    }
    const original = receipt();
    const renamed = receipt({ imageName: "wordmark.png" });
    assert.notEqual(renamed.compile_input_sha256, original.compile_input_sha256);
    assert.equal(renamed.compile_input_files, original.compile_input_files);
    assert.deepEqual(receipt({ excludedData: "another unconfigured asset" }), original);
  });

test("Real BSC validates independent projects from one exact Git revision",
  { skip: !toolchain && "Set XPR_BSC_TOOLCHAIN to the locked installation" }, () => {
    const git = spawnSync("git", ["rev-parse", "--verify", "HEAD^{commit}"], {
      cwd: new URL("../../", import.meta.url), encoding: "utf8", timeout: 5_000,
    });
    assert.equal(git.status, 0, git.stderr);
    const revision = git.stdout.trim();
    const result = spawnSync(process.execPath, [runner, "--toolchain", resolve(toolchain),
      "--independent-revision", revision], { encoding: "utf8", timeout: 45_000 });
    assert.equal(result.status, 0, result.stderr);
    const report = JSON.parse(result.stdout);
    assert.equal(report.scope, "independent_roku_project_source_compile");
    assert.equal(report.source_revision, revision);
    assert.deepEqual(report.projects.map(({ project }) => project), ["xupertv-app", "xupertv-lib"]);
    for (const project of report.projects) {
      assert.equal(project.source_revision, revision);
      assert.equal(project.compile, "PASS");
      assert.equal(project.physical, "NOT_RUN");
      assert.equal(project.package_generated || project.staging_written || project.deploy, false);
      assert.match(project.config_sha256, /^[a-f0-9]{64}$/);
    }
    assert.notEqual(report.projects[0].compile_input_sha256, report.projects[1].compile_input_sha256);
  });

test("Real BSC preserves the canonical BootstrapScene entry",
  { skip: !toolchain && "Set XPR_BSC_TOOLCHAIN to the locked installation" }, () => {
    const cwd = new URL("../../", import.meta.url);
    const git = spawnSync("git", ["rev-parse", "--verify", "HEAD^{commit}"], {
      cwd, encoding: "utf8", timeout: 5_000,
    });
    assert.equal(git.status, 0, git.stderr);
    const revision = git.stdout.trim();
    const main = new URL("xupertv-app/src/source/Main.brs", cwd);
    const original = readFileSync(main);
    const result = spawnSync(process.execPath, [runner, "--toolchain", resolve(toolchain),
      "--bootstrap-revision", revision, "--bootstrap-entry-identity"], { encoding: "utf8", timeout: 45_000 });
    assert.equal(result.status, 0, result.stderr);
    const receipt = JSON.parse(result.stdout);
    assert.equal(receipt.scope, "roku_bootstrap_host_source_compile");
    assert.equal(receipt.source_revision, revision);
    assert.equal(receipt.project, "xupertv-app");
    assert.equal(receipt.entry_scene, "BootstrapScene");
    assert.equal(receipt.runtime, "NOT_RUN");
    assert.equal(receipt.package_generated || receipt.staging_written || receipt.deploy
      || receipt.library_archive_present, false);
    assert.equal(receipt.entry_transform, "identity");
    assert.equal(receipt.tracked_main_sha256, receipt.compiled_main_sha256);
    assert.deepEqual(readFileSync(main), original);
  });

test("Bootstrap XML rejects comments impersonating the declared Scene and script",
  { skip: !toolchain && "Set XPR_BSC_TOOLCHAIN to the locked installation" }, () => {
    const require = createRequire(import.meta.url);
    const parser = require(join(resolve(toolchain), "node_modules/sax/lib/sax.js")).parser;
    const script = '<script type="text/brightscript" uri="pkg:/components/BootstrapScene/BootstrapScene.brs" />';
    const opening = '<component name="BootstrapScene" extends="Scene">';
    const valid = opening + script + "</component>";
    compileSource.validateBootstrapXml(Buffer.from(valid), parser);
    for (const xml of [
      '<!-- ' + opening + ' --><component name="Decoy" extends="Scene">' + script + '</component>',
      opening + '<!-- ' + script + ' --></component>',
      opening + script + script + '</component>',
      opening + '<children>' + script + '</children></component>',
      '<!DOCTYPE component>' + valid,
      '<component name="BootstrapScene" name="Decoy" extends="Scene">' + script + '</component>',
      '<component xmlns="urn:fixture" name="BootstrapScene" extends="Scene">' + script + '</component>',
      opening + script.replace("uri=", 'uri="pkg:/decoy.brs" uri=') + '</component>',
    ]) {
      assert.throws(() => compileSource.validateBootstrapXml(Buffer.from(xml), parser),
        /exact BootstrapScene declaration and script/);
    }
  });
