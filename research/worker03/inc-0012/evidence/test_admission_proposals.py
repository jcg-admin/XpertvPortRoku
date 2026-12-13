"""Comprueba separación de evidencia de anfitrión y autorización."""
import json
from pathlib import Path
import unittest
import hashlib


class ProposalTests(unittest.TestCase):
    def test_proposals(self):
        root = Path(__file__).resolve().parent
        sha = lambda name: hashlib.sha256((root/name).read_bytes()).hexdigest()
        for lot, count, pending in [('brs',176,5),('bsc',100,1)]:
            with self.subTest(lot=lot):
                p=json.loads((root/(lot+'-admission-proposal-v2.json')).read_text())
                self.assertEqual(len(p['entries']),count)
                self.assertEqual(len(p['unresolved_notice_paths']),pending)
                self.assertTrue(p['authority_not_issued'])
                self.assertEqual(p['hosts'][lot]['provenance_evidence_sha256'],sha('host-provenance.json'))
                self.assertNotEqual(p['hosts'][lot]['provenance_evidence_sha256'],p['receipt_sha256'])
                self.assertEqual(p['hosts'][lot]['abi_evidence_sha256'],sha('host-abi-current.json'))
                self.assertTrue(all(x['disposition']=='pending_direction_review' for x in p['entries'].values()))
                self.assertTrue(all(x=='pending' for x in p['requested_decisions'].values()))
                self.assertEqual(p['activation'][lot]['disposition'],'pending_direction_review')

    def test_license_description(self):
        root=Path(__file__).resolve().parent
        p=json.loads((root/'brs-admission-proposal-v2.json').read_text())
        entry=next(x for key,x in p['entries'].items() if key.endswith('truncate-utf8-bytes-1.0.2.tgz'))
        self.assertEqual(entry['license'],'WTFPL')
        self.assertEqual(entry['notice_status'],'pending_exact_notice')

    def test_net48_partial(self):
        root=Path(__file__).resolve().parent
        data=json.loads((root/'net48-lot-receipt.json').read_text())
        self.assertEqual(data['required'],2)
        self.assertEqual(data['verified'],1)
        self.assertEqual(data['license_approval'],'not_granted')
        self.assertEqual(data['installation'],'not_executed')


if __name__=='__main__':
    unittest.main()
