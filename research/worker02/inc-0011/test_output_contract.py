"""Contratos de admisión de salidas PE, sin cargar ensamblados."""
import struct
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / 'inc-0010'))
from resource_contract import BASE, ManagedImage, blob, check_output as historical_check

try:
    from output_contract import check_output, check_bridge, check_pair
except ModuleNotFoundError as exc:
    if exc.name != 'output_contract':
        raise
    check_output = historical_check
    def check_bridge(data):
        raise NotImplementedError('Control Bridge todavía ausente')


class OutputContract(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.installer = blob(BASE, 'XuperTV-Instalador.exe')
        cls.bridge = blob(BASE, 'XuperTV-Puente-PC.exe')
        cls.channel = blob(BASE, 'XuperTV-vManguangua-fixed.zip')
        cls.row = historical_check(cls.installer, cls.channel)

    def altered(self, offset, value, fmt='<I'):
        data = bytearray(self.installer)
        struct.pack_into(fmt, data, offset, value)
        return bytes(data)

    def test_flags(self):
        for flags in (0, 2, 3, 0x101, 0xffffffff):
            with self.subTest(flags=flags):
                with self.assertRaisesRegex(ValueError, 'flags'):
                    check_output(self.altered(self.row['row_file_offset']+4,
                                              flags), self.channel)

    def test_exact_original(self):
        self.assertEqual(check_output(self.installer, self.channel)['flags'], 1)

    def test_duplicate(self):
        image = ManagedImage(self.installer)
        count = image.streams['#~'][0] + 24 + 4 * list(image.rows).index(40)
        with self.assertRaisesRegex(ValueError, 'exactamente un'):
            check_output(self.altered(count, 2), self.channel)

    def test_external(self):
        with self.assertRaisesRegex(ValueError, 'externo'):
            check_output(self.altered(self.row['row_file_offset']+10, 4, '<H'), self.channel)

    def test_offset(self):
        with self.assertRaisesRegex(ValueError, 'Offset'):
            check_output(self.altered(self.row['row_file_offset'], 0xffffffff), self.channel)

    def test_directory_bounds(self):
        image = ManagedImage(self.installer)
        clr = image.offset(image.u32(image.pe+24+96+14*8))
        with self.assertRaisesRegex(ValueError, 'directorio CLR'):
            check_output(self.altered(clr+28, 0xffffffff), self.channel)

    def test_payload(self):
        changed = bytearray(self.channel)
        changed[-1] ^= 1
        with self.assertRaisesRegex(ValueError, 'Bytes del recurso'):
            check_output(self.installer, bytes(changed))

    def test_bridge_no_resource(self):
        self.assertEqual(check_bridge(self.bridge)['manifest_resources'], 0)
        with self.assertRaisesRegex(ValueError, 'Bridge'):
            check_bridge(self.installer)

    def test_bridge_inconsistent_directory(self):
        image = ManagedImage(self.bridge)
        clr = image.offset(image.u32(image.pe+24+96+14*8))
        data = bytearray(self.bridge)
        struct.pack_into('<II', data, clr+24, image.sections[0][1], 8)
        with self.assertRaisesRegex(ValueError, 'Bridge'):
            check_bridge(bytes(data))


    def test_pair_authorization(self):
        from resource_contract import identity
        authority = {'revision': BASE, 'profile': 'historical_fixture',
                     'channel': identity(self.channel)}
        result = check_pair(self.installer, self.bridge, self.channel,
                            authority, BASE, 'historical_fixture')
        self.assertEqual(result['resource']['sha256'], authority['channel']['sha256'])
        for revision, profile in [('wrong', 'historical_fixture'), (BASE, 'wrong')]:
            with self.assertRaisesRegex(ValueError, 'no autorizado'):
                check_pair(self.installer, self.bridge, self.channel,
                           authority, revision, profile)
        with self.assertRaisesRegex(ValueError, 'Identidad'):
            check_pair(self.installer, self.bridge, self.channel + b'x',
                       authority, BASE, 'historical_fixture')


if __name__ == '__main__':
    unittest.main(verbosity=2)
