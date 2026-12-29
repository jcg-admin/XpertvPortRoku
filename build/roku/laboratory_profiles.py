"""Selecciona perfiles de cualificación versionados; nunca comandos externos."""

from dataclasses import dataclass
import json
from pathlib import Path
import re


@dataclass(frozen=True)
class LaboratoryProfile:
    laboratory: str
    source_revision: str
    red_revision: str
    functional_recipe: str
    baseline_sha256: str


LEGACY = LaboratoryProfile(
    "LAB-0010", "828ee74687246b2a69266b4aae5c7f09410cec69",
    "09ce903c3108102ef7f08e338ba379b1ab83350a",
    "subtitle-handoff-v1",
    "7d69b86a8c9c05b3f614fc5fede616d5ba8973588c89743668ebca637a988a95",
)
PROFILE_PATH = Path(__file__).with_name("lab0011-profile.json")
OID = re.compile(r"[a-f0-9]{40}")


def parse_reviewed_profile(profile, revision):
    """Rechaza un corte pendiente, una receta no registrada o una huella distinta."""
    expected = {"schema", "laboratory", "source_revision", "red_revision",
                "functional_recipe", "baseline_sha256"}
    if (not isinstance(profile, dict) or profile.keys() != expected
            or profile["schema"] != "xpr_reviewed_laboratory_v1"
            or profile["laboratory"] != "LAB-0011"
            or profile["functional_recipe"] != "native-subtitle-recovery-v1"
            or profile["baseline_sha256"] != LEGACY.baseline_sha256
            or profile["source_revision"] != revision
            or any(not isinstance(profile[key], str) or not OID.fullmatch(profile[key])
                   or profile[key] == "0" * 40 for key in ("red_revision", "source_revision"))
            or profile["source_revision"] == profile["red_revision"]):
        raise ValueError("Unqualified or pending reviewed laboratory profile")
    return LaboratoryProfile(profile["laboratory"], profile["source_revision"],
                             profile["red_revision"], profile["functional_recipe"],
                             profile["baseline_sha256"])


def select_laboratory(revision):
    """La revisión del producto debe coincidir con un perfil revisado."""
    if revision == LEGACY.source_revision:
        return LEGACY
    return parse_reviewed_profile(json.loads(PROFILE_PATH.read_bytes()), revision)
