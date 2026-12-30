"""Ejecuta las tres cohortes revisadas; nunca usa informes entrantes."""

import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tarfile
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parents[2]
CUT = "828ee74687246b2a69266b4aae5c7f09410cec69"
RED = "09ce903c3108102ef7f08e338ba379b1ab83350a"
NODE_ARCHIVE = "fb870226119d47378fa9c92c4535389c72dae14fcc7b47e6fdcc82c43de5a547"
NODE_FOLDER = "node-v22.16.0-linux-x64"
SRT_RUNNER = "build/roku-only/node/run_srt_separator.mjs"
DELAY_RUNNER = "build/roku-only/node/run_subtitle_delay_start.mjs"
MEDIA_RUNNER = "build/roku-only/hls/run_direct_media.mjs"
FILES = (
    SRT_RUNNER, DELAY_RUNNER, MEDIA_RUNNER, "build/roku-only/node/SrtSeparatorFixture.brs",
    "build/roku-only/node/SubtitleDelayStartFixture.brs", "tests/roku/check_value.brs",
)
SUBTITLE_FILES = (
    "components/VideoPlayer/subtitles/SubtitleTask.brs",
    "components/VideoPlayer/subtitles/ApplicationSubtitles.brs",
)
PLAYBACK_FILES = (
    "components/VideoPlayer/VideoPlayer.brs",
    "components/HomeScreen/CodecProbeTask/CodecProbeTask.brs",
)
EXPECTED_GREEN = (
    ("handoff-green", 8), ("green", 4), ("order-green", 9), ("fraction-green", 9),
    ("clock-green", 7), ("boundary-green", 7), ("blank-green", 6), ("line-end-green", 6),
    ("bom-green", 6),
)


def require(condition, message):
    if not condition:
        raise ValueError(message)


