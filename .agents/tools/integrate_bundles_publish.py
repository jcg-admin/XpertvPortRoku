"""Publica sólo la rama autorizada, sin reescribir ni alterar credenciales."""

import os
from pathlib import Path
import re
import subprocess
import sys


AUTHORIZED_BRANCH = "xpr-coord-operational-milestone"
REMOTE_REF = "refs/heads/" + AUTHORIZED_BRANCH
TOOLS = Path(__file__).resolve().parent
RESTRICTED = re.compile(
    r"(^|/)(bld07|reference-custody|incoming-references)(/|$)"
    r"|(^|/)(publicar_ota|publish_ota)\.py$"
    r"|\.(zip|xlsx|bundle|tar\.gz|tar\.xz|pkg|exe)$", re.IGNORECASE,
)


def publish(root):
    """Verifica controles locales, exige fast-forward y comprueba la lectura remota."""
    options = dict(cwd=root, check=True, text=True, capture_output=True,
                   env={**os.environ, "GIT_TERMINAL_PROMPT": "0"})

    def git(*args):
        return subprocess.run(["git", *args], **options).stdout.strip()

    def remote_head():
        remote = git("ls-remote", "--exit-code", "origin", REMOTE_REF)
        found = re.fullmatch(r"([0-9a-f]{40})\t" + re.escape(REMOTE_REF), remote)
        if not found:
            raise ValueError("Remote HEAD does not identify the authorized branch")
        return found[1]

    def require_clean_branch():
        if git("branch", "--show-current") != AUTHORIZED_BRANCH:
            raise ValueError("Publication requires the authorized local branch")
        if git("status", "--porcelain=v1", "--untracked-files=all"):
            raise ValueError("Publication requires a clean working tree")

    require_clean_branch()
    head = git("rev-parse", "--verify", "HEAD")
    subprocess.run([sys.executable, "-B", str(TOOLS / "publication.py"), "check"], **options)
    upstream = remote_head()
    result = {"branch": AUTHORIZED_BRANCH, "head": head, "remote_before": upstream}

    if upstream == head:
        git("fsck", "--strict", "--no-dangling")
        return dict(result, status="already_current", remote_after=head)

    git("-c", "fetch.recurseSubmodules=false", "fetch", "--no-tags",
        "--no-write-fetch-head", "--refmap=", "origin", REMOTE_REF)
    git("merge-base", "--is-ancestor", upstream, head)
    span = upstream + ".." + head
    git("diff", "--check", span)
    paths = git("log", "--format=", "--name-only", "-z", span).split("\0")
    if any(RESTRICTED.search(path.strip("\n")) for path in paths):
        raise ValueError("Restricted publication paths in pending commits")
    subprocess.run([sys.executable, "-B", str(TOOLS / "git_gate.py"), span], **options)
    git("fsck", "--strict", "--no-dangling")
    require_clean_branch()
    if git("rev-parse", "--verify", "HEAD") != head or remote_head() != upstream:
        raise ValueError("Local or remote HEAD changed before publication")
    git("-c", "push.followTags=false", "-c", "push.recurseSubmodules=no",
        "push", "--porcelain", "origin", f"{head}:{REMOTE_REF}")
    observed = remote_head()
    if observed != head:
        raise ValueError("Remote HEAD does not match the published commit")
    return dict(result, status="published", remote_after=observed)
