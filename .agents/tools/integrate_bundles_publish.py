"""Publica sólo la rama autorizada, sin reescribir ni alterar credenciales."""

import os
from pathlib import Path
import re
import subprocess
import sys


AUTHORIZED_BRANCH = "xpr-coord-operational-milestone"
REMOTE_REF = "refs/heads/" + AUTHORIZED_BRANCH
# Recepción puntual de Dirección: no habilita otras ramas ni OTA.
DELIVERY_REF = "refs/heads/xpr-dot-delivery"
# Destino histórico de reconstrucción, nunca prerrequisito local.
INTEGRATION_REF = "refs/heads/xpr-integration-03651b0d"
RECOVERED_MERGE = "f36000e5fabbf920e4f7037474808b4661364516"
DELIVERY_BASE = "623890ec70dc2dcf604168230b5af1a7daca46a6"
DELIVERY_HEAD = "03651b0db21764c326aec194922f2dd3ca3c9a27"
PUBLISHED_HEAD = "46e136d836b2ce5bd3f2caeda090f8d4e64839a7"
OTA_MOVE_COMMIT = "78fe1d7c14107924c8fd68511683a0ae87b3f7c3"
OTA_SOURCE = "xupertv-roku/installer/publicar_ota.py"
OTA_DESTINATION = "xupertv-lib/src/installer/publicar_ota.py"
OTA_BLOB = b"0287422ff5d0e6bc2367ac11dc099f4ef4b364d1"
TOOLS = Path(__file__).resolve().parent
RESTRICTED = re.compile(
    r"(^|/)(bld07|reference-custody|incoming-references)(/|$)"
    r"|(^|/)(publicar_ota|publish_ota)\.py$"
    r"|\.(zip|xlsx|bundle|tar\.gz|tar\.xz|pkg|exe)$", re.IGNORECASE,
)


LEGACY_ROOT_ARTIFACTS = frozenset({
    "XuperTV-Instalador.exe",
    "XuperTV-Puente-PC.exe",
    "XuperTV-v3-fixed.zip",
    "XuperTV-vManguangua-fixed.zip",
})
OBJECT_ID = re.compile(rb"[0-9a-f]{40}")
FILE_MODE = re.compile(rb"[0-7]{6}")
TRANSITION = re.compile(rb"[ADMT]")


def nul_records(data):
    """Lee nombres Git literalmente, incluidos espacios y saltos de línea."""
    if not data:
        return []
    if not isinstance(data, bytes) or not data.endswith(b"\0"):
        raise ValueError("Malformed NUL-delimited Git publication records")
    records = data[:-1].split(b"\0")
    if not all(records):
        raise ValueError("Empty Git publication record")
    return records


def retirement_entries(git, revision):
    entries = {}
    raw = git("--literal-pathspecs", "ls-tree", "--full-tree", "-z", revision, "--",
              *sorted(LEGACY_ROOT_ARTIFACTS), raw=True)
    for entry in nul_records(raw):
        metadata, separator, encoded_path = entry.partition(b"\t")
        fields = metadata.split(b" ")
        path = os.fsdecode(encoded_path)
        if (not separator or len(fields) != 3 or path not in LEGACY_ROOT_ARTIFACTS
                or path in entries or not FILE_MODE.fullmatch(fields[0])
                or fields[1] not in {b"blob", b"tree", b"commit"}
                or not OBJECT_ID.fullmatch(fields[2])):
            raise ValueError("Malformed Git retirement tree record")
        entries[path] = tuple(fields)
    return entries


def publication_changes(git, commit, parent):
    args = [parent, commit] if parent else ["--root", commit]
    raw = git("diff-tree", "--no-commit-id", "--raw", "--no-abbrev", "-r", "-z",
              "--no-renames", "--no-ext-diff", "--ignore-submodules=none", *args, raw=True)
    fields = nul_records(raw)
    if len(fields) % 2:
        raise ValueError("Malformed Git publication transition")
    for metadata, encoded_path in zip(fields[::2], fields[1::2]):
        values = metadata[1:].split(b" ")
        if (not metadata.startswith(b":") or len(values) != 5
                or not all(FILE_MODE.fullmatch(mode) for mode in values[:2])
                or not all(OBJECT_ID.fullmatch(oid) for oid in values[2:4])
                or not TRANSITION.fullmatch(values[4])):
            raise ValueError("Malformed Git publication transition")
        yield os.fsdecode(encoded_path), *values


def ota_relocation(git, upstream, head):
    """Admite sólo la relocalización histórica del blob público intacto."""
    def entries(revision):
        return {
            os.fsdecode(path): tuple(metadata.split())
            for record in nul_records(git(
                "ls-tree", "-z", revision, "--", OTA_SOURCE, OTA_DESTINATION,
                raw=True,
            ))
            for metadata, path in (record.split(b"\t", 1),)
        }

    expected = (b"100644", b"blob", OTA_BLOB)
    return (entries(upstream) == {OTA_SOURCE: expected}
            and entries(head) == {OTA_DESTINATION: expected})


