"""Adaptador Git confiable, sin ejecutar código recibido ni almacenar el token."""
from contextlib import contextmanager
import os
from pathlib import Path
import shutil
import subprocess
from tempfile import TemporaryDirectory

from reviewed_workflow_contract import (
    EXPERIMENT_BRANCH, TARGET, URL, ZERO, OID, matching, publication_git_args, require,
)

ASKPASS = """#!/bin/sh
case "$1" in
  "Username for 'https://github.com/jcg-admin/XpertvPortRoku.git': ") printf '%s\\n' x-access-token ;;
  "Password for 'https://x-access-token@github.com/jcg-admin/XpertvPortRoku.git': ") printf '%s\\n' "$XPR_REVIEWED_WORKFLOW_TOKEN" ;;
  *) exit 1 ;;
esac
"""


def pre_push_hook(head):
    """Acepta una sola creación, nunca una actualización o un borrado."""
    require(matching(OID, head) and head != ZERO, "Expected exact workflow head")
    return f"""#!/bin/sh
[ "$#" -eq 2 ] && [ "$1" = '{URL}' ] && [ "$2" = '{URL}' ] || exit 1
IFS=' ' read -r local_ref local_oid remote_ref remote_oid rest || exit 1
[ "$local_ref" = '{head}' ] && [ "$local_oid" = '{head}' ] &&
[ "$remote_ref" = '{TARGET}' ] && [ "$remote_oid" = '{ZERO}' ] &&
[ -z "$rest" ] || exit 1
if IFS= read -r extra || [ -n "$extra" ]; then exit 1; fi
exit 0
"""


@contextmanager
def trusted_git_transport(token, head, *, run=subprocess.run):
    """Entrega al proceso Git sólo argumentos previstos y una credencial efímera."""
    require(type(token) is str and token and not any(char.isspace() or ord(char) < 33 for char in token),
            "Invalid scoped workflow token")
    require(os.name == "posix", "Trusted workflow transport requires POSIX")
    executable = shutil.which("git")
    require(executable is not None, "Trusted Git executable not found")
    executable = str(Path(executable).resolve(strict=True))
    common, push, destination = publication_git_args(head)
    anchor = "refs/heads/" + EXPERIMENT_BRANCH
    query = common + ["ls-remote", "--refs", URL, anchor, TARGET]
    allowed = (query, push + ["--dry-run"] + destination, push + destination)
    with TemporaryDirectory(prefix="xpr-workflow-transport-") as directory:
        work = Path(directory)
        hooks = work / "hooks"
        hooks.mkdir()
        hook = hooks / "pre-push"
        askpass = work / "askpass"
        for path, text in ((hook, pre_push_hook(head)), (askpass, ASKPASS)):
            path.write_text(text, encoding="utf-8")
            path.chmod(0o700)
        env = {
            "PATH": os.defpath, "HOME": str(work), "XDG_CONFIG_HOME": str(work),
            "GIT_CONFIG_NOSYSTEM": "1", "GIT_CONFIG_GLOBAL": os.devnull,
            "GIT_TERMINAL_PROMPT": "0", "GIT_NO_REPLACE_OBJECTS": "1",
            "GIT_NO_LAZY_FETCH": "1", "GIT_ASKPASS": str(askpass),
            "XPR_REVIEWED_WORKFLOW_TOKEN": token, "LC_ALL": "C",
        }

        def transport(cwd, args):
            require(args in allowed, "Unexpected workflow Git transport arguments")
            try:
                result = run(
                    [executable, "-c", "core.hooksPath=" + str(hooks), *args],
                    cwd=cwd, env=env, capture_output=True, stdin=subprocess.DEVNULL, timeout=180,
                )
            except (OSError, subprocess.SubprocessError):
                raise ValueError("Trusted workflow Git transport failed") from None
            require(result.returncode == 0, "Trusted workflow Git transport rejected operation")
            return result.stdout if args == query else b""

        yield transport
