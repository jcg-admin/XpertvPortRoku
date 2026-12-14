"""Restringe los destinos de escritura de G02 antes de publicar."""
import argparse
from pathlib import Path
import subprocess

REPO = "jcg-admin/XpertvPortRoku"
URL = "https://github.com/" + REPO + ".git"
BLOCKED = "file:///dev/null"


def git(*args):
    return subprocess.check_output(["git", *args], text=True).splitlines()


def require(condition):
    if not condition:
        raise SystemExit("G02: publicación bloqueada. Revisar origen, destinos y hooks.")


def audit(install=False):
    remotes = git("remote")
    require("origin" in remotes)
    if install:
        hooks = subprocess.run(["git", "config", "--get", "core.hooksPath"],
                               text=True, capture_output=True)
        if hooks.returncode == 1:
            folder = Path(git("rev-parse", "--git-path", "hooks")[0])
            require(all(p.name.endswith(".sample") for p in folder.glob("*")))
        else:
            require(hooks.returncode == 0 and hooks.stdout == ".githooks\n")
        git("config", "--local", "core.hooksPath", ".githooks")
        git("config", "--local", "remote.pushDefault", "origin")
    require(git("config", "--get", "core.hooksPath") == [".githooks"])
    require(git("config", "--get", "remote.pushDefault") == ["origin"])
    require(Path(".githooks/pre-push").stat().st_mode & 0o111)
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
