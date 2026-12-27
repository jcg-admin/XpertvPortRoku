import assert from "node:assert/strict";
import { mkdirSync, mkdtempSync, rmSync, symlinkSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import test from "node:test";
import { validateSourceRoot } from "./compile_sources.mjs";

test("source roots reject linked external sources, components, and manifests", () => {
  const temp = mkdtempSync(join(tmpdir(), "xpr-source-fence-"));
  try {
    const root = join(temp, "channel");
    for (const name of ["channel", "external", "channel/source", "channel/components"]) {
      mkdirSync(join(temp, name));
    }
    writeFileSync(join(root, "manifest"), "title=Fixture\n");
    writeFileSync(join(temp, "external/main.brs"), "sub Main(): end sub\n");
    assert.equal(validateSourceRoot(root), root);
    for (const [name, target] of [
      ["source/private.brs", "external/main.brs"],
      ["components/private", "external"],
      ["images", "external"],
      ["locale", "external"],
      ["manifest", "external/main.brs"],
      ["source", "external"],
    ]) {
      const link = join(root, name);
      if (name === "manifest" || name === "source") rmSync(link, { recursive: true });
      symlinkSync(join(temp, target), link);
      assert.throws(() => validateSourceRoot(root), /Symbolic links/);
      rmSync(link);
      if (name === "manifest") writeFileSync(link, "title=Fixture\n");
    }
  } finally {
    rmSync(temp, { recursive: true, force: true });
  }
});