def ota_relocation_edge(changes):
    """Exige alta y baja emparejadas con el mismo modo y objeto Git."""
    zero = b"0" * 40
    expected = {
        (OTA_SOURCE, b"100644", b"000000", OTA_BLOB, zero, b"D"),
        (OTA_DESTINATION, b"000000", b"100644", zero, OTA_BLOB, b"A"),
    }
    return expected <= set(changes)


def check_publication_paths(git, upstream, head):
    """Autoriza sólo las bajas exactas, verificando cada arista de la historia."""
    baseline = retirement_entries(git, upstream)
    final = retirement_entries(git, head)
    originals = {path: (mode, oid) for path, (mode, kind, oid) in baseline.items()
                 if kind == b"blob" and mode in {b"100644", b"100755"}}
    retired_blobs = set(oid for mode, oid in originals.values())
    blocked = []
    relocation = ota_relocation(git, upstream, head)
    history = git("log", "--topo-order", "--reverse", "--format=%H %P", "--no-show-signature",
                  "--no-decorate", upstream + ".." + head)
    for row in history.splitlines():
        commit, *parents = row.split()
        if not all(re.fullmatch(r"[0-9a-f]{40}", oid) for oid in [commit, *parents]):
            raise ValueError("Malformed Git publication ancestry")
        for parent in parents or [None]:
            changes = list(publication_changes(git, commit, parent))
            scoped_edge = (commit == OTA_MOVE_COMMIT
                           or (parent == PUBLISHED_HEAD and len(parents) == 2
                               and DELIVERY_HEAD in parents))
            exact_move = relocation and scoped_edge and ota_relocation_edge(changes)
            for path, old_mode, _, old_oid, new_oid, status in changes:
                if exact_move and path in {OTA_SOURCE, OTA_DESTINATION}:
                    continue
                if (status == b"D" and path not in final
                        and originals.get(path) == (old_mode, old_oid)):
                    continue
                if (RESTRICTED.search(path) or new_oid in retired_blobs
                        or new_oid == OTA_BLOB):
                    blocked.append(f"{status.decode()} {path!r} commit={commit} parent={parent or 'root'}")
    if blocked:
        raise ValueError("Restricted publication paths in pending commits:\n" + "\n".join(blocked))


def publication_commands(root):
    """Comparte el entorno y la lectura Git entre el integrador y el hook."""
    binary_options = dict(
        cwd=root, check=True, capture_output=True, text=False,
        env={**os.environ, "GIT_TERMINAL_PROMPT": "0", "GIT_NO_REPLACE_OBJECTS": "1"},
    )
    text_options = {**binary_options, "text": True, "encoding": "utf-8"}
    python_options = {
        **text_options,
        "env": {**binary_options["env"], "PYTHONIOENCODING": "utf-8"},
    }

    def git(*args, raw=False):
        try:
            result = subprocess.run(["git", *args], **(binary_options if raw else text_options)).stdout
        except subprocess.CalledProcessError as error:
            if not raw:
                raise
            subcommand = next((word for word in args if word in {"ls-tree", "diff-tree"}), "read")
            detail = (error.stderr or error.stdout or b"").decode("utf-8", "backslashreplace").strip()
            raise ValueError(f"Git {subcommand} failed: {detail or error.returncode}") from error
        return result if raw else result.strip()

    return git, python_options


def verify_publication_range(git, options, upstream, head):
    """Comprueba un rango exacto, sin consultar ni escribir en el remoto."""
    git("merge-base", "--is-ancestor", upstream, head)
    if upstream != head:
        span = upstream + ".." + head
        git("diff", "--check", span)
        check_publication_paths(git, upstream, head)
        subprocess.run([sys.executable, "-B", str(TOOLS / "git_gate.py"), span], **options)
    git("fsck", "--strict", "--no-dangling")


def verify_reception_push(root, source, head, destination, upstream):
    """Verifica dos altas explícitas; conserva la política normal de G02."""
    zero = b"0" * 40
    if upstream != zero or head == zero or source not in {destination, head}:
        raise ValueError("Reception permits only explicit branch creation")
    head = head.decode("ascii")
    destination = destination.decode("ascii")
    git, options = publication_commands(root)
    branch = git("branch", "--show-current")
    if (branch not in {"develop", INTEGRATION_REF.removeprefix("refs/heads/")}
            or git("status", "--porcelain=v1", "--untracked-files=all")):
        raise ValueError("Reception requires a clean integration worktree")
    current = git("rev-parse", "--verify", "HEAD")
    if git("rev-parse", "--verify", destination) != head:
        raise ValueError("Reception source differs from its local ref")
    if destination == DELIVERY_REF:
        if head != DELIVERY_HEAD:
            raise ValueError("Delivery must preserve the exact recovered commit")
        base = DELIVERY_BASE
    elif destination == INTEGRATION_REF:
        if head != RECOVERED_MERGE or head != current:
            raise ValueError("Integration publication must identify the exact recovered merge")
        git("merge-base", "--is-ancestor", DELIVERY_HEAD, head)
        base = PUBLISHED_HEAD
    else:
        raise ValueError("Unknown reception ref")
    for oid in (base, head, PUBLISHED_HEAD, DELIVERY_HEAD, RECOVERED_MERGE, current):
        if git("cat-file", "-t", oid) != "commit":
            raise ValueError("Reception requires exact local commit objects")
    git("merge-base", "--is-ancestor", RECOVERED_MERGE, current)
    git("merge-base", "--is-ancestor", PUBLISHED_HEAD, current)
    git("merge-base", "--is-ancestor", DELIVERY_HEAD, current)
    verify_publication_range(git, options, base, head)
    if (git("branch", "--show-current") != branch
            or git("rev-parse", "--verify", "HEAD") != current
            or git("rev-parse", "--verify", destination) != head
            or git("status", "--porcelain=v1", "--untracked-files=all")):
        raise ValueError("Reception changed during verification")


