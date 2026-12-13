"""Pruebas discriminantes del verificador de recurso administrado."""
import unittest
import struct
from resource_contract import BASE, blob, check_output, resource_row


class ResourceContracts(unittest.TestCase):
    def setUp(self):
        self.exe = blob(BASE, 'XuperTV-Instalador.exe')
        self.channel = blob(BASE, 'XuperTV-vManguangua-fixed.zip')
        self.row = check_output(self.exe, self.channel)

    def test_exact_resource(self):
        self.assertEqual(self.row['payload_file_offset'], 13284)
        self.assertEqual(self.row['implementation'], 0)
        self.assertEqual(self.row['flags'], 1)
        self.assertEqual(self.row['offset'], 0)
        self.assertEqual(self.row['token'], '28000001')

    def test_wrong_payload(self):
        with self.assertRaisesRegex(ValueError, 'Bytes del recurso'):
            check_output(self.exe, blob(BASE, 'XuperTV-v3-fixed.zip'))
        bad = bytearray(self.exe)
        bad[self.row['payload_file_offset'] + 100] ^= 1
        with self.assertRaisesRegex(ValueError, 'Bytes del recurso'):
            check_output(bytes(bad), self.channel)

    def test_bad_length(self):
        bad = bytearray(self.exe)
        struct.pack_into('<I', bad, self.row['length_prefix_file_offset'], 0xffffffff)
        with self.assertRaisesRegex(ValueError, 'Longitud'):
            resource_row(bytes(bad))

    def test_wrong_name(self):
        bad = bytearray(self.exe)
        # Alterar sólo el índice Name, sin cambiar los bytes del ZIP.
        struct.pack_into('<H', bad, self.row['row_file_offset']+8, 0)
        with self.assertRaisesRegex(ValueError, 'nombre'):
            resource_row(bytes(bad))

    def test_external_implementation(self):
        bad = bytearray(self.exe)
        # Este original tiene índices de heap y Implementation de 16 bits.
        struct.pack_into('<H', bad, self.row['row_file_offset']+10, 4)
        with self.assertRaisesRegex(ValueError, 'externo'):
            resource_row(bytes(bad))


if __name__ == '__main__':
    unittest.main(verbosity=2)
