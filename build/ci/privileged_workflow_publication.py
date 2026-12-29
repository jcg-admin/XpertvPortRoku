"""Publica sólo la recuperación de workflow revisada desde su carril confiable."""

import argparse
from hashlib import sha256
import os
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / ".agents/tools"))
from publication import audit  # noqa: E402
from workflow_recovery import (  # noqa: E402
    BUNDLE_SHA256, EXPERIMENT_REF, TARGET, ZERO, clean_head, exact_oid, prepare,
    publication_commands, remote_tip, validate_target, verify_flow_range,
)

REPOSITORY = "jcg-admin/XpertvPortRoku"
URL = "https://github.com/" + REPOSITORY + ".git"
CONTROLLER_REF = "refs/heads/ci/workflow-publication"
CARRIER = "18d61cbe48910df587cfc8066c69ab2a0e78ef1f"
MEMBER = "experimental-continuity.bundle"
ANCHOR = "3db25ca2c271d4058b1e2e446c399bc6ca29592e"
# Ambos trabajos reproducen exactamente el mismo objeto de merge.
MERGE_DATE = "@1798587629 +0000"
MAX_BUNDLE = 32 * 1024 * 1024
ASKPASS = """#!/bin/sh
case "$1" in
  "Username for 'https://github.com/jcg-admin/XpertvPortRoku.git': ") printf '%s\\n' x-access-token ;;
  "Password for 'https://x-access-token@github.com/jcg-admin/XpertvPortRoku.git': ") printf '%s\\n' "$XPR_DOT_GIT_CI" ;;
  *) exit 1 ;;
esac
"""


def require(condition, message):
    if not condition:
        raise ValueError(message)


def validate_context(env):
    """El pin externo es obligatorio incluso antes de configurar el secreto."""
    require(env.get("GITHUB_REPOSITORY") == REPOSITORY
            and env.get("GITHUB_REF") == CONTROLLER_REF
            and env.get("GITHUB_EVENT_NAME") == "push", "Unexpected trusted workflow context")
    pin = env.get("XPR_WORKFLOW_PUBLISHER_SHA", "")
    require(exact_oid(pin), "Configure externally reviewed XPR_WORKFLOW_PUBLISHER_SHA before rerun")
    require(env.get("GITHUB_SHA") == pin, "Controller commit differs from external review")
    return pin


def carrier_bundle(directory, env):
    """Recupera los bytes por OID en un repositorio separado, sin checkout."""
    carrier = directory / "carrier.git"

    def invoke(*args, cwd=directory):
        return subprocess.run(["git", *args], cwd=cwd, env=env, check=True,
                              capture_output=True, timeout=180).stdout

    invoke("init", "--bare", "--template=", str(carrier))
    invoke("-c", "http.followRedirects=false", "-c", "credential.helper=",
           "fetch", "--no-tags", "--depth=1", URL, CARRIER, cwd=carrier)
    require(invoke("rev-parse", "FETCH_HEAD", cwd=carrier).decode().strip() == CARRIER,
            "Carrier commit differs")
    require(invoke("cat-file", "-t", CARRIER, cwd=carrier) == b"commit\n",
            "Carrier is not a commit")
    record = invoke("ls-tree", "--full-tree", "-r", "-z", CARRIER, cwd=carrier)
    fields = record.rstrip(b"\0").split(b"\t")
    require(len(fields) == 2 and fields[1] == MEMBER.encode()
            and fields[0].startswith(b"100644 blob "), "Carrier inventory differs")
    length = int(invoke("cat-file", "-s", f"{CARRIER}:{MEMBER}", cwd=carrier))
    require(0 < length <= MAX_BUNDLE, "Carrier bundle size differs")
    raw = invoke("cat-file", "blob", f"{CARRIER}:{MEMBER}", cwd=carrier)
    require(len(raw) == length and sha256(raw).hexdigest() == BUNDLE_SHA256,
            "Carrier bytes differ from reviewed bundle")
    path = directory / MEMBER
    with path.open("xb") as stream:
        stream.write(raw)
    return path


