"""Un JSON descartado no debe interrumpir la captura posterior."""
import unittest
from unittest.mock import MagicMock, patch

from telemetry import Console


class ConsoleMalformedTests(unittest.TestCase):
    def test_ambiguous_json_does_not_discard_next_event(self):
        malformed = (b'XPR_LAB_LIFECYCLE {"launch_source":"external_control",'
                     b'"launch_source":"home","previous_exit":"user_navigation"}')
        valid = b'XPR_LAB_LIFECYCLE {"launch_source":"home","previous_exit":"user_navigation"}'
        socket = MagicMock()
        socket.__enter__.return_value.recv.side_effect = [malformed + b"\n" + valid + b"\n", b""]
        console = Console("unused")
        with patch("telemetry.socket.create_connection", return_value=socket):
            console._listen()
        self.assertEqual(console.since(0), [
            {"kind": "lab_lifecycle", "launch_source": "home", "previous_exit": "user_navigation"},
        ])
