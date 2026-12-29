"""Usa solamente árboles diminutos de fixture, nunca fuentes instalables."""

from hashlib import sha256
from io import BytesIO
import unittest
from zipfile import ZipFile, ZipInfo, ZIP_STORED

from embedded_zip_simulation import simulate_embedded_zip


def identity(data):
    return {"bytes": len(data), "sha256": sha256(data).hexdigest()}


class EmbeddedZipSimulationTest(unittest.TestCase):
    def setUp(self):
        manifest = b"major_version=2\nminor_version=0\nbuild_version=57\n"
        self.app = {
            "manifest": manifest, "NOTICE.txt": b"fixture", "source/Main.brs": b"fixture host",
            "components/BootstrapScene/BootstrapScene.xml": b"fixture xml",
            "components/BootstrapScene/BootstrapScene.brs": b"fixture bootstrap",
        }
        self.app.update({f"images/{name}": b"fixture" for name in (
            "icon_focus_hd.png", "icon_side_hd.png", "splash_hd.jpg", "splash_fhd.jpg",
        )})
        self.library = {
            "manifest": manifest + b"rsg_version=1.3\nsg_component_libs_provided=XuperTVLib\n",
            "components/LibraryRoot.xml": b'<component name="LibraryRoot" extends="Group"/>',
            "components/MainScene.brs": b"fixture shared lifecycle",
        }
        # Oráculo sintético independiente: no usa la receta que se prueba.
        stream = BytesIO()
        with ZipFile(stream, "w", compression=ZIP_STORED) as archive:
            for name in sorted(self.library):
                info = ZipInfo(name, (1980, 1, 1, 0, 0, 0))
                info.create_system = 3
                info.external_attr = 0o100644 << 16
                archive.writestr(info, self.library[name])
        nested = identity(stream.getvalue())
        self.revision = "1" * 40
        self.version = "2.0.57"
        self.receipt = dict(role="xupertv-lib", revision=self.revision, version=self.version,
                            sha256=nested["sha256"])
        self.expected_app = {**{name: identity(data) for name, data in self.app.items()},
                             "lib/xupertv-lib.zip": nested}
        self.expected_library = {name: identity(data) for name, data in self.library.items()}
        self.provider = {
            "xupertv-lib/src/manifest": self.expected_library["manifest"]["sha256"],
            "xupertv-lib/src/components/LibraryRoot.xml":
                self.expected_library["components/LibraryRoot.xml"]["sha256"],
        }

    def simulate(self, app=None, library=None):
        return simulate_embedded_zip(
            self.app if app is None else app, self.library if library is None else library,
            self.receipt, expected_revision=self.revision, expected_version=self.version,
            expected_sha256=self.expected_app["lib/xupertv-lib.zip"]["sha256"],
            expected_provider_files=self.provider, expected_app_inventory=self.expected_app,
            expected_library_inventory=self.expected_library,
        )

    def test_independent_order_does_not_alter_nested_or_outer_identity(self):
        first = self.simulate()
        second = self.simulate(dict(reversed(self.app.items())), dict(reversed(self.library.items())))
        self.assertEqual(first, second)
        self.assertEqual(first["embedded_slot"], "pkg:/lib/xupertv-lib.zip")
        self.assertEqual(first["outer_members"], len(self.app) + 1)
        self.assertEqual(first["nested_members"], len(self.library))
        self.assertEqual(first["nested_library_sha256"], self.receipt["sha256"])
        self.assertEqual(first["authorization"], "NOT_CONFERRED")
        self.assertEqual(first["runtime"], "NOT_RUN")
        self.assertNotIn("lib/xupertv-lib.zip", self.app)

    def test_composition_does_not_silently_fill_or_replace_bad_inputs(self):
        for app, library in (
            ({**self.app, "lib/xupertv-lib.zip": b"foreign"}, self.library),
            ({**self.app, "source/Main.brs": b"other host!!"}, self.library),
            (self.app, {**self.library, "components/MainScene.brs": b"modified lifecycle"}),
        ):
            with self.subTest(app=app, library=library), self.assertRaises(ValueError):
                self.simulate(app, library)
