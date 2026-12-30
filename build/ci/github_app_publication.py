"""Contrato inerte de orquestación para el publicador confiable de GitHub App."""

import json
import re

from github_app_token import installation_token, REPOSITORY, REPOSITORY_ID

CONTROLLER_REF = "refs/heads/ci/workflow-publication"
URL = "https://github.com/" + REPOSITORY + ".git"
TARGET = "refs/heads/intake/dot/reviewed-workflow-v2"
PRIVATE_KEY = "XPR_WORKFLOW_APP_PRIVATE_KEY"
EXPECTED = "XPR_EXPECTED_PUBLICATION_RECEIPT"
CLIENT = "XPR_GITHUB_APP_CLIENT_ID"
INSTALLATION = "XPR_GITHUB_APP_INSTALLATION_ID"


class PublicationError(RuntimeError):
    """Indica un rechazo redactado del publicador."""


def require(condition, message):
    if not condition:
        raise PublicationError(message)


def context(env):
    pin = env.get("XPR_WORKFLOW_PUBLISHER_SHA", "")
    require(env.get("GITHUB_REPOSITORY") == REPOSITORY
            and env.get("GITHUB_REF") == CONTROLLER_REF
            and env.get("GITHUB_EVENT_NAME") == "push"
            and re.fullmatch(r"[0-9a-f]{40}", pin) and pin != "0" * 40
            and env.get("GITHUB_SHA") == pin, "Trusted publication context rejected")
    return pin


def receipt(controller, admitted):
    """El resultado no contiene credenciales, sino sólo la identidad revisada."""
    require(type(admitted) is dict
            and set(admitted) == {"action", "anchor", "head", "target", "manifest_sha256", "published"}
            and admitted["action"] in ("already_present", "would_publish")
            and admitted["target"] == TARGET and admitted["published"] is False
            and all(type(admitted[field]) is str and re.fullmatch(pattern, admitted[field])
                    and admitted[field] != "0" * len(admitted[field])
                    for field, pattern in (("anchor", r"[0-9a-f]{40}"), ("head", r"[0-9a-f]{40}"),
                                           ("manifest_sha256", r"[0-9a-f]{64}"))),
            "Invalid independent admission receipt")
    return json.dumps({"controller": controller, "repository": REPOSITORY,
                       "url": URL, "target": TARGET,
                       "admission": {key: admitted[key] for key in
                                     ("anchor", "head", "manifest_sha256")}},
                      sort_keys=True, separators=(",", ":"), ensure_ascii=True)


def run_stage(phase, env, admit, publish_reviewed, transport_factory):
    """Integra adaptadores estáticos del controlador, no comandos proporcionados por el usuario.

    El controlador llama una vez en un proceso dedicado y pasa os.environ.
    admit(controller, publisher=None) devuelve el recibo de admisión. En stage
    invoca publisher(quarantine, receipt) tras verificar los objetos, antes de
    retirar la cuarentena. publish_reviewed se invoca con la cuarentena,
    recibo y adaptador transport_factory(token); nunca recibe la llave privada.
    Ambos adaptadores son funciones estáticas del controlador revisado, no
    rutas ni nombres configurables. El adaptador de red limita URL y destino.
    """
    private = env.pop(PRIVATE_KEY, None)
    legacy = [env.pop(name, None) for name in ("XPR_DOT_GIT_CI", "GH_TOKEN", "GITHUB_TOKEN")]
    client = env.pop(CLIENT, None)
    installation = env.pop(INSTALLATION, None)
    expected = env.pop(EXPECTED, None)
    require(all(value is None for value in legacy), "Legacy credential is not admitted in App publication")
    controller = context(env)
    require(phase in ("verify", "stage"), "Unsupported publication stage")
    if phase == "verify":
        require(private is None and expected is None, "Verification job must not receive publication credentials")
        try:
            return receipt(controller, admit(controller))
        except Exception:
            raise PublicationError("Independent admission failed") from None
    require(type(private) is str and private
            and type(client) is str and client
            and type(installation) is str and re.fullmatch(r"[1-9][0-9]{0,18}", installation)
            and type(expected) is str and 0 < len(expected) <= 65536,
            "Missing protected App stage inputs")
    observed = None

    def publisher(quarantine, admitted):
        nonlocal observed, private
        require(observed is None, "Admission invoked publisher more than once")
        observed = receipt(controller, admitted)
        require(observed == expected, "Independent admission receipt differs")
        if admitted["action"] == "already_present":
            private = None
            return
        try:
            key = private.encode("utf-8")
            private = None
            with installation_token(client, int(installation), REPOSITORY_ID, key) as token:
                del key
                with transport_factory(token, admitted["head"]) as transport:
                    result = publish_reviewed(quarantine, admitted, transport)
                require(result in ("published", "already_present"), "Invalid scoped publication outcome")
        except Exception:
            raise PublicationError("Scoped publication failed") from None

    try:
        final = admit(controller, publisher=publisher)
    except PublicationError:
        raise
    except Exception:
        raise PublicationError("Independent admission failed") from None
    require(observed is not None and expected == observed == receipt(controller, final),
            "Independent admission did not complete the scoped publication")
    return observed
