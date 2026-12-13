"""Caracterizar el cambio de ordinal de pistas con los PID preservados."""
import argparse
import hashlib
import json
import subprocess
from pathlib import Path

SOURCE = 'research/worker01/inc-0007/originals/wide-pmt.ts'
SOURCE_SHA = '7dbe326843e1178ab6909170c52f0260afe1cb754363597abfc792c4d1df4ebc'


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def run(*args):
    return subprocess.check_output(args, timeout=30)


def characterize(source, output):
    assert sha(source) == SOURCE_SHA
    output.mkdir(parents=True, exist_ok=False)
    observations = {}
    for name, pids in [('forward', (257, 263)), ('reverse', (263, 257))]:
        target = output / (name + '.ts')
        args = ['ffmpeg', '-hide_banner', '-loglevel', 'error', '-n', '-i',
                str(source)]
        for pid in pids:
            args += ['-map', f'0:i:{pid}']
        for index, pid in enumerate(pids):
            args += ['-streamid', f'{index}:{pid}',
                     f'-metadata:s:a:{index}', 'language=spa']
        args += ['-c', 'copy', '-f', 'mpegts', str(target)]
        run(*args)
        streams = json.loads(run('ffprobe', '-v', 'error', '-show_programs',
                                 '-of', 'json', str(target)))['programs'][0]['streams']
        tracks = [{'ordinal': i, 'index': s['index'], 'pid': int(s['id'], 16),
                   'language': s['tags']['language']} for i, s in enumerate(streams)]
        assert [t['pid'] for t in tracks] == list(pids)
        assert all(t['language'] == 'spa' for t in tracks)
        observations[name] = {'tracks': tracks, 'sha256': sha(target),
                              'bytes': target.stat().st_size}
    assert observations['forward']['tracks'][0]['pid'] != observations['reverse']['tracks'][0]['pid']
    assert {t['pid'] for t in observations['forward']['tracks']} == {t['pid'] for t in observations['reverse']['tracks']}
    return {'source_sha256': SOURCE_SHA, 'observations': observations,
            'ffmpeg': run('ffmpeg', '-version').decode().splitlines()[0],
            'ffprobe': run('ffprobe', '-version').decode().splitlines()[0],
            'limit': 'remux and FFprobe only; no SceneGraph or proxy execution; original tones not distinct content identities',
            'finding': 'The same ordinal and language can refer to a different PID after remux order changes.'}


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ('repo', 'output', 'report'):
        parser.add_argument(name, type=Path)
    args = parser.parse_args()
    result = characterize(args.repo / SOURCE, args.output)
    args.report.write_text(json.dumps(result, indent=2, sort_keys=True) + '\n')
