"""Verifica F02 y la delegación en el único contrato CLR de W02."""
import hashlib
import json
from pathlib import Path
import struct
import tempfile
import unittest
from unittest.mock import patch
import managed_build as target
from output_contract_v2 import check_bridge
from output_contract import managed
from resource_contract import BASE, blob

ROOT = target.ROOT
REV = '74992ee0e19e53abe13d359ea3be6316f422666b'


class ManagedTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.bridge = blob(BASE,'XuperTV-Puente-PC.exe')
        cls.image = managed(cls.bridge)
        clr=cls.image.offset(cls.image.u32(cls.image.pe+24+96+14*8))
        meta=cls.image.offset(cls.image.u32(clr+8))
        pos=meta+16+cls.image.u32(meta+12)+4
        while True:
            end=cls.bridge.index(0,pos+8)
            if cls.bridge[pos+8:end]==b'#~': break
            pos=(end+4)&~3
        cls.length_offset=pos+4

    def test_f02_stream_lengths(self):
        for size in (0,23,24,0xffffffff):
            with self.subTest(size=size):
                raw=bytearray(self.bridge)
                struct.pack_into('<I',raw,self.length_offset,size)
                with self.assertRaisesRegex(ValueError,'(?:stream|tabla|metadatos|#~)'):
                    check_bridge(bytes(raw))

    def test_original_bridge_still_valid(self):
        self.assertEqual(check_bridge(self.bridge)['manifest_resources'],0)

    def test_bridge_delegates(self):
        with patch.object(target.output_contract,'check_bridge',return_value={'ok':True}) as check:
            self.assertEqual(target.check_emitted('Bridge',self.bridge),{'ok':True})
            check.assert_called_once_with(self.bridge)

    def test_installer_delegates(self):
        channel=b'fixture'
        with patch.object(target.output_contract,'check_output',return_value={'ok':True}) as check:
            self.assertEqual(target.check_emitted('Installer',b'fixture',channel,target.identity(channel)),{'ok':True})
            check.assert_called_once_with(b'fixture',channel)

    def test_authorized_profiles(self):
        for profile in ('optimized','diagnostic'):
            file=ROOT/f'research/runs/coord-0020/channel-authorization-{profile}.json'
            digest=target.identity(file.read_bytes())['sha256']
            expected=target.approved_resource(REV,profile,file,digest)
            self.assertEqual(expected['bytes'],1498949)
            self.assertEqual(expected['sha256'],'a0077b9afb53f7e1aa6c2114a7521cc97de035bca0779d548c36cfa314611d39')
            for rev,kind in ((BASE,profile),(REV,'wrong')):
                with self.assertRaises(ValueError): target.approved_resource(rev,kind,file,digest)
            with self.assertRaises(ValueError): target.approved_resource(REV,profile,file,'0'*64)

    def test_wrong_channel_rejected(self):
        with self.assertRaises(ValueError): target.check_emitted('Installer',b'fixture',b'wrong',target.identity(b'right'))

    def test_bridge_never_admits_channel(self):
        with self.assertRaises(ValueError): target.check_emitted('Bridge',self.bridge,b'channel',target.identity(b'channel'))

if __name__=='__main__': unittest.main()