def digest(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def run(*args, cwd=ROOT, env=None, timeout=240):
    result = subprocess.run(args, cwd=cwd, env=env, capture_output=True, check=False,
                            stdin=subprocess.DEVNULL, timeout=timeout)
    if result.returncode:
        raise ValueError(f"Qualification command failed ({result.returncode}): {Path(args[0]).name}")
    return result.stdout


def git_blob(revision, name, env):
    return run("git", "--no-replace-objects", "-c", "protocol.allow=never",
               "cat-file", "blob", f"{revision}:{name}", env=env)


def write(root, name, data):
    path = root / name
    path.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
    with path.open("xb") as stream:
        stream.write(data)


def install_tools(toolchain, workspace, env, *, revision=CUT):
    archive = workspace / "node.tgz"
    shutil.copyfile(toolchain / "node.tgz", archive)
    require(digest(archive) == NODE_ARCHIVE, "Pinned Node archive differs")
    with tarfile.open(archive, "r:gz") as source:
        source.extractall(workspace, filter="data")
    node_bin = workspace / NODE_FOLDER / "bin"
    node, npm = node_bin / "node", node_bin / "npm"
    env = dict(env, PATH=f"{node_bin}:{env['PATH']}")
    require(run(node, "--version", env=env).strip() == b"v22.16.0"
            and run(npm, "--version", env=env).strip() == b"10.9.2",
            "Pinned Node/npm versions differ")
    cache = workspace / "npm-cache"
    shutil.copytree(toolchain / "cache" / "_cacache", cache / "_cacache")
    user_config = workspace / "user.npmrc"
    global_config = workspace / "global.npmrc"
    user_config.touch(exist_ok=False)
    global_config.touch(exist_ok=False)
    tools = workspace / "tools"
    for name in ("brs", "bsc"):
        for member in ("package.json", "package-lock.json"):
            raw = git_blob(revision, f"build/toolchain/{name}/{member}", env)
            require((toolchain / name / member).read_bytes() == raw, "Toolchain lock differs from Git")
            write(tools / name, member, raw)
        run(npm, "ci", "--offline", "--ignore-scripts", "--engine-strict",
            "--no-audit", "--no-fund", "--registry=https://registry.npmjs.org/",
            "--userconfig", user_config, "--globalconfig", global_config, "--cache", cache,
            cwd=tools / name, env=env)
    brs = tools / "brs/node_modules/.bin/brs"
    require(run(brs, "--version", env=env).strip() == b"0.45.0", "Pinned brs version differs")
    return node, brs, tools / "bsc", env


def check_summary(raw, phase, passed, failed=0):
    expected = f"SUMMARY {phase} {passed} PASS {failed} FAIL".encode()
    require(raw.splitlines().count(expected) == 1
            and len(re.findall(rb"^PASS \{", raw, flags=re.M)) == passed
            and len(re.findall(rb"^FAIL \{", raw, flags=re.M)) == failed,
            "Unexpected productive regression assertions")


def legacy_functional(profile, sources, good, red, node, brs, env):
    """Conserva la receta histórica del primer corte."""
    for name in FILES:
        write(sources, name, git_blob(profile.source_revision, name, env))
    for name in SUBTITLE_FILES + PLAYBACK_FILES:
        write(good, name, git_blob(profile.source_revision, f"xupertv-lib/src/{name}", env))
    for name in SUBTITLE_FILES:
        write(red, name, git_blob(profile.red_revision, f"xupertv-lib/src/{name}", env))
    red_output = run(node, sources / SRT_RUNNER, red, brs, "handoff-red", env=env)
    check_summary(red_output, "handoff-red", 6, 2)
    green_outputs = []
    for check, count in EXPECTED_GREEN:
        outcome = run(node, sources / SRT_RUNNER, good, brs, check, env=env)
        check_summary(outcome, check, count)
        green_outputs.append(outcome)
    outcome = run(node, sources / DELAY_RUNNER, good, brs, "green", env=env)
    check_summary(outcome, "green", 4)
    green_outputs.append(outcome)
    return dict(red_revision=profile.red_revision, red_fail=2, green_pass=66,
                logs=[out.decode() for out in [red_output, *green_outputs]])


def evidence_run(revision, phase, root):
    """Sólo corte y recetas nombrados, con ejecuciones nuevas en custodia."""
    from laboratory_profiles import select_laboratory
    profile = select_laboratory(revision)
    require(phase in {"inner", "outer"}, "Unqualified laboratory phase")
    from verify_qualification_gate import POLICY, REQUIRED, require_private_root

    require_private_root(root)
    policy = json.loads(POLICY.read_bytes())
    require(policy["baseline"]["sha256"] == profile.baseline_sha256,
            "Reviewed laboratory baseline differs from Gate")
    toolchain = Path(os.environ.get("XPR_PRIVATE_QUALIFICATION_TOOLCHAIN", ""))
    require(toolchain.is_absolute() and toolchain.resolve(strict=True) == toolchain,
            "Expected direct private toolchain custody")
    model_delta = ROOT / "build/roku/lab0010_source_delta.py"
    require(model_delta.is_file(), "Trusted offline source-delta runner is not installed")
    with TemporaryDirectory(prefix=profile.laboratory.lower() + "-", dir=root) as directory:
        # Nunca ejecutar Node/npm con opciones inyectadas por el entorno.
        work = Path(directory)
        env = dict(PATH="/usr/bin:/bin", HOME=directory, TMPDIR=directory, LANG="C", LC_ALL="C",
                   GIT_CONFIG_NOSYSTEM="1", GIT_CONFIG_GLOBAL=os.devnull,
                   GIT_NO_REPLACE_OBJECTS="1", GIT_NO_LAZY_FETCH="1", GIT_TERMINAL_PROMPT="0")
        node, brs, bsc, env = install_tools(toolchain, work, env, revision=revision)
        sources, good, red = work / "scripts", work / "green", work / "red"
        if profile.functional_recipe == "subtitle-handoff-v1":
            functional = legacy_functional(profile, sources, good, red, node, brs, env)
        elif profile.functional_recipe == "native-subtitle-recovery-v1":
            from lab0011_qualification import native_subtitle_recovery
            functional = native_subtitle_recovery(profile, sources, good, red, node, brs, env)
        elif profile.functional_recipe == "native-playback-continuity-v1":
            from lab0012_qualification import playback_continuity
            functional = playback_continuity(profile, sources, good, red, node, brs, env)
        elif profile.functional_recipe == "integral-redesign-v1":
            from lab0013_qualification import integral_redesign
            functional = integral_redesign(profile, sources, good, red, node, brs, env)
        else:
            raise ValueError("Unqualified or pending functional recipe")
        if profile.functional_recipe != "subtitle-handoff-v1":
            for name in (MEDIA_RUNNER,):
                write(sources, name, git_blob(revision, name, env))
            for name in PLAYBACK_FILES:
                target = good / name
                if not target.exists():
                    write(good, name, git_blob(revision, f"xupertv-lib/src/{name}", env))
        ffmpeg, ffprobe = Path("/usr/bin/ffmpeg").resolve(), Path("/usr/bin/ffprobe").resolve()
        tool_receipt = {path.name: {"sha256": digest(path), "version": run(path, "-version", env=env)
                                   .decode().splitlines()[0]} for path in (ffmpeg, ffprobe)}
        loopback = json.loads(run(node, sources / MEDIA_RUNNER, "--source", good, brs, ffmpeg, ffprobe, env=env))
        require(loopback.get("scope") == "format_selection_and_real_loopback_decode"
                and loopback.get("physical") == loopback.get("native_video_node") == "NOT_RUN"
                and len(loopback["cases"]) == 4
                and all(case.get("decode") == "PASS" for case in loopback["cases"])
                and len(loopback["requests"]) == 72 and len(loopback["rangeValidation"]) == 10
                and all(digest(path) == tool_receipt[path.name]["sha256"] for path in (ffmpeg, ffprobe)),
                "Loopback coverage or media tool identity differs")
        source_delta = json.loads(run(sys.executable, "-I", "-B", model_delta,
                                      "--revision", revision, "--red-base", profile.red_revision,
                                      "--node", node, "--toolchain", bsc, env=env))
        require(source_delta.get("revision") == revision and source_delta.get("status") == "PASS"
                and source_delta.get("from_revision") == profile.red_revision
                and source_delta.get("plans_byte_identical") is True
                and source_delta.get("git_fsck_strict") == "PASS", "Offline Git delta is unqualified")
        toolchain_receipt = {
            "node_archive_sha256": NODE_ARCHIVE, "node_sha256": digest(node),
            "npm_version": "10.9.2", "brs_version": "0.45.0",
            "lock_sha256": {
                "brs": digest(bsc.parent / "brs/package-lock.json"),
                "bsc": digest(bsc / "package-lock.json"),
            },
        }
        recipes = (Path(__file__), model_delta, ROOT / "build/roku/verify_qualification_gate.py")
        if profile.functional_recipe != "subtitle-handoff-v1":
            recipes += tuple(ROOT / "build/roku" / name for name in
                             ("laboratory_profiles.py", "lab0011-profile.json", "lab0011_qualification.py"))
        if profile.functional_recipe == "native-playback-continuity-v1":
            recipes += tuple(ROOT / "build/roku" / name for name in
                             ("lab0012-profile.json", "lab0012_qualification.py"))
        if profile.functional_recipe == "integral-redesign-v1":
            recipes += tuple(ROOT / "build/roku" / name for name in
                             ("lab0013-profile.json", "lab0013-cases.json", "lab0013_qualification.py"))
        recipe_receipt = {path.name: digest(path) for path in recipes}
        outcomes = {
            "functional_red_green": functional,
            "functional_loopback": dict(observation=loopback, tools=tool_receipt),
            "source_delta": source_delta,
        }
    evidence = dict(revision=revision, baseline=policy["baseline"], evidence={})
    for criterion, body in outcomes.items():
        name = f"{phase}-{criterion}.json"
        raw = (json.dumps({**body, "kind": REQUIRED[criterion], "status": "PASS", "revision": revision,
                           "toolchain": toolchain_receipt, "recipe_files_sha256": recipe_receipt},
                          sort_keys=True, indent=2) + "\n").encode()
        write(root, name, raw)
        evidence["evidence"][criterion] = dict(kind=REQUIRED[criterion], status="PASS", revision=revision,
                                               sha256=hashlib.sha256(raw).hexdigest(), path=name)
    return evidence, f"{profile.laboratory} {profile.functional_recipe}, real media loopback and offline source integration"
