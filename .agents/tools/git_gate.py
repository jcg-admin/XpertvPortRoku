"""Comprueba identidades y sintaxis. Revisar en persona el inglés, el
imperativo, el propósito y la correspondencia con los cambios.
"""
import argparse
import os
import re
import subprocess
import sys
from pathlib import Path

AUTHOR = "Nestor Monroy <46802445+NestorMonroy@users.noreply.github.com>"
COMMITTER = "jcg-admin <169318663+jcg-admin@users.noreply.github.com>"
ADJUDICATED_MERGE = "56b162a6e74d121a8870551f2ec3a0976bbed418"
HOSTED_COMMITTER = "GitHub <noreply@github.com>"
HOSTED_MERGE_SUBJECT = re.compile(
    r"Merge pull request #[1-9][0-9]* from jcg-admin/"
    r"(?:(?:feature|fix|refactor|docs|qa|release)/[a-z0-9]+"
    r"(?:[._-][a-z0-9]+)*|develop|test)"
)
BRIGHTSCRIPT_EXTENSIONS = frozenset({"brs", "bs"})
BRIGHTSCRIPT_FILENAME = re.compile(r"[A-Z][A-Za-z0-9]*\.(brs|bs)")


def git(*args):
    return subprocess.check_output(["git", *args], encoding="utf-8")


def check(author, committer, message):
    if author != AUTHOR:
        yield "Autor incorrecto"
    if committer != COMMITTER:
        yield "Committer incorrecto"
    lines = message.splitlines()
    subject = lines[0] if lines else ""
    if not subject[:1].isupper():
        yield "El asunto debe comenzar con mayúscula"
    if len(subject) > 50:
        yield "Asunto de más de 50 caracteres"
    if subject.rstrip().endswith("."):
        yield "Punto final en el asunto"
    if re.match(r"[\w-]+(?:\([^)]*\))?!?\s*:", subject):
        yield "Prefijo de Conventional Commits"
    if len(lines) < 2 or lines[1]:
        yield "Falta una línea en blanco después del asunto"
    if not any(line.strip() for line in lines[2:]):
        yield "Falta el cuerpo explicativo"
    for number, line in enumerate(lines[2:], 3):
        if len(line) > 72:
            yield f"Línea {number} de más de 72 caracteres"


def audit_adjudicated_merge():
    """Carga el expediente sólo para el objeto histórico adjudicado."""
    from audit_historical_merge import audit

    return audit()


def is_adjudicated_historical_merge(sha, author, committer, message):
    """Aplica sólo la decisión de Dirección al objeto histórico exacto."""
    if sha != ADJUDICATED_MERGE:
        return False
    try:
        from audit_historical_merge import INCIDENT

        if (author != INCIDENT.author or committer != INCIDENT.committer
                or message.rstrip("\n") != INCIDENT.message):
            return False
        # El OID fija el objeto firmado; la validez PGP proviene de GitHub.
        return audit_adjudicated_merge().get("structure") == "PASS"
    except (ImportError, OSError, ValueError, subprocess.CalledProcessError):
        return False


def is_hosted_merge(sha, author, committer, message):
    """Admite sólo la forma de merge alojado con dos padres y árbol exacto.

    La identidad del objeto no autentica al actor ni sustituye las reglas
    del servidor que exigen PR y CI. Los commits de autoría conservan G01.
    """
    subject = message.splitlines()[0] if message.splitlines() else ""
    if (author not in {AUTHOR, COMMITTER} or committer != HOSTED_COMMITTER
            or not HOSTED_MERGE_SUBJECT.fullmatch(subject)):
        return False
    try:
        raw = git("show", "-s", "--no-show-signature",
                  "--format=%P%x00%T", sha).strip()
        parents, tree = raw.split("\0", 1)
        parents = parents.split()
        if len(parents) != 2 or parents[0] == parents[1]:
            return False
        if not all(re.fullmatch(r"[0-9a-f]{40}", oid)
                   for oid in (*parents, tree)):
            return False
        expected = git("merge-tree", "--write-tree", *parents).strip()
        return expected == tree
    except (OSError, ValueError, subprocess.CalledProcessError):
        return False


def identity(role):
    return git("var", f"GIT_{role}_IDENT").rstrip().rsplit(" ", 2)[0]


