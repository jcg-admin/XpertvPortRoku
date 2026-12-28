"""Renderiza la identidad azul; no construye ni modifica el canal por sí sola."""

import argparse
from base64 import b64encode
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parents[3]
MARK = ROOT / "xupertv-roku" / "images" / "jglcustoms_logo.png"
# El lienzo de la marca incluye márgenes transparentes que se conservan.
MARK_RATIO = 849 / 294
ASSETS = {
    "brand_mini.png": (100, 30, 88, "mark"),
    "brand_rail.png": (210, 60, 181, "mark"),
    "icon_focus_hd.png": (336, 210, 329, "focus"),
    "icon_side_hd.png": (108, 69, 115, "side"),
    "ruco_logo.png": (420, 220, 446, "mark"),
    "splash_fhd.jpg": (1920, 1080, 890, "splash"),
    "splash_hd.jpg": (1280, 720, 890, "splash"),
}

DEFINITIONS = """
<defs>
  <linearGradient id="navy" x1="0" y1="0" x2="1" y2="1">
    <stop stop-color="#101F38"/><stop offset=".56" stop-color="#081321"/>
    <stop offset="1" stop-color="#040914"/>
  </linearGradient>
  <radialGradient id="halo">
    <stop stop-color="#174D76" stop-opacity=".55"/>
    <stop offset="1" stop-color="#174D76" stop-opacity="0"/>
  </radialGradient>
  <linearGradient id="signal">
    <stop stop-color="#1878D1" stop-opacity="0"/><stop offset=".5" stop-color="#39BBFF"/>
    <stop offset="1" stop-color="#1878D1" stop-opacity="0"/>
  </linearGradient>
</defs>
"""


def mark_element(encoded_mark, width, at_x, at_y):
    """Usa sin rediseñar ni recolorear la marca de referencia."""
    height = width / MARK_RATIO
    x, y = at_x - width / 2, at_y - height / 2
    return (
        f'<image x="{x:.3f}" y="{y:.3f}" width="{width:.3f}" height="{height:.3f}" '
        f'xlink:href="data:image/png;base64,{encoded_mark}"/>'
    )


def scene(width, height, mark_width, variant, encoded_mark):
    """Compone lienzos con geometría fija para los destinos de SceneGraph."""
    view_width, view_height = (1920, 1080) if variant == "splash" else (width, height)
    x, y = view_width / 2, (497 if variant == "splash" else view_height / 2)
    if variant == "splash":
        backdrop = """
<rect width="1920" height="1080" fill="url(#navy)"/>
<ellipse cx="960" cy="470" rx="770" ry="476" fill="url(#halo)"/>
<path d="M1470 0h108l-454 574h-108z" fill="#264C70" opacity=".19"/>
<path d="M1668 0h48l-518 663h-47z" fill="#2669A6" opacity=".20"/>
<path d="M210 1080h-145l370-467h146z" fill="#11345A" opacity=".20"/>
<path d="M1455 0h2l-735 939h-2z" fill="#43A9EF" opacity=".19"/>
<path d="M1742 0h2l-733 939h-2z" fill="#67B8F3" opacity=".12"/>
<rect x="634" y="699" width="652" height="2" rx="1" fill="url(#signal)" opacity=".65"/>
<rect x="907" y="698" width="106" height="4" rx="2" fill="#51C3FF" opacity=".76"/>
"""
    elif variant in {"focus", "side"}:
        scale = width / 336
        border = "#3975A5" if variant == "focus" else "#345473"
        radius = round(19 * scale, 2)
        backdrop = (
            f'<rect x=".5" y=".5" width="{width - 1}" height="{height - 1}" '
            f'rx="{radius}" fill="url(#navy)" stroke="{border}"/>'
            f'<ellipse cx="{width * .57}" cy="{height * .44}" '
            f'rx="{width * .45}" ry="{height * .48}" fill="url(#halo)"/>'
            f'<rect x="{width * .26}" y="{height * .83}" width="{width * .48}" '
            f'height="{max(1, 2 * scale)}" rx="1" fill="url(#signal)" opacity=".7"/>'
        )
    else:
        backdrop = ""
    return (
        '<svg xmlns="http://www.w3.org/2000/svg" '
        'xmlns:xlink="http://www.w3.org/1999/xlink" '
        f'width="{width}" height="{height}" viewBox="0 0 {view_width} {view_height}">'
        + DEFINITIONS + backdrop + mark_element(encoded_mark, mark_width, x, y) + "</svg>"
    )


def render(output):
    """Materializa siete diseños sin escribir sobre los recursos originales."""
    mark = b64encode(MARK.read_bytes()).decode("ascii")
    with TemporaryDirectory(prefix="xpr-brand-") as directory:
        work = Path(directory)
        for name, (width, height, mark_width, variant) in ASSETS.items():
            layout, raster = work / "layout.svg", work / "layout.png"
            layout.write_text(scene(width, height, mark_width, variant, mark),
                              encoding="utf-8", newline="\n")
            subprocess.run(["inkscape", str(layout), "--export-area-page",
                            f"--export-filename={raster}"], check=True)
            destination = output / name
            if destination.suffix == ".jpg":
                subprocess.run(["convert", str(raster), "-background", "#040914",
                                "-alpha", "remove", "-alpha", "off", "-strip",
                                "-interlace", "none", "-quality", "91", str(destination)], check=True)
            else:
                subprocess.run(["convert", str(raster), "-strip", "PNG32:" + str(destination)],
                               check=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path, help="Directorio nuevo para obtener PNG y JPEG")
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=False)
    render(args.output)


if __name__ == "__main__":
    main()
