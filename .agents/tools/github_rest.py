"""Acceso REST limitado a los endpoints del repositorio autorizado."""

import json
import os
import re
from urllib.error import HTTPError, URLError
from urllib.request import HTTPRedirectHandler, Request, build_opener

REPO = "jcg-admin/XpertvPortRoku"
API_ROOT = "https://api.github.com/repos/" + REPO
RUNS = re.compile(
    r"/actions/workflows/verify\.yml/runs\?branch=(?:develop|test)&event=push"
    r"&head_sha=[0-9a-f]{40}&per_page=1"
)
PR_RUNS = re.compile(
    r"/actions/workflows/verify\.yml/runs\?event=pull_request"
    r"&head_sha=[0-9a-f]{40}&per_page=1"
)
PR_READ = re.compile(r"/pulls/[1-9][0-9]*")
DEVELOP_RULESET = "/rulesets/30831070"
TEST_REF = "/git/ref/heads/test"
MAX_RESPONSE_BYTES = 1024 * 1024


class NoRedirect(HTTPRedirectHandler):
    """Impide que una redirección amplíe el alcance de la solicitud."""

    def redirect_request(self, req, fp, code, msg, headers, newurl):
        return None


def github_api(endpoint, payload=None):
    """Consulta CI o un PR; sólo abre PR con un token explícito."""
    writing = endpoint == "/pulls" and isinstance(payload, dict)
    reading = payload is None and (
        endpoint in {"", TEST_REF, DEVELOP_RULESET} or RUNS.fullmatch(endpoint)
        or PR_RUNS.fullmatch(endpoint) or PR_READ.fullmatch(endpoint)
    )
    if not (writing or reading):
        raise ValueError("Unsupported GitHub repository API operation")
    token = os.environ.get("XPR_GITHUB_TOKEN", "")
    if writing and not token:
        raise ValueError("XPR_GITHUB_TOKEN is required to open a pull request")
    if token and (not token.isascii() or not token.isprintable()
                  or any(char.isspace() for char in token)):
        raise ValueError("Invalid XPR_GITHUB_TOKEN")
    request = Request(
        API_ROOT + endpoint,
        data=json.dumps(payload).encode("utf-8") if writing else None,
        headers={"Accept": "application/vnd.github+json",
                 "Content-Type": "application/json",
                 "User-Agent": "XpertvPortRoku-branch-flow",
                 "X-GitHub-Api-Version": "2022-11-28"},
        method="POST" if writing else "GET",
    )
    if token:
        request.add_unredirected_header("Authorization", "Bearer " + token)
    try:
        with build_opener(NoRedirect()).open(request, timeout=15) as response:
            raw = response.read(MAX_RESPONSE_BYTES + 1)
    except HTTPError as error:
        raise ValueError(f"GitHub API rejected the operation (HTTP {error.code})") from None
    except (URLError, TimeoutError):
        raise ValueError("GitHub API connection failed") from None
    if len(raw) > MAX_RESPONSE_BYTES:
        raise ValueError("GitHub API response exceeds the limit")
    try:
        result = json.loads(raw)
    except (ValueError, RecursionError):
        raise ValueError("Invalid GitHub API response") from None
    if not isinstance(result, dict):
        raise ValueError("Invalid GitHub API response")
    return result
