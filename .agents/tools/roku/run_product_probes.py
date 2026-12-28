"""Ejecuta regresiones dirigidas desde sus archivos productivos."""
import argparse
from pathlib import Path
import re
import subprocess
import tempfile

from source_locator import current, revision_bytes

ROOT = Path(__file__).resolve().parents[3]
HERE = ROOT / "tests/roku"
APP = "xupertv-roku/"
SUITES = {
    "catalog-error-copy": (4, {
        "components/17c82.brs": ["SetGridError"],
        "source/d29a3.brs": ["SafeStr"],
    }),
    "poster-provenance": (9, {
        "components/17c82.brs": ["UrlHost", "RewriteUrlHost", "ExpandPosterFallbacks", "OnPosterLoadStatus"],
        "source/d29a3.brs": ["SafeStr"],
    }),
    "session-renewal": (4, {
        "components/17c82.brs": ["OnStart", "OnCategoriesError", "SetGridError"],
        "source/a7f19.brs": ["Api_LicenseGone"],
        "source/d29a3.brs": ["SafeStr"],
    }),
    "catalog-page-retry": (4, {
        "components/17c82.brs": [
            "LoadItemsForCurrentCategory", "GetCatId", "IsFavCat", "LoadVodPage",
            "OnVodPageResp", "OnVodPageError", "MaybeLoadMoreVod", "IsVodSection",
            "SetGridError",
        ],
        "source/a7f19.brs": ["Api_ParseOp", "Api_LicenseGone"],
        "source/d29a3.brs": ["SafeStr"],
    }),
    "startup-provider": (
        4, {"components/17c82.brs": ["FindStartupChannel"], "source/d29a3.brs": ["SafeStr"]},
    ),
    "vod-cta": (
        8, {"components/17c82.brs": ["PlayVodDetail", "OnVodDetailWarning", "StartVodDetailPlayback"]},
    ),
}
LABELS = {
    "catalog-error-copy": {"malformed provider copy is private", "timeout has next action",
                           "authorization has next action", "untrusted context is not echoed"},
    "poster-provenance": {
        "E36 public poster origin ordering",
        "E37 other poster paths do not change origin",
        "E38 poster scheme preserved and URLs deduplicated",
        "Intermediate status keeps the requested poster",
        "Poster failure selects the next source",
        "Poster readiness remembers one successful host",
        "Alternate readiness records the original host as unavailable",
        "Poster exhaustion retries the original source once",
        "Exhausted poster does not start an unbounded retry",
    },
    "session-renewal": {
        "renewed callback consumes signal and replaces task",
        "retired task error preserves catalogue",
        "off-section error preserves catalogue",
        "active task error renders once",
    },
    "catalog-page-retry": {"network", "malformed", "missing", "stale"},
    "startup-provider": {"foreign provider with same category", "current provider recovery",
                         "legacy record without provider marker", "locked recovered channel"},
    "vod-cta": {"CTA offers variant search", "catalog metadata not guaranteed",
                "warning does not start by itself", "confirm starts unchanged normal pipeline",
                "same content remains selected", "cancel does not start",
                "unknown capability does not suppress negotiation", "explicit bridge keeps normal pipeline"},
}


