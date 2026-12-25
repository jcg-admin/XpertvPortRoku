"""Verifica el conjunto exacto de bytes incluido en el kit de Dirección."""
from hashlib import sha256
from pathlib import Path

ROOT = Path(__file__).resolve().parent


def main():
    records = (ROOT / "SHA256SUMS").read_text(encoding="utf-8").splitlines()
    for record in records:
        checksum, name = record.split("  ", 1)
        path = ROOT / name
        if not path.resolve().is_relative_to(ROOT) or path.is_symlink():
            raise ValueError("Unexpected file in manifest")
        if sha256(path.read_bytes()).hexdigest() != checksum:
            raise ValueError(f"Checksum mismatch: {name}")
    print(f"PASS: {len(records)} archivos verificados")


if __name__ == "__main__":
    main()
