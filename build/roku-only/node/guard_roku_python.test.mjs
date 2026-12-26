import assert from "node:assert/strict";
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import test from "node:test";
import { evaluate } from "./guard_roku_python.mjs";

function fixture(run) {
  const root = mkdtempSync(join(tmpdir(), "xpr-roku-python-case-"));
  try {
    mkdirSync(join(root, "nested"));
    writeFileSync(join(root, "nested/legacy.py"), "");
    writeFileSync(join(root, "safe.brs"), "");
    run(root);
  } finally {
    rmSync(root, {recursive:true,force:true});
  }
}
const snapshot = (paths) => ({schema:"xpr_roku_legacy_python_v1", baseline:"1".repeat(40), paths});

test("pinned paths are admitted, any untracked Python is rejected", () => fixture((root) => {
  const policy = snapshot(["nested/legacy.py"]);
  assert.deepEqual(evaluate(root, policy).unexpected, []);
  writeFileSync(join(root, "new.PY"), "");
  assert.deepEqual(evaluate(root, policy).unexpected, ["new.PY"]);
}));

test("removing a legacy test requires removing its exception", () => fixture((root) => {
  rmSync(join(root, "nested/legacy.py"));
  assert.deepEqual(evaluate(root, snapshot(["nested/legacy.py"])).stale, ["nested/legacy.py"]);
}));

test("strict rejects all Python and passes a clean tree", () => fixture((root) => {
  assert.deepEqual(evaluate(root, null, {strict:true}).unexpected, ["nested/legacy.py"]);
  rmSync(join(root, "nested/legacy.py"));
  assert.equal(evaluate(root, null, {strict:true}).python_count, 0);
}));

test("malformed and duplicate exceptions fail closed", () => fixture((root) => {
  for (const paths of [["../legacy.py"], ["nested\\legacy.py"], ["one.py", "one.py"]]) {
    assert.throws(() => evaluate(root, snapshot(paths)), /invalid_legacy_python_snapshot/);
  }
}));
