"""Rechaza rebase de historia publicada sin consultar el remoto."""

import os
from pathlib import Path
import re
import subprocess
import sys


from integrate_bundles_publish import AUTHORIZED_BRANCH as OPERATIONAL
from publication import URL as ORIGIN

PROTECTED = frozenset({"main", OPERATIONAL})
BRANCH_PREFIX = "refs/heads/"
ORIGIN_PREFIX = "refs/remotes/origin/"
OID = re.compile(r"[0-9a-f]{40}")


def git(*args, revisions=None):
    """Lee Git real sin sustituciones, red ni revisión interactiva."""
    completed = subprocess.run(
        ["git", "-c", "protocol.allow=never", *args],
        check=True, capture_output=True, text=True, timeout=30,
        input=revisions, env={**os.environ, "GIT_NO_REPLACE_OBJECTS": "1",
                              "GIT_NO_LAZY_FETCH": "1", "GIT_TERMINAL_PROMPT": "0"},
    )
    return completed.stdout.rstrip("\n")


def commit(ref):
    """Resuelve exactamente un commit local."""
    oid = git("rev-parse", "--verify", "--end-of-options", ref + "^{commit}")
    if OID.fullmatch(oid) is None:
        raise ValueError("Unexpected Git commit identity")
    return oid


def branch_ref(explicit):
    """Reconoce sólo ramas locales, implícitas o indicadas por nombre."""
    if not explicit:
        name = git("symbolic-ref", "--quiet", "HEAD")
    else:
        name = explicit if explicit.startswith(BRANCH_PREFIX) else BRANCH_PREFIX + explicit
        git("check-ref-format", name)
    if not name.startswith(BRANCH_PREFIX):
        raise ValueError("Rebase requires a named local branch")
    return name


def origin_tips():
    """Exige la autoridad configurada y su último anclaje local conocido."""
    if git("remote", "get-url", "--all", "origin") != ORIGIN:
        raise ValueError("Authoritative origin is not configured")
    anchor = ORIGIN_PREFIX + OPERATIONAL
    namespace = git("for-each-ref", "--format=%(refname) %(objectname) %(symref)",
                    ORIGIN_PREFIX)
    refs = {}
    for row in namespace.splitlines():
        ref, oid, symbolic = row.split(" ", 2)
        if not ref.startswith(ORIGIN_PREFIX) or OID.fullmatch(oid) is None:
            raise ValueError("Invalid origin tracking ref")
        if not symbolic:
            refs[ref] = oid
    if anchor not in refs:
        raise ValueError("Authoritative operational tracking ref is missing")
    return sorted(set(refs.values()))


def selected_revisions(included, excluded):
    """Consulta candidatos mediante stdin para no limitar el número de refs."""
    revision_input = "".join(oid + "\n" for oid in included)
    revision_input += "".join("^" + oid + "\n" for oid in excluded)
    found = git("rev-list", "--stdin", "--", revisions=revision_input).splitlines()
    if any(OID.fullmatch(oid) is None for oid in found):
        raise ValueError("Unexpected history output")
    return set(found)


def evaluate(upstream, explicit):
    """Sólo permite seleccionar commits fuera de todo historial publicado."""
    if upstream == "--root":
        raise ValueError("Root history may not be rebased")
    if git("rev-parse", "--is-shallow-repository") != "false":
        raise ValueError("Cannot evaluate published history in a shallow checkout")
    if Path(git("rev-parse", "--git-path", "info/grafts")).exists():
        raise ValueError("Cannot evaluate published history with grafts")
    target_ref = branch_ref(explicit)
    if target_ref.removeprefix(BRANCH_PREFIX).casefold() in PROTECTED:
        raise ValueError("The target branch protects published history")
    target = commit(target_ref)
    base = commit(upstream)
    published = origin_tips()
    selected = selected_revisions([target], [base])
    refs = git("for-each-ref", "--format=%(refname) %(objectname)", BRANCH_PREFIX)
    for row in refs.splitlines():
        name, oid = row.split(" ", 1)
        if not name.startswith(BRANCH_PREFIX) or OID.fullmatch(oid) is None:
            raise ValueError("Invalid local branch ref")
        if name.removeprefix(BRANCH_PREFIX).casefold() in PROTECTED and oid in selected:
            raise ValueError("Selected commits include the tip of a protected branch")
    private = selected_revisions([target], [base, *published])
    if selected != private:
        raise ValueError("Selected commits are reachable from origin tracking refs")


def main(argv):
    if not (1 <= len(argv) <= 2):
        print("XPR pre-rebase: invalid Git hook arguments", file=sys.stderr)
        return 1
    try:
        evaluate(argv[0], argv[1] if len(argv) > 1 else None)
    except (OSError, ValueError, subprocess.SubprocessError) as error:
        detail = str(error) if isinstance(error, ValueError) else "Unable to verify local Git history"
        print("XPR pre-rebase: " + detail, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