def publish(root, git, options, head, expected, secret):
    """La credencial sólo entra en el Git push después de verificar el candidato."""
    require(isinstance(secret, str) and bool(secret) and not any(c in secret for c in "\r\n"),
            "Missing scoped workflow-publication credential")
    require(exact_oid(head) and head == expected, "Prepared commit differs from verify job")
    anchor = validate_target(git, head, options)
    require(anchor == ANCHOR, "Reviewed experimental anchor differs")
    if remote_tip(git, TARGET) == head:
        return
    verify_flow_range(git, options, ANCHOR, head)
    with TemporaryDirectory(prefix="xpr-askpass-") as directory:
        askpass = Path(directory) / "askpass"
        askpass.write_text(ASKPASS, encoding="utf-8")
        askpass.chmod(0o700)
        env = dict(options["env"], XPR_BRANCH_FLOW="workflow-recovery",
                   GIT_ASKPASS=str(askpass), XPR_DOT_GIT_CI=secret,
                   GIT_TERMINAL_PROMPT="0", GCM_INTERACTIVE="Never")
        args = ["git", "-c", "credential.helper=", "-c", "credential.useHttpPath=true",
                "-c", "http.followRedirects=false",
                "-c", "push.followTags=false", "-c", "push.recurseSubmodules=no",
                "push", "--porcelain"]
        tail = ["origin", head + ":" + TARGET]
        # No propagar errores del transporte con información no revisada.
        subprocess.run(args + ["--dry-run"] + tail, cwd=root, env=env,
                       check=True, capture_output=True, timeout=180)
        require(remote_tip(git, TARGET) == ZERO and remote_tip(git, EXPERIMENT_REF) == ANCHOR,
                "Reference changed after dry-run")
        subprocess.run(args + tail, cwd=root, env=env, check=True,
                       capture_output=True, timeout=180)
    require(remote_tip(git, TARGET) == head, "Recovery ref not confirmed")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("phase", choices=("verify", "stage"))
    args = parser.parse_args()
    try:
        controller = validate_context(os.environ)
        secret = os.environ.get("XPR_DOT_GIT_CI")
        expected = os.environ.get("XPR_EXPECTED_RECOVERY_HEAD", "")
        require((args.phase == "stage" and secret and exact_oid(expected))
                or (args.phase == "verify" and secret is None), "Invalid publication job credential scope")
        # Los hijos no heredan tokens, opciones Git ni trazas del runner.
        os.environ.clear()
        os.environ.update(PATH="/usr/bin:/bin", LANG="C", LC_ALL="C",
                          GIT_CONFIG_GLOBAL=os.devnull, GIT_CONFIG_NOSYSTEM="1",
                          GIT_NO_REPLACE_OBJECTS="1", GIT_NO_LAZY_FETCH="1",
                          GIT_TERMINAL_PROMPT="0", GIT_ALLOW_PROTOCOL="https",
                          GIT_AUTHOR_DATE=MERGE_DATE, GIT_COMMITTER_DATE=MERGE_DATE,
                          PYTHONNOUSERSITE="1")
        os.umask(0o077)
        require(Path.cwd().resolve() == ROOT, "Use the trusted controller checkout")
        git, options = publication_commands(ROOT)
        # actions/checkout puede omitir el sufijo .git; sólo normalizamos
        # estas dos representaciones exactas del repositorio autorizado.
        fetch = git("remote", "get-url", "--all", "origin")
        push = git("remote", "get-url", "--push", "--all", "origin")
        require(fetch == push and fetch in (URL, URL[:-4]), "Unexpected controller remote")
        require(git("remote") == "origin", "Controller must have only the authorized remote")
        # La receta no confía en headers persistentes de checkout anteriores.
        headers = subprocess.run(["git", "config", "--local", "--get-regexp", r"^http\..*extraheader$"],
                                 cwd=ROOT, env=options["env"], capture_output=True)
        require(headers.returncode == 1, "Unexpected persisted HTTP credential configuration")
        git("remote", "set-url", "origin", URL)
        require(git("rev-parse", "HEAD") == controller, "Controller checkout differs")
        if git("rev-parse", "--is-shallow-repository") == "true":
            git("-c", "credential.helper=", "-c", "http.followRedirects=false",
                "fetch", "--unshallow", "--no-tags", "origin", controller)
        audit(install=True)
        clean_head(git, controller)
        with TemporaryDirectory(prefix="xpr-workflow-publish-") as directory:
            bundle = carrier_bundle(Path(directory), options["env"])
            head = prepare(ROOT, git, options, bundle, ANCHOR)
            if args.phase == "stage":
                publish(ROOT, git, options, head, expected, secret)
            print(head)
    except ValueError as error:
        parser.error(str(error))
    except (OSError, subprocess.SubprocessError):
        parser.error("Workflow recovery command failed; verify reviewed inputs and credential permissions")


if __name__ == "__main__":
    main()
