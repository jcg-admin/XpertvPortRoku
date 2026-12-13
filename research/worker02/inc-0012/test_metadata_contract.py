"""Contratos dirigidos F02; mutaciones en memoria, sin ejecutar EXE."""
import os
import struct
import sys
import unittest
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / 'inc-0011'))
import output_contract as legacy
from resource_contract import BASE, blob, identity, ManagedImage

if os.environ.get('XPR_METADATA_LEGACY') == '1':
    candidate = legacy
else:
    import output_contract_v2 as candidate


def changed(raw, offset, value, fmt='<I'):
    data = bytearray(raw)
    struct.pack_into(fmt, data, offset, value)
    return bytes(data)


class MetadataContract(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.bridge = blob(BASE, 'XuperTV-Puente-PC.exe')
        cls.installer = blob(BASE, 'XuperTV-Instalador.exe')
        cls.channel = blob(BASE, 'XuperTV-vManguangua-fixed.zip')
        im = ManagedImage(cls.bridge)
        cls.clr = im.offset(im.u32(im.pe + 24 + 96 + 14 * 8))
        cls.meta = im.offset(im.u32(cls.clr + 8))
        cls.table, cls.table_size = im.streams['#~']
        pos = cls.meta + 16 + im.u32(cls.meta + 12) + 4
        cls.headers = {}
        for name in im.streams:
            cls.headers[name] = pos
            end = cls.bridge.index(0, pos + 8)
            pos = (end + 4) & ~3

    def reject(self, raw):
        with self.assertRaises(ValueError):
            candidate.check_bridge(raw)

    def test_originals(self):
        self.assertEqual(candidate.check_bridge(self.bridge)['manifest_resources'], 0)
        self.assertEqual(candidate.check_output(self.installer, self.channel)['flags'], 1)

    def test_f02_exact(self):
        self.assertEqual(self.headers['#~'] + 4, 14576)
        self.assertEqual(self.table_size, 5472)
        self.reject(changed(self.bridge, 14576, 0))

    def test_pair_rejects_malformed_bridge(self):
        authority = {'revision': BASE, 'profile': 'historical_fixture',
                     'channel': identity(self.channel)}
        with self.assertRaises(ValueError):
            candidate.check_pair(self.installer, changed(self.bridge, 14576, 0),
                                 self.channel, authority, BASE, 'historical_fixture')

    def test_truncated_table_header_and_rows(self):
        for size in (1, 23, 24, 28, 128, self.table_size - 32):
            with self.subTest(size=size):
                self.reject(changed(self.bridge, self.headers['#~'] + 4, size))

    def test_stream_outside_metadata(self):
        self.reject(changed(self.bridge, self.headers['#Blob'] + 4, 0xffffffff))
        self.reject(changed(self.bridge, self.headers['#Blob'], 0xfffffffc))

    def test_overlap(self):
        self.reject(changed(self.bridge, self.headers['#Blob'], self.table - self.meta))

    def test_duplicate_stream(self):
        data = bytearray(self.bridge)
        pos = self.headers['#US'] + 8
        data[pos:pos + 4] = b'#~\0\0'
        self.reject(bytes(data))

    def test_metadata_directory_truncated(self):
        self.reject(changed(self.bridge, self.clr + 12, 16))
        self.reject(changed(self.bridge, self.clr + 12, 0xffffffff))

    def test_row_count_outside_stream(self):
        self.reject(changed(self.bridge, self.table + 24, 0xffffffff))

    def test_pe32_explicit(self):
        pe = struct.unpack_from('<I', self.bridge, 0x3c)[0]
        self.reject(changed(self.bridge, pe + 24, 0x20b, '<H'))
        self.reject(b'NO' + self.bridge[2:])

    def test_table_mask_unsupported(self):
        mask = struct.unpack_from('<Q', self.bridge, self.table + 8)[0]
        self.reject(changed(self.bridge, self.table + 8, mask | (1 << 63), '<Q'))

    def test_bad_stream_name(self):
        data = bytearray(self.bridge)
        data[self.headers['#US'] + 8] = 0xff
        self.reject(bytes(data))


if __name__ == '__main__':
    unittest.main(verbosity=2)