def verify_pre_push(root, records):
    """Exige una actualización de la rama autorizada, con objetos locales exactos."""
    if not records:
        raise ValueError("Pre-push input is empty")
    record = re.fullmatch(rb"([^ ]+) ([0-9a-f]{40}) ([^ ]+) ([0-9a-f]{40})\n", records)
    if not record or records.count(b"\n") != 1:
        raise ValueError("Malformed pre-push records; expected one ref update")
    source, head, destination, upstream = record.groups()
    zero = b"0" * 40
    if destination in {DELIVERY_REF.encode("ascii"), INTEGRATION_REF.encode("ascii")}:
        return verify_reception_push(root, source, head, destination, upstream)
    # El flujo nuevo se admite sólo con el punto de entrada explícito.
    if os.environ.get("XPR_BRANCH_FLOW") == "apply":
        from branch_flow import allowed_ref, verify_flow_push

        if allowed_ref(destination.decode("ascii")):
            return verify_flow_push(root, source, head, destination, upstream)
    if source == b"(delete)" or head == zero or upstream == zero:
        raise ValueError("Branch deletion or creation is not authorized")
    if destination != REMOTE_REF.encode("ascii") or source not in {destination, head}:
        raise ValueError("Ref update does not identify the authorized branch")
    head, upstream = head.decode("ascii"), upstream.decode("ascii")
    git, options = publication_commands(root)
    if git("branch", "--show-current") != AUTHORIZED_BRANCH:
        raise ValueError("Pre-push requires the authorized local branch")
    if git("rev-parse", "--verify", "HEAD") != head:
        raise ValueError("Pre-push source does not identify the current branch tip")
    for oid in (head, upstream):
        if git("cat-file", "-t", oid) != "commit":
            raise ValueError("Pre-push requires exact local commit objects")
    verify_publication_range(git, options, upstream, head)
    if (git("branch", "--show-current") != AUTHORIZED_BRANCH
            or git("rev-parse", "--verify", "HEAD") != head):
        raise ValueError("Local branch changed during pre-push verification")


def publish(root):
    """Verifica controles locales, exige fast-forward y comprueba la lectura remota."""
    git, options = publication_commands(root)

    def remote_head():
        remote = git("ls-remote", "--exit-code", "origin", REMOTE_REF)
        found = re.fullmatch(r"([0-9a-f]{40})\t" + re.escape(REMOTE_REF), remote)
        if not found:
            raise ValueError("Remote HEAD does not identify the authorized branch")
        return found[1]

    def require_clean_branch():
        if git("branch", "--show-current") != AUTHORIZED_BRANCH:
            raise ValueError("Publication requires the authorized local branch")
        if git("status", "--porcelain=v1", "--untracked-files=all"):
            raise ValueError("Publication requires a clean working tree")

    require_clean_branch()
    head = git("rev-parse", "--verify", "HEAD")
    subprocess.run([sys.executable, "-B", str(TOOLS / "publication.py"), "check"], **options)
    upstream = remote_head()
    result = {"branch": AUTHORIZED_BRANCH, "head": head, "remote_before": upstream}

    if upstream == head:
        git("fsck", "--strict", "--no-dangling")
        return dict(result, status="already_current", remote_after=head)

    git("-c", "fetch.recurseSubmodules=false", "fetch", "--no-tags",
        "--no-write-fetch-head", "--refmap=", "origin", REMOTE_REF)
    verify_publication_range(git, options, upstream, head)
    require_clean_branch()
    if git("rev-parse", "--verify", "HEAD") != head or remote_head() != upstream:
        raise ValueError("Local or remote HEAD changed before publication")
    git("-c", "push.followTags=false", "-c", "push.recurseSubmodules=no",
        "push", "--porcelain", "origin", f"{head}:{REMOTE_REF}")
    observed = remote_head()
    if observed != head:
        raise ValueError("Remote HEAD does not match the published commit")
    return dict(result, status="published", remote_after=observed)
