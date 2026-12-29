"""Coteja la fase de un contrato y delega al Quality Gate vigente."""

from hashlib import sha256
import json
from pathlib import Path
import re
import sys

from embedded_library import LIBRARY_URI, VERSION
from embedded_phase_inputs import valid_pin, verify_observed_inputs
from embedded_source_assembly import FIXTURE_PAYLOAD


sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "declarative"))
from package_channel import require_roku_gate, unique_members  # noqa: E402


PROFILE = "embedded-roku"
PHASES = {"inner", "outer"}
COMMON_FIELDS = {"profile", "phase", "revision", "version", "source_plan_sha256", "recipe_sha256"}
OUTER_FIELDS = {"library_slot", "library_sha256"}
OUTER_PROVENANCE_FIELDS = {"inner_authority_commit", "inner_receipt_sha256"}
MARKER_SHA256 = sha256(FIXTURE_PAYLOAD).hexdigest()
MAX_CONTRACT_BYTES = 64 * 1024


def read_embedded_contract(raw: bytes, *, expected_phase: str, revision: str,
                           observed_source_plan: bytes, observed_recipe: bytes,
                           require_inner_provenance: bool = False,
                           observed_writer_recipe: bytes | None = None) -> dict:
    """Comprueba estructura e identidades sin conferir una admisión."""
    if expected_phase not in PHASES or not re.fullmatch(r"[0-9a-f]{40}", revision) or revision == "0" * 40:
        raise ValueError("Invalid embedded build phase or exact revision")
    if not isinstance(raw, bytes) or not 0 < len(raw) <= MAX_CONTRACT_BYTES:
        raise ValueError("Missing or oversized embedded phase contract")
    record = json.loads(raw.decode("utf-8"), object_pairs_hook=unique_members)
    if (not isinstance(record, dict) or record.get("profile") != PROFILE
            or record.get("phase") != expected_phase or record.get("revision") != revision):
        raise ValueError("Embedded contract profile, phase or revision differs")
    fields = COMMON_FIELDS | (OUTER_FIELDS if expected_phase == "outer" else set())
    if require_inner_provenance:
        if expected_phase != "outer":
            raise ValueError("Historical provenance applies only to the outer phase")
        fields |= OUTER_PROVENANCE_FIELDS
    if observed_writer_recipe is not None:
        if not require_inner_provenance:
            raise ValueError("Writer recipe requires strict outer provenance")
        fields |= {"writer_recipe_sha256"}
    if (record.keys() != fields or not isinstance(record["version"], str)
            or not VERSION.fullmatch(record["version"])
            or any(not valid_pin(record[field]) for field in ("source_plan_sha256", "recipe_sha256"))):
        raise ValueError("Invalid embedded phase contract fields")
    if expected_phase == "outer":
        if (record["library_slot"] != LIBRARY_URI or not valid_pin(record["library_sha256"])
                or record["library_sha256"] == MARKER_SHA256):
            raise ValueError("Embedded outer phase requires a pinned non-marker library SHA")
    if require_inner_provenance:
        authority = record["inner_authority_commit"]
        if (not isinstance(authority, str) or not re.fullmatch(r"[a-f0-9]{40}", authority)
                or authority == "0" * 40 or not valid_pin(record["inner_receipt_sha256"])):
            raise ValueError("Invalid pinned historical inner provenance fields")
    if observed_writer_recipe is not None:
        if (not valid_pin(record["writer_recipe_sha256"]) or not observed_writer_recipe
                or len(observed_writer_recipe) > MAX_CONTRACT_BYTES
                or sha256(observed_writer_recipe).hexdigest() != record["writer_recipe_sha256"]):
            raise ValueError("Observed writer recipe pin differs")
    verify_observed_inputs(observed_source_plan, observed_recipe, record, pairs_hook=unique_members)
    return record


def verify_embedded_phase(raw: bytes, *, expected_phase: str, revision: str, gate_evidence: Path,
                          observed_source_plan: bytes, observed_recipe: bytes) -> None:
    """Comprueba contrato y fase sin abrir destino, retornar un token ni construir."""
    read_embedded_contract(raw, expected_phase=expected_phase, revision=revision,
                           observed_source_plan=observed_source_plan, observed_recipe=observed_recipe)
    require_roku_gate(gate_evidence, revision, sha256(raw).hexdigest())
