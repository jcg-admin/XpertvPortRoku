"""Crea únicamente la referencia revisada del guard de archivos; nunca la actualiza."""

import json
import os
import re
import sys
import urllib.error
import urllib.request


TARGET = re.compile(r"refs/heads/fix/standalone-archive-guard")
OID = re.compile(r"bec32b6ed5c03db995418c1b4821b682da02c986")
URL = "https://api.github.com/repos/jcg-admin/XpertvPortRoku/git/refs"


class NoRedirect(urllib.request.HTTPRedirectHandler):
    """No permite reenviar el secreto a otro destino."""

    def redirect_request(self, req, fp, code, msg, headers, newurl):
        return None


def main():
    if len(sys.argv) != 3 or not TARGET.fullmatch(sys.argv[1]) or not OID.fullmatch(sys.argv[2]):
        raise SystemExit("Expected an exact reviewed archive guard reference and commit")
    target, head = sys.argv[1:]
    request = urllib.request.Request(
        URL, data=json.dumps({"ref": target, "sha": head}).encode("ascii"),
        headers={"Authorization": "Bearer " + os.environ["XPR_INTAKE_TOKEN"],
                 "Accept": "application/vnd.github+json",
                 "Content-Type": "application/json",
                 "User-Agent": "xpr-archive-guard-intake"},
        method="POST")
    try:
        with urllib.request.build_opener(NoRedirect()).open(request, timeout=20) as response:
            result = json.load(response)
            if response.status != 201 or result.get("ref") != target or result.get("object", {}).get("sha") != head:
                raise SystemExit("Unexpected GitHub create-ref response")
    except urllib.error.HTTPError as error:
        raise SystemExit(f"GitHub create-only ref rejected: HTTP {error.code}") from None
    except urllib.error.URLError:
        raise SystemExit("GitHub create-only ref unavailable") from None


if __name__ == "__main__":
    main()
