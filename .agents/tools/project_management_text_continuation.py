"""Conserva texto lógico en una vista Excel mediante continuaciones ordenadas."""
from copy import deepcopy

MAX_CELL_UNITS = 32767
CONTINUATION_SHEET = "Text Continuations"
FIRST_DATA_ROW = 6
NOTE_SUFFIX = " | Texto extenso: ver Text Continuations por hoja, fila y campo."
HEADERS = ["Source sheet", "Source row", "Source column", "Source field",
           "Source ID", "Part", "Text"]


def split_text(text):
    """Divide por unidades UTF-16 sin cortar un carácter Unicode."""
    parts, start, units = [], 0, 0
    for index, char in enumerate(text):
        size = 2 if ord(char) > 0xFFFF else 1
        if units + size > MAX_CELL_UNITS:
            parts.append(text[start:index])
            start, units = index, 0
        units += size
    parts.append(text[start:])
    return parts


def project_workbook_model(model):
    """Mantiene filas vigentes y agrega una vista de texto residual si se requiere."""
    sheets = model["sheets"]
    if CONTINUATION_SHEET in sheets or "logical_long_cells" in model:
        raise ValueError("Unexpected preexisting text continuation projection")
    result = deepcopy(model)
    records, continuations = [], []
    for name, sheet in sheets.items():
        for row_index, row in enumerate(sheet["rows"]):
            for column, value in enumerate(row):
                if not isinstance(value, str) or len(value.encode("utf-16-le")) // 2 <= MAX_CELL_UNITS:
                    continue
                identity = row[0]
                if not isinstance(identity, str) or not identity or len(identity.encode("utf-16-le")) // 2 > MAX_CELL_UNITS:
                    raise ValueError("Long cell has no bounded source row identity")
                key = [name, row_index + FIRST_DATA_ROW, column + 1, sheet["headers"][column], identity]
                records.append([*key, value])
                parts = split_text(value)
                result["sheets"][name]["rows"][row_index][column] = parts[0]
                note = result["sheets"][name].get("note", "")
                if not note.endswith(NOTE_SUFFIX):
                    result["sheets"][name]["note"] = note + NOTE_SUFFIX
                continuations.extend([*key, i, part] for i, part in enumerate(parts[1:], 2))
    if continuations:
        result["logical_long_cells"] = records
        result["sheets"][CONTINUATION_SHEET] = {
            "headers": HEADERS, "rows": continuations,
            "note": "Continúa el texto de la celda fuente por número de parte; no son tareas nuevas.",
        }
    return result


def validate_projection(model):
    """Reconstruye y coteja el modelo con su texto lógico exacto."""
    raw = deepcopy(model)
    records = raw.pop("logical_long_cells", [])
    raw["sheets"].pop(CONTINUATION_SHEET, None)
    for name, row, col, field, identity, text in records:
        sheet = raw["sheets"].get(name)
        if (sheet is None or type(row) is not int or type(col) is not int
                or row < FIRST_DATA_ROW or row - FIRST_DATA_ROW >= len(sheet["rows"])
                or not 1 <= col <= len(sheet["headers"])
                or sheet["headers"][col - 1] != field
                or sheet["rows"][row - FIRST_DATA_ROW][0] != identity
                or not isinstance(text, str)):
            raise ValueError("Invalid logical continuation key")
        sheet["rows"][row - FIRST_DATA_ROW][col - 1] = text
    if project_workbook_model(raw) != model:
        raise ValueError("Text continuation projection differs from logical text")


def verify_observed_continuation(model, read_cell):
    """Coteja reconstrucción desde las celdas releídas, no del texto proyectado."""
    validate_projection(model)
    records = model.get("logical_long_cells", [])
    if not records:
        return
    parts = model["sheets"][CONTINUATION_SHEET]["rows"]
    offset = FIRST_DATA_ROW
    for name, row, col, field, identity, text in records:
        chunks = split_text(text)
        actual = [read_cell(name, row, col)]
        for number in range(2, len(chunks) + 1):
            expected = [name, row, col, field, identity, number]
            observed = [read_cell(CONTINUATION_SHEET, offset, c) for c in range(1, 7)]
            if observed != expected:
                raise ValueError("Observed continuation identity differs")
            actual.append(read_cell(CONTINUATION_SHEET, offset, 7))
            offset += 1
        if not all(isinstance(part, str) for part in actual) or "".join(actual) != text:
            raise ValueError("Observed continuation loses logical text")
    if offset != FIRST_DATA_ROW + len(parts):
        raise ValueError("Observed continuation count differs")