def assemble(suite, revision=None):
    """Conserva cuerpos exactos salvo la construcción del diálogo fuera de Roku."""
    output = []
    if suite != "vod-cta":
        output.append((HERE / "check_value.brs").read_bytes())
    for path, routine_names in SUITES[suite][1].items():
        raw = (current(ROOT / APP, path).read_bytes() if revision is None
               else revision_bytes(ROOT, revision, path))
        if suite == "poster-provenance" and path.startswith("components/") and b"function UrlHost(" not in raw:
            artwork = "components/HomeScreen/CatalogPosterArtwork.brs"
            raw = (current(ROOT / APP, artwork).read_bytes() if revision is None
                   else revision_bytes(ROOT, revision, artwork))
        if suite == "catalog-page-retry" and b"MergeVodPageRows(" in raw:
            page_data = "source/VodCatalogPageData.brs"
            output.append(current(ROOT / APP, page_data).read_bytes() if revision is None
                          else revision_bytes(ROOT, revision, page_data))
        if suite == "startup-provider" and path.startswith("components/") and b"function FindStartupChannel(" not in raw:
            startup = "components/HomeScreen/LiveStartupRecovery.brs"
            raw = (current(ROOT / APP, startup).read_bytes() if revision is None
                   else revision_bytes(ROOT, revision, startup))
        if suite == "vod-cta" and b"sub RetireVodDetailWarning(" in raw:
            routine_names = [*routine_names, "RetireVodDetailWarning"]
        if suite == "startup-provider" and b"function LiveStartupPlayable(" in raw:
            routine_names = [*routine_names, "LiveStartupPlayable"]
        for routine in routine_names:
            regex = rb"^(function|sub) " + routine.encode() + rb"\(.*?^end \1\r?(?:\n|$)"
            matches = list(re.finditer(regex, raw, re.M | re.S))
            if len(matches) != 1:
                raise ValueError(f"Missing or ambiguous product routine: {routine}")
            body = matches[0][0]
            if routine == "PlayVodDetail":
                boundary = b'CreateObject("roSGNode", "StandardMessageDialog")'
                if body.count(boundary) != 1:
                    raise ValueError("Unexpected dialog adapter boundary")
                body = body.replace(boundary, b"FakeDialog()")
            output.append(body)
    filename = "PosterProvenanceFixture.brs" if suite == "poster-provenance" else suite + ".brs"
    output.append((HERE / "fixtures" / "product-probes" / filename).read_bytes())
    return b"\n".join(output)


def run_suite(brs, suite, revision=None):
    """Valida resultado por caso; una salida cero de brs no es suficiente."""
    import json

    with tempfile.TemporaryDirectory(prefix="xpr-roku-probes-") as tmp:
        work = Path(tmp)
        (work / "manifest").write_text("title=Product probes\nmajor_version=1\nminor_version=0\nbuild_version=0\n")
        program = work / "test.brs"
        program.write_bytes(assemble(suite, revision))
        run = subprocess.run([str(brs), "-r", tmp, str(program)], capture_output=True,
                             encoding="utf-8", timeout=25, check=False)
        output = run.stdout
        verdicts = []
        for line in output.splitlines():
            match = re.fullmatch(r"(PASS|FAIL)\s+(.+)", line)
            if match:
                value = match[2]
                label = json.loads(value)["label"] if value.startswith("{") else value.strip()
                verdicts.append((match[1], label))
        complete = (len(verdicts) == SUITES[suite][0]
                    and {label for _, label in verdicts} == LABELS[suite])
        ok = (run.returncode == 0 and not run.stderr and complete
              and all(status == "PASS" for status, _ in verdicts)
              and output.splitlines().count("FAILURES= 0") == 1)
        return ok, output, run.stderr


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--brs", required=True, type=Path)
    cli.add_argument("--suite", choices=sorted(SUITES))
    cli.add_argument("--revision", help="Commit exacto para repetir una preimagen")
    args = cli.parse_args()
    brs = args.brs.resolve(strict=True)
    version = subprocess.check_output([str(brs), "--version"], text=True).strip()
    if version != "0.45.0":
        raise SystemExit(f"Expected brs 0.45.0, observed {version}")
    if args.revision and not re.fullmatch("[0-9a-f]{40}", args.revision):
        cli.error("--revision requires the full commit")
    failed = False
    for suite in ([args.suite] if args.suite else sorted(SUITES)):
        ok, stdout, stderr = run_suite(brs, suite, args.revision)
        print(f"SUITE {suite}\n{stdout}", end="")
        if stderr:
            print(stderr, end="")
        failed |= not ok
    raise SystemExit(1 if failed else 0)


if __name__ == "__main__":
    main()
