"""Contratos sintéticos de selección y espacio, sin lanzar FFmpeg."""

from pathlib import Path
from types import SimpleNamespace
import unittest
from unittest.mock import patch

from run_long_synthetic_media import MIN_FREE_BYTES, options, require_space


class LongSyntheticMediaTest(unittest.TestCase):
    def test_requires_explicit_approved_sustained_duration(self):
        for seconds in (300, 600):
            self.assertEqual(options(["--seconds", str(seconds)]).seconds, seconds)
        with self.assertRaises(SystemExit):
            options([])
        for seconds in (2, 60, 301, 601):
            with self.subTest(seconds=seconds), self.assertRaises(SystemExit):
                options(["--seconds", str(seconds)])

    def test_workspace_threshold_is_checked_before_conversion(self):
        for free in (MIN_FREE_BYTES, MIN_FREE_BYTES - 1):
            with patch("run_long_synthetic_media.shutil.disk_usage", return_value=SimpleNamespace(free=free)):
                if free < MIN_FREE_BYTES:
                    with self.assertRaisesRegex(ValueError, "scratch space"):
                        require_space(Path("/tmp"))
                else:
                    require_space(Path("/tmp"))
