"""Materializa las referencias de un gráfico para lectores sin recálculo."""

import argparse
import io
from pathlib import Path
import re
from xml.etree import ElementTree as ET
from zipfile import ZipFile

from openpyxl import load_workbook

NS = "http://schemas.openxmlformats.org/drawingml/2006/chart"
ET.register_namespace("c", NS)
ET.register_namespace("a", "http://schemas.openxmlformats.org/drawingml/2006/main")


def cache_chart(data, sheet):
    """Copia únicamente valores cacheados de las celdas ya verificadas."""
    def tag(local):
        return f"{{{NS}}}{local}"

    root = ET.fromstring(data)
    references = [*root.iter(tag("numRef")), *root.iter(tag("strRef"))]
    if not references:
        raise ValueError("Operating chart has no cell references")
    for ref in references:
        formula = ref.findtext(tag("f"))
        pattern = r"'?Dashboard'?!\$([A-Z]+)\$(\d+):\$\1\$(\d+)"
        matched = re.fullmatch(pattern, formula)
        if matched is None:
            raise ValueError(f"Unexpected chart source: {formula}")
        column, first, last = matched.groups()
        numeric = ref.tag == tag("numRef")
        cache = ref.find(tag("numCache" if numeric else "strCache"))
        if cache is None:
            raise ValueError(f"Missing chart cache: {formula}")
        values = [sheet[f"{column}{i}"].value for i in range(int(first), int(last) + 1)]
        if any(type(x) is not (int if numeric else str) for x in values):
            raise ValueError(f"Invalid chart values: {formula}")
        for previous in [*cache.findall(tag("pt")), *cache.findall(tag("ptCount"))]:
            cache.remove(previous)
        ET.SubElement(cache, tag("ptCount"), val=str(len(values)))
        for index, value in enumerate(values):
            point = ET.SubElement(cache, tag("pt"), idx=str(index))
            ET.SubElement(point, tag("v")).text = str(value)
    return ET.tostring(root, encoding="utf-8", xml_declaration=True)


def hydrate(payload):
    """Mantiene todos los miembros del XLSX salvo las cachés del gráfico."""
    dashboard = load_workbook(io.BytesIO(payload), read_only=True, data_only=True)["Dashboard"]
    result = io.BytesIO()
    with ZipFile(io.BytesIO(payload)) as source, ZipFile(result, "w") as target:
        charts = [x for x in source.namelist() if re.fullmatch(r"xl/(?:drawings/)?charts/chart\d+\.xml", x)]
        if len(charts) != 1:
            raise ValueError("Expected one operating chart")
        for info in source.infolist():
            raw = source.read(info)
            target.writestr(info, cache_chart(raw, dashboard) if info.filename in charts else raw)
    return result.getvalue()


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("workbook", type=Path)
    args = parser.parse_args()
    args.workbook.write_bytes(hydrate(args.workbook.read_bytes()))
