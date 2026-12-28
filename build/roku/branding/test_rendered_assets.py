"""Coteja los recursos de marca con sus destinos de presentación."""

import unittest

from PIL import Image

from render_assets import ASSETS, ROOT


class RenderedBrandAssetsTest(unittest.TestCase):
    def test_dimensions_format_opacity_and_decode(self):
        for name, (width, height, _, variant) in ASSETS.items():
            with self.subTest(asset=name):
                path = ROOT / "xupertv-roku" / "images" / name
                with Image.open(path) as image:
                    image.verify()
                with Image.open(path) as image:
                    image.load()
                    self.assertEqual(image.size, (width, height))
                    expected = ("JPEG", "RGB") if variant == "splash" else ("PNG", "RGBA")
                    self.assertEqual((image.format, image.mode), expected)
                    if variant == "mark":
                        alpha = image.getchannel("A")
                        self.assertEqual(alpha.getextrema(), (0, 255))
                        left, top, right, bottom = alpha.getbbox()
                        self.assertTrue(0 < left < right < width)
                        self.assertTrue(0 < top < bottom < height)
                    if variant in {"focus", "side"}:
                        self.assertEqual(image.getpixel((width // 2, height // 2))[3], 255)

    def test_identity_uses_the_blue_and_white_palette(self):
        for name in ASSETS:
            with self.subTest(asset=name):
                with Image.open(ROOT / "xupertv-roku" / "images" / name) as image:
                    colors = image.convert("RGBA").getcolors(image.width * image.height)
                    visible = sum(count for count, color in colors if color[3] >= 128)
                    warm = sum(count for count, (red, _, blue, alpha) in colors
                               if alpha >= 128 and red > blue + 20)
                    self.assertGreater(visible, 0)
                    self.assertLess(warm / visible, 0.005)

    def test_splash_reserves_a_dark_zone_for_the_setup_status(self):
        for name in ("splash_fhd.jpg", "splash_hd.jpg"):
            with self.subTest(asset=name):
                with Image.open(ROOT / "xupertv-roku" / "images" / name) as image:
                    width, height = image.size
                    # Misma zona canónica que el panel de estado de SetupScreen.xml.
                    bottom = image.crop((510 * width // 1920, 944 * height // 1080,
                                         1410 * width // 1920, 1028 * height // 1080))
                    self.assertLessEqual(max(high for _, high in bottom.getextrema()), 70)


if __name__ == "__main__":
    unittest.main()
