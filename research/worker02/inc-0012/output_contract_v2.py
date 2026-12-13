"""Admisión PE32 F02. Reutiliza ManagedImage y los controles de inc-0011."""
import argparse
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / 'inc-0011'))
import output_contract as previous
from metadata_bounds import validate, require


def preflight(exe):
    bounds = validate(exe)
    image = previous.managed(exe)
    require(image.streams == bounds['streams'] and image.rows == bounds['rows'],
            'interpretación distinta de los rangos comprobados')
    return bounds


def check_output(exe, channel):
    preflight(exe)
    return previous.check_output(exe, channel)


def check_bridge(exe):
    preflight(exe)
    return previous.check_bridge(exe)


def check_pair(installer, bridge, channel, authorization, revision, profile):
    preflight(installer)
    preflight(bridge)
    return previous.check_pair(installer, bridge, channel, authorization, revision, profile)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    for arg in ('installer', 'bridge', 'channel', 'authorization'):
        parser.add_argument('--'+arg, required=True, type=Path)
    parser.add_argument('--revision', required=True)
    parser.add_argument('--profile', required=True)
    args = parser.parse_args()
    print(json.dumps(check_pair(args.installer.read_bytes(), args.bridge.read_bytes(),
                                args.channel.read_bytes(),
                                json.loads(args.authorization.read_text()),
                                args.revision, args.profile), indent=2, sort_keys=True))
