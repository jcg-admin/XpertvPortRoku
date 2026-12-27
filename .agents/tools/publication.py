"""Restringe los destinos de escritura de G02 antes de publicar."""
import argparse
import os
from pathlib import Path
import subprocess
import sys

from integrate_bundles_publish import verify_pre_push

REPO = "jcg-admin/XpertvPortRoku"
URL = "https://github.com/" + REPO + ".git"
BLOCKED = "file:///dev/null"


def git(*args):
    return subprocess.check_output(["git", *args], encoding="utf-8").splitlines()


def require(condition, detail="Revisar origen, destinos y hooks."):
    if not condition:
        raise SystemExit(f"G02: publicación bloqueada. {detail}")


def verify_hook(platform=os.name):
    hook = Path(".githooks/pre-push")
    require(hook.is_file() and not hook.is_symlink(),
            "Falta el hook pre-push regular.")
    entries = git("ls-files", "--stage", "--", hook.as_posix())
    require(len(entries) == 1, "El hook pre-push debe estar versionado.")
    metadata, _, path = entries[0].partition("\t")
    fields = metadata.split()
    require(len(fields) == 3 and fields[0] == "100755"
            and fields[2] == "0" and path == hook.as_posix(),
            "El índice Git debe conservar pre-push en modo 100755.")
    # NTFS no expone los permisos de ejecución POSIX a Python.
    # El índice conserva la intención; git hook run verifica la invocación.
    if platform != "nt":
        require(hook.stat().st_mode & 0o111,
                "El hook pre-push debe ser ejecutable en POSIX.")


def audit(install=False):
    remotes = git("remote")
    require("origin" in remotes)
    if install:
        hooks = subprocess.run(["git", "config", "--get", "core.hooksPath"],
                               encoding="utf-8", capture_output=True)
        if hooks.returncode == 1:
            folder = Path(git("rev-parse", "--git-path", "hooks")[0])
            require(all(p.name.endswith(".sample") for p in folder.glob("*")))
        else:
            require(hooks.returncode == 0 and hooks.stdout == ".githooks\n")
        git("config", "--local", "core.hooksPath", ".githooks")
        git("config", "--local", "remote.pushDefault", "origin")
    require(git("config", "--get", "core.hooksPath") == [".githooks"])
    require(git("config", "--get", "remote.pushDefault") == ["origin"])
    verify_hook()
    for name in remotes:
        if name != "origin" and install:
            git("config", "--local", "--replace-all", f"remote.{name}.pushurl", BLOCKED)
        fetch = git("remote", "get-url", "--all", name)
        push = git("remote", "get-url", "--push", "--all", name)
        require((fetch == push == [URL]) if name == "origin" else push == [BLOCKED])


def main():
    parser = argparse.ArgumentParser()
    commands = parser.add_subparsers(dest="command", required=True)
    commands.add_parser("install")
    commands.add_parser("check")
    hook = commands.add_parser("push")
    hook.add_argument("remote")
    hook.add_argument("url")
    pr = commands.add_parser("pr")
    pr.add_argument("branch")
    pr.add_argument("title")
    args = parser.parse_args()
    audit(args.command == "install")
    if args.command == "push":
        require(args.remote == "origin" and args.url == URL)
        try:
            verify_pre_push(Path.cwd(), sys.stdin.buffer.read(4097))
        except (OSError, ValueError, subprocess.CalledProcessError) as error:
            detail = (error.stderr or error.stdout or str(error)).strip() if isinstance(
                error, subprocess.CalledProcessError) else str(error)
            require(False, detail)
    if args.command == "pr":
        git("check-ref-format", "refs/heads/" + args.branch)
        require(git("branch", "--show-current") == [args.branch])
        sha, = git("rev-parse", "HEAD")
        ref = "refs/heads/" + args.branch
        require(git("ls-remote", "origin", ref) == [sha + "\t" + ref])
        subprocess.run(["gh", "api", "--hostname", "github.com", "--method", "POST",
                        "repos/" + REPO + "/pulls", "-f", "base=main", "-f", "head=" + args.branch,
                        "-f", "title=" + args.title, "-F", "body=@-"], check=True)


if __name__ == "__main__":
    main()
