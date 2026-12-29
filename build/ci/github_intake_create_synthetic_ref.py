"""Crea únicamente la referencia fija del ensayo público; nunca la actualiza."""

import json
import os
import urllib.error
import urllib.request


TARGET = "refs/heads/qa/dot-intake-smoke"
HEAD = "222992cad3fd627a8ab7b0efcffe57e470c7ef45"
URL = "https://api.github.com/repos/jcg-admin/XpertvPortRoku/git/refs"


class NoRedirect(urllib.request.HTTPRedirectHandler):
    """No permite reenviar el secreto a otro destino."""

    def redirect_request(self, req, fp, code, msg, headers, newurl):
        return None


def main():
    request = urllib.request.Request(
        URL, data=json.dumps({"ref": TARGET, "sha": HEAD}).encode("ascii"),
        headers={"Authorization": "Bearer " + os.environ["XPR_INTAKE_TOKEN"],
                 "Accept": "application/vnd.github+json",
                 "Content-Type": "application/json",
                 "User-Agent": "xpr-synthetic-intake"},
        method="POST")
    try:
        with urllib.request.build_opener(NoRedirect()).open(request, timeout=20) as response:
            result = json.load(response)
            if response.status != 201 or result.get("ref") != TARGET or result.get("object", {}).get("sha") != HEAD:
                raise SystemExit("Unexpected GitHub create-ref response")
    except urllib.error.HTTPError as error:
        raise SystemExit(f"GitHub create-only ref rejected: HTTP {error.code}") from None
    except urllib.error.URLError:
        raise SystemExit("GitHub create-only ref unavailable") from None


if __name__ == "__main__":
    main()
