"""Contratos de la observación; las mutaciones no son resultados de Roku."""
import importlib.util
import json
import os
import sys
import tempfile
import unittest
from pathlib import Path

STAGE = Path(os.environ['XPR_AUDIO_STAGE'])
sys.path.insert(0, str(STAGE))
import evaluate_audio_probes as sut
HERE = Path(__file__).resolve().parent

# El quinto registro original tiene JSON válido; únicamente se convierte
# su cadena vacía en lista vacía, como fixture del contrato de observación.
ROW = json.loads([line[1:] for line in
    (HERE / 'logs/audio-pmt-transition-original.log').read_text().splitlines()
    if line.startswith('@')][-1])
ROW['tracks'] = []
A_ROW = json.loads(next(line[1:] for line in
    (HERE / 'logs/audio-choice-original.log').read_text().splitlines()
    if line.startswith('@')))

class ObservationTests(unittest.TestCase):
    def rows(self, lines, ids):
        with tempfile.TemporaryDirectory() as d:
            path = Path(d) / 'log'
            path.write_text('\n'.join(lines) + '\n')
            return sut.rows(path, ids)

    def reject(self, obj, id='P05'):
        with self.assertRaises((ValueError, TypeError, KeyError)):
            self.rows(['@' + json.dumps(obj)], [id])

    def test_structured_empty_tracks(self):
        self.assertEqual(sut.pmt_observation(ROW), {
            'pids':[263], 'report_pids':[], 'reported':False, 'selected':-1})

    def test_structured_nonempty_tracks(self):
        obj = dict(ROW, tracks=[{'idx':0,'pid':263,'lang':'spa'}],
                   reported=True, selected=0)
        self.assertEqual(sut.pmt_observation(obj)['report_pids'], [263])

    def test_valid_choice(self):
        self.assertEqual(self.rows(['@'+json.dumps(A_ROW)], ['A01'])['A01'], A_ROW)

    def test_reject_string_tracks(self):
        self.reject(dict(ROW, tracks='[]'))

    def test_reject_missing_field(self):
        obj = dict(ROW); del obj['reported']; self.reject(obj)

    def test_reject_wrong_type(self):
        self.reject(dict(ROW, selected='0'))
        self.reject(dict(ROW, pmtPacket=[True] * 188))
        self.reject(dict(A_ROW, manual=1), 'A01')

    def test_reject_invalid_track(self):
        self.reject(dict(ROW, tracks=[{'idx':0, 'pid':8192, 'lang':'spa'}]))

    def test_reject_duplicate_inventory(self):
        t = {'idx':0, 'pid':263, 'lang':'spa'}
        self.reject(dict(ROW, tracks=[t,t]))

    def test_reject_truncated_or_missing(self):
        for lines in (['@{"id":'], [], ['@'+json.dumps(ROW)[:-1]]):
            with self.assertRaises(ValueError): self.rows(lines, ['P05'])

    def test_reject_duplicate_records(self):
        with self.assertRaises(ValueError):
            self.rows(['@'+json.dumps(ROW)]*2, ['P05'])

    def test_reject_duplicate_json_fields(self):
        with self.assertRaises(ValueError):
            self.rows(['@'+json.dumps(ROW)[:-1]+',"id":"P05-fresh-remaining"}'], ['P05'])

    def test_reject_reordered_records(self):
        with self.assertRaises(ValueError):
            self.rows(['@'+json.dumps(ROW),'@'+json.dumps(dict(ROW,id='P04-fresh-reverse'))], ['P04','P05'])

    def test_reject_missing_case(self):
        with self.assertRaises(ValueError):
            self.rows(['@'+json.dumps(ROW)], ['P04','P05'])

    def test_crc(self):
        obj = dict(ROW, pmtPacket=list(ROW['pmtPacket'])); obj['pmtPacket'][15] ^= 1
        with self.assertRaises((ValueError, AssertionError)): sut.pmt_observation(obj)

if __name__ == '__main__': unittest.main(verbosity=2)