def resolve(ref):
    if not ref:
        raise ValueError("Indica ambos extremos del rango")
    return git("rev-parse", "--verify", "--end-of-options", ref + "^{commit}").strip()


def revisions(spec):
    if ".." not in spec:
        return [resolve(spec)]
    sep = "..." if "..." in spec else ".."
    start, end = spec.split(sep, 1)
    commits = git("rev-list", "--reverse", resolve(start) + sep + resolve(end)).splitlines()
    if not commits:
        raise ValueError("Rango sin commits")
    return commits


def is_pascal_brightscript_filename(name: str) -> bool:
    """Comprueba un nombre base BrightScript propio con su extensión exacta."""
    return BRIGHTSCRIPT_FILENAME.fullmatch(name) is not None


def check_brightscript_names(paths):
    """Valida nombres de altas sin interpretar escapes ni nombres históricos."""
    if not paths:
        return
    if not paths.endswith(b"\0") or b"\0\0" in paths or paths.startswith(b"\0"):
        raise ValueError("Malformed staged Git path records")
    rejected = []
    for raw_path in paths[:-1].split(b"\0"):
        path = os.fsdecode(raw_path)
        filename = path.rsplit("/", 1)[-1]
        _, _, extension = filename.rpartition(".")
        if (extension.lower() in BRIGHTSCRIPT_EXTENSIONS
                and not is_pascal_brightscript_filename(filename)):
            rejected.append(ascii(path))
    if rejected:
        raise ValueError("BrightScript filenames must use PascalCase and .brs or .bs: "
                         + ", ".join(rejected))


def check_staged():
    """Inspecciona sólo el índice efectivo que Git entregó al hook."""
    from integrate_bundles import verify_paths

    status = subprocess.run(
        ["git", "-c", "core.whitespace=blank-at-eol,blank-at-eof,space-before-tab,cr-at-eol",
         "diff", "--cached", "--check", "--no-ext-diff", "--no-renames", "--"],
        check=False,
    ).returncode
    if status:
        return status
    # Git puede entregar un índice temporal en commits parciales; no se
    # sustituye su entorno al calcular el árbol. ls-tree opera sobre su OID.
    tree = git("write-tree").strip()
    verify_paths(Path.cwd(), tree)
    # Sin detección de renombres, todo destino nuevo es alta, incluso cuando
    # cambia sólo el casing. No se inspeccionan modificaciones ni bajas.
    additions = subprocess.check_output(
        ["git", "diff", "--cached", "--name-only", "--diff-filter=A", "--no-renames",
         "--no-ext-diff", "--no-relative", "--ita-invisible-in-index", "-z", "--"],
    )
    check_brightscript_names(additions)
    return 0


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument("revision", nargs="?", help="SHA o rango base..punta")
    group.add_argument("--message", type=Path, help="Archivo del hook commit-msg")
    group.add_argument("--staged", action="store_true", help="Validate only the staged Git index")
    args = parser.parse_args()
    if args.staged:
        return check_staged()
    if args.message:
        message = args.message.read_text(encoding="utf-8")
        # Omite comentarios de la plantilla interactiva de Git.
        message = "\n".join(s for s in message.splitlines() if not s.startswith("#"))
        records = [("commit-msg", identity("AUTHOR"), identity("COMMITTER"), message)]
    else:
        records = []
        for sha in revisions(args.revision):
            data = git("show", "-s", "--no-show-signature",
                       "--format=%an <%ae>%x00%cn <%ce>%x00%B", sha)
            author, committer, message = data.split("\0", 2)
            records.append((sha, author, committer, message))
    failed = False
    for label, author, committer, message in records:
        if not args.message and label == ADJUDICATED_MERGE:
            if is_adjudicated_historical_merge(label, author, committer, message):
                print(label, "Adjudicación histórica exacta")
                continue
            failed = True
            print(label, "Adjudicación histórica sin verificación válida")
            continue
        errors = list(check(author, committer, message))
        if errors and not args.message and is_hosted_merge(
                label, author, committer, message):
            print(label, "Merge alojado: árbol reproducible")
            continue
        failed |= bool(errors)
        print(label, " | ".join(errors) or "Identidades y sintaxis correctas")
    print("Revisión humana pendiente del inglés, imperativo, propósito y cambios.")
    return int(failed)


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (OSError, ValueError, subprocess.CalledProcessError) as error:
        sys.exit(f"No se pudo verificar el commit: {error}")
