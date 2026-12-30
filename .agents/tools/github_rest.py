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
RULESET_READ = re.compile(r"/rulesets/[1-9][0-9]*")
REVIEWS_READ = re.compile(r"/pulls/[1-9][0-9]*/reviews\?per_page=100&page=[1-9][0-9]*")
CHECKS_READ = re.compile(
    r"/commits/[0-9a-f]{40}/check-runs\?check_name=verify&filter=latest&per_page=100"
)
COMMIT_READ = re.compile(r"/git/commits/[0-9a-f]{40}")
COMPARE_READ = re.compile(r"/compare/[0-9a-f]{40}\.\.\.[0-9a-f]{40}")
REVIEWER_PERMISSION_READ = re.compile(
    r"/collaborators/[A-Za-z0-9][A-Za-z0-9-]{0,38}(?:%5Bbot%5D)?/permission"
)
DEVELOP_RULESET = "/rulesets/30831070"
TEST_REF = "/git/ref/heads/test"
MAX_RESPONSE_BYTES = 1024 * 1024


class NoRedirect(HTTPRedirectHandler):
    """Impide que una redirección amplíe el alcance de la solicitud."""

    def redirect_request(self, req, fp, code, msg, headers, newurl):
        return None


def _request_json(url, method, payload=None, *, response_type=dict, require_token=False):
    """Transporte interno; las entradas públicas fijan el destino y método."""
    token = os.environ.get("XPR_GITHUB_TOKEN", "")
    if require_token and not token:
        raise ValueError("XPR_GITHUB_TOKEN is required for this operation")
    if token and (not token.isascii() or not token.isprintable()
                  or any(char.isspace() for char in token)):
        raise ValueError("Invalid XPR_GITHUB_TOKEN")
    request = Request(
        url,
        data=json.dumps(payload).encode("utf-8") if payload is not None else None,
        headers={"Accept": "application/vnd.github+json",
                 "Content-Type": "application/json",
                 "User-Agent": "XpertvPortRoku-branch-flow",
                 "X-GitHub-Api-Version": "2022-11-28"},
        method=method,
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
    if not isinstance(result, response_type):
        raise ValueError("Invalid GitHub API response")
    return result


def github_api(endpoint, payload=None):
    """Consulta CI o un PR; sólo abre PR con un token explícito."""
    writing = endpoint == "/pulls" and isinstance(payload, dict)
    reading = payload is None and (
        endpoint in {"", TEST_REF} or RUNS.fullmatch(endpoint) or PR_RUNS.fullmatch(endpoint)
        or PR_READ.fullmatch(endpoint) or RULESET_READ.fullmatch(endpoint)
        or REVIEWS_READ.fullmatch(endpoint) or CHECKS_READ.fullmatch(endpoint)
        or COMMIT_READ.fullmatch(endpoint) or COMPARE_READ.fullmatch(endpoint)
        or REVIEWER_PERMISSION_READ.fullmatch(endpoint)
    )
    if not (writing or reading):
        raise ValueError("Unsupported GitHub repository API operation")
    return _request_json(API_ROOT + endpoint, "POST" if writing else "GET",
                         payload, require_token=writing,
                         response_type=list if REVIEWS_READ.fullmatch(endpoint) else dict)


def github_authenticated_actor():
    """Identifica sólo al usuario autenticado; no conserva otros datos."""
    result = _request_json("https://api.github.com/user", "GET", require_token=True)
    return {"login": result.get("login"), "id": result.get("id")}


def require_hosted_merge_defaults(settings):
    """Exige el título clásico del servidor y un modo de cuerpo conocido."""
    if (not isinstance(settings, dict) or settings.get("full_name") != REPO
            or settings.get("allow_merge_commit") is not True
            or settings.get("merge_commit_title") != "MERGE_MESSAGE"
            or settings.get("merge_commit_message") not in ("PR_TITLE", "PR_BODY", "BLANK")):
        raise ValueError("Canonical hosted merge defaults are not verified")


def github_merge_pr(number, head):
    """Única escritura de integración: PUT con precondición de head y merge."""
    if (type(number) is not int or number <= 0 or not isinstance(head, str)
            or not re.fullmatch(r"[0-9a-f]{40}", head) or head == "0" * 40):
        raise ValueError("Expected exact PR number and reviewed head")
    # Relee con el actor de la escritura, justo antes del único PUT.
    # GitHub no ofrece CAS de configuración; no se inventa un título propio.
    require_hosted_merge_defaults(_request_json(API_ROOT, "GET", require_token=True))
    return _request_json(API_ROOT + f"/pulls/{number}/merge", "PUT",
                         {"sha": head, "merge_method": "merge"}, require_token=True)
